import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'reward_common.dart';
import 'saints_album.dart';

/// Thẻ "Vị thánh hôm nay" trên màn Hôm nay (#9, #100). Nếu hôm nay không có lễ thánh nào trong dữ liệu,
/// hiện vị thánh sắp mừng kính gần nhất. Chạm để đọc hạnh và mở thẻ trong Album.
class SaintOfDayCard extends StatelessWidget {
  const SaintOfDayCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final dark = Theme.of(context).brightness == Brightness.dark;
        final pick = Content.i.saints.isEmpty ? null : saintOfDayOrNext(s.today);
        if (pick == null) {
          return SoftPanel(
            color: AppColors.gold,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              const Text('😇', style: TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  g == AgeGroup.monDe ? 'Người đi trước hôm nay: nội dung đang được soạn.' : 'Vị thánh hôm nay: nội dung đang được soạn.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ]),
          );
        }
        final (saint, date, isToday) = pick;
        final unlocked = s.progress.saints.contains(saint.id);
        final days = date.difference(s.today).inDays;
        final label = isToday
            ? (g == AgeGroup.monDe ? 'Người đi trước hôm nay' : 'Vị thánh hôm nay')
            : 'Sắp mừng kính · ${dayMonth(date)}${days == 1 ? ' (ngày mai)' : ' (còn $days ngày)'}';
        final others = isToday ? Content.i.saintsOn(s.today).length - 1 : 0;
        final tag = 'saint-day-${saint.id}';
        final base = saint.vietnamese ? const Color(0xFFD64545) : AppColors.gold;
        final off = motionOff(context);

        if (g == AgeGroup.monDe) {
          return Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('saint-of-day'),
              borderRadius: BorderRadius.circular(AppSpace.radiusSm),
              onTap: () => openSaint(context, saint, heroTag: tag),
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpace.radiusSm),
                  border: Border.all(color: base.withValues(alpha: .35)),
                ),
                child: Row(children: [
                  Container(width: 4, height: 40, decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(label, style: Theme.of(context).textTheme.labelMedium),
                      Text(saint.name, style: Theme.of(context).textTheme.titleMedium),
                    ]),
                  ),
                  Icon(unlocked ? Icons.check_circle_rounded : Icons.chevron_right_rounded, color: base),
                ]),
              ),
            ),
          );
        }

        Widget emoji = Hero(tag: tag, child: Text(saint.emoji, style: TextStyle(fontSize: g == AgeGroup.chienCon ? 46 : 40)));
        if (!off) {
          emoji = emoji
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(begin: 2, end: -4, duration: 1500.ms, curve: Curves.easeInOut);
        }
        final summary = saint.short.isNotEmpty ? saint.short : saint.title;
        return Bouncy(
          key: const Key('saint-of-day'),
          onTap: () => openSaint(context, saint, heroTag: tag),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpace.radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? [Color.lerp(const Color(0xFF221D30), base, .3)!, const Color(0xFF221D30)]
                    : [Color.lerp(Colors.white, base, .32)!, Color.lerp(Colors.white, base, .08)!],
              ),
              boxShadow: dark ? null : [BoxShadow(color: base.withValues(alpha: .18), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Row(children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [Colors.white.withValues(alpha: .9), Colors.white.withValues(alpha: 0)]),
                    ),
                  ),
                  emoji,
                  const Positioned(right: -2, top: -4, child: Twinkle(size: 16)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                  Text(saint.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                  if (summary.isNotEmpty)
                    Text(summary,
                        maxLines: g == AgeGroup.chienCon ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium),
                  if (others > 0) Text('+$others vị thánh khác hôm nay', style: Theme.of(context).textTheme.labelSmall),
                ]),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: unlocked ? AppColors.leaf.withValues(alpha: .2) : base.withValues(alpha: .25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(unlocked ? '✓ Đã mở' : (g == AgeGroup.chienCon ? 'Nghe' : 'Đọc'),
                    style: Theme.of(context).textTheme.labelLarge),
              ),
            ]),
          ),
        );
      },
    );
  }
}
