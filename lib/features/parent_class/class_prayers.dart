// #46 Ý cầu nguyện chung của lớp (GLV đăng) trên tab "Cầu nguyện". Nút "Con đã cầu nguyện" chỉ cộng hoa CỤC BỘ
// (AppState.addFlower) — không gửi gì đi. Kèm nút điểm danh lễ ở cửa nhà thờ (#20b) khi xứ bật.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/profile.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import 'family_common.dart';
import 'mass_checkin.dart';

/// Khoá (trong máy) đánh dấu ý nguyện lớp đã cầu nguyện hôm nay: {"d": "yyyy-mm-dd", "ids": [...]}.
const classPrayedKey = 'family_class_prayed';

class FamilyPrayCards extends StatelessWidget {
  const FamilyPrayCards({super.key});

  @override
  Widget build(BuildContext context) => const Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ClassIntentionsCard(),
        MassDoorCard(compact: true),
      ]);
}

class ClassIntentionsCard extends StatelessWidget {
  const ClassIntentionsCard({super.key});

  static Set<String> prayedToday() {
    final m = AppState.i.extraGet<Map>(classPrayedKey);
    if (m == null || m['d'] != ymd(AppState.i.today)) return {};
    return {for (final e in (m['ids'] as List? ?? const [])) '$e'};
  }

  static void markPrayed(String id) {
    final ids = prayedToday();
    if (!ids.add(id)) return;
    AppState.i.extraSet(classPrayedKey, {'d': ymd(AppState.i.today), 'ids': ids.toList()});
    AppState.i.addFlower(FlowerKind.prayer, note: 'Cầu nguyện cùng lớp', celebrate: true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([Sync.i.links, AppState.i]), builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final s = AppState.i;
    final p = s.active;
    final v = viewOf(p);
    if (p == null || v == null) return const SizedBox.shrink();
    final list = activeIntentions(v, s.today);
    if (list.isEmpty) return const SizedBox.shrink();
    final done = prayedToday();
    final g = p.ageGroup;
    final t = Theme.of(context).textTheme;
    final off = familyMotionOff(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: FamilyPanel(
        key: const ValueKey('family-class-intentions'),
        color: AppColors.rose,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(g == AgeGroup.monDe ? '🕯️' : '🙏', style: TextStyle(fontSize: g == AgeGroup.chienCon ? 34 : 26)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(g == AgeGroup.monDe ? 'Cầu nguyện cùng lớp' : 'Ý cầu nguyện của lớp',
                  style: g == AgeGroup.chienCon ? t.titleLarge : t.titleMedium),
            ),
          ]),
          for (final y in list.take(3)) ...[
            const SizedBox(height: 10),
            Text(y.noiDung.trim(), style: t.bodyLarge),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: AnimatedSwitcher(
                duration: off ? Duration.zero : const Duration(milliseconds: 300),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: done.contains(y.id)
                    ? Padding(
                        key: ValueKey('prayed-${y.id}'),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(g == AgeGroup.monDe ? '✓ Đã cùng cầu nguyện' : 'Đã cầu nguyện 🌸',
                            style: t.labelLarge),
                      )
                    : FilledButton.tonalIcon(
                        key: ValueKey('pray-${y.id}'),
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                        onPressed: () => markPrayed(y.id),
                        icon: const Text('🙏'),
                        label: Text(g == AgeGroup.monDe ? 'Mình đã cầu nguyện' : 'Con đã cầu nguyện'),
                      )
                        .animate(onPlay: (c) => off ? null : c.repeat(reverse: true))
                        .scaleXY(begin: 1, end: off ? 1 : 1.03, duration: 1400.ms),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text('Lời cầu nguyện của ${g.you} chỉ ở trong máy — không ai thấy ai đã cầu nguyện.',
              style: softText(context)),
        ]),
      ),
    );
  }
}
