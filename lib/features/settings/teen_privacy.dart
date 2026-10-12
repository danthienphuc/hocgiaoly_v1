import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/profile.dart';
import '../../ui/widgets.dart';
import 'settings_widgets.dart';

/// Quyền riêng tư của bạn trẻ 🔥 (idea/08 §5.5): chính bạn trẻ chọn có cho bố mẹ thấy
/// "có làm hay không". Không có mức nào cho phép xem nội dung. Đổi mức không báo cho phụ huynh.
class TeenPrivacyScreen extends StatelessWidget {
  final String? profileId;
  const TeenPrivacyScreen({super.key, this.profileId});

  ChildProfile? get _profile {
    final id = profileId ?? AppState.i.active?.id;
    for (final p in AppState.i.profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final p = _profile;
        if (p == null) {
          return const AppPage(title: 'Quyền riêng tư', children: [EmptyHint(emoji: '🔒', text: 'Chưa có hồ sơ.')]);
        }
        Widget bullet(String emoji, String s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 30, child: Text(emoji, style: const TextStyle(fontSize: 18))),
                Expanded(child: Text(s, style: t.bodyLarge)),
              ]),
            );
        return AppPage(
          title: 'Quyền riêng tư của bạn',
          children: [
            Text(
              'Nhật ký và xét mình của bạn là chuyện giữa bạn với Chúa. Bố mẹ không xem được, kể cả khi biết '
              'mã PIN của khu phụ huynh. Nếu muốn, bạn có thể cho bố mẹ thấy bạn có cầu nguyện hay không. '
              'Chỉ vậy thôi, và bạn đổi ý lúc nào cũng được.',
              style: t.bodyLarge,
            ),
            const SizedBox(height: 16),
            SettingsCard(children: [
              SettingsSwitch(
                emoji: '🤝',
                title: 'Cho bố mẹ thấy mình có cầu nguyện hay không',
                subtitle: 'Chỉ số ngày, không bao giờ có nội dung',
                value: p.shareActivityWithParent,
                onChanged: (v) {
                  p.shareActivityWithParent = v;
                  AppState.i.updateProfile(p);
                },
              ),
            ]),
            const SectionTitle('Nếu bạn bật, bố mẹ thấy', emoji: '👀'),
            bullet('🙏', 'Số ngày bạn cầu nguyện trong tuần (vd. 5/7 ngày).'),
            bullet('⛪', 'Bạn có ghi nhận đi lễ hay không.'),
            const SectionTitle('Bố mẹ không bao giờ thấy', emoji: '🔒'),
            bullet('📔', 'Nội dung nhật ký, lọ biết ơn.'),
            bullet('🕯️', 'Xét mình (không được lưu lại).'),
            bullet('💌', 'Ý cầu nguyện của bạn.'),
            const SizedBox(height: 8),
            const InfoNote(emoji: '🤫', text: 'Đổi lựa chọn không gửi thông báo nào cho bố mẹ.'),
          ],
        );
      },
    );
  }
}
