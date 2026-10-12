import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'sync.dart';

class _Entry {
  final int at;
  final Map<String, dynamic> json;
  Object? parsed;
  _Entry(this.at, this.json);
  String get ver => '${json['ver'] ?? ''}';
}

/// Bản đệm snapshot chỉ-đọc (khoá `sync_snap_*`). Chính sách: tự làm mới khi cũ hơn 6 giờ (≤ 4 lượt/máy/ngày);
/// người dùng làm mới chủ động tối đa 1 lần / 10 phút; gửi kèm `v` để máy chủ trả `nm` khi không đổi.
class SnapshotCache extends ChangeNotifier implements SnapshotSource {
  SnapshotCache(this._host);
  final SyncHost _host;
  final Map<String, _Entry> _mem = {};

  static const maxAge = Duration(hours: 6);
  static const forceGap = Duration(minutes: 10);

  String _key(String server, [ClassCode? code]) {
    final h = sha256.convert(utf8.encode('$server|${code ?? 'pub'}')).toString().substring(0, 20);
    return '${SyncKeys.snapPrefix}${code == null ? 'p' : 'c'}_$h';
  }

  _Entry? _load(String key) {
    final m = _mem[key];
    if (m != null) return m;
    final raw = _host.prefs?.getString(key);
    if (raw == null) return null;
    try {
      final j = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final e = _Entry((j['at'] as num).toInt(), Map<String, dynamic>.from(j['json'] as Map));
      _mem[key] = e;
      return e;
    } catch (_) {
      return null;
    }
  }

  Future<_Entry> _store(String key, Map<String, dynamic> json) async {
    final e = _Entry(_host.now().millisecondsSinceEpoch, json);
    _mem[key] = e;
    await _host.prefs?.setString(key, jsonEncode({'at': e.at, 'json': json}));
    notifyListeners();
    return e;
  }

  Future<void> _touch(String key, _Entry e) async {
    final t = _Entry(_host.now().millisecondsSinceEpoch, e.json)..parsed = e.parsed;
    _mem[key] = t;
    await _host.prefs?.setString(key, jsonEncode({'at': t.at, 'json': t.json}));
  }

  bool _fresh(_Entry e, bool force) {
    final age = _host.now().millisecondsSinceEpoch - e.at;
    return age >= 0 && age < (force ? forceGap : maxAge).inMilliseconds;
  }

  @override
  PublicSnapshot? cachedPublic(String server) {
    final e = _load(_key(server));
    if (e == null) return null;
    return (e.parsed ??= PublicSnapshot.fromJson(e.json)) as PublicSnapshot;
  }

  @override
  ClassSnapshot? cachedClass(String server, ClassCode code) {
    final e = _load(_key(server, code));
    if (e == null) return null;
    return (e.parsed ??= ClassSnapshot.fromJson(e.json)) as ClassSnapshot;
  }

  @override
  DateTime? fetchedAt(String server, [ClassCode? code]) {
    final e = _load(_key(server, code));
    return e == null ? null : DateTime.fromMillisecondsSinceEpoch(e.at);
  }

  Future<_Entry> _fetch(String server, ClassCode? code, bool force) async {
    final key = _key(server, code);
    final e = _load(key);
    if (e != null && _fresh(e, force)) return e;
    try {
      final r = await _host.get(server, code == null ? Act.pub : Act.snap, {
        if (code != null) 'c': code.toString(),
        if (e != null) 'v': e.ver,
      });
      if (r.notModified && e != null) {
        await _touch(key, e);
        return _mem[key]!;
      }
      return await _store(key, r.map);
    } on SyncError catch (err) {
      if (e != null && err.retryable) return e;
      rethrow;
    }
  }

  @override
  Future<PublicSnapshot> publicSnapshot(String server, {bool force = false}) async {
    final e = await _fetch(server, null, force);
    return (e.parsed ??= PublicSnapshot.fromJson(e.json)) as PublicSnapshot;
  }

  @override
  Future<ClassSnapshot> classSnapshot(String server, ClassCode code, {bool force = false}) async {
    final e = await _fetch(server, code, force);
    return (e.parsed ??= ClassSnapshot.fromJson(e.json)) as ClassSnapshot;
  }

  @override
  Future<void> forget(String server, [ClassCode? code]) async {
    final key = _key(server, code);
    _mem.remove(key);
    await _host.prefs?.remove(key);
    notifyListeners();
  }
}
