import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/badges.dart';
import '../../ui/widgets.dart';
import '../seasons/calendar_screen.dart';
import '../seasons/season_screen.dart';
import 'certificates.dart';
import 'pilgrim_map.dart';
import 'reward_common.dart';
import 'saints_album.dart';

/// 🔥 "Hành trình": thống kê riêng tư, lịch nhiệt 12 tuần, cột mốc dạng danh sách gọn.
/// Không huy hiệu kiểu trẻ con, không nhân vật, không so sánh.
class JourneyView extends StatelessWidget {
  const JourneyView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final scheme = Theme.of(context).colorScheme;
    final days = s.daysUntilSacrament();
    final milestones = _milestones();
    return AppPage(
      title: g.gardenTabLabel,
      showBack: false,
      children: [
        Text('Chỉ mình bạn thấy những con số này.', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) {
          const gap = 10.0;
          final w = (c.maxWidth - gap) / 2;
          final stats = [
            (s.prayerDaysTotal(), 'ngày cầu nguyện', Icons.self_improvement_rounded),
            (s.weekStreak(), 'tuần liên tiếp', Icons.event_repeat_rounded),
            (s.progress.memorized.length, 'câu đã thuộc', Icons.menu_book_rounded),
            (s.progress.lessonsDone.length, 'bài đã học', Icons.school_rounded),
          ];
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (var i = 0; i < stats.length; i++)
              SizedBox(
                width: w,
                child: _StatBox(value: stats[i].$1, label: stats[i].$2, icon: stats[i].$3, color: scheme.primary),
              ).animate(delay: (60 * i).ms).fadeIn(duration: 300.ms).slideY(begin: .1),
          ]);
        }),
        const SectionTitle('12 tuần gần đây'),
        const PrayerHeatmap(weeks: 12),
        const SectionTitle('Cột mốc'),
        if (days != null)
          _MilestoneRow(
            icon: Icons.flag_rounded,
            text: days == 0 ? 'Hôm nay: ${g.sacramentGoal}' : 'Còn $days ngày tới ${g.sacramentGoal}',
            date: null,
          ),
        if (milestones.isEmpty && days == null)
          Text('Các cột mốc sẽ hiện ở đây khi bạn đi tiếp hành trình.', style: Theme.of(context).textTheme.bodyLarge)
        else
          for (final (text, date) in milestones) _MilestoneRow(icon: Icons.check_rounded, text: text, date: date),
        const SectionTitle('Đi sâu hơn'),
        ...staggered([
          TapCard(
            compact: true,
            emoji: '📖',
            title: 'Những người đi trước',
            subtitle: 'Bài đọc ngắn về các thánh',
            onTap: () => pushPage(context, const SaintsAlbumScreen()),
          ),
          TapCard(
            compact: true,
            emoji: '🧭',
            title: 'Lộ trình bài học',
            subtitle: 'Đích: ${g.sacramentGoal}',
            onTap: () => pushPage(context, const PilgrimMapScreen()),
          ),
          TapCard(
            compact: true,
            emoji: '✉️',
            title: 'Thư chúc mừng',
            subtitle: 'Khi hoàn thành một phần chương trình',
            onTap: () => pushPage(context, const CertificatesScreen()),
          ),
          TapCard(
            compact: true,
            emoji: '🗓️',
            title: 'Lịch phụng vụ',
            subtitle: 'Màu áo lễ, mùa, năm A/B/C',
            onTap: () => pushPage(context, const LiturgicalCalendarScreen()),
          ),
          TapCard(
            compact: true,
            emoji: '🕯️',
            title: 'Mùa phụng vụ',
            subtitle: 'Sống mùa hiện tại',
            onTap: () => pushPage(context, const SeasonScreen()),
          ),
        ].map((w) => Padding(padding: const EdgeInsets.only(bottom: 10), child: w)).toList()),
      ],
    );
  }

  /// Cột mốc riêng tư dạng chữ: huy hiệu đã đạt (chỉ là dòng chữ), phần học đã xong.
  static List<(String, String?)> _milestones() {
    final s = AppState.i;
    final out = <(String, String?)>[];
    final entries = s.progress.badges.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    for (final e in entries) {
      final b = badgeById(e.key);
      if (b != null) out.add((b.title, e.value));
    }
    final lv = s.level;
    if (lv != null) {
      for (final (part, done, total) in partProgress(lv)) {
        if (total > 0 && done >= total) out.add(('Hoàn thành ${part.title}', null));
      }
    }
    return out;
  }
}

class _StatBox extends StatelessWidget {
  final int value;
  final String label;
  final IconData icon;
  final Color color;
  const _StatBox({required this.value, required this.label, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: .25)),
        color: color.withValues(alpha: .06),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: motionOff(context) ? value.toDouble() : 0, end: value.toDouble()),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) =>
              Text('${v.round()}', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
        ),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ]),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? date;
  const _MilestoneRow({required this.icon, required this.text, required this.date});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)))),
      child: Row(children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
        if (date != null) Text(vnDate(date!), style: Theme.of(context).textTheme.labelMedium),
      ]),
    );
  }
}

/// Lịch nhiệt các tuần gần đây: mỗi ô một ngày, đậm hơn khi có nhiều hoạt động (sáng/tối/lễ/việc lành).
class PrayerHeatmap extends StatelessWidget {
  final int weeks;
  const PrayerHeatmap({super.key, this.weeks = 12});

  static int _level(DateTime d) {
    final log = AppState.i.peekDay(d);
    if (log == null || !log.prayedToday && !log.mass && log.deeds == 0) return 0;
    var n = 0;
    if (log.morning) n++;
    if (log.evening) n++;
    if (log.prayed.isNotEmpty) n++;
    if (log.mass) n++;
    if (log.deeds > 0) n++;
    return min(4, max(1, n));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final today = s.today;
    final start = s.weekStart(today).subtract(Duration(days: 7 * (weeks - 1)));
    final scheme = Theme.of(context).colorScheme;
    final off = motionOff(context);
    const rowLabels = ['T2', '', 'T4', '', 'T6', '', 'CN'];
    return LayoutBuilder(builder: (context, c) {
      const labelW = 26.0, gap = 4.0;
      final cell = min(24.0, (c.maxWidth - labelW - gap * weeks) / weeks);
      Widget col(int w) {
        final colStart = start.add(Duration(days: 7 * w));
        final column = Column(children: [
          SizedBox(
            height: 16,
            width: cell,
            child: colStart.day <= 7
                ? OverflowBox(
                    alignment: Alignment.centerLeft,
                    maxWidth: 60,
                    child: Text('Th${colStart.month}',
                        softWrap: false, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 9)),
                  )
                : null,
          ),
          for (var d = 0; d < 7; d++)
            Builder(builder: (context) {
              final day = colStart.add(Duration(days: d));
              final future = day.isAfter(today);
              final lv = future ? 0 : _level(day);
              return Container(
                width: cell,
                height: cell,
                margin: const EdgeInsets.only(bottom: gap),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  color: future
                      ? Colors.transparent
                      : (lv == 0 ? scheme.onSurface.withValues(alpha: .07) : scheme.primary.withValues(alpha: .25 + lv * .18)),
                  border: day == today ? Border.all(color: scheme.primary, width: 1.5) : null,
                ),
              );
            }),
        ]);
        return Padding(
          padding: const EdgeInsets.only(right: gap),
          child: off ? column : column.animate(delay: (35 * w).ms).fadeIn(duration: 300.ms).slideY(begin: .08),
        );
      }

      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: labelW,
            child: Column(children: [
              const SizedBox(height: 16),
              for (final l in rowLabels)
                SizedBox(
                  height: cell + gap,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(l, softWrap: false, overflow: TextOverflow.clip, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 9)),
                  ),
                ),
            ]),
          ),
          for (var w = 0; w < weeks; w++) col(w),
        ]),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text('Ít', style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(width: 4),
          for (var lv = 0; lv <= 4; lv++)
            Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: lv == 0 ? scheme.onSurface.withValues(alpha: .07) : scheme.primary.withValues(alpha: .25 + lv * .18),
              ),
            ),
          const SizedBox(width: 4),
          Text('Nhiều', style: Theme.of(context).textTheme.labelSmall),
        ]),
      ]);
    });
  }
}
