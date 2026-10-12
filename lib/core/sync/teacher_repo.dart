import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'sync.dart';

/// Dữ liệu lớp của GLV: đệm trên máy (`teacher_class_<lop>`) + lớp phủ các thay đổi chưa gửi,
/// để GLV làm việc hoàn toàn ngoại tuyến (#18).
class TeacherRepo extends ChangeNotifier implements TeacherData {
  TeacherRepo(this._host) {
    _host.writer.addListener(_onQueue);
  }
  final SyncHost _host;
  final Map<String, TeacherClassData> _cache = {};
  final Map<String, (int, TeacherClassData)> _memo = {};
  int _rev = 0;
  SharedLibrary? _shared;

  void _onQueue() {
    _rev++;
    notifyListeners();
  }

  @override
  List<String> get myClasses => _host.auth.me?.lop ?? const [];

  String _server() {
    final s = _host.deviceServer;
    if (s == null) throw SyncError.notConfigured;
    return s;
  }

  void _checkClass(String lop) {
    final me = _host.auth.me;
    if (me == null) throw SyncError.needLogin;
    if (!me.isAdmin && !me.lop.contains(lop)) throw SyncError(ErrCode.forbidden, 'Bạn không phụ trách lớp $lop.');
  }

  TeacherClassData? _raw(String lop) {
    final c = _cache[lop];
    if (c != null) return c;
    final raw = _host.prefs?.getString('${SyncKeys.classPrefix}$lop');
    if (raw == null) return null;
    try {
      return _cache[lop] = TeacherClassData.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  Future<void> _store(String lop, TeacherClassData d) async {
    _cache[lop] = d;
    _memo.remove(lop);
    await _host.prefs?.setString('${SyncKeys.classPrefix}$lop', jsonEncode(d.toJson()));
    notifyListeners();
  }

  @override
  TeacherClassData? classData(String lop) {
    final raw = _raw(lop);
    if (raw == null) return null;
    final m = _memo[lop];
    if (m != null && m.$1 == _rev && identical(_cache[lop], raw)) return m.$2;
    final d = _overlay(lop, raw);
    _memo[lop] = (_rev, d);
    return d;
  }

  /// Phủ các op đang chờ (chưa bị máy chủ từ chối) của GLV hiện tại lên dữ liệu đệm, theo thứ tự FIFO.
  TeacherClassData _overlay(String lop, TeacherClassData raw) {
    final me = _host.auth.me?.ma;
    bool mine(PendingOp o) => !o.anon && !o.failed && o.owner == me && '${o.p['lop']}' == lop;
    // Op đã gửi nhưng nhận SAU lần tải dữ liệu này → dữ liệu đệm chưa có, vẫn phải phủ (thứ tự: đã nhận trước, đang chờ sau).
    final pending = _host.writer.ops.where(mine).toList();
    final ops = [
      ..._host.writer.ackedAfter(raw.pulledAt.millisecondsSinceEpoch).where(mine),
      ...pending,
    ];
    if (ops.isEmpty) return raw;
    final att = {for (final r in raw.att) r.key: r};
    final diem = {for (final r in raw.diem) r.key: r};
    final yn = {for (final r in raw.yNguyen) r.id: r};
    for (final op in ops) {
      final p = op.p;
      final items = (p['items'] is List ? p['items'] as List : const []).whereType<Map>();
      switch (op.a) {
        case Act.attPut:
          for (final it in items) {
            final r = AttRecord(ngay: '${p['ngay']}', buoi: '${p['buoi'] ?? 'hoc'}', hs: '${it['hs']}', tt: '${it['tt'] ?? ''}', cach: '${it['cach'] ?? 'tay'}', ts: op.ts);
            if (r.tt.isEmpty) {
              att.remove(r.key);
            } else {
              att[r.key] = r;
            }
          }
        case Act.scorePut:
          for (final it in items) {
            final r = ScoreRow(hs: '${it['hs']}', loai: '${it['loai']}', dot: '${it['dot']}', diem: '${it['diem'] ?? ''}', ghiChu: '${it['ghiChu'] ?? ''}', ts: op.ts);
            if (r.diem.isEmpty) {
              diem.remove(r.key);
            } else {
              diem[r.key] = r;
            }
          }
        case Act.intentionPut:
          final id = '${p['id']}';
          yn[id] = ClassIntention(id: id, noiDung: '${p['noiDung'] ?? ''}', ngay: '${p['ngay'] ?? ''}', hetHan: '${p['hetHan'] ?? ''}');
        case Act.intentionDel:
          yn.remove('${p['id']}');
      }
    }
    final attList = att.values.toList()..sort((a, b) => a.key.compareTo(b.key));
    return raw.copyWith(att: attList, diem: diem.values.toList(), yNguyen: yn.values.toList(), pendingOverlay: pending.length);
  }

  @override
  DateTime? lastPulled(String lop) => _raw(lop)?.pulledAt;

  @override
  Future<TeacherClassData> pull(String lop, {bool fresh = false}) async {
    final server = _server();
    _checkClass(lop);
    final raw = _raw(lop);
    try {
      final r = await _host.post(server, Act.teacherPull, {'lop': lop, if (raw != null) 'v': raw.ver, if (fresh) 'fresh': true}, withToken: true);
      if (r.notModified && raw != null) {
        await _store(lop, TeacherClassData.fromJson(raw.toJson(), pulledAt: _host.now()));
      } else {
        await _store(lop, TeacherClassData.fromJson(r.map, pulledAt: _host.now()));
      }
    } on SyncError catch (e) {
      if (raw == null || !e.retryable) rethrow;
    }
    return classData(lop)!;
  }

  @override
  Future<void> refreshStale({Duration maxAge = const Duration(minutes: 30)}) async {
    for (final lop in myClasses) {
      final t = lastPulled(lop);
      if (t != null && _host.now().difference(t) < maxAge) continue;
      try {
        await pull(lop);
      } on SyncError catch (e) {
        if (e.isAuth || e.isNetwork) return;
      }
    }
  }

  static const _tt = {'C', 'V', 'P', 'T', ''};
  static const _buoi = {'hoc', 'le', 'khac'};

  @override
  Future<PendingOp> putAttendance(String lop, String ngay, String buoi, List<AttItem> items) {
    _checkClass(lop);
    if (!_buoi.contains(buoi)) throw ArgumentError('buoi phải là hoc, le hoặc khac');
    if (items.isEmpty) throw ArgumentError('Danh sách điểm danh trống');
    for (final it in items) {
      if (!_tt.contains(it.tt)) throw ArgumentError('Trạng thái điểm danh không hợp lệ: ${it.tt}');
    }
    return _host.writer.enqueue(Act.attPut, {'lop': lop, 'ngay': ngay, 'buoi': buoi, 'items': items.map((e) => e.toJson()).toList()},
        mergeKey: 'att|$lop|$ngay|$buoi');
  }

  @override
  Future<PendingOp> putScores(String lop, List<ScoreItem> items) {
    _checkClass(lop);
    if (items.isEmpty) throw ArgumentError('Danh sách điểm trống');
    return _host.writer.enqueue(Act.scorePut, {'lop': lop, 'items': items.map((e) => e.toJson()).toList()}, mergeKey: 'score|$lop');
  }

  String _id(String prefix) => '$prefix${Crockford.random(8).toLowerCase()}';

  @override
  Future<PendingOp> putIntention(String lop, {String? id, required String noiDung, String? ngay, String? hetHan}) {
    _checkClass(lop);
    final iid = id ?? _id('yn');
    return _host.writer.enqueue(
        Act.intentionPut, {'lop': lop, 'id': iid, 'noiDung': noiDung.trim(), if (ngay != null) 'ngay': ngay, if (hetHan != null) 'hetHan': hetHan},
        mergeKey: 'int|$lop|$iid');
  }

  @override
  Future<PendingOp> deleteIntention(String lop, String id) {
    _checkClass(lop);
    return _host.writer.enqueue(Act.intentionDel, {'lop': lop, 'id': id}, mergeKey: 'intdel|$lop|$id');
  }

  @override
  Future<PendingOp> putPlan(Map<String, dynamic> plan) {
    final p = {...plan, 'id': plan['id'] ?? _id('ga')};
    return _host.writer.enqueue(Act.planPut, p, mergeKey: 'plan|${p['id']}');
  }

  @override
  Future<PendingOp> putActivity(Map<String, dynamic> activity) {
    final p = {...activity, 'id': activity['id'] ?? _id('sh')};
    return _host.writer.enqueue(Act.activityPut, p, mergeKey: 'act|${p['id']}');
  }

  @override
  Future<LinkSlips> linkSlips(String lop) async {
    _checkClass(lop);
    final r = await _host.post(_server(), Act.linkSlips, {'lop': lop}, withToken: true);
    return LinkSlips.fromJson(r.map);
  }

  @override
  Future<SharedLibrary> shared({bool force = false}) async {
    final cur = _shared;
    if (cur != null && !force) return cur;
    try {
      final r = await _host.post(_server(), Act.teacherShared, {if (cur != null) 'v': cur.ver}, withToken: true);
      if (!(r.notModified && cur != null)) _shared = SharedLibrary.fromJson(r.map);
      notifyListeners();
    } on SyncError catch (e) {
      if (cur == null || !e.retryable) rethrow;
    }
    return _shared!;
  }

  @override
  Future<void> clear() async {
    final p = _host.prefs;
    if (p != null) {
      for (final k in p.getKeys().where((k) => k.startsWith(SyncKeys.classPrefix)).toList()) {
        await p.remove(k);
      }
    }
    _cache.clear();
    _memo.clear();
    _shared = null;
    notifyListeners();
  }
}
