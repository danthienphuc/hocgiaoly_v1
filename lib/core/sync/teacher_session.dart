import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'sync.dart';

/// Phiên giáo lý viên trên máy (khoá `teacher_session_v1`).
///
/// - Đăng nhập trực tuyến bằng mã GLV + PIN 6 số → token (60 ngày) + băm PIN cục bộ để mở khoá ngoại tuyến.
/// - Mở app lại / ở nền quá 10 phút → khoá; mở bằng PIN (không cần mạng). Sai 10 lần liền → tự đăng xuất.
/// - Đăng xuất xoá token, dữ liệu lớp đã lưu và thay đổi GLV chưa gửi.
class TeacherSession extends ChangeNotifier implements TeacherAuth {
  TeacherSession(this._host);
  final SyncHost _host;

  String? _token;
  DateTime? _exp;
  TeacherMe? _me;
  String? _salt;
  String? _pinHash;
  TeacherAuthState _state = TeacherAuthState.signedOut;
  bool _needsRelogin = false;
  DateTime? _pausedAt;
  int _localFails = 0;

  static const lockAfter = Duration(minutes: 10);
  static const maxLocalFails = 10;
  static const _pinIter = 2000;

  @override
  TeacherAuthState get state => _state;
  @override
  TeacherMe? get me => _me;
  @override
  bool get isAdmin => _me?.isAdmin ?? false;
  @override
  String? get token => _state == TeacherAuthState.signedOut ? null : _token;
  @override
  DateTime? get tokenExpiry => _exp;
  @override
  bool get needsRelogin => _needsRelogin;
  @override
  Duration get autoLockAfter => lockAfter;

  Future<void> load() async {
    final raw = _host.prefs?.getString(SyncKeys.session);
    if (raw == null) return;
    try {
      final j = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      _token = j['token'] as String?;
      _exp = j['exp'] is num ? DateTime.fromMillisecondsSinceEpoch((j['exp'] as num).toInt()) : null;
      _me = j['me'] is Map ? TeacherMe.fromJson(Map<String, dynamic>.from(j['me'] as Map)) : null;
      _salt = j['salt'] as String?;
      _pinHash = j['pin'] as String?;
      _needsRelogin = j['relogin'] == true;
      final server = j['server'] as String?;
      if (_token != null && _me != null && server != null && server == _host.deviceServer) {
        // Mở app lại: luôn khoá, mở bằng PIN.
        _state = TeacherAuthState.locked;
      } else {
        _clearFields();
      }
    } catch (e) {
      debugPrint('Không đọc được phiên GLV: $e');
      _clearFields();
    }
  }

  Future<void> _save() async {
    final p = _host.prefs;
    if (p == null) return;
    if (_state == TeacherAuthState.signedOut) {
      await p.remove(SyncKeys.session);
      return;
    }
    await p.setString(
        SyncKeys.session,
        jsonEncode({
          'token': _token,
          'exp': _exp?.millisecondsSinceEpoch,
          'me': _me?.toJson(),
          'salt': _salt,
          'pin': _pinHash,
          'relogin': _needsRelogin,
          'server': _host.deviceServer,
        }));
  }

  void _clearFields() {
    _token = null;
    _exp = null;
    _me = null;
    _salt = null;
    _pinHash = null;
    _needsRelogin = false;
    _pausedAt = null;
    _localFails = 0;
    _state = TeacherAuthState.signedOut;
  }

  static String hashLocalPin(String salt, String pin, {int iterations = _pinIter}) {
    var x = sha256.convert(utf8.encode('$salt|$pin')).bytes;
    for (var i = 1; i < iterations; i++) {
      x = sha256.convert(x).bytes;
    }
    return x.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  void _emit({bool root = true}) {
    notifyListeners();
    _host.changed(root: root);
  }

  String get _device => kIsWeb ? 'web' : defaultTargetPlatform.name;

  @override
  Future<TeacherMe> login(String maGlv, String pin) async {
    final server = _host.deviceServer;
    if (server == null) throw SyncError.notConfigured;
    final ma = maGlv.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9_-]{2,20}$').hasMatch(ma)) throw const SyncError(ErrCode.validation, 'Mã giáo lý viên không hợp lệ.');
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) throw const SyncError(ErrCode.validation, 'Mã PIN gồm đúng 6 chữ số.');
    final r = await _host.post(server, Act.login, {'ma': ma, 'pin': pin, 'device': _device});
    final res = LoginResult.fromJson(r.map);
    if (_me != null && _me!.ma != res.me.ma) {
      // Máy chuyển sang GLV khác: không để lại dữ liệu lớp / thay đổi của người trước.
      await _host.writer.removeWhere((o) => !o.anon);
      await _host.teacher.clear();
      _host.admin.clear();
    }
    _token = res.token;
    _exp = res.exp;
    _me = res.me;
    _salt = List.generate(16, (_) => Random.secure().nextInt(36).toRadixString(36)).join();
    _pinHash = hashLocalPin(_salt!, pin);
    _state = TeacherAuthState.unlocked;
    _needsRelogin = false;
    _localFails = 0;
    await _save();
    _emit();
    if (_host.autoFlush) unawaited(_host.writer.flush().catchError((_) => const FlushResult()));
    return res.me;
  }

  @override
  bool unlock(String pin) {
    if (_state == TeacherAuthState.signedOut || _salt == null || _pinHash == null) return false;
    if (hashLocalPin(_salt!, pin) == _pinHash) {
      _localFails = 0;
      _state = TeacherAuthState.unlocked;
      _pausedAt = null;
      _emit();
      return true;
    }
    _localFails++;
    if (_localFails >= maxLocalFails) unawaited(logout());
    return false;
  }

  @override
  void lock() {
    if (_state != TeacherAuthState.unlocked) return;
    _state = TeacherAuthState.locked;
    _emit();
  }

  @override
  Future<void> logout() async {
    await _host.writer.removeWhere((o) => !o.anon);
    await _host.teacher.clear();
    _host.admin.clear();
    _clearFields();
    await _save();
    _emit();
  }

  @override
  Future<void> changePin(String oldPin, String newPin) async {
    final server = _host.deviceServer;
    if (server == null) throw SyncError.notConfigured;
    if (!RegExp(r'^\d{6}$').hasMatch(newPin)) throw const SyncError(ErrCode.validation, 'PIN mới gồm đúng 6 chữ số.');
    final r = await _host.post(server, Act.changePin, {'old': oldPin, 'new': newPin}, withToken: true);
    final d = r.map;
    _token = '${d['token']}';
    if (d['exp'] is num) _exp = DateTime.fromMillisecondsSinceEpoch((d['exp'] as num).toInt());
    _salt = List.generate(16, (_) => Random.secure().nextInt(36).toRadixString(36)).join();
    _pinHash = hashLocalPin(_salt!, newPin);
    await _save();
    _emit(root: false);
  }

  @override
  void updateToken(String token) {
    if (_state == TeacherAuthState.signedOut) return;
    _token = token;
    try {
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(token.split('.').first))));
      if (payload is Map && payload['x'] is num) _exp = DateTime.fromMillisecondsSinceEpoch((payload['x'] as num).toInt() * 1000);
    } catch (_) {}
    unawaited(_save());
    notifyListeners();
  }

  @override
  void reportAuthError(SyncError e) {
    if (_state == TeacherAuthState.signedOut || _needsRelogin) return;
    _needsRelogin = true;
    unawaited(_save());
    _emit();
  }

  @override
  void notePaused() {
    if (_state == TeacherAuthState.unlocked) _pausedAt = _host.now();
  }

  @override
  void noteResumed() {
    final p = _pausedAt;
    _pausedAt = null;
    if (p != null && _host.now().difference(p) >= lockAfter) lock();
  }

  void disposeTimers() {}
}
