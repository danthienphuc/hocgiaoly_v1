// Bối cảnh giáo xứ cho lịch nhắc (#38, #41–#45): dựng từ snapshot ĐÃ ĐỆM của các lớp đã liên kết — không cần mạng.
import '../../core/content.dart';
import '../../core/notifications.dart';
import '../../core/profile.dart';
import '../../core/sync/sync.dart';
import 'family_common.dart';

/// "CN 09:30-10:45" → (thứ, phút bắt đầu, thời lượng). Thứ null nếu không ghi; null nếu không đọc được giờ.
({int? weekday, int start, int duration})? parseLichHoc(String raw) {
  final s = raw.trim().toUpperCase();
  final m = RegExp(r'(\d{1,2})[:hH](\d{2})(?:\s*[-–]\s*(\d{1,2})[:hH](\d{2}))?').firstMatch(s);
  if (m == null) return null;
  final start = int.parse(m[1]!) * 60 + int.parse(m[2]!);
  var duration = 75;
  if (m[3] != null) {
    final end = int.parse(m[3]!) * 60 + int.parse(m[4]!);
    if (end > start) duration = end - start;
  }
  const days = {'T2': 1, 'T3': 2, 'T4': 3, 'T5': 4, 'T6': 5, 'T7': 6, 'CN': 7};
  int? wd;
  for (final e in days.entries) {
    if (RegExp('(^|[^A-Z0-9])${e.key}([^A-Z0-9]|\$)').hasMatch(s)) wd = e.value;
  }
  if (start >= 24 * 60) return null;
  return (weekday: wd, start: start, duration: duration);
}

/// Giờ lễ từ `LichLe` (bỏ dòng sai giờ).
ParishMass? massOf(MassTime m) {
  final t = m.time;
  if (t == null || t.$1 > 23 || t.$2 > 59) return null;
  final kids = '${m.doiTuong} ${m.ten}'.toLowerCase().contains('thiếu nhi');
  final d = m.date;
  if (d != null) return ParishMass(date: d, hour: t.$1, minute: t.$2, name: m.ten, forKids: kids);
  final wd = m.weekday;
  if (wd == null) return null;
  return ParishMass(weekday: wd, hour: t.$1, minute: t.$2, name: m.ten, forKids: kids);
}

/// Các buổi học / kiểm tra của lớp trong khoảng [hôm qua, +15 ngày] (lịch `LichNamHoc`, loai hoc | thi).
ClassContext classContextOf(MyClassView v, DateTime now) {
  final lop = v.snap.lop;
  final time = parseLichHoc(lop.lichHoc);
  final today = dateOnly(now);
  final byDate = <String, ClassSession>{};
  for (final e in classCalendar(v)) {
    if (e.loai != 'hoc' && e.loai != 'thi') continue;
    final d = e.date;
    if (d == null ||
        d.isBefore(today.subtract(const Duration(days: 1))) ||
        d.isAfter(today.add(const Duration(days: 15)))) {
      continue;
    }
    final les = lessonOf(e.bai);
    final sameDay = time != null && (time.weekday == null || time.weekday == d.weekday);
    final session = ClassSession(
      date: d,
      startMinute: sameDay ? time.start : null,
      durationMinutes: time?.duration ?? 75,
      lessonId: les?.id,
      label: les == null ? '' : (les.num == 0 ? les.title : 'Bài ${les.num}'),
      title: les?.label ?? e.tieuDe.trim(),
      review: les == null ? const [] : [for (final q in les.qa.take(2)) q.q],
      exam: e.loai == 'thi',
    );
    final key = ymd(d);
    final cur = byDate[key];
    // Một ngày một buổi: ưu tiên buổi có bài học cụ thể.
    if (cur == null || (cur.lessonId == null && session.lessonId != null)) byDate[key] = session;
  }
  final sessions = byDate.values.toList()..sort((a, b) => a.date.compareTo(b.date));
  return ClassContext(className: lop.ten, sessions: sessions);
}

/// Nguồn bối cảnh giáo xứ cho `ReminderService` (cắm trong registerFamilyModule).
class FamilyParishSource implements ParishSource {
  const FamilyParishSource();

  @override
  String signature(List<ChildProfile> profiles) => [
        for (final p in profiles)
          if (viewOf(p) case final v?) '${p.id}:${v.snap.ver}:${v.pub?.ver ?? ''}:${v.classCode}',
      ].join(',');

  @override
  ParishContext? build(List<ChildProfile> profiles, DateTime now) {
    final classes = <String, ClassContext>{};
    final masses = <String, ParishMass>{};
    final holy = <String>{};
    final sig = <String>[];
    for (final p in profiles) {
      final v = viewOf(p);
      if (v == null) continue;
      sig.add('${p.id}:${v.snap.ver}:${v.pub?.ver ?? ''}');
      classes[p.id] = classContextOf(v, now);
      for (final m in v.massTimes) {
        final pm = massOf(m);
        if (pm != null) masses['${v.server}|${m.thu}|${m.gio}'] = pm;
      }
      for (final d in v.pub?.congKhai.leBuoc ?? const <String>[]) {
        final m = RegExp(r'(\d{1,2})-(\d{1,2})$').firstMatch(d.trim());
        if (m != null) holy.add('${m[1]!.padLeft(2, '0')}-${m[2]!.padLeft(2, '0')}');
      }
    }
    if (classes.isEmpty) return null;
    return ParishContext(signature: sig.join(','), masses: masses.values.toList(), holyDays: holy, classes: classes);
  }
}
