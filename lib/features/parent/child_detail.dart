import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/badges.dart';
import '../../core/content.dart';
import '../../core/notifications.dart';
import '../../core/profile.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../settings/reminder_settings.dart';
import '../settings/settings_widgets.dart';
import 'privacy.dart';
import 'profile_form.dart';
import '../../core/hooks.dart';

ChildProfile? findProfile(String id) {
  for (final p in AppState.i.profiles) {
    if (p.id == id) return p;
  }
  return null;
}

String programLabel(String program) => switch (program) {
      'hiepThong' => 'Hiệp Thông',
      'honNhan' => 'Hôn Nhân',
      _ => 'Hồng Ân',
    };

String levelShort(ChildProfile p) {
  final lv = Content.i.level(p.levelId);
  if (lv != null) return lv.short.isEmpty ? lv.title : lv.short;
  return switch (p.levelId) {
    'cap1' => 'Cấp I',
    'cap2' => 'Cấp II',
    'cap3' => 'Cấp III',
    'tuyenhua' => 'Tuyên hứa',
    _ => p.levelId,
  };
}

/// Hồ sơ một em trong khu phụ huynh: tiến độ (theo quyền xem) + quản lý.
class ChildDetailScreen extends StatelessWidget {
  final String profileId;
  const ChildDetailScreen({super.key, required this.profileId});

  Future<void> _delete(BuildContext context, ChildProfile p) async {
    final name = p.name.isEmpty ? 'này' : p.name;
    final step1 = await confirmDialog(
      context,
      title: 'Xoá hồ sơ $name?',
      message: 'Toàn bộ tiến độ, Vườn Nho, huy hiệu, nhật ký và ý nguyện của hồ sơ này sẽ bị xoá khỏi máy. '
          'Không thể hoàn tác. Nên sao lưu trước khi xoá.',
      confirm: 'Tiếp tục',
      destructive: true,
    );
    if (!step1 || !context.mounted) return;
    final step2 = await confirmDialog(
      context,
      title: 'Xác nhận lần cuối',
      message: 'Xoá vĩnh viễn hồ sơ ${p.displayName}?',
      cancel: 'Không xoá',
      confirm: 'Xoá vĩnh viễn',
      destructive: true,
    );
    if (!step2 || !context.mounted) return;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await AppState.i.save();
    await AppState.i.deleteProfile(p.id);
    unawaited(ReminderService.i.reschedule());
    if (AppState.i.profiles.isEmpty) {
      nav.popUntil((r) => r.isFirst);
    } else {
      nav.pop();
    }
    messenger.showSnackBar(SnackBar(content: Text('Đã xoá hồ sơ $name.')));
  }

  void _switch(BuildContext context, ChildProfile p) {
    AppState.i.switchProfile(p.id);
    Navigator.of(context).popUntil((r) => r.isFirst);
    showSnack(context, 'Đã chuyển sang hồ sơ của ${p.name}.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final p = findProfile(profileId);
        if (p == null) {
          return const AppPage(title: 'Hồ sơ', children: [EmptyHint(emoji: '🍃', text: 'Hồ sơ này không còn trên máy.')]);
        }
        final isActive = AppState.i.active?.id == p.id;
        final r = p.reminders;
        final reminderSummary = !r.enabled
            ? 'Đang tắt'
            : '${r.habits.where((h) => h.enabled).length} lời nhắc thói quen · tối đa ${r.maxPerDay}/ngày';
        return AppPage(
          title: p.name.isEmpty ? 'Hồ sơ' : p.name,
          children: [
            _Header(profile: p, isActive: isActive),
            if (!isActive) ...[
              const SizedBox(height: 12),
              BigButton('Chuyển sang hồ sơ của ${p.name}', emoji: '🔄', onPressed: () => _switch(context, p)),
            ],
            const SectionTitle('Tiến độ', emoji: '📈'),
            ChildProgressView(profile: p),
            for (final extra in Hooks.childDetail) extra(context, p),
            const SectionTitle('Quản lý hồ sơ', emoji: '🛠️'),
            SettingsCard(children: [
              SettingsTile(
                emoji: '✏️',
                title: 'Sửa hồ sơ',
                value: 'Tên, lứa tuổi, ngày đặc biệt, mục tiêu tuần, cỡ chữ',
                onTap: () => pushPage(context, ProfileFormScreen(profileId: p.id)),
              ),
              SettingsTile(
                emoji: '🔔',
                title: 'Lời nhắc',
                value: reminderSummary,
                onTap: () => pushPage(context, ReminderSettingsScreen(profileId: p.id)),
              ),
            ]),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(color: Theme.of(context).colorScheme.error.withValues(alpha: .5)),
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Xoá hồ sơ này'),
                onPressed: () => _delete(context, p),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final ChildProfile profile;
  final bool isActive;
  const _Header({required this.profile, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final t = Theme.of(context).textTheme;
    final c = p.ageGroup.seed;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        color: dark ? Color.lerp(const Color(0xFF221D30), c, .15) : Color.lerp(Colors.white, c, .1),
        border: Border.all(color: c.withValues(alpha: .25)),
      ),
      child: Row(children: [
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.withValues(alpha: .18), shape: BoxShape.circle),
          child: Text(p.avatar, style: const TextStyle(fontSize: 34)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.displayName, style: t.titleLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text('${p.ageGroup.emoji} ${p.ageGroup.label} · ${levelShort(p)} · ${programLabel(p.program)}', style: t.bodyMedium),
            if (isActive) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: c.withValues(alpha: .2), borderRadius: BorderRadius.circular(20)),
                child: Text('Đang dùng', style: t.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// Tiến độ của một em theo ma trận quyền xem (idea/08 §5.4).
///
/// - 🐑 🕊️: đầy đủ, kể cả nhật ký.
/// - 🔥 đã đồng ý: chỉ "có làm hay không" (số ngày cầu nguyện, đi lễ).
/// - 🔥 chưa đồng ý: một dòng trung tính. Không bao giờ hiện nội dung nhật ký/xét mình/ý nguyện của 🔥.
class ChildProgressView extends StatelessWidget {
  final ChildProfile profile;
  const ChildProgressView({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final access = parentAccessFor(profile);
    return switch (access) {
      ParentAccess.none => const _NotShared(),
      ParentAccess.activityOnly => _ActivityOnly(profile: profile),
      ParentAccess.full => _FullProgress(profile: profile),
    };
  }
}

class _NotShared extends StatelessWidget {
  const _NotShared();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SettingsCard(padding: const EdgeInsets.all(16), children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Bạn ấy chưa chọn chia sẻ', style: t.titleMedium),
        const SizedBox(height: 6),
        Text(
          'Ở tuổi này, các con cần được tin tưởng để tự lớn lên trong đức tin. App không cho xem nhật ký, '
          'xét mình hay ý nguyện của bạn trẻ. Cách đồng hành tốt nhất là anh chị cầu nguyện đều đặn, '
          'và thỉnh thoảng mời con cùng cầu nguyện.',
          style: t.bodyMedium,
        ),
      ]),
    ]);
  }
}

/// 7 chấm Thứ Hai → Chúa Nhật của tuần này.
class WeekDots extends StatelessWidget {
  final Progress progress;
  final Color color;
  const WeekDots({super.key, required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final start = s.weekStart(s.today);
    const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    return Row(children: [
      for (var k = 0; k < 7; k++)
        Expanded(
          child: Builder(builder: (context) {
            final d = start.add(Duration(days: k));
            final done = s.peekDay(d, progress)?.prayedToday ?? false;
            final isToday = d == s.today;
            return Semantics(
              label: '${labels[k]}: ${done ? 'có cầu nguyện' : 'chưa ghi nhận'}',
              child: Column(children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? color : color.withValues(alpha: .1),
                    border: isToday ? Border.all(color: color, width: 2) : null,
                  ),
                  child: done ? const Icon(Icons.check_rounded, size: 18, color: Colors.white) : null,
                ),
                const SizedBox(height: 4),
                Text(labels[k], style: Theme.of(context).textTheme.labelSmall),
              ]),
            );
          }),
        ),
    ]);
  }
}

class _ActivityOnly extends StatelessWidget {
  final ChildProfile profile;
  const _ActivityOnly({required this.profile});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final pr = s.progressOf(profile.id);
    final c = profile.ageGroup.seed;
    final t = Theme.of(context).textTheme;
    final week = s.prayerDaysInWeek(s.today, pr);
    final start = s.weekStart(s.today);
    var massThisWeek = false;
    for (var k = 0; k < 7; k++) {
      if (s.peekDay(start.add(Duration(days: k)), pr)?.mass ?? false) massThisWeek = true;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SettingsCard(padding: const EdgeInsets.all(16), children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Tuần này: $week/7 ngày cầu nguyện', style: t.titleMedium),
          const SizedBox(height: 12),
          WeekDots(progress: pr, color: c),
          const SizedBox(height: 12),
          Text(massThisWeek ? '⛪ Đã đi lễ trong tuần' : '⛪ Tuần này chưa ghi nhận đi lễ', style: t.bodyMedium),
        ]),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 10, runSpacing: 10, children: [
        StatPill(emoji: '🙏', value: '${s.prayerDaysTotal(pr)}', label: 'ngày cầu nguyện', color: c),
        StatPill(emoji: '⛪', value: '${s.massDaysTotal(pr)}', label: 'lần đi lễ', color: AppColors.rose),
      ]),
      const SizedBox(height: 12),
      const InfoNote(
        emoji: '🔒',
        text: 'Bạn ấy chọn chia sẻ “có làm hay không”. Nhật ký, xét mình và ý nguyện luôn là chuyện riêng giữa bạn ấy với Chúa.',
      ),
    ]);
  }
}

class _FullProgress extends StatelessWidget {
  final ChildProfile profile;
  const _FullProgress({required this.profile});

  void _showJournal(BuildContext context, Progress pr) {
    final t = Theme.of(context).textTheme;
    showAppSheet<void>(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Nhật ký với Chúa của ${profile.name}', style: t.titleLarge),
        const SizedBox(height: 8),
        if (profile.ageGroup == AgeGroup.chungNhan) ...[
          const InfoNote(emoji: '🤝', text: 'Hãy hỏi ý con trước khi đọc nhé. Được tôn trọng, con sẽ tin tưởng chia sẻ hơn.'),
          const SizedBox(height: 8),
        ],
        for (final e in pr.journal.take(50))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(fmtYmd(e.date), style: t.labelMedium),
                  Text(e.text, style: t.bodyLarge),
                ]),
              ),
            ]),
          ),
        if (pr.intentions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Ý cầu nguyện', style: t.titleMedium),
          for (final i in pr.intentions.take(30))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text('${i.answered != null ? '💌' : '🙏'} ${i.text}', style: t.bodyLarge),
            ),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final p = profile;
    final pr = s.progressOf(p.id);
    final c = p.ageGroup.seed;
    final t = Theme.of(context).textTheme;
    final week = s.prayerDaysInWeek(s.today, pr);
    final goal = p.weeklyGoal;
    final streak = s.weekStreak(p);
    final earned = [for (final b in badgeDefs) if (pr.badges.containsKey(b.id)) b];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SettingsCard(padding: const EdgeInsets.all(16), children: [
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            ProgressRing(
              value: goal == 0 ? 0 : week / goal,
              size: 72,
              color: c,
              center: Text('$week/$goal', style: t.titleMedium),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(week >= goal ? 'Đã đạt mục tiêu tuần 🎉' : 'Mục tiêu tuần này', style: t.titleMedium),
                const SizedBox(height: 2),
                Text(
                  streak > 0 ? 'Chuỗi $streak tuần giữ thói quen cầu nguyện' : 'Mỗi tuần $goal ngày, còn lại là ngày ân sủng',
                  style: t.bodyMedium,
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          WeekDots(progress: pr, color: c),
        ]),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 10, runSpacing: 10, children: [
        StatPill(emoji: '🙏', value: '${s.prayerDaysTotal(pr)}', label: 'ngày cầu nguyện', color: c),
        StatPill(emoji: '⭐', value: '$streak', label: 'tuần liên tiếp', color: AppColors.gold),
        StatPill(emoji: '⛪', value: '${s.massDaysTotal(pr)}', label: 'lần đi lễ', color: AppColors.rose),
        StatPill(emoji: '🌼', value: '${s.deedsTotal(pr)}', label: 'việc lành', color: AppColors.leaf),
        StatPill(emoji: '🎒', value: '${pr.lessonsDone.length}', label: 'bài đã học', color: AppColors.sky),
        StatPill(emoji: '🌻', value: '${pr.memorized.length}', label: 'kinh, câu đã thuộc', color: AppColors.grape),
      ]),
      const SizedBox(height: 16),
      Text('Huy hiệu (${earned.length})', style: t.titleMedium),
      const SizedBox(height: 8),
      if (earned.isEmpty)
        Text('Chưa có huy hiệu nào — huy hiệu mừng các cột mốc, không để so sánh.', style: t.bodyMedium)
      else
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final b in earned)
            Tooltip(
              message: b.description,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
                child: Text('${b.emoji} ${b.title}', style: t.labelLarge?.copyWith(fontSize: 14)),
              ),
            ),
        ]),
      const SizedBox(height: 16),
      SettingsCard(children: [
        SettingsTile(
          emoji: '📔',
          title: 'Nhật ký với Chúa',
          value: pr.journal.isEmpty && pr.intentions.isEmpty
              ? 'Chưa có trang nào'
              : '${pr.journal.length} trang · ${pr.intentions.length} ý cầu nguyện',
          onTap: pr.journal.isEmpty && pr.intentions.isEmpty ? null : () => _showJournal(context, pr),
        ),
      ]),
    ]);
  }
}
