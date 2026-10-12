import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/profile.dart';
import '../../ui/theme.dart';

/// Tắt hoạt cảnh khi máy bật "giảm chuyển động" hoặc phụ huynh tắt trong cài đặt.
bool motionOff(BuildContext context) => MediaQuery.of(context).disableAnimations || AppState.i.reduceMotion;

/// "2026-10-12" → "12/10/2026".
String vnDate(String ymdStr) {
  try {
    final d = parseYmd(ymdStr);
    return '${d.day}/${d.month}/${d.year}';
  } catch (_) {
    return ymdStr;
  }
}

String dayMonth(DateTime d) => '${d.day}/${d.month}';

/// Ngày lễ dạng "MM-DD" → lần gần nhất từ [from] trở đi (kể cả hôm nay).
DateTime? nextOccurrence(String mmddStr, DateTime from) {
  final m = RegExp(r'(\d{1,2})-(\d{1,2})$').firstMatch(mmddStr);
  if (m == null) return null;
  final month = int.parse(m.group(1)!), day = int.parse(m.group(2)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final base = dateOnly(from);
  var d = DateTime(base.year, month, day);
  if (d.isBefore(base)) d = DateTime(base.year + 1, month, day);
  return d;
}

/// Tìm một câu Lời Chúa nguyên văn trong thủ bản theo ký hiệu (vd. "Ga 15,5").
Verse? findVerse({required String ref, String? startsWith}) {
  String norm(String s) => s.replaceAll(RegExp(r'\s+'), '').toLowerCase();
  for (final (v, _) in Content.i.allVerses) {
    if (norm(v.ref) == norm(ref) && (startsWith == null || v.text.startsWith(startsWith))) return v;
  }
  return null;
}

/// Các hoa đang nằm trong giỏ (sau lần dâng gần nhất).
List<FlowerEvent> flowersInBasket() {
  final all = AppState.i.progress.flowers;
  final n = AppState.i.flowersInBasket;
  return n <= 0 ? const [] : all.sublist(all.length - n);
}

/// Thông báo khi nội dung chưa được soạn xong (saints.json, seasons.json…).
class ContentPending extends StatelessWidget {
  final String what;
  final String emoji;
  const ContentPending(this.what, {super.key, this.emoji = '✍️'});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final off = motionOff(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF221D30) : AppColors.cream,
        borderRadius: BorderRadius.circular(AppSpace.radiusSm),
      ),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 28))
            .animate(onPlay: (c) => off ? null : c.repeat(reverse: true))
            .rotate(begin: -.03, end: .03, duration: 900.ms),
        const SizedBox(width: 12),
        Expanded(
          child: Text('$what đang được soạn. Mình quay lại sau nhé!', style: Theme.of(context).textTheme.bodyLarge),
        ),
      ]),
    );
  }
}

/// Chip nhỏ có màu (vd. "Áo lễ: Xanh").
class ColorChip extends StatelessWidget {
  final String text;
  final Color color;
  final String? emoji;
  const ColorChip(this.text, {super.key, required this.color, this.emoji});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: color.withValues(alpha: .16), borderRadius: BorderRadius.circular(30)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (emoji != null) ...[Text(emoji!, style: const TextStyle(fontSize: 14)), const SizedBox(width: 4)],
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
        ]),
      );
}

/// Thẻ nền mềm có viền màu — khung chung cho các khối trong màn Vườn / Mùa.
class SoftPanel extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  const SoftPanel({super.key, required this.child, required this.color, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        color: dark ? Color.lerp(const Color(0xFF221D30), color, .12) : Color.lerp(Colors.white, color, .07),
        border: Border.all(color: color.withValues(alpha: .22)),
        boxShadow: dark ? null : [BoxShadow(color: color.withValues(alpha: .10), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: child,
    );
  }
}

/// Câu Lời Chúa ngắn trích nguyên văn (một dòng có ký hiệu).
class VerseLine extends StatelessWidget {
  final Verse? verse;
  final String fallbackRef;
  const VerseLine({super.key, required this.verse, required this.fallbackRef});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final v = verse;
    return Text.rich(
      TextSpan(children: [
        if (v != null) TextSpan(text: '“${v.text}” ', style: const TextStyle(fontFamily: scriptureFont, fontSize: 17)),
        TextSpan(
          text: '(${v?.ref ?? fallbackRef})',
          style: TextStyle(fontWeight: FontWeight.w700, color: dark ? Colors.white70 : AppColors.inkSoft),
        ),
      ]),
      style: Theme.of(context).textTheme.bodyLarge,
    );
  }
}
