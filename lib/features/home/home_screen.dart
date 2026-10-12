import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/home_widget_service.dart';
import '../../core/hooks.dart';
import '../../core/liturgy.dart';
import '../../ui/anim/effects.dart';
import '../../ui/anim/garden.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../encounter/encounter_screen.dart';
import '../onboarding/onboarding.dart';
import '../parent/parent_area.dart';
import '../pray/journal_screens.dart';
import '../rewards/saint_of_day_card.dart';
import '../seasons/season_home_card.dart';
import '../settings/reminder_settings.dart';
import '../settings/teen_privacy.dart';
import '../shell/main_shell.dart';
import 'daily_picks.dart';

/// Tab "Hôm nay" — nơi trẻ mở app mỗi ngày: Phút Gặp Chúa, vườn nho, Lời Chúa, việc lành.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _widgetDay;

  void _syncHomeWidget(LiturgicalDay day) {
    final key = '${AppState.i.active?.id}|${AppState.i.today}';
    if (_widgetDay == key) return;
    _widgetDay = key;
    final v = DailyPicks.verseOfDay();
    if (v != null) HomeWidgetService.i.update(text: v.$1.text, reference: v.$1.ref, title: day.headline);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final p = s.active!;
        final g = p.ageGroup;
        final day = Liturgy.of(s.today);
        _syncHomeWidget(day);
        final verse = DailyPicks.verseOfDay();
        final lesson = s.currentLesson;
        final countdown = s.daysUntilSacrament();
        final children = <Widget>[
          _Header(day: day),
          const SizedBox(height: 14),
          _EncounterHero(day: day),
          const SizedBox(height: 14),
          _GardenPreview(day: day),
          if (g.showMascot) ...[const SizedBox(height: 14), AngelSays(DailyPicks.angelTip())],
          if (verse != null) ...[
            const SectionTitle('Lời Chúa hôm nay', emoji: '📖'),
            ScriptureCard.verse(verse.$1, label: 'Trích bài: ${verse.$2.title}'),
          ],
          const SectionTitle('Việc lành hôm nay', emoji: '🌼'),
          const _MissionCard(),
          if (lesson != null) ...[
            const SectionTitle('Bài học tuần này', emoji: '🎒'),
            TapCard(
              emoji: '📚',
              title: lesson.label,
              subtitle: lesson.practice != null ? 'Quyết tâm: ${lesson.practice}' : '${lesson.qa.length} câu hỏi–đáp',
              color: g.seed,
              onTap: () => MainShell.goTo(context, 1),
            ),
          ],
          ...Hooks.build(Hooks.homeCards, context),
          const SectionTitle('Mùa phụng vụ', emoji: '🗓️'),
          const SeasonHomeCard(),
          const SizedBox(height: 12),
          const SaintOfDayCard(),
          if (countdown != null) ...[
            const SizedBox(height: 12),
            TapCard(
              emoji: '⏳',
              title: countdown == 0 ? 'Hôm nay là ngày ${g.you} lãnh bí tích!' : 'Còn $countdown ngày',
              subtitle: 'Hướng tới ${g.sacramentGoal}',
              color: AppColors.gold,
            ),
          ],
          const SectionTitle('Việc đạo đức', emoji: '⛪'),
          const _QuickActions(),
          const SizedBox(height: 24),
        ];
        return Scaffold(
          body: FloatingBackground(
            color: day.color.color,
            stars: !DailyPicks.isMorning() && s.clock().hour >= 18,
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 8, AppSpace.gutter, 24),
                    children: staggered(children, stepMs: 35),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final LiturgicalDay day;
  const _Header({required this.day});

  String _greeting(int h, AgeGroup g) {
    if (h < 11) return 'Chào buổi sáng';
    if (h < 14) return 'Chào buổi trưa';
    if (h < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final p = s.active!;
    final t = Theme.of(context).textTheme;
    final date = DateFormat('EEEE, d/M/y', 'vi').format(s.today);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_greeting(s.clock().hour, p.ageGroup)},', style: t.titleMedium),
            Text('${p.displayName}!', style: t.headlineMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        Bouncy(
          onTap: () => _profileSheet(context),
          child: Hero(
            tag: 'avatar',
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.ageGroup.seed.withValues(alpha: .2),
                border: Border.all(color: p.ageGroup.seed, width: 2.5),
              ),
              child: Text(p.avatar, style: const TextStyle(fontSize: 30)),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 10),
      Bouncy(
        onTap: () => _dayInfo(context, day),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: day.color.color.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: day.color.color.withValues(alpha: .4)),
          ),
          child: Row(children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(color: day.color.color, shape: BoxShape.circle),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: .8, end: 1.15, duration: 1200.ms),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(day.headline, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800), maxLines: 2),
                Text('${date[0].toUpperCase()}${date.substring(1)} · ${day.season.emoji} ${day.season.label}',
                    style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            const Icon(Icons.info_outline_rounded, size: 20),
          ]),
        ),
      ),
    ]);
  }

  void _dayInfo(BuildContext context, LiturgicalDay day) {
    final t = Theme.of(context).textTheme;
    showAppSheet(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(day.headline, style: t.titleLarge),
        const SizedBox(height: 12),
        _row('Mùa', '${day.season.emoji} ${day.season.label}'),
        _row('Ngày', day.title),
        _row('Màu áo lễ', day.color.label, dot: day.color.color),
        _row('Năm phụng vụ', 'Chúa Nhật năm ${day.sundayCycle} · ngày thường năm ${day.weekdayCycle}'),
        if (day.month != null) _row('Tháng kính', '${day.month!.emoji} ${day.month!.title}'),
        if (day.special != null) _row('Dịp đặc biệt', day.special!),
        const SizedBox(height: 8),
        Text('Màu áo lễ giúp chúng ta biết Hội Thánh đang sống mùa nào: tím — chờ đợi và sám hối, trắng — vui mừng, '
            'xanh — lớn lên mỗi ngày, đỏ — Chúa Thánh Thần và các thánh tử đạo.', style: t.bodyMedium),
      ]),
    );
  }

  Widget _row(String k, String v, {Color? dot}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 118, child: Text(k, style: const TextStyle(fontWeight: FontWeight.w700))),
          if (dot != null) ...[
            Container(width: 14, height: 14, margin: const EdgeInsets.only(top: 3, right: 6), decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          ],
          Expanded(child: Text(v)),
        ]),
      );

  void _profileSheet(BuildContext context) {
    final s = AppState.i;
    showAppSheet(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Ai đang dùng app?', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        for (final p in s.profiles)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TapCard(
              emoji: p.avatar,
              title: p.displayName,
              subtitle: '${p.ageGroup.emoji} ${p.ageGroup.label} · ${Content.i.level(p.levelId)?.short ?? ''}',
              color: p.ageGroup.seed,
              compact: true,
              trailing: p.id == s.active?.id ? Icon(Icons.check_circle_rounded, color: p.ageGroup.seed) : const SizedBox(),
              onTap: () {
                Navigator.pop(context);
                if (p.id != s.active?.id) s.switchProfile(p.id);
              },
            ),
          ),
        const Divider(height: 24),
        TapCard(
          emoji: '➕',
          title: 'Thêm hồ sơ (anh chị em)',
          compact: true,
          onTap: () async {
            Navigator.pop(context);
            if (await askParentPin(context) && context.mounted) {
              pushPage(context, const OnboardingScreen(addingProfile: true));
            }
          },
        ),
        const SizedBox(height: 8),
        // 🔥 tự quản lời nhắc và quyền riêng tư của mình (không cần PIN phụ huynh).
        if (s.active?.ageGroup == AgeGroup.monDe) ...[
          TapCard(
            emoji: '🔔',
            title: 'Lời nhắc của bạn',
            compact: true,
            onTap: () {
              Navigator.pop(context);
              pushPage(context, ReminderSettingsScreen(profileId: s.active!.id));
            },
          ),
          const SizedBox(height: 8),
          TapCard(
            emoji: '🛡️',
            title: 'Quyền riêng tư của bạn',
            subtitle: 'Bạn chọn phụ huynh thấy được gì',
            compact: true,
            onTap: () {
              Navigator.pop(context);
              pushPage(context, TeenPrivacyScreen(profileId: s.active!.id));
            },
          ),
        ] else
          TapCard(
            emoji: '🔔',
            title: 'Lời nhắc thánh thiện',
            compact: true,
            onTap: () async {
              Navigator.pop(context);
              if (await askParentPin(context) && context.mounted) pushPage(context, const ReminderSettingsScreen());
            },
          ),
        for (final w in Hooks.build(Hooks.menuEntries, context)) ...[const SizedBox(height: 8), w],
        const SizedBox(height: 8),
        TapCard(
          emoji: '👨‍👩‍👧',
          title: 'Khu phụ huynh',
          compact: true,
          onTap: () async {
            Navigator.pop(context);
            if (await askParentPin(context) && context.mounted) pushPage(context, const ParentAreaScreen());
          },
        ),
      ]),
    );
  }
}

/// Thẻ lớn mời vào "Phút Gặp Chúa" (#80) — sáng/tối, có vầng sáng "thở".
class _EncounterHero extends StatelessWidget {
  final LiturgicalDay day;
  const _EncounterHero({required this.day});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final log = s.todayLog;
    final morning = DailyPicks.isMorning();
    final doneNow = morning ? log.morning : log.evening;
    final t = Theme.of(context).textTheme;
    final c1 = g.seed;
    final c2 = day.color.color;
    final title = doneNow
        ? (morning ? '${g.youCap} đã gặp Chúa sáng nay 💛' : '${g.youCap} đã gặp Chúa tối nay 💛')
        : (morning ? 'Phút Gặp Chúa buổi sáng' : 'Phút Gặp Chúa buổi tối');
    final sub = doneNow
        ? (morning ? 'Tối nay mình gặp Chúa thêm một chút nhé.' : 'Ngủ ngon trong tình thương của Chúa.')
        : '${g.encounterMinutes} phút: thở chậm · Lời Chúa · thưa chuyện với Chúa · ${morning ? 'việc lành' : 'xét mình'}';
    return Bouncy(
      onTap: () => pushPage(context, EncounterScreen(morning: morning)),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: morning
                ? [Color.lerp(c1, Colors.white, .1)!, Color.lerp(c2, c1, .4)!]
                : [const Color(0xFF2E2660), Color.lerp(const Color(0xFF6B4E8F), c1, .3)!],
          ),
          boxShadow: [BoxShadow(color: c1.withValues(alpha: .35), blurRadius: 24, offset: const Offset(0, 10))],
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t.titleLarge?.copyWith(color: Colors.white)),
              const SizedBox(height: 6),
              Text(sub, style: t.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: .92))),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                child: Text(doneNow ? 'Gặp Chúa lần nữa' : 'Bắt đầu ▶',
                    style: t.labelLarge?.copyWith(color: c1, fontWeight: FontWeight.w900)),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(begin: 1, end: doneNow ? 1 : 1.06, duration: 1400.ms, curve: Curves.easeInOut),
            ]),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 92,
            height: 92,
            child: morning
                ? AnimatedAsset('sunrise', fallback: const Text('🌅', style: TextStyle(fontSize: 64)))
                : AnimatedAsset('candle', fallback: const Candle(height: 92)),
          ),
        ]),
      ),
    );
  }
}

class _GardenPreview extends StatelessWidget {
  final LiturgicalDay day;
  const _GardenPreview({required this.day});
  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final t = Theme.of(context).textTheme;
    final start = s.weekStart(s.today);
    final p = s.active!;
    final inWeek = s.prayerDaysInWeek(s.today);
    final streak = s.weekStreak();
    final mustard = s.mustard;
    const days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final stats = Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Flexible(
            child: Text('${mustard.emoji} ${mustard.name}',
                style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(streak > 0 ? '🔥 $streak tuần liền' : 'Tuần này: $inWeek/${p.weeklyGoal} ngày',
                textAlign: TextAlign.end,
                style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
        ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var i = 0; i < 7; i++)
            _DayDot(
              label: days[i],
              done: s.peekDay(start.add(Duration(days: i)))?.prayedToday ?? false,
              today: start.add(Duration(days: i)) == s.today,
              color: g.seed,
            ),
        ]),
      ]),
    );
    return Bouncy(
      onTap: () => MainShell.goTo(context, 4),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(AppSpace.radius),
          boxShadow: [BoxShadow(color: g.seed.withValues(alpha: .12), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          if (g != AgeGroup.monDe)
            SizedBox(
              height: 170,
              child: Stack(children: [
                Positioned.fill(
                  child: VineGarden(
                    state: s.garden,
                    waterTick: s.prayerDaysTotal(),
                    night: s.clock().hour >= 19 || s.clock().hour < 5,
                    accent: day.color.color,
                    reduceMotion: MediaQuery.of(context).disableAnimations,
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(20)),
                    child: Text('🍇 Vườn nho của ${g.you}', style: t.labelLarge?.copyWith(color: AppColors.ink)),
                  ),
                ),
              ]),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Row(children: [
                Expanded(child: Text('Hành trình của bạn', style: t.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis)),
                Text('${s.prayerDaysTotal()} ngày cầu nguyện', style: t.labelLarge),
              ]),
            ),
          stats,
        ]),
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  final String label;
  final bool done;
  final bool today;
  final Color color;
  const _DayDot({required this.label, required this.done, required this.today, required this.color});
  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? color : Colors.transparent,
          border: Border.all(color: today ? color : color.withValues(alpha: .35), width: today ? 2.5 : 1.5),
        ),
        child: done ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
      ),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
    ]);
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard();
  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final m = DailyPicks.missionOfDay();
    if (m == null) return const SizedBox();
    final done = s.missionDoneToday(m.id);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
      child: TapCard(
        key: ValueKey(done),
        emoji: done ? '🌼' : m.emoji,
        title: m.text,
        subtitle: done ? 'Tuyệt vời! Một bông hoa đã nở trong vườn.' : 'Làm xong thì chạm vào đây nhé',
        color: done ? AppColors.leaf : AppColors.rose,
        trailing: done
            ? const Icon(Icons.check_circle_rounded, color: AppColors.leaf, size: 30)
            : const Icon(Icons.radio_button_unchecked_rounded, size: 30),
        onTap: done ? null : () => s.completeMission(m.id, text: m.text),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();
  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final massToday = s.todayLog.mass;
    final sunday = s.today.weekday == DateTime.sunday;
    return TileGrid(tiles: [
      SquareTile(
        emoji: massToday ? '🌹' : '⛪',
        title: massToday ? 'Đã đi lễ hôm nay' : (s.group == AgeGroup.monDe ? 'Hôm nay mình đi lễ' : 'Con đi lễ hôm nay'),
        subtitle: sunday ? 'Hôm nay là Chúa Nhật!' : 'Ghi lại để dâng hoa thiêng',
        color: AppColors.rose,
        badge: sunday && !massToday ? 'CN' : null,
        onTap: massToday ? null : () => s.logMass(),
      ),
      SquareTile(
        emoji: '💌',
        title: 'Ý cầu nguyện',
        subtitle: '${s.progress.intentions.where((i) => i.answered == null).length} ý đang cầu',
        color: AppColors.grape,
        onTap: () => pushPage(context, const IntentionsScreen()),
      ),
      SquareTile(
        emoji: '🫙',
        title: 'Lọ biết ơn',
        subtitle: '${s.progress.journal.where((e) => e.kind == 'gratitude').length} điều biết ơn',
        color: AppColors.gold,
        onTap: () => pushPage(context, const GratitudeJarScreen()),
      ),
      SquareTile(
        emoji: '📝',
        title: 'Sau Thánh Lễ',
        subtitle: 'Hôm nay con nhớ được điều gì?',
        color: AppColors.sky,
        onTap: () async {
          final txt = await askText(context, title: 'Hôm nay ${s.group.you} nhớ được điều gì trong Thánh Lễ?', hint: 'Một câu thôi cũng được');
          if (txt != null) {
            s.addJournal('afterMass', txt, emoji: '⛪');
            s.celebrate('📝', 'Đã ghi vào nhật ký', txt);
          }
        },
      ),
    ]);
  }
}
