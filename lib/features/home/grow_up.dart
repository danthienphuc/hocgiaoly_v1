import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../ui/anim/confetti.dart';
import '../../ui/anim/garden.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// "Lễ lớn lên" (§2 kế hoạch): khi con chuyển lên cấp cao hơn — vườn, album, câu đã thuộc đều được giữ nguyên.
class GrowUpScreen extends StatelessWidget {
  final String fromLevel;
  final String toLevel;
  const GrowUpScreen({super.key, required this.fromLevel, required this.toLevel});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final t = Theme.of(context).textTheme;
    final from = Content.i.level(fromLevel);
    final to = Content.i.level(toLevel);
    final reduce = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      body: Stack(children: [
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(padding: const EdgeInsets.all(AppSpace.gutter), children: [
                const SizedBox(height: 8),
                Text('🎉', textAlign: TextAlign.center, style: const TextStyle(fontSize: 64))
                    .animate()
                    .scale(begin: const Offset(.2, .2), duration: 700.ms, curve: Curves.elasticOut),
                Text('${g.youCap} đã lớn lên!', textAlign: TextAlign.center, style: t.headlineMedium)
                    .animate(delay: 200.ms)
                    .fadeIn()
                    .slideY(begin: .3),
                const SizedBox(height: 6),
                Text(
                  'Từ ${from?.short ?? fromLevel} · ${from?.title ?? ''}\nlên ${to?.short ?? toLevel} · ${to?.title ?? ''}',
                  textAlign: TextAlign.center,
                  style: t.titleMedium,
                ).animate(delay: 400.ms).fadeIn(),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpace.radius),
                  child: SizedBox(
                    height: 220,
                    child: VineGarden(state: s.garden, waterTick: 1, reduceMotion: reduce),
                  ),
                ).animate(delay: 500.ms).fadeIn().scale(begin: const Offset(.9, .9)),
                const SizedBox(height: 16),
                TapCard(
                  emoji: '🍇',
                  title: 'Vườn nho, album các thánh, các kinh đã thuộc',
                  subtitle: 'Đều được giữ nguyên — ${g.you} mang theo tất cả lên cấp mới.',
                  color: AppColors.leaf,
                ),
                const SizedBox(height: 10),
                TapCard(
                  emoji: '🌀',
                  title: 'Học lại sâu hơn',
                  subtitle: 'Nhiều bài ở cấp mới là những đề tài ${g.you} đã gặp — giờ mình học sâu hơn. '
                      'Trong mỗi bài có nút "Bài này ở cấp khác".',
                  color: g.seed,
                ),
                if (to != null) ...[
                  const SizedBox(height: 10),
                  TapCard(emoji: '🎯', title: 'Hướng tới: ${to.goal}', subtitle: '${to.lessons.length} bài · ${to.ages}', color: AppColors.gold),
                ],
                const SizedBox(height: 24),
                BigButton('Bắt đầu cấp mới', emoji: '🚀', onPressed: () {
                  s.finishGrowUp();
                  Navigator.of(context).pop();
                }),
              ]),
            ),
          ),
        ),
        if (!reduce) const Positioned.fill(child: ConfettiBurst(count: 90, emojis: ['🌱', '⭐', '🍇'])),
      ]),
    );
  }
}
