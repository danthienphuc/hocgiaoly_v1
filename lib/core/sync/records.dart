import 'models.dart';

/// Tính toán trên chuỗi điểm danh / điểm (dùng chung cho GLV, admin, phụ huynh).
/// Chuỗi điểm danh: mỗi ký tự là một buổi — C có mặt · T trễ · P vắng có phép · V vắng · '-' chưa ghi.

/// Đếm theo trạng thái.
class AttendanceStats {
  final int present;
  final int late;
  final int excused;
  final int absent;
  const AttendanceStats({this.present = 0, this.late = 0, this.excused = 0, this.absent = 0});

  /// Số buổi đã ghi.
  int get recorded => present + late + excused + absent;

  /// Tỉ lệ chuyên cần: (C + T + P × trọng số phép) / số buổi đã ghi. null nếu chưa có buổi nào.
  double? rate({double excusedWeight = 0.5}) =>
      recorded == 0 ? null : (present + late + excused * excusedWeight) / recorded;
}

AttendanceStats attendanceStats(String a) {
  var c = 0, t = 0, p = 0, v = 0;
  for (final ch in a.split('')) {
    switch (ch) {
      case 'C':
        c++;
      case 'T':
        t++;
      case 'P':
        p++;
      case 'V':
        v++;
    }
  }
  return AttendanceStats(present: c, late: t, excused: p, absent: v);
}

/// Tỉ lệ chuyên cần (0–1), null nếu chưa có buổi nào.
double? attendanceRate(String a, {double excusedWeight = 0.5}) => attendanceStats(a).rate(excusedWeight: excusedWeight);

/// Số buổi vắng liên tiếp tính từ buổi gần nhất (bỏ qua buổi chưa ghi '-').
/// Mặc định chỉ đếm V; [countExcused] = true thì P cũng tính là vắng. C/T (hoặc P khi không tính) cắt chuỗi.
int consecutiveAbsences(String a, {bool countExcused = false}) {
  var n = 0;
  for (var i = a.length - 1; i >= 0; i--) {
    final ch = a[i];
    if (ch == '-') continue;
    if (ch == 'V' || (countExcused && ch == 'P')) {
      n++;
    } else {
      break;
    }
  }
  return n;
}

/// Ghép chuỗi điểm danh với ngày các buổi: [(ngày, trạng thái)], bỏ buổi chưa ghi.
List<(String, String)> decodeAttendance(String a, List<String> buoi) => [
      for (var i = 0; i < a.length && i < buoi.length; i++)
        if (a[i] != '-') (buoi[i], a[i]),
    ];

/// "mieng:1,15p:1,1t:2,hk:3" → {mieng:1, 15p:1, 1t:2, hk:3}.
Map<String, double> parseWeights(String spec) {
  final out = <String, double>{};
  for (final part in spec.split(',')) {
    final kv = part.split(':');
    if (kv.length != 2) continue;
    final k = kv[0].trim();
    final w = double.tryParse(kv[1].trim().replaceAll(',', '.'));
    if (k.isNotEmpty && w != null) out[k] = w;
  }
  return out;
}

/// Điểm trung bình có hệ số (bỏ hạnh kiểm và loại không có hệ số). null nếu chưa có điểm.
double? weightedAverage(Iterable<ScoreEntry> scores, Map<String, double> weights) {
  var sum = 0.0, w = 0.0;
  for (final s in scores) {
    final k = weights[s.loai];
    if (k == null || k <= 0 || s.loai == 'hanh_kiem') continue;
    sum += s.diem * k;
    w += k;
  }
  return w == 0 ? null : sum / w;
}

/// Điểm TB từ các ô điểm của GLV.
double? weightedAverageRows(Iterable<ScoreRow> rows, Map<String, double> weights) => weightedAverage(
    rows.where((r) => r.value != null).map((r) => ScoreEntry(r.loai, r.dot, r.value!)), weights);

/// Số lần dự lễ trong khoảng [from, to] (bao gồm hai đầu, so theo chuỗi yyyy-mm-dd).
int massCount(List<String> m, {String? from, String? to}) =>
    m.where((d) => (from == null || d.compareTo(from) >= 0) && (to == null || d.compareTo(to) <= 0)).length;

/// Kết quả xét điều kiện — chỉ "Đủ" hoặc "Cần xem xét", KHÔNG BAO GIỜ "trượt".
class Eligibility {
  final bool ok;

  /// Lý do cần xem xét (tiếng Việt, nhẹ nhàng).
  final List<String> reasons;
  final double? attendance;
  final double? average;
  final double? massRate;
  const Eligibility({required this.ok, this.reasons = const [], this.attendance, this.average, this.massRate});
  String get label => ok ? 'Đủ' : 'Cần xem xét';
}

/// Xét đủ điều kiện theo ngưỡng của xứ. [expectedMasses] = số Chúa Nhật / lễ buộc đã qua (null = không xét lễ).
Eligibility evaluate({
  required String a,
  required List<String> m,
  required List<ScoreEntry> s,
  required ClassConfig cfg,
  int? expectedMasses,
}) {
  final reasons = <String>[];
  final rate = attendanceRate(a, excusedWeight: cfg.trongSoPhep);
  if (rate != null && rate < cfg.nguongChuyenCan) {
    reasons.add('Chuyên cần ${(rate * 100).round()}% (cần ${(cfg.nguongChuyenCan * 100).round()}%)');
  }
  final avg = weightedAverage(s, parseWeights(cfg.heSoDiem));
  if (avg != null && avg < cfg.nguongDiemTb) {
    reasons.add('Điểm trung bình ${avg.toStringAsFixed(1)} (cần ${cfg.nguongDiemTb.toStringAsFixed(1)})');
  }
  double? mr;
  if (expectedMasses != null && expectedMasses > 0) {
    mr = (m.length / expectedMasses).clamp(0.0, 1.0);
    if (mr < cfg.nguongLe) reasons.add('Tham dự Thánh Lễ ${(mr * 100).round()}% (cần ${(cfg.nguongLe * 100).round()}%)');
  }
  return Eligibility(ok: reasons.isEmpty, reasons: reasons, attendance: rate, average: avg, massRate: mr);
}

/// Các em "cần quan tâm": vắng ≥ [threshold] buổi liên tiếp gần đây. Trả về ma_hs → số buổi.
Map<String, int> needsCare(TeacherClassData d, {int? threshold}) {
  final th = threshold ?? d.cfg.canhBaoVang;
  final out = <String, int>{};
  for (final s in d.activeStudents) {
    final n = consecutiveAbsences(d.attendanceString(s.ma));
    if (n >= th) out[s.ma] = n;
  }
  return out;
}
