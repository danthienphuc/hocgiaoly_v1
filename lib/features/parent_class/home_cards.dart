// Thẻ trên "Hôm nay" khi hồ sơ đã liên kết lớp (Hooks.homeCards):
//  #40 "Tuần này lớp học bài…" (lịch lớp `bai` → LessonScreen / "Con làm giáo lý viên"),
//  #36 tin ghim của giáo xứ (→ BulletinScreen), lịch sắp tới (kiểm tra, nghỉ, trại, ngày bí tích),
//  #20b nút điểm danh lễ ở cửa nhà thờ (Chúa Nhật / lễ buộc, khi xứ bật).
// Giao diện của TRẺ: KHÔNG có điểm, KHÔNG có buổi vắng. 🐑 chữ ít, emoji to; 🔥 tối giản, xưng "bạn".
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/profile.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../classroom/teach_parents.dart';
import '../learn/lesson_screen.dart';
import 'bulletin.dart';
import 'family_common.dart';
import 'mass_checkin.dart';

/// Bài lớp học trong tuần này: buổi học sắp tới gần nhất (≤ 7 ngày), không có thì buổi vừa qua (≤ 6 ngày).
({CalEvent event, Lesson lesson})? weekLesson(MyClassView v, DateTime today) {
  final t = dateOnly(today);
  ({CalEvent event, Lesson lesson})? past;
  for (final e in classCalendar(v)) {
    if (e.loai != 'hoc') continue;
    final d = e.date;
    final les = lessonOf(e.bai);
    if (d == null || les == null) continue;
    final diff = d.difference(t).inDays;
    if (diff >= 0 && diff <= 7) return (event: e, lesson: les);
    if (diff < 0 && diff >= -6) past = (event: e, lesson: les);
  }
  return past;
}

/// Sự kiện sắp tới đáng báo cho cả nhà (không gồm buổi học thường): trong 30 ngày.
List<CalEvent> upcomingEvents(MyClassView v, DateTime today, {int limit = 3}) {
  final t = ymd(today);
  final until = ymd(dateOnly(today).add(const Duration(days: 30)));
  const kinds = {'thi', 'nghi', 'trai', 'bi_tich', 'le_trong', 'han_nop', 'khac'};
  return classCalendar(v)
      .where((e) => kinds.contains(e.loai) && e.ngay.compareTo(t) >= 0 && e.ngay.compareTo(until) <= 0)
      .take(limit)
      .toList();
}

/// Tin ghim còn hạn.
BulletinItem? pinnedBulletin(MyClassView v, DateTime today) {
  for (final b in activeBulletins(v, today)) {
    if (b.ghim) return b;
  }
  return null;
}

class FamilyHomeCards extends StatelessWidget {
  const FamilyHomeCards({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Sync.i.links, AppState.i]),
      builder: (context, _) {
        final s = AppState.i;
        final p = s.active;
        final v = viewOf(p);
        if (p == null || v == null) return const SizedBox.shrink();
        final today = s.today;
        final week = weekLesson(v, today);
        final pinned = pinnedBulletin(v, today);
        final events = upcomingEvents(v, today, limit: p.ageGroup == AgeGroup.chienCon ? 1 : 3);
        final cards = <Widget>[
          if (week != null) _WeekLessonCard(profile: p, event: week.event, lesson: week.lesson, today: today),
          if (pinned != null) _PinnedCard(profile: p, item: pinned),
          if (events.isNotEmpty) _EventsCard(profile: p, events: events),
          if (MassCheckin.isMassDay(today)) const MassDoorCard(),
        ];
        if (cards.isEmpty) return const SizedBox.shrink();
        final off = familyMotionOff(context);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionTitle(p.ageGroup == AgeGroup.monDe ? 'Lớp giáo lý' : 'Lớp của ${p.ageGroup.you}', emoji: '🏫'),
          for (var i = 0; i < cards.length; i++)
            off
                ? cards[i]
                : cards[i]
                    .animate(delay: (60 * i).ms)
                    .fadeIn(duration: 320.ms)
                    .slideY(begin: .12, curve: Curves.easeOutCubic),
        ]);
      },
    );
  }
}

class _WeekLessonCard extends StatelessWidget {
  final ChildProfile profile;
  final CalEvent event;
  final Lesson lesson;
  final DateTime today;
  const _WeekLessonCard({required this.profile, required this.event, required this.lesson, required this.today});

  @override
  Widget build(BuildContext context) {
    final g = profile.ageGroup;
    final d = event.date!;
    final diff = d.difference(dateOnly(today)).inDays;
    final when = diff == 0
        ? 'hôm nay'
        : diff == 1
            ? 'ngày mai'
            : diff > 0
                ? weekdayLabel(d)
                : 'vừa rồi';
    final short = lesson.num == 0 ? lesson.title : 'Bài ${lesson.num}';
    final (title, subtitle) = switch (g) {
      AgeGroup.chienCon => ('Tuần này: $short', null),
      AgeGroup.chungNhan => ('Tuần này lớp học $short', '${lesson.title} · $when · chạm để học trước'),
      AgeGroup.monDe => ('Tuần này · $short', lesson.title),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TapCard(
          key: const ValueKey('family-week-lesson'),
          emoji: '📖',
          title: title,
          subtitle: subtitle,
          color: g.seed,
          compact: g == AgeGroup.monDe,
          onTap: () => pushPage(context, LessonScreen(lessonId: lesson.id)),
        ),
        if (lesson.qa.isNotEmpty && g != AgeGroup.monDe)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const ValueKey('family-teach-parents'),
              onPressed: () => pushPage(context, TeachParentsScreen(lessonId: lesson.id)),
              icon: const Text('👨‍👩‍👧', style: TextStyle(fontSize: 18)),
              label: Text(g == AgeGroup.chienCon ? 'Đọc cho bố mẹ nghe' : 'Đố bố mẹ bài này'),
            ),
          ),
      ]),
    );
  }

  static String weekdayLabel(DateTime d) => switch (d.weekday) {
        DateTime.sunday => 'Chúa Nhật',
        DateTime.saturday => 'thứ Bảy',
        _ => 'thứ ${['', 'Hai', 'Ba', 'Tư', 'Năm', 'Sáu'][d.weekday]}',
      };
}

class _PinnedCard extends StatelessWidget {
  final ChildProfile profile;
  final BulletinItem item;
  const _PinnedCard({required this.profile, required this.item});

  @override
  Widget build(BuildContext context) {
    final g = profile.ageGroup;
    final body = item.noiDung.trim().split('\n').first;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TapCard(
        key: const ValueKey('family-pinned'),
        emoji: '📌',
        title: item.tieuDe.isEmpty ? 'Tin giáo xứ' : item.tieuDe,
        subtitle: g == AgeGroup.chienCon || body.isEmpty ? null : body,
        color: AppColors.gold,
        compact: g == AgeGroup.monDe,
        onTap: () => pushPage(context, BulletinScreen(profileId: profile.id)),
      ),
    );
  }
}

class _EventsCard extends StatelessWidget {
  final ChildProfile profile;
  final List<CalEvent> events;
  const _EventsCard({required this.profile, required this.events});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final g = profile.ageGroup;
    if (g == AgeGroup.chienCon) {
      final e = events.first;
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TapCard(
          key: const ValueKey('family-events'),
          emoji: eventEmoji(e.loai),
          title: e.tieuDe.isEmpty ? e.kindLabel : e.tieuDe,
          subtitle: e.date == null ? null : dayLabel(e.date!),
          color: AppColors.sky,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: FamilyPanel(
        key: const ValueKey('family-events'),
        color: AppColors.sky,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(g == AgeGroup.monDe ? 'Sắp tới' : '🗓️ Sắp tới ở lớp', style: t.titleMedium),
          const SizedBox(height: 6),
          for (final e in events)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(eventEmoji(e.loai), style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                SizedBox(
                  width: 52,
                  child: Text(e.date == null ? e.ngay : dm(e.date!), style: t.labelLarge),
                ),
                Expanded(child: Text(e.tieuDe.isEmpty ? e.kindLabel : e.tieuDe, style: t.bodyMedium)),
              ]),
            ),
        ]),
      ),
    );
  }
}
