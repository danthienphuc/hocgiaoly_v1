// Mục trong khu phụ huynh (đã qua PIN): "Lớp giáo lý của các con" (Hooks.parentSections) và mục "Lớp giáo lý"
// trong hồ sơ một con (Hooks.childDetail): liên kết (#48), "Lớp của con" (#37), góp hoa ẩn danh (#99),
// gợi ý ngày bí tích (#44); "Cập nhật nội dung" (#49).
import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/ota/content_updater.dart';
import '../../core/profile.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../settings/settings_widgets.dart';
import 'class_basket.dart';
import 'content_update_screen.dart';
import 'family_common.dart';
import 'link_class.dart';
import 'my_class.dart';

String linkSubtitle(ChildProfile p) {
  if (!isLinked(p)) return 'Chưa liên kết — quét phiếu liên kết của lớp';
  final v = viewOf(p);
  if (v == null) return 'Lớp ${ClassCode.parse(p.classCode)?.lop ?? ''} · chưa tải dữ liệu';
  final at = v.fetchedAt;
  return '${v.classInfo.ten.isEmpty ? 'Lớp ${v.classInfo.ma}' : v.classInfo.ten}${at == null ? '' : ' · cập nhật ${hm(at)} ${dm(at)}'}';
}

class FamilyParentSection extends StatelessWidget {
  const FamilyParentSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Sync.i.links, ContentUpdater.i, AppState.i]),
      builder: (context, _) {
        final profiles = AppState.i.profiles;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (profiles.isNotEmpty) ...[
            const SectionTitle('Lớp giáo lý của các con', emoji: '🏫'),
            for (final p in profiles) ...[
              TapCard(
                key: ValueKey('parent-class-${p.id}'),
                emoji: isLinked(p) ? '🏫' : '🔗',
                color: p.ageGroup.seed,
                title: p.name.isEmpty ? '(chưa đặt tên)' : p.name,
                subtitle: linkSubtitle(p),
                compact: true,
                onTap: () =>
                    pushPage(context, isLinked(p) ? MyClassScreen(profileId: p.id) : LinkClassScreen(profileId: p.id)),
              ),
              const SizedBox(height: 10),
            ],
            const InfoNote(
              emoji: '🔒',
              text:
                  'Liên kết chỉ tải dữ liệu lớp về máy. Điểm và buổi vắng chỉ hiện ở đây, không hiện trên giao diện của con.',
            ),
          ],
          const SectionTitle('Cập nhật nội dung', emoji: '📦'),
          SettingsCard(children: [
            SettingsTile(
              key: const ValueKey('parent-ota'),
              emoji: '🔄',
              title: 'Bài học, kinh, câu nhắc mới',
              value: otaSummary(ContentUpdater.i),
              onTap: () => pushPage(context, const ContentUpdateScreen()),
            ),
          ]),
        ]);
      },
    );
  }
}

class ChildClassSection extends StatelessWidget {
  final String profileId;
  const ChildClassSection({super.key, required this.profileId});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Sync.i.links, AppState.i]),
      builder: (context, _) {
        final p = profileById(profileId);
        if (p == null) return const SizedBox.shrink();
        final v = viewOf(p);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SectionTitle('Lớp giáo lý', emoji: '🏫'),
          if (!isLinked(p))
            TapCard(
              key: const ValueKey('child-link-class'),
              emoji: '🔗',
              title: 'Liên kết lớp giáo lý',
              subtitle: 'Quét QR trên phiếu liên kết hoặc nhập mã',
              color: AppColors.sky,
              compact: true,
              onTap: () => pushPage(context, LinkClassScreen(profileId: p.id)),
            )
          else ...[
            TapCard(
              key: const ValueKey('child-my-class'),
              emoji: '🏫',
              title: 'Lớp của ${p.name.isEmpty ? 'con' : p.name}',
              subtitle: 'Điểm danh, Thánh lễ, điểm · ${linkSubtitle(p)}',
              color: AppColors.sky,
              compact: true,
              onTap: () => pushPage(context, MyClassScreen(profileId: p.id)),
            ),
            const SizedBox(height: 10),
            SettingsCard(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              BasketConsentSwitch(profile: p),
            ]),
            if (v != null) SacramentSuggestionCard(profile: p, view: v),
            const SizedBox(height: 10),
            TapCard(
              emoji: '🔗',
              title: 'Quản lý liên kết',
              subtitle: 'Lời nhắc của giáo xứ, huỷ liên kết',
              compact: true,
              onTap: () => pushPage(context, LinkClassScreen(profileId: p.id)),
            ),
          ],
        ]);
      },
    );
  }
}
