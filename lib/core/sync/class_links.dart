import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../app_state.dart';
import '../profile.dart';
import 'sync.dart';

/// Liên kết hồ sơ con ↔ lớp giáo lý bằng phiếu liên kết (mã lớp + mã cá nhân + URL máy chủ của xứ).
/// Lưu vào hồ sơ (classCode, personalCode, classServer) qua AppState.updateProfile. Không gửi gì của trẻ lên máy chủ;
/// giỏ hoa chỉ góp SỐ ĐẾM ẩn danh và chỉ khi phụ huynh bật `classFlowers`.
class ClassLinksImpl extends ChangeNotifier implements ClassLinks {
  ClassLinksImpl(this._host) {
    _host.snapshots.addListener(notifyListeners);
  }
  final SyncHost _host;
  final Map<String, (String, MyRecord?)> _records = {};

  static const flowerKinds = {'prayer', 'mass', 'sacrifice', 'deed', 'rosary', 'memorize', 'lesson'};

  ({String server, ClassCode code, String personal})? _linkOf(ChildProfile p) {
    final server = p.classServer;
    final code = ClassCode.parse(p.classCode);
    final personal = PersonalCode.normalize(p.personalCode);
    if (server == null || server.isEmpty || code == null || personal == null) return null;
    return (server: server, code: code, personal: personal);
  }

  @override
  bool isLinked(ChildProfile p) => _linkOf(p) != null;

  MyRecord? _open(ClassSnapshot snap, String personal, String lop) {
    final blob = snap.hs[Seal.id16(personal, lop)];
    if (blob == null) return null;
    final pt = Seal.open(personal, lop, blob);
    if (pt == null) return null;
    try {
      return MyRecord.decode(pt);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<MyClassView> link(ChildProfile p, LinkPayload payload) async {
    if (payload.kind != LinkKind.link || payload.server == null || payload.classCode == null || payload.personalCode == null) {
      throw const SyncError(ErrCode.validation, 'Đây không phải mã của phiếu liên kết lớp giáo lý.');
    }
    final String server;
    try {
      server = Sync.normalizeServer(payload.server!);
    } on FormatException catch (e) {
      throw SyncError(ErrCode.validation, e.message);
    }
    final cc = payload.classCode!;
    final personal = PersonalCode.normalize(payload.personalCode);
    if (personal == null) throw const SyncError(ErrCode.validation, 'Mã cá nhân gồm 12 ký tự (chữ và số).');
    final snap = await _host.snapshots.classSnapshot(server, cc, force: true);
    if (_open(snap, personal, cc.lop) == null) {
      throw SyncError(ErrCode.notFound,
          'Mã cá nhân không khớp với lớp ${cc.lop}. Kiểm tra lại phiếu liên kết hoặc xin giáo lý viên phiếu mới.');
    }
    try {
      await _host.snapshots.publicSnapshot(server);
    } on SyncError catch (e) {
      debugPrint('Chưa tải được thông tin chung của giáo xứ: $e');
    }
    p
      ..classCode = cc.toString()
      ..personalCode = personal
      ..classServer = server;
    AppState.i.updateProfile(p);
    notifyListeners();
    return view(p)!;
  }

  @override
  Future<void> unlink(ChildProfile p) async {
    p
      ..classCode = null
      ..personalCode = null
      ..classServer = null
      ..classFlowers = false;
    AppState.i.updateProfile(p);
    _records.remove(p.id);
    notifyListeners();
  }

  @override
  MyClassView? view(ChildProfile p) {
    final l = _linkOf(p);
    if (l == null) return null;
    final snap = _host.snapshots.cachedClass(l.server, l.code);
    if (snap == null) return null;
    final key = '${snap.ver}|${l.code}|${l.personal}';
    final memo = _records[p.id];
    MyRecord? rec;
    if (memo != null && memo.$1 == key) {
      rec = memo.$2;
    } else {
      rec = _open(snap, l.personal, l.code.lop);
      _records[p.id] = (key, rec);
    }
    return MyClassView(
      server: l.server,
      classCode: l.code,
      snap: snap,
      record: rec,
      pub: _host.snapshots.cachedPublic(l.server),
      fetchedAt: _host.snapshots.fetchedAt(l.server, l.code),
    );
  }

  @override
  Future<MyClassView?> refresh(ChildProfile p, {bool force = false}) async {
    final l = _linkOf(p);
    if (l == null) return null;
    await _host.snapshots.classSnapshot(l.server, l.code, force: force);
    try {
      await _host.snapshots.publicSnapshot(l.server, force: force);
    } on SyncError catch (e) {
      debugPrint('Chưa tải được thông tin chung của giáo xứ: $e');
    }
    return view(p);
  }

  @override
  Future<void> refreshAll({bool force = false}) async {
    final seen = <String>{};
    for (final p in List.of(AppState.i.profiles)) {
      final l = _linkOf(p);
      if (l == null || !seen.add('${l.server}|${l.code}')) continue;
      try {
        await refresh(p, force: force);
      } on SyncError catch (e) {
        if (e.isNetwork) return;
      }
    }
  }

  /// Mã ẩn danh ngẫu nhiên cho (hồ sơ, lớp) — chỉ để máy chủ đếm "số người góp", không gắn với danh tính.
  Future<String> _anonId(ChildProfile p) async {
    final prefs = _host.prefs;
    final key = '${p.id}|${p.classCode}';
    Map<String, dynamic> ids = {};
    try {
      ids = Map<String, dynamic>.from(jsonDecode(prefs?.getString(SyncKeys.basketIds) ?? '{}') as Map);
    } catch (_) {}
    final cur = ids[key];
    if (cur is String && cur.isNotEmpty) return cur;
    final g = Crockford.random(12);
    ids[key] = g;
    await prefs?.setString(SyncKeys.basketIds, jsonEncode(ids));
    return g;
  }

  @override
  Future<PendingOp?> contributeFlowers(ChildProfile p, Map<String, int> counts, {DateTime? day}) async {
    final l = _linkOf(p);
    if (l == null || !p.classFlowers) return null;
    final clean = <String, int>{
      for (final e in counts.entries)
        if (flowerKinds.contains(e.key) && e.value > 0) e.key: e.value.clamp(1, 50),
    };
    if (clean.isEmpty) return null;
    final week = isoWeek(day ?? _host.now());
    final g = await _anonId(p);
    return _host.writer.enqueue(Act.basketAdd, {'c': l.code.toString(), 'tuan': week, 'counts': clean, 'g': g},
        mergeKey: 'basket|${l.code}|$week|$g', server: l.server);
  }
}
