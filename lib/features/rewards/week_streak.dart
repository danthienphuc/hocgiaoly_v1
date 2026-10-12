import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'reward_common.dart';

/// Chuỗi tuần (#13 mở rộng): 7 chấm của tuần này + số tuần liên tiếp đạt mục tiêu.
/// Những ngày còn lại là "ngày ân sủng" — không có ô đỏ, không có gì bị mất.
class WeekStreakCard extends StatelessWidget {
  const WeekStreakCard({super.key});

  static const _labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final today = s.today;
    final start = s.weekStart(today);
    final goal = s.active?.weeklyGoal ?? 4;
    final done = s.prayerDaysInWeek(today);
    final streak = s.weekStreak();
    final best = s.bestWeekStreak();
    final scheme = Theme.of(context).colorScheme;
    final reached = done >= goal;
    final off = motionOff(context);
    return SoftPanel(
      color: AppColors.sky,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('📅', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(child: Text('Tuần này của ${g.you}', style: Theme.of(context).textTheme.titleMedium)),
          IconButton(
            key: const Key('streak-info'),
            tooltip: 'Ngày ân sủng là gì?',
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => _explain(context, goal),
          ),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          for (var k = 0; k < 7; k++)
            Expanded(
              child: _DayDot(
                label: _labels[k],
                prayed: s.peekDay(start.add(Duration(days: k)))?.prayedToday ?? false,
                isToday: start.add(Duration(days: k)) == today,
                future: start.add(Duration(days: k)).isAfter(today),
                index: k,
                group: g,
                color: scheme.primary,
                animate: !off,
              ),
            ),
        ]),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: Text(
            reached
                ? '🎉 Tuần này ${g.you} đã gặp Chúa đủ $goal ngày!'
                : '$done/$goal ngày gặp Chúa · những ngày còn lại là ngày ân sủng.',
            key: ValueKey('$done-$goal'),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        if (streak > 0 && g == AgeGroup.chienCon) ...[
          // 🐑: không hiện con số — mỗi tuần liền là một ngôi sao.
          const SizedBox(height: 10),
          Wrap(spacing: 2, children: [
            for (var k = 0; k < streak.clamp(0, 10); k++)
              Text('⭐', style: const TextStyle(fontSize: 22))
                  .animate(delay: (80 * k).ms)
                  .scale(begin: const Offset(.2, .2), curve: Curves.elasticOut, duration: 600.ms),
            if (streak > 10) Text('+${streak - 10}', style: Theme.of(context).textTheme.titleMedium),
          ]),
        ] else if (streak > 0 || best > 0) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (streak > 0)
              StatPill(emoji: '⭐', value: '$streak', label: 'tuần liền', color: scheme.primary),
            if (best > streak) StatPill(emoji: '🏔️', value: '$best', label: 'tuần dài nhất', color: AppColors.gold),
          ]),
        ],
      ]),
    );
  }

  static void _explain(BuildContext context, int goal) {
    final g = AppState.i.group;
    final text = 'Mỗi tuần ${g.you} chỉ cần dành Phút Gặp Chúa $goal ngày. '
        'Những ngày còn lại là ngày ân sủng: nghỉ cũng không sao, ốm, đi xa hay thi cử cũng không sao. '
        'Vườn nho không bao giờ héo — chỉ chờ ${g.you} quay lại. Tuần mới luôn là một khởi đầu mới.';
    showAppSheet(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🌤️', style: TextStyle(fontSize: 36)),
          const SizedBox(width: 10),
          Expanded(child: Text('Ngày ân sủng', style: Theme.of(context).textTheme.titleLarge)),
          if (g.readAloudEverywhere) SpeakButton(text),
        ]),
        const SizedBox(height: 12),
        Text(text, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 16),
        Builder(builder: (ctx) => BigButton('Đã hiểu', onPressed: () => Navigator.pop(ctx))),
      ]),
    );
  }
}

class _DayDot extends StatelessWidget {
  final String label;
  final bool prayed;
  final bool isToday;
  final bool future;
  final int index;
  final AgeGroup group;
  final Color color;
  final bool animate;
  const _DayDot({
    required this.label,
    required this.prayed,
    required this.isToday,
    required this.future,
    required this.index,
    required this.group,
    required this.color,
    required this.animate,
  });

  @override
  Widget build(BuildContext context) {
    final size = group == AgeGroup.chienCon ? 42.0 : 38.0;
    Widget dot = AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: prayed ? color : (future ? color.withValues(alpha: .05) : color.withValues(alpha: .10)),
        border: isToday ? Border.all(color: color, width: 2.5) : null,
        boxShadow: prayed ? [BoxShadow(color: color.withValues(alpha: .35), blurRadius: 8)] : null,
      ),
      child: prayed
          ? Text(group == AgeGroup.monDe ? '✓' : '💧',
              style: TextStyle(fontSize: size * .45, color: Colors.white, fontWeight: FontWeight.w800))
          : null,
    );
    if (prayed && animate) {
      dot = dot.animate(delay: (60 * index).ms).scale(begin: const Offset(.4, .4), duration: 500.ms, curve: Curves.elasticOut);
    } else if (isToday && animate) {
      dot = dot
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(begin: 1, end: 1.08, duration: 900.ms, curve: Curves.easeInOut);
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      dot,
      const SizedBox(height: 4),
      Text(label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: isToday ? FontWeight.w800 : FontWeight.w500)),
    ]);
  }
}
