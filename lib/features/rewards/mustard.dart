import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'reward_common.dart';

/// Cấp bậc "Hạt Cải" (#102, Mt 13,31-32): Hạt giống → Mầm non → Cây non → Cây cải lớn.
/// Lớn lên nhờ cầu nguyện và học thuộc — không theo điểm thi, không bao giờ xuống bậc.
class MustardCard extends StatelessWidget {
  const MustardCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final m = s.mustard;
    final g = s.group;
    final off = motionOff(context);
    final next = m.nextAt;
    final explain = 'Cây cải của ${g.you} lớn lên nhờ những ngày cầu nguyện, câu kinh đã thuộc, việc lành và Thánh Lễ.';
    return SoftPanel(
      color: AppColors.leaf,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(alignment: Alignment.center, children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [AppColors.leaf.withValues(alpha: .35), AppColors.leaf.withValues(alpha: 0)]),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 700),
                transitionBuilder: (child, a) => ScaleTransition(
                  scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
                  child: RotationTransition(turns: Tween(begin: -.1, end: 0.0).animate(a), child: child),
                ),
                child: _breathing(Text(m.emoji, key: ValueKey(m.index), style: const TextStyle(fontSize: 56)), off),
              ),
              if (m.index == 3) const Positioned(right: 4, top: 4, child: Twinkle(size: 16)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Cấp bậc Hạt Cải', style: Theme.of(context).textTheme.labelLarge),
              Text(m.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              Text('(Mt 13,31-32)', style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          if (g.readAloudEverywhere) SpeakButton('${m.name}. $explain'),
        ]),
        const SizedBox(height: 12),
        _StageRow(current: m.index),
        const SizedBox(height: 14),
        _SproutBar(
          value: m.progressToNext,
          from: m.emoji,
          to: next == null ? '🐦' : MustardLevel.emojis[m.index + 1],
          animate: !off,
        ),
        const SizedBox(height: 10),
        Text(
          next == null
              ? 'Cây cải đã lớn! Chim trời có chỗ đến làm tổ — ${g.you} hãy giúp người khác cùng lớn lên nhé.'
              : explain,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (g == AgeGroup.chungNhan && next != null) ...[
          const SizedBox(height: 4),
          Text('Còn ${max(0, next - m.points)} bước nữa tới ${MustardLevel.names[m.index + 1]}.',
              style: Theme.of(context).textTheme.labelLarge),
        ],
      ]),
    );
  }

  static Widget _breathing(Widget w, bool off) => off
      ? w
      : w
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(begin: .94, end: 1.06, duration: 1600.ms, curve: Curves.easeInOut)
          .moveY(begin: 2, end: -3, duration: 1600.ms);
}

class _StageRow extends StatelessWidget {
  final int current;
  const _StageRow({required this.current});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      for (var i = 0; i < MustardLevel.names.length; i++) ...[
        Expanded(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 400),
            opacity: i <= current ? 1 : .35,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == current ? AppColors.leaf.withValues(alpha: .25) : Colors.transparent,
                  border: Border.all(color: i == current ? AppColors.leaf : Colors.transparent, width: 2),
                ),
                child: Text(MustardLevel.emojis[i], style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(height: 2),
              Text(MustardLevel.names[i],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: i == current ? FontWeight.w800 : null)),
            ]),
          ),
        ),
        if (i < MustardLevel.names.length - 1)
          Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.leaf.withValues(alpha: i < current ? 1 : .3)),
      ],
    ]);
  }
}

/// Thanh tiến độ có mầm cây "đi" theo — hoạt cảnh lớn dần khi mở màn.
class _SproutBar extends StatelessWidget {
  final double value;
  final String from;
  final String to;
  final bool animate;
  const _SproutBar({required this.value, required this.from, required this.to, required this.animate});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0 : value, end: value),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => LayoutBuilder(builder: (context, c) {
        const h = 16.0;
        final w = c.maxWidth - 36;
        return SizedBox(
          height: 40,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: 0,
              top: 12,
              width: w,
              height: h,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.leaf.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(h),
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: 12,
              width: max(h, w * v),
              height: h,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF9BD67B), AppColors.leaf]),
                  borderRadius: BorderRadius.circular(h),
                ),
              ),
            ),
            Positioned(
              left: (w * v - 14).clamp(0.0, w - 28),
              top: -2,
              child: Text(from, style: const TextStyle(fontSize: 24)),
            ),
            Positioned(right: 0, top: 4, child: Text(to, style: const TextStyle(fontSize: 26))),
          ]),
        );
      }),
    );
  }
}
