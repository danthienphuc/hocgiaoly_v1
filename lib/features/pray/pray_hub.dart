import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/liturgy.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../encounter/encounter_screen.dart';
import '../family/family_hub.dart';
import '../home/daily_picks.dart';
import '../prayers/five_finger_screen.dart';
import '../prayers/prayers_screen.dart';
import '../prayers/rosary_screen.dart';
import '../prayers/stations_screen.dart';
import 'journal_screens.dart';
import '../../core/hooks.dart';

/// Tab "Cầu nguyện": Phút Gặp Chúa sáng/tối, kinh nguyện, Mân Côi, ý nguyện, lọ biết ơn, nhật ký, Thánh Lễ.
class PrayHubScreen extends StatelessWidget {
  const PrayHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final day = Liturgy.of(s.today);
        final log = s.todayLog;
        final week = DailyPicks.verseOfWeek();
        final lent = day.season == Season.lent;
        final october = s.today.month == 10 || s.today.month == 5;
        final nextSunday = s.today.add(Duration(days: (7 - s.today.weekday) % 7));
        final sundayDay = Liturgy.of(nextSunday);
        return AppPage(
          title: 'Cầu nguyện',
          showBack: false,
          largeTitle: true,
          children: staggered([
            IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: _EncounterTile(
                  morning: true,
                  done: log.morning,
                  onTap: () => pushPage(context, const EncounterScreen(morning: true)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _EncounterTile(
                  morning: false,
                  done: log.evening,
                  onTap: () => pushPage(context, const EncounterScreen(morning: false)),
                ),
              ),
            ])),
            if (week != null) ...[
              const SectionTitle('Lời Chúa của tuần', emoji: '🌱'),
              ScriptureCard.verse(week.$1,
                  label: 'Học thuộc trong tuần · ${week.$2.title}',
                  footer: Text(
                      s.progress.memorized.contains('verse:${week.$2.id}')
                          ? '🌻 ${g.youCap} đã thuộc câu này!'
                          : 'Mỗi ngày đọc to một lần nhé.',
                      style: Theme.of(context).textTheme.bodySmall)),
            ],
            ...Hooks.build(Hooks.prayCards, context),
            const SectionTitle('Kinh nguyện', emoji: '🙏'),
            TileGrid(tiles: [
              SquareTile(
                emoji: '📿',
                title: 'Lần hạt Mân Côi',
                subtitle: october ? 'Tháng ${s.today.month == 10 ? 'Mân Côi' : 'Hoa'} kính Mẹ' : 'Mỗi ngày một chục',
                color: AppColors.rose,
                badge: october ? '★' : null,
                onTap: () => pushPage(context, const RosaryScreen()),
              ),
              SquareTile(
                emoji: '📜',
                title: 'Kinh nguyện',
                subtitle: g == AgeGroup.chienCon ? 'Kinh con cần thuộc' : 'Kinh thường đọc & phần Bổn',
                color: g.seed,
                onTap: () => pushPage(context, const PrayersScreen()),
              ),
              SquareTile(
                emoji: '✝️',
                title: 'Đàng Thánh Giá',
                subtitle: lent ? 'Mùa Chay — mỗi thứ Sáu' : '14 chặng',
                color: AppColors.grape,
                badge: lent && s.today.weekday == DateTime.friday ? 'Hôm nay' : null,
                onTap: () => pushPage(context, const StationsScreen()),
              ),
              SquareTile(
                emoji: '✋',
                title: 'Kinh 5 ngón tay',
                subtitle: 'Cầu cho mọi người',
                color: AppColors.gold,
                onTap: () => pushPage(context, const FiveFingerScreen()),
              ),
            ]),
            const SectionTitle('Trò chuyện với Chúa', emoji: '💬'),
            TapCard(
              emoji: '💌',
              title: 'Ý cầu nguyện của ${g.you}',
              subtitle: '${s.progress.intentions.where((i) => i.answered == null).length} ý đang cầu · '
                  '${s.progress.intentions.where((i) => i.answered != null).length} ý Chúa đã nhận lời',
              color: AppColors.grape,
              onTap: () => pushPage(context, const IntentionsScreen()),
            ),
            const SizedBox(height: 10),
            TapCard(
              emoji: '🫙',
              title: 'Lọ biết ơn',
              subtitle: DailyPicks.gratitudePrompt(),
              color: AppColors.gold,
              onTap: () => pushPage(context, const GratitudeJarScreen()),
            ),
            const SizedBox(height: 10),
            TapCard(
              emoji: g == AgeGroup.monDe ? '🔒' : '📔',
              title: 'Nhật ký với Chúa',
              subtitle: g == AgeGroup.monDe ? 'Riêng tư — chỉ bạn đọc được' : 'Viết thư cho Chúa Giê-su',
              color: g.seed,
              onTap: () => pushPage(context, const JournalScreen()),
            ),
            const SectionTitle('Thánh Lễ', emoji: '⛪'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpace.radius),
                color: sundayDay.color.color.withValues(alpha: .12),
                border: Border.all(color: sundayDay.color.color.withValues(alpha: .35)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.today.weekday == DateTime.sunday ? 'Hôm nay là Chúa Nhật' : 'Chúa Nhật này',
                    style: Theme.of(context).textTheme.labelLarge),
                Text(sundayDay.headline, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('Năm ${sundayDay.sundayCycle} · màu áo lễ ${sundayDay.color.label.toLowerCase()}',
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: log.mass ? null : () => s.logMass(),
                      child: Text(log.mass ? '🌹 Đã đi lễ' : (g == AgeGroup.monDe ? 'Hôm nay mình đi lễ' : 'Con đi lễ hôm nay')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final txt = await askText(context,
                            title: 'Hôm nay ${g.you} nhớ được điều gì trong Thánh Lễ?', hint: 'Một câu thôi cũng được');
                        if (txt != null) s.addJournal('afterMass', txt, emoji: '⛪');
                      },
                      child: const Text('Ghi nhớ sau lễ'),
                    ),
                  ),
                ]),
              ]),
            ),
            const SectionTitle('Cả nhà cùng cầu nguyện', emoji: '🏠'),
            TapCard(
              emoji: '👨‍👩‍👧‍👦',
              title: 'Giờ kinh gia đình',
              subtitle: 'Chia vai xướng – thưa, chiếu lên TV, thẻ trò chuyện bữa cơm',
              color: AppColors.leaf,
              onTap: () => pushPage(context, const FamilyHubScreen()),
            ),
            const SizedBox(height: 20),
          ]),
        );
      },
    );
  }
}

class _EncounterTile extends StatelessWidget {
  final bool morning;
  final bool done;
  final VoidCallback onTap;
  const _EncounterTile({required this.morning, required this.done, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final colors =
        morning ? const [Color(0xFFFFC94D), Color(0xFFFF9E7A)] : const [Color(0xFF3A2F6B), Color(0xFF7B5EA7)];
    return Bouncy(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 168),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
          boxShadow: [BoxShadow(color: colors.last.withValues(alpha: .3), blurRadius: 16, offset: const Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 64,
            width: 64,
            child: morning
                ? AnimatedAsset('sunrise', fallback: const Text('🌅', style: TextStyle(fontSize: 44)))
                : AnimatedAsset('candle', fallback: const Candle(height: 64)),
          ),
          const SizedBox(height: 14),
          Text(morning ? 'Buổi sáng' : 'Buổi tối', style: t.titleMedium?.copyWith(color: Colors.white)),
          Row(children: [
            Expanded(
              child: Text(done ? 'Đã gặp Chúa ✓' : (morning ? 'Dâng ngày mới' : 'Xét mình, tạ ơn'),
                  style: t.bodySmall?.copyWith(color: Colors.white.withValues(alpha: .92))),
            ),
            if (done)
              const Icon(Icons.check_circle_rounded, color: Colors.white).animate().scale(curve: Curves.elasticOut),
          ]),
        ]),
      ),
    );
  }
}
