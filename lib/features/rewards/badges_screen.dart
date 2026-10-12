import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/badges.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'reward_common.dart';

const _greyscale = ColorFilter.matrix([
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
]);

/// Huy hiệu cột mốc (#103): mừng một cột mốc, không phải để so sánh. Không có bảng xếp hạng.
class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final earned = s.progress.badges;
        final list = [
          ...badgeDefs.where((b) => earned.containsKey(b.id)),
          ...badgeDefs.where((b) => !earned.containsKey(b.id)),
        ];
        final n = badgeDefs.where((b) => earned.containsKey(b.id)).length;
        final intro = 'Huy hiệu là lời mừng những cột mốc trên hành trình của ${g.you} — không so sánh với ai.';
        return AppPage(title: 'Huy hiệu cột mốc', children: [
          Row(children: [
            ProgressRing(
              value: badgeDefs.isEmpty ? 0 : n / badgeDefs.length,
              size: 64,
              color: AppColors.gold,
              center: Text('$n', style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(width: 14),
            Expanded(child: Text(intro, style: Theme.of(context).textTheme.bodyLarge)),
            if (g.readAloudEverywhere) SpeakButton(intro),
          ]),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth > 520 ? 4 : 3;
            const gap = 10.0;
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(spacing: gap, runSpacing: 14, children: [
              for (var i = 0; i < list.length; i++)
                SizedBox(width: w, child: _BadgeTile(def: list[i], date: earned[list[i].id]))
                    .animate(delay: (25 * (i < 18 ? i : 18)).ms)
                    .fadeIn(duration: 280.ms)
                    .scaleXY(begin: .85, curve: Curves.easeOutBack),
            ]);
          }),
        ]);
      },
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final BadgeDef def;
  final String? date;
  const _BadgeTile({required this.def, required this.date});

  @override
  Widget build(BuildContext context) {
    final got = date != null;
    final off = motionOff(context);
    final scheme = Theme.of(context).colorScheme;
    Widget medal = Container(
      width: 68,
      height: 68,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: got
            ? const RadialGradient(colors: [Color(0xFFFFF4C9), Color(0xFFF2C14E)])
            : null,
        color: got ? null : scheme.surfaceContainerHighest,
        border: Border.all(color: got ? const Color(0xFFD9A43A) : scheme.outlineVariant, width: 3),
        boxShadow: got ? [BoxShadow(color: AppColors.gold.withValues(alpha: .5), blurRadius: 14)] : null,
      ),
      child: got
          ? Text(def.emoji, style: const TextStyle(fontSize: 32))
          : Opacity(opacity: .35, child: ColorFiltered(colorFilter: _greyscale, child: Text(def.emoji, style: const TextStyle(fontSize: 32)))),
    );
    if (got && !off) {
      medal = medal.animate(onPlay: (c) => c.repeat()).shimmer(duration: 1800.ms, delay: 2200.ms, color: Colors.white70);
    }
    return Bouncy(
      key: Key('badge-${def.id}'),
      onTap: () => _detail(context),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Stack(clipBehavior: Clip.none, children: [
          medal,
          if (got) const Positioned(right: -4, top: -2, child: Twinkle(size: 16)),
          if (!got) Positioned(right: 0, bottom: 0, child: Icon(Icons.lock_rounded, size: 16, color: scheme.outline)),
        ]),
        const SizedBox(height: 6),
        Text(def.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13.5, color: got ? null : scheme.outline)),
        Text(got ? vnDate(date!) : def.description,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall),
      ]),
    );
  }

  void _detail(BuildContext context) {
    final got = date != null;
    final g = AppState.i.group;
    showAppSheet(
      context,
      child: Column(children: [
        Text(def.emoji, style: const TextStyle(fontSize: 72))
            .animate()
            .scale(begin: const Offset(.3, .3), duration: 700.ms, curve: Curves.elasticOut)
            .then()
            .shake(hz: 3, rotation: .06, duration: 500.ms),
        const SizedBox(height: 8),
        Text(def.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          got ? '${g.youCap} đã đạt ngày ${vnDate(date!)}.\n${def.description}' : 'Cột mốc: ${def.description}.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        Builder(builder: (ctx) => BigButton(got ? 'Tạ ơn Chúa!' : 'Đã hiểu', onPressed: () => Navigator.pop(ctx))),
      ]),
    );
  }
}

/// Dùng cho thẻ trên màn Vườn: số huy hiệu đã đạt.
int earnedBadgeCount() => badgeDefs.where((b) => AppState.i.progress.badges.containsKey(b.id)).length;

/// Huy hiệu mới nhất (để hiện trên thẻ Vườn).
String? latestBadgeEmoji() {
  String? best;
  String? bestDate;
  AppState.i.progress.badges.forEach((id, d) {
    if (bestDate == null || d.compareTo(bestDate!) > 0) {
      bestDate = d;
      best = badgeById(id)?.emoji;
    }
  });
  return best;
}

/// Lý do không có bảng xếp hạng — để GLV/phụ huynh hiểu (dùng trong thông tin).
String noLeaderboardNote(AgeGroup g) => 'Không có bảng xếp hạng: hành trình của ${g.you} là của riêng ${g.you} với Chúa.';
