import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/sync/sync.dart';

/// Trạng thái một buổi điểm danh trên máy GLV (#17, #18).
enum SessionSync {
  /// Chưa có dữ liệu buổi này.
  none,

  /// Đã lưu trên máy, đang chờ gửi (hàng đợi).
  saved,

  /// Máy chủ từ chối (cần xem ở màn "Thay đổi chờ gửi").
  failed,

  /// Đã gửi lên máy chủ (chưa tải lại sổ).
  sent,

  /// Có trong sổ của máy chủ (dữ liệu tải về).
  recorded,
}

class _Sent {
  final PendingOp op;
  final DateTime at;
  final String ver;
  _Sent(this.op, this.at, this.ver);
}

/// Dữ liệu riêng của module GLV trên máy (khoá `teacher_local_v1`, KHÔNG đồng bộ, không vào bản sao lưu gia đình):
/// lớp đang chọn, giáo án đã soạn, sơ đồ chỗ ngồi + ghi chú riêng từng em, nhật ký các buổi mình đã lưu,
/// bài huấn luyện đã đọc. Dữ liệu theo từng mã GLV (máy dùng chung không lẫn của nhau).
///
/// Ngoài ra giữ trong bộ nhớ các thay đổi VỪA GỬI xong nhưng chưa tải lại sổ, để màn hình không "mất" điểm danh
/// trong lúc chờ lần tải lớp tiếp theo.
class TeacherStore extends ChangeNotifier {
  TeacherStore._();
  static TeacherStore _i = TeacherStore._();
  static TeacherStore get i => _i;

  static const prefsKey = 'teacher_local_v1';

  @visibleForTesting
  static TeacherStore resetForTest() {
    _i._detach();
    _i = TeacherStore._();
    return _i;
  }

  // ───────────────────────── Lưu trên máy ─────────────────────────

  SharedPreferences? _from;
  Map<String, dynamic> _data = {};

  SharedPreferences? get _prefs => Sync.i.prefs;

  Map<String, dynamic> get _root {
    final p = _prefs;
    if (!identical(p, _from)) {
      _from = p;
      _data = {};
      final raw = p?.getString(prefsKey);
      if (raw != null) {
        try {
          _data = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        } catch (e) {
          debugPrint('Không đọc được dữ liệu GLV trên máy: $e');
        }
      }
    }
    return _data;
  }

  void _save() {
    final p = _prefs;
    if (p != null) p.setString(prefsKey, jsonEncode(_root));
    notifyListeners();
  }

  String get _me => Sync.i.auth.me?.ma ?? '_';

  Map<String, dynamic> _ns([String? ma]) {
    final u = _root.putIfAbsent('u', () => <String, dynamic>{}) as Map;
    final key = ma ?? _me;
    final v = u[key];
    if (v is Map<String, dynamic>) return v;
    final m = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    u[key] = m;
    return m;
  }

  Map<String, dynamic> _map(Map<String, dynamic> parent, String key) {
    final v = parent[key];
    if (v is Map<String, dynamic>) return v;
    final m = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    parent[key] = m;
    return m;
  }

  // ── Lớp đang chọn ──

  /// Lớp đang làm việc (lớp đã chọn nếu còn thuộc quyền, không thì lớp đầu tiên).
  String? get currentClass {
    final mine = Sync.i.teacher.myClasses;
    final sel = _ns()['lop'];
    if (sel is String && mine.contains(sel)) return sel;
    return mine.isEmpty ? null : mine.first;
  }

  void selectClass(String lop) {
    _ns()['lop'] = lop;
    _save();
  }

  // ── Nhật ký buổi điểm danh mình đã lưu (để báo khi GLV khác điểm danh cùng buổi) ──

  static String sessionKey(String lop, String ngay, String buoi) => '$lop|$ngay|$buoi';

  int? savedAt(String lop, String ngay, String buoi) {
    final v = _map(_ns(), 'att')[sessionKey(lop, ngay, buoi)];
    return v is num ? v.toInt() : null;
  }

  void noteSaved(String lop, String ngay, String buoi, int ts) {
    _map(_ns(), 'att')[sessionKey(lop, ngay, buoi)] = ts;
    _save();
  }

  // ── Sơ đồ chỗ ngồi + ghi chú riêng từng em (#27) — chỉ trên máy ──

  SeatingChart seating(String lop) {
    final v = _map(_ns(), 'seat')[lop];
    return v is Map ? SeatingChart.fromJson(Map<String, dynamic>.from(v)) : const SeatingChart();
  }

  void setSeating(String lop, SeatingChart chart) {
    _map(_ns(), 'seat')[lop] = chart.toJson();
    _save();
  }

  String studentMemo(String lop, String hs) => '${_map(_ns(), 'ghiChuHs')['$lop|$hs'] ?? ''}';

  void setStudentMemo(String lop, String hs, String text) {
    final m = _map(_ns(), 'ghiChuHs');
    if (text.trim().isEmpty) {
      m.remove('$lop|$hs');
    } else {
      m['$lop|$hs'] = text.trim();
    }
    _save();
  }

  /// Khi đăng xuất: xoá sơ đồ chỗ ngồi, ghi chú về các em và nhật ký buổi của GLV đang đăng nhập (giữ giáo án).
  void clearStudentData() {
    final ns = _ns();
    ns.remove('seat');
    ns.remove('ghiChuHs');
    ns.remove('att');
    ns.remove('lop');
    _sent.clear();
    _save();
  }

  // ── Giáo án đã soạn (#22) ──

  List<Map<String, dynamic>> get planJsons {
    final v = _ns()['plans'];
    return (v is List ? v : const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  void putPlanJson(Map<String, dynamic> plan) {
    final list = planJsons..removeWhere((p) => p['id'] == plan['id']);
    list.insert(0, plan);
    _ns()['plans'] = list;
    _save();
  }

  void deletePlan(String id) {
    _ns()['plans'] = planJsons..removeWhere((p) => p['id'] == id);
    _save();
  }

  // ── Bài huấn luyện đã đọc (#30) — chung cho máy ──

  Set<String> get trainingRead {
    final v = _root['training'];
    return (v is List ? v : const []).map((e) => '$e').toSet();
  }

  void setTrainingRead(String id, bool read) {
    final s = trainingRead;
    read ? s.add(id) : s.remove(id);
    _root['training'] = s.toList()..sort();
    _save();
  }

  // ───────────────────────── Thay đổi vừa gửi ─────────────────────────

  SyncWriter? _writer;
  Map<String, PendingOp> _seen = {};
  bool _wasFlushing = false;
  final List<_Sent> _sent = [];

  /// Gắn vào hàng đợi của Sync.i hiện tại (Sync.i có thể được tạo lại trong test).
  void attach() {
    final w = Sync.i.writer;
    if (identical(w, _writer)) return;
    _writer?.removeListener(_onQueue);
    _writer = w;
    _seen = {for (final o in w.ops) o.cid: o};
    _wasFlushing = w.flushing;
    _sent.clear();
    w.addListener(_onQueue);
  }

  void _detach() {
    _writer?.removeListener(_onQueue);
    _writer = null;
  }

  void _onQueue() {
    final w = _writer;
    if (w == null) return;
    final now = {for (final o in w.ops) o.cid: o};
    if (_wasFlushing) {
      for (final e in _seen.entries) {
        final op = e.value;
        if (now.containsKey(e.key) || op.failed || op.anon) continue;
        final lop = '${op.p['lop'] ?? ''}';
        final ver = lop.isEmpty ? '' : (Sync.i.teacher.classData(lop)?.ver ?? '');
        _sent.add(_Sent(op, Sync.i.now(), ver));
      }
    }
    _seen = now;
    _wasFlushing = w.flushing;
    notifyListeners();
  }

  List<PendingOp> _sentFor(String lop, TeacherClassData d) {
    final me = Sync.i.auth.me?.ma;
    final pulled = Sync.i.teacher.lastPulled(lop);
    _sent.removeWhere((s) => '${s.op.p['lop']}' == lop && (s.ver != d.ver || (pulled != null && pulled.isAfter(s.at))));
    return [
      for (final s in _sent)
        if (s.op.owner == me && '${s.op.p['lop']}' == lop) s.op,
    ];
  }

  /// Dữ liệu lớp để hiển thị: đệm + thay đổi chờ gửi (lõi) + thay đổi vừa gửi (module).
  TeacherClassData? data(String lop) {
    attach();
    final d = Sync.i.teacher.classData(lop);
    if (d == null) return null;
    final sent = _sentFor(lop, d);
    if (sent.isEmpty) return d;
    final pendingDel = {
      for (final o in Sync.i.writer.ops)
        if (o.a == Act.intentionDel && '${o.p['lop']}' == lop) '${o.p['id']}',
    };
    return applyOps(d, sent, skipIntentions: pendingDel);
  }

  /// Phủ các op (att.put, score.put, intention.*) lên dữ liệu lớp; bản ghi mới hơn op được giữ nguyên.
  @visibleForTesting
  static TeacherClassData applyOps(TeacherClassData d, Iterable<PendingOp> ops, {Set<String> skipIntentions = const {}}) {
    final att = {for (final r in d.att) r.key: r};
    final diem = {for (final r in d.diem) r.key: r};
    final yn = {for (final r in d.yNguyen) r.id: r};
    for (final op in ops) {
      final p = op.p;
      final items = (p['items'] is List ? p['items'] as List : const []).whereType<Map>();
      switch (op.a) {
        case Act.attPut:
          for (final it in items) {
            final r = AttRecord(
                ngay: '${p['ngay']}', buoi: '${p['buoi'] ?? 'hoc'}', hs: '${it['hs']}', tt: '${it['tt'] ?? ''}', cach: '${it['cach'] ?? 'tay'}', ts: op.ts);
            final cur = att[r.key];
            if (cur != null && cur.ts > op.ts) continue;
            r.tt.isEmpty ? att.remove(r.key) : att[r.key] = r;
          }
        case Act.scorePut:
          for (final it in items) {
            final r = ScoreRow(
                hs: '${it['hs']}', loai: '${it['loai']}', dot: '${it['dot']}', diem: '${it['diem'] ?? ''}', ghiChu: '${it['ghiChu'] ?? ''}', ts: op.ts);
            final cur = diem[r.key];
            if (cur != null && cur.ts > op.ts) continue;
            r.diem.isEmpty ? diem.remove(r.key) : diem[r.key] = r;
          }
        case Act.intentionPut:
          final id = '${p['id']}';
          if (skipIntentions.contains(id)) continue;
          yn[id] = ClassIntention(id: id, noiDung: '${p['noiDung'] ?? ''}', ngay: '${p['ngay'] ?? ''}', hetHan: '${p['hetHan'] ?? ''}');
        case Act.intentionDel:
          yn.remove('${p['id']}');
      }
    }
    final attList = att.values.toList()..sort((a, b) => a.key.compareTo(b.key));
    return d.copyWith(att: attList, diem: diem.values.toList(), yNguyen: yn.values.toList());
  }

  /// Trạng thái buổi điểm danh (lưu / gửi / vào sổ) + thông báo lỗi nếu máy chủ từ chối.
  (SessionSync, String?) sessionState(String lop, String ngay, String buoi) {
    attach();
    final key = 'att|$lop|$ngay|$buoi';
    final me = Sync.i.auth.me?.ma;
    final pend = Sync.i.writer.ops.where((o) => o.mergeKey == key && o.owner == me).toList();
    final failed = pend.where((o) => o.failed).toList();
    if (failed.isNotEmpty) return (SessionSync.failed, failed.first.error?.message);
    if (pend.isNotEmpty) return (SessionSync.saved, null);
    final d = Sync.i.teacher.classData(lop);
    if (d != null && _sentFor(lop, d).any((o) => o.mergeKey == key)) return (SessionSync.sent, null);
    if (d != null && d.attendanceOf(ngay, buoi).isNotEmpty) return (SessionSync.recorded, null);
    return (SessionSync.none, null);
  }
}

/// Sơ đồ chỗ ngồi: lưới hàng × cột, ô "r,c" → mã học sinh.
class SeatingChart {
  final int rows;
  final int cols;
  final Map<String, String> seats;
  const SeatingChart({this.rows = 4, this.cols = 4, this.seats = const {}});

  factory SeatingChart.fromJson(Map<String, dynamic> j) => SeatingChart(
        rows: ((j['rows'] as num?) ?? 4).toInt().clamp(1, 12),
        cols: ((j['cols'] as num?) ?? 4).toInt().clamp(1, 12),
        seats: (j['s'] is Map ? Map<String, dynamic>.from(j['s'] as Map) : const <String, dynamic>{}).map((k, v) => MapEntry(k, '$v')),
      );
  Map<String, dynamic> toJson() => {'rows': rows, 'cols': cols, 's': seats};

  static String cell(int r, int c) => '$r,$c';

  String? at(int r, int c) => seats[cell(r, c)];

  String? seatOf(String hs) {
    for (final e in seats.entries) {
      if (e.value == hs) return e.key;
    }
    return null;
  }

  /// Đặt em vào ô (đổi chỗ nếu ô đã có người).
  SeatingChart place(String hs, int r, int c) {
    final m = Map<String, String>.from(seats);
    final from = seatOf(hs);
    final target = cell(r, c);
    final other = m[target];
    if (from != null) m.remove(from);
    if (other != null && other != hs) {
      if (from != null) {
        m[from] = other;
      } else {
        m.remove(target);
      }
    }
    m[target] = hs;
    return SeatingChart(rows: rows, cols: cols, seats: m);
  }

  SeatingChart remove(String hs) => SeatingChart(rows: rows, cols: cols, seats: Map.of(seats)..removeWhere((_, v) => v == hs));

  /// Đổi kích thước — em ở ngoài lưới mới được đưa về khay "chưa xếp".
  SeatingChart resize(int r, int c) {
    final m = <String, String>{};
    seats.forEach((k, v) {
      final p = k.split(',').map(int.parse).toList();
      if (p[0] < r && p[1] < c) m[k] = v;
    });
    return SeatingChart(rows: r, cols: c, seats: m);
  }

  /// Xếp lần lượt các em chưa có chỗ vào ô trống (theo hàng).
  SeatingChart autoFill(List<String> students) {
    var out = this;
    final waiting = students.where((s) => seatOf(s) == null).toList();
    for (var r = 0; r < rows && waiting.isNotEmpty; r++) {
      for (var c = 0; c < cols && waiting.isNotEmpty; c++) {
        if (out.at(r, c) == null) out = out.place(waiting.removeAt(0), r, c);
      }
    }
    return out;
  }
}
