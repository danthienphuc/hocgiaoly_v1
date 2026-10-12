import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../ui/widgets.dart';
import '../settings/reminder_settings.dart';
import '../settings/settings_widgets.dart';
import 'about.dart';
import 'backup.dart';
import 'child_detail.dart';
import 'profile_form.dart';
import '../../core/hooks.dart';

/// Khu phụ huynh (#108) — mở qua `askParentPin`.
///
/// Ưu tiên rõ ràng hơn hiệu ứng: chỉ có chuyển cảnh nhẹ khi danh sách xuất hiện.
class ParentAreaScreen extends StatelessWidget {
  const ParentAreaScreen({super.key});

  Future<void> _setPin(BuildContext context) async {
    final first = await showAppSheet<String>(
      context,
      child: PinPad(
        title: AppState.i.hasParentPin ? 'Mã PIN mới' : 'Đặt mã PIN phụ huynh',
        subtitle: '4 chữ số — để các con không tự đổi cài đặt',
        check: (_) => true,
      ),
    );
    if (first == null || !context.mounted) return;
    final second = await showAppSheet<String>(
      context,
      child: PinPad(title: 'Nhập lại mã PIN', subtitle: 'Nhập lại đúng 4 chữ số vừa chọn', check: (p) => p == first),
    );
    if (second == null || !context.mounted) return;
    AppState.i.setParentPin(second);
    showSnack(context, 'Đã lưu mã PIN phụ huynh.');
  }

  Future<void> _removePin(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Xoá mã PIN?',
      message: 'Khu phụ huynh sẽ mở được mà không cần mã. Các con có thể tự đổi cài đặt và hồ sơ.',
      confirm: 'Xoá mã PIN',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    AppState.i.setParentPin(null);
    showSnack(context, 'Đã xoá mã PIN.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final active = s.active;
        final children = <Widget>[
          const InfoNote(
            emoji: '🔒',
            text: 'Mọi dữ liệu của các con chỉ nằm trong máy này. App không thu thập dữ liệu, không quảng cáo.',
          ),

          // ── Hồ sơ các con
          SectionTitle('Hồ sơ các con', emoji: '👨‍👩‍👧', trailing: Text('${s.profiles.length}')),
          if (s.profiles.isEmpty)
            const EmptyHint(emoji: '🌱', text: 'Chưa có hồ sơ nào. Thêm hồ sơ đầu tiên cho con nhé.'),
          for (final p in s.profiles) ...[
            TapCard(
              emoji: p.avatar,
              color: p.ageGroup.seed,
              title: p.displayName.isEmpty ? '(chưa đặt tên)' : p.displayName,
              subtitle: '${p.ageGroup.emoji} ${p.ageGroup.label} · ${levelShort(p)} · ${programLabel(p.program)}'
                  '${p.id == active?.id ? '\nĐang dùng' : ''}',
              onTap: () => pushPage(context, ChildDetailScreen(profileId: p.id)),
            ),
            const SizedBox(height: 10),
          ],
          BigButton('Thêm hồ sơ', emoji: '➕', outlined: true, onPressed: () => pushPage(context, const ProfileFormScreen())),
          ...Hooks.build(Hooks.parentSections, context),

          // ── Lời nhắc
          const SectionTitle('Lời nhắc thánh thiện', emoji: '🔔'),
          SettingsCard(children: [
            SettingsTile(
              emoji: '🔔',
              title: 'Giờ nhắc của từng con',
              value: 'Gắn vào thói quen, giờ yên lặng, chuông Truyền Tin, ngày đặc biệt',
              onTap: s.profiles.isEmpty ? null : () => pushPage(context, const ReminderSettingsScreen()),
            ),
          ]),

          // ── Mã PIN
          const SectionTitle('Mã PIN phụ huynh', emoji: '🔑'),
          SettingsCard(children: [
            SettingsTile(
              emoji: '🔢',
              title: s.hasParentPin ? 'Đổi mã PIN' : 'Đặt mã PIN',
              value: s.hasParentPin ? 'Đang bật' : 'Chưa đặt — ai cũng mở được khu phụ huynh',
              onTap: () => _setPin(context),
            ),
            if (s.hasParentPin) SettingsTile(emoji: '🗑️', title: 'Xoá mã PIN', onTap: () => _removePin(context)),
          ]),

          // ── Cài đặt chung
          const SectionTitle('Cài đặt chung', emoji: '⚙️'),
          SettingsCard(children: [
            SettingsSwitch(
              emoji: '🌀',
              title: 'Giảm chuyển động',
              subtitle: 'Ít hiệu ứng, dịu mắt hơn',
              value: s.reduceMotion,
              onChanged: s.setReduceMotion,
            ),
            SettingsSwitch(
              emoji: '🔊',
              title: 'Âm thanh',
              subtitle: 'Tiếng chuông, hiệu ứng khi hoàn thành',
              value: s.soundOn,
              onChanged: s.setSoundOn,
            ),
          ]),
          const SizedBox(height: 8),
          Text('Cỡ chữ và mục tiêu tuần chỉnh riêng trong hồ sơ của từng con.', style: Theme.of(context).textTheme.bodyMedium),

          // ── Sao lưu
          const SectionTitle('Sao lưu & khôi phục', emoji: '💾'),
          SettingsCard(children: [
            SettingsTile(
              emoji: '📋',
              title: 'Sao chép bản sao lưu',
              value: 'Xuất toàn bộ dữ liệu thành một đoạn văn bản để tự cất giữ',
              onTap: () => copyBackupToClipboard(context),
            ),
            SettingsTile(
              emoji: '♻️',
              title: 'Khôi phục',
              value: 'Dán bản sao lưu đã cất giữ',
              onTap: () => showRestoreSheet(context),
            ),
          ]),

          // ── Giới thiệu
          const SectionTitle('Giới thiệu', emoji: 'ℹ️'),
          SettingsCard(children: [
            SettingsTile(
              emoji: '✝️',
              title: 'Về Học Giáo Lý',
              value: 'Nguồn nội dung, quyền riêng tư',
              onTap: () => pushPage(context, const AboutScreen()),
            ),
          ]),
          const SizedBox(height: 16),
        ];
        return AppPage(
          title: 'Khu phụ huynh',
          children: s.reduceMotion ? children : staggered(children, stepMs: 20),
        );
      },
    );
  }
}
