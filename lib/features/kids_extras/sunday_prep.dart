// #88 Chuẩn bị lễ Chúa Nhật: tên Chúa Nhật (Liturgy.of), màu áo lễ, câu Lời Chúa của tuần (bài đang học — nguyên văn),
// câu hỏi suy nghĩ, gợi ý trò chuyện gia đình (bản nháp), và nhắc ghi "Sau Thánh Lễ" vào nhật ký.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'bible/bible_screens.dart';
import 'kx_common.dart';
import 'kx_data.dart';

/// Chúa Nhật sắp tới (hôm nay nếu hôm nay là Chúa Nhật).
DateTime upcomingSunday(DateTime today) {
  final d = dateOnly(today);
  return d.add(Duration(days: (DateTime.sunday - d.weekday) % 7));
}

/// Thứ Bảy / Chúa Nhật → hiện thẻ trong tab Cầu nguyện.
Widget? sundayPrepCard(BuildContext context) {
  final today = AppState.i.today;
  if (today.weekday != DateTime.saturday && today.weekday != DateTime.sunday) return null;
  final day = Liturgy.of(upcomingSunday(today));
  final g = AppState.i.group;
  return Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TapCard(
      key: const ValueKey('sunday-card'),
      emoji: '⛪',
      title: today.weekday == DateTime.sunday ? 'Hôm nay là ${day.headline}' : 'Chuẩn bị ${day.headline}',
      subtitle: g == AgeGroup.chienCon ? 'Mình cùng chuẩn bị đi lễ nhé!' : 'Lời Chúa của tuần, câu hỏi suy nghĩ, trò chuyện gia đình.',
      color: day.color.color,
      onTap: () => pushPage(context, const SundayPrepScreen()),
    ),
  );
}

class SundayPrepScreen extends StatefulWidget {
  const SundayPrepScreen({super.key});
  @override
  State<SundayPrepScreen> createState() => _SundayPrepScreenState();
}

class _SundayPrepScreenState extends State<SundayPrepScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _sway = AnimationController(vsync: this, duration: const Duration(seconds: 3));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _sway.value = .5;
    } else if (!_sway.isAnimating) {
      _sway.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KxLoader(
        builder: (context) => ListenableBuilder(
          listenable: AppState.i,
          builder: (context, _) {
            final d = KidsExtras.data;
            final s = AppState.i;
            final g = s.group;
            final t = Theme.of(context).textTheme;
            final sunday = upcomingSunday(s.today);
            final day = Liturgy.of(sunday);
            final isSunday = s.today.weekday == DateTime.sunday;
            final lesson = s.currentLesson;
            final verse = lesson?.verse;
            final ref = lesson == null ? null : lessonVerseRef(lesson);
            final massDone = s.todayLog.mass;
            String niceDate;
            try {
              niceDate = DateFormat('EEEE, d/M', 'vi').format(sunday);
            } catch (_) {
              niceDate = ymd(sunday);
            }
            return AppPage(
              title: 'Chuẩn bị lễ Chúa Nhật',
              children: [
                Container(
                  key: const ValueKey('sunday-hero'),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppSpace.radius),
                    gradient: LinearGradient(colors: [
                      Color.lerp(Colors.white, day.color.color, .35)!,
                      Color.lerp(Colors.white, day.color.color, .08)!,
                    ]),
                  ),
                  child: Row(children: [
                    SizedBox(
                      width: 90,
                      height: 100,
                      child: AnimatedBuilder(
                        animation: _sway,
                        builder: (_, __) => CustomPaint(painter: ChasublePainter(day.color.color, _sway.value)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(niceDate, style: t.labelLarge?.copyWith(color: AppColors.ink)),
                        Text(day.headline, style: t.titleLarge?.copyWith(color: AppColors.ink)),
                        const SizedBox(height: 4),
                        Text('${day.season.emoji} ${day.season.label} · năm ${day.sundayCycle}',
                            style: t.bodyMedium?.copyWith(color: AppColors.inkSoft)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: day.color.color, borderRadius: BorderRadius.circular(20)),
                          child: Text('Áo lễ màu ${day.color.label.toLowerCase()}',
                              style: t.labelLarge?.copyWith(color: day.color == LitColor.white ? AppColors.ink : Colors.white)),
                        ),
                      ]),
                    ),
                  ]),
                ).animate().fadeIn(duration: kxDur(context, 400.ms)).slideY(begin: -.05),
                if (d.colorMeaning(day.color.name).isNotEmpty) ...[
                  const SizedBox(height: 8),
                  KxSpeakText(d.colorMeaning(day.color.name), style: t.bodyMedium),
                ],
                if (verse != null) ...[
                  SectionTitle(g == AgeGroup.monDe ? 'Lời Chúa của tuần' : 'Lời Chúa con mang theo', emoji: '📖'),
                  ScriptureCard.verse(verse, label: 'Trích bài: ${lesson!.title}'),
                  if (ref != null) ...[const SizedBox(height: 6), BibleRefChip(ref)],
                ],
                SectionTitle(g == AgeGroup.monDe ? 'Suy nghĩ trước khi đi lễ' : 'Con nghĩ thử nhé', emoji: '💭'),
                ...staggered([
                  for (final q in d.sundayThink[g] ?? const <String>[])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: KxPanel(color: day.color.color, child: KxSpeakText(q, style: t.bodyLarge)),
                    ),
                ]),
                SectionTitle('Trò chuyện gia đình', emoji: '👨‍👩‍👧'),
                ...staggered([
                  for (final q in d.sundayFamily[g] ?? const <String>[])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TapCard(emoji: '💬', title: q, compact: true, color: AppColors.rose),
                    ),
                ]),
                if (d.massTip.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  KxPanel(color: AppColors.gold, child: Text('⏰ ${d.massTip}', style: t.bodyMedium)),
                ],
                SectionTitle('Sau Thánh Lễ', emoji: '📝'),
                if (isSunday)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BigButton(
                      massDone ? 'Đã ghi: dự Thánh Lễ hôm nay 🌹' : (g == AgeGroup.monDe ? 'Tôi đã dự lễ hôm nay' : 'Con đã dự lễ hôm nay'),
                      key: const ValueKey('sunday-mass'),
                      emoji: massDone ? null : '🌹',
                      outlined: massDone,
                      onPressed: massDone ? null : () => s.logMass(),
                    ),
                  ),
                TapCard(
                  key: const ValueKey('sunday-after'),
                  emoji: '⛪',
                  title: d.afterMass[g] ?? 'Hôm nay con nhớ được điều gì?',
                  subtitle: isSunday ? 'Ghi một câu vào nhật ký “Sau Thánh Lễ”.' : 'Sau lễ, nhớ quay lại ghi một câu nhé.',
                  color: day.color.color,
                  onTap: () async {
                    final txt = await askText(context, title: d.afterMass[g] ?? 'Hôm nay con nhớ được điều gì?', maxLines: 5);
                    if (txt != null) {
                      s.addJournal('afterMass', txt, emoji: '⛪');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã ghi vào nhật ký ⛪')));
                      }
                    }
                  },
                ),
                const SizedBox(height: 12),
                const Center(child: DraftTag(compact: true)),
              ],
            );
          },
        ),
      );
}

/// Áo lễ (casula) theo màu phụng vụ, đung đưa nhẹ.
class ChasublePainter extends CustomPainter {
  final Color color;
  final double t;
  ChasublePainter(this.color, this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.save();
    canvas.translate(w / 2, h * .08);
    canvas.rotate(sin(t * pi * 2) * .03);
    final body = Path()
      ..moveTo(-w * .12, 0)
      ..quadraticBezierTo(-w * .5, h * .12, -w * .46, h * .82)
      ..quadraticBezierTo(0, h * .92, w * .46, h * .82)
      ..quadraticBezierTo(w * .5, h * .12, w * .12, 0)
      ..close();
    canvas.drawPath(body, Paint()..color = color);
    canvas.drawPath(body, Paint()
      ..color = Colors.black.withValues(alpha: .15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    // Cổ áo + thánh giá vàng.
    canvas.drawArc(Rect.fromCenter(center: Offset.zero, width: w * .26, height: h * .14), 0, pi, false, Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    final gold = Paint()
      ..color = AppColors.gold
      ..strokeWidth = w * .06
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, h * .18), Offset(0, h * .7), gold);
    canvas.drawLine(Offset(-w * .16, h * .34), Offset(w * .16, h * .34), gold);
    canvas.restore();
  }

  @override
  bool shouldRepaint(ChasublePainter old) => old.color != color || old.t != t;
}
