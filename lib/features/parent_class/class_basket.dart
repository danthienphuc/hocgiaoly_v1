// #99 Giỏ hoa của lớp (Hooks.classBasketPanel, trong màn Giỏ Hoa Thiêng của con):
// chỉ hiện TỔNG của cả lớp khi máy chủ cho hiện (≥ 5 gia đình góp trong 4 tuần) — không bao giờ hiện theo từng em,
// không xếp hạng, không so sánh lớp. Góp hoa là ẩn danh và CHỈ khi phụ huynh đồng ý (qua mã PIN phụ huynh).
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/profile.dart';
import '../../core/sync/sync.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'basket_reporter.dart';
import 'family_common.dart';

/// Giỏ lớp có được hiện không: máy chủ báo `hien` VÀ đủ ≥ 5 người góp (giữ ẩn danh).
bool basketVisible(BasketSummary b) => b.hien && b.nguoiGop4Tuan >= 5;

String groupThousands(int n) {
  final s = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write('.');
    out.write(s[i]);
  }
  return out.toString();
}

class ClassBasketPanel extends StatelessWidget {
  const ClassBasketPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Sync.i.links, AppState.i]),
      builder: (context, _) {
        final p = AppState.i.active;
        final t = Theme.of(context).textTheme;
        final v = viewOf(p);
        if (p == null || !isLinked(p) || v == null) {
          return FamilyPanel(
            key: const ValueKey('class-basket-unlinked'),
            color: AppColors.gold,
            child: Row(children: [
              const Text('🏫', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Giỏ hoa của lớp: khi bố mẹ liên kết lớp giáo lý (Khu phụ huynh), cả lớp góp chung một giỏ — '
                  'chỉ cộng dồn, không so sánh ai.',
                  style: t.bodyMedium,
                ),
              ),
            ]),
          );
        }
        final b = v.snap.gioHoa;
        final show = basketVisible(b);
        final off = familyMotionOff(context);
        return FamilyPanel(
          key: const ValueKey('class-basket'),
          color: AppColors.gold,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              if (off)
                const SizedBox(
                    width: 44, child: Text('🧺', textAlign: TextAlign.center, style: TextStyle(fontSize: 30)))
              else
                AnimatedAsset('bloom',
                    width: 44,
                    height: 44,
                    repeat: false,
                    fallback: const Text('🧺', style: TextStyle(fontSize: 30))
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .moveY(begin: 0, end: -3, duration: 1200.ms, curve: Curves.easeInOut)),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Giỏ hoa lớp ${v.classInfo.ten.isEmpty ? v.classInfo.ma : v.classInfo.ten}',
                    style: t.titleMedium),
              ),
            ]),
            const SizedBox(height: 10),
            if (show) ...[
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: off ? b.tong.toDouble() : 0, end: b.tong.toDouble()),
                  duration: off ? Duration.zero : const Duration(milliseconds: 1200),
                  curve: Curves.easeOutCubic,
                  builder: (context, x, _) => Text('${groupThousands(x.round())} bông',
                      key: const ValueKey('class-basket-total'), style: t.headlineSmall),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 6, children: [
                for (final k in FlowerKind.values)
                  if ((b.theoLoai[k.name] ?? 0) > 0)
                    Semantics(
                      label: '${k.label}: ${b.theoLoai[k.name]}',
                      excludeSemantics: true,
                      child: Text('${k.emoji} ${groupThousands(b.theoLoai[k.name]!)}', style: t.labelLarge),
                    ),
              ]),
              const SizedBox(height: 8),
              Text('Cả lớp cùng dâng lên Chúa — không ai hơn ai.',
                  textAlign: TextAlign.center, style: softText(context)),
            ] else
              Text(
                'Giỏ hoa của lớp sẽ hiện khi có ít nhất 5 gia đình cùng góp. Mỗi bông hoa vẫn đang được dâng lên Chúa.',
                key: const ValueKey('class-basket-hidden'),
                style: t.bodyMedium,
              ),
            const SizedBox(height: 8),
            BasketConsentSwitch(profile: p, askPin: true),
          ]),
        );
      },
    );
  }
}

/// Phụ huynh đồng ý góp số hoa (ẩn danh) của con vào giỏ lớp. [askPin] = true khi hiện trong giao diện của trẻ.
class BasketConsentSwitch extends StatelessWidget {
  final ChildProfile profile;
  final bool askPin;
  const BasketConsentSwitch({super.key, required this.profile, this.askPin = false});

  Future<void> _toggle(BuildContext context, bool on) async {
    if (askPin && !await askParentPin(context, reason: 'Phụ huynh đồng ý góp hoa ẩn danh')) {
      return;
    }
    await BasketReporter.i.setConsent(profile, on);
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
        content: Text(
            on ? 'Mỗi tuần app gửi số hoa theo loại — không kèm tên hay mã của con.' : 'Đã tắt góp hoa vào giỏ lớp.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = profile.ageGroup;
    // Material riêng: khung giỏ hoa có nền màu (ListTile cần Material để hiện hiệu ứng chạm).
    return Material(
      type: MaterialType.transparency,
      child: SwitchListTile(
        key: const ValueKey('class-basket-consent'),
        contentPadding: EdgeInsets.zero,
        value: profile.classFlowers,
        onChanged: (v) => _toggle(context, v),
        title: Text(
            g == AgeGroup.monDe ? 'Góp hoa vào giỏ lớp' : 'Góp hoa của ${profile.name.isEmpty ? 'con' : profile.name}',
            style: Theme.of(context).textTheme.titleSmall),
        subtitle: Text('Ẩn danh, mỗi tuần một lần · phụ huynh đồng ý', style: softText(context)),
      ),
    );
  }
}
