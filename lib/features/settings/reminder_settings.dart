import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/notifications.dart';
import '../../core/profile.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'settings_widgets.dart';
import 'teen_privacy.dart';

/// Lời nhắc thánh thiện (#85–#90) cho hồ sơ đang chọn.
///
/// Mọi thay đổi được lưu ngay (AppState.updateProfile) rồi lập lại lịch (ReminderService.reschedule).
/// [profileId]: mở từ khu phụ huynh cho một con cụ thể; null = hồ sơ đang dùng.
class ReminderSettingsScreen extends StatefulWidget {
  final String? profileId;
  const ReminderSettingsScreen({super.key, this.profileId});

  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

const _habitSuggestions = <(String, int, int)>[
  ('Khi tắt báo thức', 6, 0),
  ('Sau khi đánh răng buổi sáng', 6, 15),
  ('Sau bữa sáng, trước khi đi học', 6, 30),
  ('Khi về đến nhà', 17, 0),
  ('Khi cả nhà ngồi vào mâm cơm', 18, 30),
  ('Sau khi soạn cặp sách', 20, 0),
  ('Sau khi đánh răng buổi tối', 19, 45),
  ('Trước khi cắm sạc điện thoại', 20, 30),
];

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  String? _selectedId;
  Timer? _debounce;

  ChildProfile? get _profile {
    final profiles = AppState.i.profiles;
    final id = _selectedId ?? widget.profileId ?? AppState.i.active?.id;
    for (final p in profiles) {
      if (p.id == id) return p;
    }
    return AppState.i.active;
  }

  @override
  void dispose() {
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      unawaited(ReminderService.i.reschedule());
    }
    super.dispose();
  }

  void _update(ChildProfile p, void Function(ReminderSettings s) change) {
    change(p.reminders);
    AppState.i.updateProfile(p);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () => unawaited(ReminderService.i.reschedule()));
  }

  Future<TimeOfDay?> _pickTime(int h, int m, {String? help}) => showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: h, minute: m),
        helpText: help,
        builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox(),
        ),
      );

  Future<void> _addHabit(ChildProfile p) async {
    final h = await showAppSheet<HabitReminder>(context, child: _HabitEditor(pickTime: _pickTime));
    if (h == null || !mounted) return;
    _update(p, (s) => s.habits.add(h));
  }

  Future<void> _editTime(ChildProfile p, HabitReminder h) async {
    final t = await _pickTime(h.hour, h.minute, help: h.label);
    if (t == null || !mounted) return;
    _update(p, (_) {
      h
        ..hour = t.hour
        ..minute = t.minute
        ..kind = t.hour < 12 ? 'morning' : 'evening';
    });
  }

  /// #39 mẫu thói quen "Kinh gia đình 20:30" — chạm thông báo mở màn Giờ kinh gia đình.
  void _addFamilyPrayer(ChildProfile p) {
    if (p.reminders.habits.any((h) => h.kind == 'family')) return;
    _update(p, (s) => s.habits.add(HabitReminder(id: 'family', label: 'Kinh gia đình', hour: 20, minute: 30, kind: 'family')));
    showSnack(context, 'Đã thêm “Kinh gia đình” lúc 20:30. Chạm vào lời nhắc sẽ mở Giờ kinh gia đình.');
  }

  Future<void> _rename(ChildProfile p, HabitReminder h) async {
    final v = await askText(context, title: 'Đổi tên thói quen', initial: h.label, maxLines: 2);
    if (v == null || !mounted) return;
    _update(p, (_) => h.label = v);
  }

  Future<void> _remove(ChildProfile p, HabitReminder h) async {
    final ok = await confirmDialog(context, title: 'Xoá lời nhắc?', message: '“${h.label}” lúc ${hhmm(h.hour, h.minute)}', confirm: 'Xoá');
    if (!ok || !mounted) return;
    _update(p, (s) => s.habits.removeWhere((x) => x.id == h.id));
  }

  Future<void> _pickQuiet(ChildProfile p, {required bool start}) async {
    final s = p.reminders;
    final t = await _pickTime(start ? s.quietStartHour : s.quietEndHour, 0,
        help: start ? 'Giờ yên lặng bắt đầu' : 'Giờ yên lặng kết thúc');
    if (t == null || !mounted) return;
    // Nguyên tắc an toàn: không gửi sau 21:00 và trước 06:00.
    var h = t.hour;
    var clamped = false;
    if (start) {
      if (h < 18 || h > 21) {
        h = h > 21 || h < 6 ? 21 : 18;
        clamped = true;
      }
    } else {
      if (h < 6 || h > 9) {
        h = h < 6 || h > 21 ? 6 : 9;
        clamped = true;
      }
    }
    _update(p, (s) => start ? s.quietStartHour = h : s.quietEndHour = h);
    if (clamped) {
      showSnack(context, 'Để giữ giấc ngủ cho con, giờ yên lặng bắt đầu trong khoảng 18:00–21:00 và kết thúc 06:00–09:00.');
    }
  }

  Future<void> _sendTest(ChildProfile p) async {
    final r = await ReminderService.i.sendTest(p);
    if (!mounted) return;
    switch (r) {
      case TestSendResult.sent:
        showSnack(context, 'Đã gửi một lời nhắc thử. Kéo thanh thông báo xuống để xem nhé.');
      case TestSendResult.denied:
        showSnack(context, 'Hãy cho phép “Học Giáo Lý” gửi thông báo trong Cài đặt của điện thoại.');
      case TestSendResult.unsupported:
        final sample = sampleReminder(p, messages: Content.i.daily.reminders);
        await showAppSheet<void>(
          context,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Lời nhắc sẽ trông như sau', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Máy này không hiện thông báo (chỉ chạy trên điện thoại).', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            _NotificationMock(title: sample.title, body: sample.body),
            const SizedBox(height: 16),
            Builder(builder: (ctx) => BigButton('Đóng', onPressed: () => Navigator.pop(ctx))),
          ]),
        );
    }
  }

  String _audience(ChildProfile p) => switch (p.ageGroup) {
        AgeGroup.chienCon =>
          'Lời nhắc của ${p.name} gửi tới máy của bố mẹ, ví dụ: “Đến giờ cả nhà cùng bé ${p.name} đọc kinh tối”.',
        AgeGroup.chungNhan => 'Lời nhắc gửi tới ${p.name}, bố mẹ chỉnh giờ. Giọng vui, mỗi lần một câu khác nhau.',
        AgeGroup.monDe => 'Bạn trẻ tự đặt lời nhắc. Lời nhắc im lặng (không chuông), giọng tôn trọng, ẩn nội dung trên màn hình khoá.',
      };

  String _specialSummary(ChildProfile p) {
    final parts = <String>[
      if ((p.baptismDate ?? '').isNotEmpty) 'Rửa Tội',
      if ((p.patronFeast ?? '').isNotEmpty) 'bổn mạng',
      if ((p.birthday ?? '').isNotEmpty) 'sinh nhật',
      if ((p.sacramentDate ?? '').isNotEmpty) 'đếm ngược ${p.ageGroup.sacramentGoal}',
    ];
    if (parts.isEmpty) return 'Chưa nhập ngày nào — thêm trong Khu phụ huynh › hồ sơ của con.';
    return 'Đã có: ${parts.join(', ')}. Nhắc 30 · 7 · 1 ngày trước bí tích.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final p = _profile;
        if (p == null) {
          return const AppPage(title: 'Lời nhắc', children: [EmptyHint(emoji: '🔔', text: 'Chưa có hồ sơ nào.')]);
        }
        final s = p.reminders;
        final t = Theme.of(context).textTheme;
        final profiles = AppState.i.profiles;

        return AppPage(
          title: 'Lời nhắc thánh thiện',
          bottom: BigButton('Gửi thử một lời nhắc', emoji: '📨', outlined: true, onPressed: () => _sendTest(p)),
          children: [
            if (profiles.length > 1) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final x in profiles)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        avatar: Text(x.avatar, style: const TextStyle(fontSize: 18)),
                        label: Text(x.name.isEmpty ? '(chưa đặt tên)' : x.name),
                        selected: x.id == p.id,
                        onSelected: (_) => setState(() => _selectedId = x.id),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 12),
            ],
            InfoNote(emoji: p.ageGroup.emoji, text: _audience(p)),
            const SizedBox(height: 12),
            SettingsCard(children: [
              SettingsSwitch(
                emoji: '🔔',
                title: 'Bật lời nhắc cho ${p.name.isEmpty ? 'hồ sơ này' : p.name}',
                subtitle: s.enabled ? 'Tối đa ${s.maxPerDay} lời nhắc mỗi ngày' : 'Đang tắt — không có thông báo nào',
                value: s.enabled,
                onChanged: (v) => _update(p, (s) => s.enabled = v),
              ),
            ]),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: !s.enabled
                  ? const SizedBox(width: double.infinity)
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      // ── #85 thói quen
                      const SectionTitle('Gắn vào thói quen', emoji: '🪥'),
                      Text('Lời nhắc hiện ngay sau một việc con vẫn làm mỗi ngày — dễ nhớ hơn nhắc theo giờ cố định.',
                          style: t.bodyMedium),
                      const SizedBox(height: 10),
                      if (s.habits.isEmpty)
                        const InfoNote(emoji: '🌱', text: 'Chưa có lời nhắc thói quen nào.'),
                      for (final h in s.habits) ...[
                        _HabitCard(
                          habit: h,
                          settings: s,
                          onToggle: (v) => _update(p, (_) => h.enabled = v),
                          onTime: () => _editTime(p, h),
                          onRename: () => _rename(p, h),
                          onDelete: () => _remove(p, h),
                        ),
                        const SizedBox(height: 10),
                      ],
                      BigButton('Thêm thói quen', emoji: '➕', outlined: true, onPressed: () => _addHabit(p)),
                      if (!s.habits.any((h) => h.kind == 'family')) ...[
                        const SizedBox(height: 10),
                        TapCard(
                          key: const ValueKey('reminder-family-template'),
                          emoji: '🏠',
                          title: 'Kinh gia đình 20:30',
                          subtitle: 'Mẫu có sẵn: cả nhà cùng đọc kinh tối — chạm thông báo mở Giờ kinh gia đình.',
                          compact: true,
                          onTap: () => _addFamilyPrayer(p),
                          trailing: const Icon(Icons.add_circle_outline_rounded),
                        ),
                      ],

                      // ── #86 chuông
                      const SectionTitle('Chuông cầu nguyện', emoji: '⛪'),
                      SettingsCard(children: [
                        SettingsSwitch(
                          emoji: '🔔',
                          title: 'Kinh Truyền Tin',
                          subtitle: '6:00 · 12:00 · 18:00. Chuông trùng giờ học hoặc giờ yên lặng sẽ được bỏ qua.',
                          value: s.angelus,
                          onChanged: (v) => _update(p, (s) => s.angelus = v),
                        ),
                        SettingsSwitch(
                          emoji: '❤️',
                          title: 'Giờ Lòng Thương Xót',
                          subtitle: '15:00. Ngày đi học thường được bỏ qua.',
                          value: s.mercyHour,
                          onChanged: (v) => _update(p, (s) => s.mercyHour = v),
                        ),
                      ]),

                      // ── #88, #89 dịp đặc biệt
                      const SectionTitle('Dịp đặc biệt', emoji: '🎉'),
                      SettingsCard(children: [
                        SettingsSwitch(
                          emoji: '⛪',
                          title: 'Chuẩn bị lễ Chúa Nhật',
                          subtitle: 'Tối thứ Bảy: đọc trước Tin Mừng ngày mai',
                          value: s.sundayPrep,
                          onChanged: (v) => _update(p, (s) => s.sundayPrep = v),
                        ),
                        SettingsSwitch(
                          emoji: '🎂',
                          title: 'Ngày đặc biệt của con',
                          subtitle: _specialSummary(p),
                          value: s.specialDays,
                          onChanged: (v) => _update(p, (s) => s.specialDays = v),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Text('Dịp đặc biệt thay nội dung lời nhắc thường ngày, không làm tăng số thông báo.',
                          style: t.bodyMedium),

                      // ── #38, #41–#45, #87 theo giáo xứ & mùa phụng vụ
                      const SectionTitle('Giáo xứ & mùa phụng vụ', emoji: '⛪'),
                      if ((p.classCode ?? '').isEmpty) ...[
                        const InfoNote(
                          emoji: '🔗',
                          text: 'Liên kết lớp giáo lý (Khu phụ huynh › hồ sơ của con) để nhận giờ lễ và lịch học của giáo xứ. '
                              'Lễ buộc, mùa phụng vụ và kinh trước giờ học vẫn dùng được khi chưa liên kết.',
                        ),
                        const SizedBox(height: 10),
                      ],
                      SettingsCard(children: [
                        SettingsSwitch(
                          key: const ValueKey('rs-massTimes'),
                          emoji: '🕰️',
                          title: 'Giờ lễ của giáo xứ',
                          subtitle: 'Ghép giờ lễ vào lời nhắc “Mai là Chúa Nhật” và lễ buộc. Không nhắc trong giờ lễ thiếu nhi.',
                          value: s.massTimes,
                          onChanged: (v) => _update(p, (s) => s.massTimes = v),
                        ),
                        SettingsSwitch(
                          key: const ValueKey('rs-classPrep'),
                          emoji: '🎒',
                          title: 'Học bài giáo lý',
                          subtitle: 'Tối trước buổi học: “Mai con học Bài…” kèm 2 câu ôn nhanh. Chạm để mở phần ôn.',
                          value: s.classPrep,
                          onChanged: (v) => _update(p, (s) => s.classPrep = v),
                        ),
                        SettingsSwitch(
                          key: const ValueKey('rs-holyDays'),
                          emoji: '✨',
                          title: 'Lễ trọng, lễ buộc',
                          subtitle: 'Tối hôm trước và sáng ngày lễ buộc (Giáng Sinh, Đức Mẹ Lên Trời, Các Thánh…).',
                          value: s.holyDays,
                          onChanged: (v) => _update(p, (s) => s.holyDays = v),
                        ),
                        SettingsSwitch(
                          key: const ValueKey('rs-seasonal'),
                          emoji: '🕯️',
                          title: 'Mùa phụng vụ',
                          subtitle: 'Thứ Tư Lễ Tro, Thứ Sáu Tuần Thánh, thắp nến mỗi Chúa Nhật Mùa Vọng.',
                          value: s.seasonal,
                          onChanged: (v) => _update(p, (s) => s.seasonal = v),
                        ),
                        SettingsSwitch(
                          key: const ValueKey('rs-schoolPrayer'),
                          emoji: '✏️',
                          title: 'Kinh trước giờ học',
                          subtitle: 'Sáng ngày đi học (khi đang bật “Tránh giờ học”), dùng khe nhắc buổi sáng.',
                          value: s.schoolPrayer,
                          onChanged: (v) => _update(p, (s) => s.schoolPrayer = v),
                        ),
                      ]),

                      // ── Giữ bình an
                      const SectionTitle('Giữ bình an', emoji: '🌙'),
                      SettingsCard(children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Text('🌙  Giờ yên lặng', style: t.titleMedium),
                            const SizedBox(height: 4),
                            Text('Không gửi lời nhắc trong khoảng này.', style: t.bodyMedium),
                            const SizedBox(height: 10),
                            Row(children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _pickQuiet(p, start: true),
                                  child: Text('Từ ${hhmm(s.quietStartHour, 0)}'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _pickQuiet(p, start: false),
                                  child: Text('Đến ${hhmm(s.quietEndHour, 0)}'),
                                ),
                              ),
                            ]),
                          ]),
                        ),
                        SettingsSwitch(
                          emoji: '🏫',
                          title: 'Tránh giờ học',
                          subtitle: 'Thứ 2–6, 7:00–16:00. Tắt khi nghỉ hè, nghỉ Tết.',
                          value: s.avoidSchoolHours,
                          onChanged: (v) => _update(p, (s) => s.avoidSchoolHours = v),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Text('📮  Tối đa mỗi ngày', style: t.titleMedium),
                            const SizedBox(height: 10),
                            SegmentedButton<int>(
                              showSelectedIcon: false,
                              style: SegmentedButton.styleFrom(minimumSize: const Size(0, 48)),
                              segments: const [
                                ButtonSegment(value: 1, label: Text('1')),
                                ButtonSegment(value: 2, label: Text('2')),
                                ButtonSegment(value: 3, label: Text('3')),
                              ],
                              selected: {s.maxPerDay.clamp(1, 3)},
                              onSelectionChanged: (v) => _update(p, (s) => s.maxPerDay = v.first),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.maxPerDay >= 3
                                  ? 'Lưu ý: nhắc ít mà đúng lúc thường hiệu quả hơn. Mặc định là 2.'
                                  : 'Ưu tiên ngày đặc biệt, rồi đến lời nhắc thói quen, sau cùng là chuông.',
                              style: t.bodyMedium,
                            ),
                          ]),
                        ),
                      ]),

                      // ── Xem trước
                      const SectionTitle('Lịch 7 ngày tới', emoji: '🗓️'),
                      _PreviewList(profile: p),
                    ]),
            ),
            if (p.ageGroup == AgeGroup.monDe && widget.profileId == null) ...[
              const SizedBox(height: 16),
              SettingsCard(children: [
                SettingsTile(
                  emoji: '🔒',
                  title: 'Quyền riêng tư của bạn',
                  value: p.shareActivityWithParent ? 'Đang cho bố mẹ thấy “có làm hay không”' : 'Không chia sẻ với bố mẹ',
                  onTap: () => pushPage(context, TeenPrivacyScreen(profileId: p.id)),
                ),
              ]),
            ],
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

class _HabitCard extends StatelessWidget {
  final HabitReminder habit;
  final ReminderSettings settings;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTime;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  const _HabitCard({
    required this.habit,
    required this.settings,
    required this.onToggle,
    required this.onTime,
    required this.onRename,
    required this.onDelete,
  });

  String? _warning() {
    // Kiểm tra trên một ngày đi học mẫu (Thứ Hai).
    final sample = DateTime(2026, 10, 12, habit.hour, habit.minute);
    if (isAllowedTime(settings, sample)) return null;
    final adjusted = adjustReminderTime(settings, sample, flexible: true);
    final at = adjusted == null ? null : hhmm(adjusted.hour, adjusted.minute);
    if (isQuietTime(settings, sample)) {
      return at == null ? 'Rơi vào giờ yên lặng nên sẽ không gửi.' : 'Rơi vào giờ yên lặng, sẽ gửi lúc $at.';
    }
    return at == null
        ? 'Trùng giờ học: ngày đi học sẽ không gửi (cuối tuần vẫn gửi).'
        : 'Trùng giờ học: ngày đi học sẽ gửi lúc $at.';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final warn = _warning();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SettingsCard(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(habit.hour < 12 ? '🌅' : '🌙', style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: onRename,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(habit.label.isEmpty ? '(chưa đặt tên)' : habit.label, style: t.titleMedium),
                ),
              ),
            ),
            Switch(value: habit.enabled, onChanged: onToggle),
          ]),
          Row(children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 14)),
              onPressed: onTime,
              icon: const Icon(Icons.schedule_rounded, size: 20),
              label: Text(hhmm(habit.hour, habit.minute)),
            ),
            const Spacer(),
            IconButton(tooltip: 'Đổi tên', icon: const Icon(Icons.edit_outlined), onPressed: onRename),
            IconButton(tooltip: 'Xoá', icon: const Icon(Icons.delete_outline_rounded), onPressed: onDelete),
          ]),
          if (warn != null && habit.enabled)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 12, bottom: 4),
              child: Text('⚠️ $warn', style: t.bodyMedium?.copyWith(color: dark ? Colors.amber.shade200 : const Color(0xFF8A5A00))),
            ),
        ]),
      ),
    ]);
  }
}

/// Bảng thêm thói quen: chọn gợi ý hoặc tự gõ, rồi chọn giờ.
class _HabitEditor extends StatefulWidget {
  final Future<TimeOfDay?> Function(int h, int m, {String? help}) pickTime;
  const _HabitEditor({required this.pickTime});
  @override
  State<_HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends State<_HabitEditor> {
  final _ctrl = TextEditingController();
  int _h = 19;
  int _m = 45;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _done() {
    final label = _ctrl.text.trim();
    if (label.isEmpty) return;
    Navigator.pop(
      context,
      HabitReminder(
        id: 'h${DateTime.now().microsecondsSinceEpoch}',
        label: label,
        hour: _h,
        minute: _m,
        kind: _h < 12 ? 'morning' : 'evening',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Thêm lời nhắc thói quen', style: t.titleLarge),
      const SizedBox(height: 6),
      Text('Chọn một việc con vẫn làm mỗi ngày:', style: t.bodyMedium),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final (label, h, m) in _habitSuggestions)
          ActionChip(
            label: Text(label),
            onPressed: () => setState(() {
              _ctrl.text = label;
              _h = h;
              _m = m;
            }),
          ),
      ]),
      const SizedBox(height: 12),
      TextField(
        controller: _ctrl,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Tên thói quen', hintText: 'Ví dụ: Sau khi đánh răng buổi tối'),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      BigButton('Giờ nhắc: ${hhmm(_h, _m)}', emoji: '🕗', outlined: true, onPressed: () async {
        final r = await widget.pickTime(_h, _m, help: 'Giờ thường làm việc này');
        if (r != null && mounted) {
          setState(() {
            _h = r.hour;
            _m = r.minute;
          });
        }
      }),
      const SizedBox(height: 10),
      BigButton('Thêm', emoji: '✅', onPressed: _ctrl.text.trim().isEmpty ? null : _done),
    ]);
  }
}

class _PreviewList extends StatelessWidget {
  final ChildProfile profile;
  const _PreviewList({required this.profile});

  static const _wd = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final now = DateTime.now();
    final plan = planReminders(
      profiles: [profile],
      now: now,
      messages: Content.i.daily.reminders,
      saintName: (id) => Content.i.saint(id)?.name,
      parish: ReminderService.parishFor([profile], now),
    );
    if (plan.isEmpty) {
      return const InfoNote(emoji: '🍃', text: 'Không có lời nhắc nào trong 7 ngày tới.');
    }
    final today = dateOnly(now);
    String day(DateTime d) {
      final diff = dateOnly(d).difference(today).inDays;
      if (diff == 0) return 'Hôm nay';
      if (diff == 1) return 'Ngày mai';
      return '${_wd[d.weekday - 1]} ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
    }

    final shown = plan.take(10).toList();
    return SettingsCard(children: [
      for (final r in shown)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.kind.emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${day(r.when)} · ${hhmm(r.when.hour, r.when.minute)}', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(r.title, style: t.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      if (plan.length > shown.length)
        Padding(
          padding: const EdgeInsets.all(14),
          child: Text('… và ${plan.length - shown.length} lời nhắc khác', style: t.bodyMedium),
        ),
    ]);
  }
}

/// Mô phỏng thông báo khi máy không hỗ trợ (web, máy tính).
class _NotificationMock extends StatelessWidget {
  final String title;
  final String body;
  const _NotificationMock({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2A2438) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.grape, borderRadius: BorderRadius.circular(10)),
          child: const Text('✝', style: TextStyle(color: Colors.white, fontSize: 18)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Học Giáo Lý · bây giờ', style: t.labelSmall),
            const SizedBox(height: 2),
            Text(title, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(body, style: t.bodyMedium),
          ]),
        ),
      ]),
    );
  }
}
