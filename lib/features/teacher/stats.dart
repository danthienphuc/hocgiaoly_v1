// #29 Thống kê chuyên cần (tính tại máy từ dữ liệu lớp) + "em cần quan tâm" (vắng ≥ canh_bao_vang buổi liên tiếp).
import 'package:flutter/material.dart';

import '../../core/sync/sync.dart';
import '../../ui/sync_badge.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'contact.dart';
import 'teacher_common.dart';
import 'teacher_store.dart';

/// Chuyên cần của một em.
class StudentRate {
  final StudentLite student;
  final AttendanceStats stats;

  /// 0–1 (C + T + P × trọng số phép) / số buổi đã ghi; null nếu chưa có buổi nào.
  final double? rate;

  /// Số buổi vắng liên tiếp gần nhất.
  final int streak;
  const StudentRate(this.student, this.stats, this.rate, this.streak);
}

/// Chuyên cần của một buổi.
class SessionRate {
  final SessionRef ref;
  final int present;
  final int late;
  final int excused;
  final int absent;

  /// Số em tính mẫu số.
  final int total;
  const SessionRate(this.ref, {this.present = 0, this.late = 0, this.excused = 0, this.absent = 0, this.total = 0});

  /// Tỉ lệ có mặt (C + T) trên tổng.
  double get rate => total == 0 ? 0 : (present + late) / total;
}

/// Tỉ lệ từng em (chỉ em đang học), sắp từ thấp đến cao (em chưa có buổi nào ở cuối).
List<StudentRate> studentRates(TeacherClassData d, {String buoi = 'hoc'}) {
  final out = [
    for (final s in d.activeStudents)
      () {
        final a = d.attendanceString(s.ma, buoi: buoi);
        final st = attendanceStats(a);
        return StudentRate(s, st, st.rate(excusedWeight: d.cfg.trongSoPhep), consecutiveAbsences(a));
      }(),
  ];
  out.sort((a, b) {
    if (a.rate == null || b.rate == null) return a.rate == null ? (b.rate == null ? 0 : 1) : -1;
    final c = a.rate!.compareTo(b.rate!);
    return c != 0 ? c : a.student.givenName.compareTo(b.student.givenName);
  });
  return out;
}

/// Tỉ lệ từng buổi (theo ngày). Buổi học: mẫu số = số em đã ghi; buổi lễ: mẫu số = sĩ số đang học
/// (ở lễ GLV thường chỉ ghi em có mặt).
List<SessionRate> sessionRates(TeacherClassData d, {String buoi = 'hoc'}) {
  final active = {for (final s in d.activeStudents) s.ma};
  return [
    for (final ref in d.sessions(buoi: buoi))
      () {
        var c = 0, t = 0, p = 0, v = 0;
        d.attendanceOf(ref.ngay, ref.buoi).forEach((hs, tt) {
          if (!active.contains(hs)) return;
          switch (tt) {
            case 'C':
              c++;
            case 'T':
              t++;
            case 'P':
              p++;
            case 'V':
              v++;
          }
        });
        final total = buoi == 'le' ? active.length : c + t + p + v;
        return SessionRate(ref, present: c, late: t, excused: p, absent: v, total: total);
      }(),
  ];
}

/// Tỉ lệ chung của lớp (trung bình các em có dữ liệu); null nếu chưa có.
double? classRate(List<StudentRate> rates) {
  final xs = rates.map((r) => r.rate).whereType<double>().toList();
  return xs.isEmpty ? null : xs.reduce((a, b) => a + b) / xs.length;
}

String pct(double? v) => v == null ? '—' : '${(v * 100).round()}%';

class StatsScreen extends StatefulWidget {
  final String? lop;
  const StatsScreen({super.key, this.lop});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late String? _lop = widget.lop ?? TeacherStore.i.currentClass;
  String _buoi = 'hoc';

  @override
  Widget build(BuildContext context) {
    return TeacherListen(builder: (context) {
      return AppPage(
        title: 'Thống kê chuyên cần',
        children: [
          ClassChooser(value: _lop, onChanged: (l) => setState(() => _lop = l)),
          const Align(alignment: Alignment.centerLeft, child: SyncBadge()),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'hoc', label: Text('Buổi học')),
              ButtonSegment(value: 'le', label: Text('Thánh Lễ')),
            ],
            selected: {_buoi},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _buoi = s.first),
          ),
          ClassDataGate(lop: _lop, builder: (context, d) => _body(context, d)),
        ],
      );
    });
  }

  Widget _body(BuildContext context, TeacherClassData d) {
    final rates = studentRates(d, buoi: _buoi);
    final sessions = sessionRates(d, buoi: _buoi);
    final care = _buoi == 'hoc' ? needsCare(d) : const <String, int>{};
    final careList = rates.where((r) => care.containsKey(r.student.ma)).toList();
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: StatPill(emoji: '📅', value: '${sessions.length}', label: 'buổi đã ghi', color: AppColors.sky)),
        const SizedBox(width: 8),
        Expanded(child: StatPill(emoji: '📈', value: pct(classRate(rates)), label: 'chuyên cần TB', color: AppColors.leaf)),
        const SizedBox(width: 8),
        Expanded(child: StatPill(emoji: '💛', value: '${careList.length}', label: 'cần quan tâm', color: AppColors.rose)),
      ]),
      if (_buoi == 'hoc') ...[
        SectionTitle('Em cần quan tâm', emoji: '💛'),
        Text('Vắng từ ${d.cfg.canhBaoVang} buổi học liên tiếp trở lên (không tính vắng có phép).', style: t.bodyMedium),
        const SizedBox(height: 8),
        if (careList.isEmpty)
          const InfoBox(emoji: '🙏', text: 'Không có em nào vắng nhiều buổi liên tiếp.', color: AppColors.leaf)
        else
          ...staggered([
            for (final r in careList)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TapCard(
                  emoji: '💛',
                  compact: true,
                  color: AppColors.rose,
                  title: r.student.displayName,
                  subtitle: 'Vắng ${care[r.student.ma]} buổi liên tiếp · chuyên cần ${pct(r.rate)}',
                  trailing: const Icon(Icons.call_rounded),
                  onTap: () => showParentContact(context,
                      student: r.student, data: d, template: ContactTemplate.streak, streak: care[r.student.ma] ?? 0),
                ),
              ),
          ]),
      ],
      SectionTitle('Theo từng em', emoji: '👧'),
      if (rates.every((r) => r.rate == null))
        const InfoBox(emoji: 'ℹ️', text: 'Chưa có buổi nào được điểm danh.')
      else
        for (final r in rates)
          RateBar(
            key: ValueKey('rate-${r.student.ma}'),
            label: r.student.displayName,
            value: r.rate,
            detail: '${r.stats.present + r.stats.late}/${r.stats.recorded}',
            warn: care.containsKey(r.student.ma),
          ),
      SectionTitle('Theo từng buổi', emoji: '📅'),
      if (sessions.isEmpty)
        const InfoBox(emoji: 'ℹ️', text: 'Chưa có buổi nào được điểm danh.')
      else
        for (final s in sessions.reversed)
          RateBar(
            key: ValueKey('session-${s.ref.ngay}'),
            label: shortDay(s.ref.ngay),
            value: s.rate,
            detail: '${s.present + s.late}/${s.total}',
          ),
    ]);
  }
}

/// Thanh ngang tự vẽ: nhãn · thanh tỉ lệ · phần trăm.
class RateBar extends StatelessWidget {
  final String label;
  final double? value;
  final String detail;
  final bool warn;
  const RateBar({super.key, required this.label, required this.value, this.detail = '', this.warn = false});

  @override
  Widget build(BuildContext context) {
    final v = (value ?? 0).clamp(0.0, 1.0);
    final color = warn ? AppColors.rose : (v >= .8 ? AppColors.leaf : (v >= .6 ? const Color(0xFFD99A1E) : AppColors.rose));
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        SizedBox(width: 118, child: Text(label, style: t.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: v),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, x, _) => CustomPaint(
              size: const Size.fromHeight(14),
              painter: _BarPainter(x, color, color.withValues(alpha: .15)),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 64,
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(value == null ? '—' : pct(value), style: t.titleSmall),
            if (detail.isNotEmpty) Text(detail, style: t.labelSmall),
          ]),
        ),
      ]),
    );
  }
}

class _BarPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color track;
  _BarPainter(this.value, this.color, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = track);
    if (value > 0) {
      final w = (size.width * value).clamp(size.height, size.width);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, size.height), r), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.value != value || old.color != color;
}
