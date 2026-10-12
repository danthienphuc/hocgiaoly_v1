// Các mảnh giao diện dùng chung cho phần Học / Kinh nguyện / Lớp học.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'learn_common.dart';

/// Người dẫn đường: Thiên Thần Nhỏ cho 🐑🕊️ (chỉ khích lệ, không bao giờ nói thay Chúa);
/// với 🔥 chỉ là một dòng gợi ý tối giản, không có nhân vật.
class GuideSays extends StatelessWidget {
  final String text;
  final double mascotSize;
  const GuideSays(this.text, {super.key, this.mascotSize = 64});

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    if (g.showMascot) {
      final says = AngelSays(text, mascotSize: g.isKid ? mascotSize + 8 : mascotSize);
      // 🐑: mọi đoạn chữ đều có nút đọc to.
      return (g.readAloudEverywhere
              ? Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: says),
                  const SizedBox(width: 6),
                  SpeakButton(text, size: 44),
                ])
              : says)
          .animate()
          .fadeIn(duration: motion(context, 400.ms))
          .slideX(begin: -.06, curve: Curves.easeOutCubic);
    }
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: scheme.primary, width: 3)),
        color: scheme.primary.withValues(alpha: .06),
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    ).animate().fadeIn(duration: motion(context, 400.ms));
  }
}

/// Chữ đọc được, kèm nút loa khi hồ sơ cần đọc to ở mọi đoạn (🐑) hoặc khi [speak] = true.
class ReadAloudText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final bool speak;
  final TextAlign align;
  const ReadAloudText(this.text, {super.key, this.style, this.speak = false, this.align = TextAlign.start});

  @override
  Widget build(BuildContext context) {
    final t = Text(text, style: style, textAlign: align);
    if (!(speak || AppState.i.group.readAloudEverywhere)) return t;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: t),
      const SizedBox(width: 8),
      SpeakButton(text, size: 44),
    ]);
  }
}

/// Chữ có tô đậm phần khớp với câu tìm (#16).
class HighlightText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle? style;
  final int? maxLines;
  const HighlightText(this.text, this.query, {super.key, this.style, this.maxLines});

  @override
  Widget build(BuildContext context) {
    final ranges = matchRanges(text, query);
    final base = style ?? Theme.of(context).textTheme.bodyMedium;
    if (ranges.isEmpty) return Text(text, style: base, maxLines: maxLines, overflow: TextOverflow.ellipsis);
    final hl = base?.copyWith(
      fontWeight: FontWeight.w800,
      backgroundColor: Theme.of(context).colorScheme.tertiary.withValues(alpha: .22),
    );
    final spans = <TextSpan>[];
    var at = 0;
    for (final (s, e) in ranges) {
      if (s < at) continue;
      if (s > at) spans.add(TextSpan(text: text.substring(at, s)));
      spans.add(TextSpan(text: text.substring(s, e), style: hl));
      at = e;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(TextSpan(children: spans, style: base), maxLines: maxLines, overflow: TextOverflow.ellipsis);
  }
}

/// 5 chấm nhỏ cho biết thẻ đang ở ngăn nào của hộp Leitner.
class LeitnerDots extends StatelessWidget {
  final int box;
  final double size;
  const LeitnerDots(this.box, {super.key, this.size = 8});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: box == 0 ? 'Thẻ mới' : 'Ngăn $box trên 5',
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          AnimatedContainer(
            duration: motion(context, Duration(milliseconds: 250 + i * 60)),
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i <= box ? Color.lerp(c, AppColors.gold, i / 6) : c.withValues(alpha: .15),
            ),
          ),
      ]),
    );
  }
}

/// Một chuyến bay của thẻ giữa hai ngăn (0 = thẻ mới, ở ngoài hộp).
class LeitnerFlight {
  final int id;
  final int from;
  final int to;
  const LeitnerFlight(this.id, this.from, this.to);
}

/// Hộp thẻ Leitner 5 ngăn nhìn thấy được (#68). Mỗi hồ sơ một kiểu:
/// 🐑 năm tầng mây đưa ngôi sao về nhà Chúa (không có số), 🕊️ hộp gỗ 5 ngăn có số, 🔥 thanh trạng thái tối giản.
class LeitnerBoxes extends StatelessWidget {
  final List<int> counts;
  final LeitnerFlight? flight;
  final VoidCallback? onFlightEnd;
  final int? highlight;
  final void Function(int box)? onTapBox;
  const LeitnerBoxes({super.key, required this.counts, this.flight, this.onFlightEnd, this.highlight, this.onTapBox});

  static const _teenLabels = ['Mới', 'Đang học', 'Đang ôn', 'Vững', 'Thuộc'];

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    const boxH = 74.0;
    final lift = g.isKid ? 7.0 : 0.0;
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final slot = w / 5;
      Offset center(int box) =>
          box <= 0 ? Offset(w / 2, boxH + 46) : Offset(slot * (box - .5), 12 + (5 - box) * lift + boxH / 2);
      return SizedBox(
        height: boxH + 12 + 4 * lift + 22,
        child: Stack(clipBehavior: Clip.none, children: [
          for (var i = 1; i <= 5; i++)
            Positioned(
              left: slot * (i - 1) + 3,
              width: slot - 6,
              top: 12 + (5 - i) * lift,
              height: boxH,
              child: Bouncy(
                onTap: onTapBox == null ? null : () => onTapBox!(i),
                child: _slot(context, g, i, counts.length >= i ? counts[i - 1] : 0, scheme, dark),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 20,
            child: Row(children: [
              for (var i = 1; i <= 5; i++)
                Expanded(
                  child: Text(
                    g.isTeen
                        ? _teenLabels[i - 1]
                        : g.isKid
                            ? (i == 5 ? '⛪' : '')
                            : 'Ngăn $i',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
            ]),
          ),
          if (flight != null)
            TweenAnimationBuilder<double>(
              key: ValueKey('flight${flight!.id}'),
              tween: Tween(begin: 0, end: 1),
              duration: motion(context, const Duration(milliseconds: 820)),
              curve: Curves.easeInOutCubic,
              onEnd: onFlightEnd,
              builder: (context, t, _) {
                final a = center(flight!.from), b = center(flight!.to);
                final p = Offset.lerp(a, b, t)! - Offset(0, sin(pi * t) * 46);
                return Positioned(
                  left: p.dx - 18,
                  top: p.dy - 24,
                  child: Transform.rotate(
                    angle: sin(pi * t) * .5 * (b.dx >= a.dx ? 1 : -1),
                    child: Transform.scale(
                      scale: 1 + sin(pi * t) * .35,
                      child: Opacity(
                        opacity: t > .92 ? (1 - t) / .08 : 1,
                        child: _flyingCard(g, scheme, flight!.to > flight!.from),
                      ),
                    ),
                  ),
                );
              },
            ),
        ]),
      );
    });
  }

  Widget _flyingCard(AgeGroup g, ColorScheme scheme, bool up) {
    if (g.isKid) return Text(up ? '⭐' : '🌟', style: const TextStyle(fontSize: 34));
    return Container(
      width: 36,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: up ? AppColors.gold : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child:
          Text(up ? '✓' : '↺', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white)),
    );
  }

  Widget _slot(BuildContext context, AgeGroup g, int box, int count, ColorScheme scheme, bool dark) {
    final hl = highlight == box;
    final textStyle = Theme.of(context).textTheme.titleMedium;
    Widget inner;
    BoxDecoration deco;
    if (g.isKid) {
      deco = BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color.lerp(AppColors.sky, Colors.white, .35 + box * .08)!],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: AppColors.sky.withValues(alpha: hl ? .7 : .35), blurRadius: hl ? 18 : 8)],
      );
      inner = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('☁️', style: TextStyle(fontSize: 22)),
        Text(count == 0 ? ' ' : '⭐' * min(count, 3), style: const TextStyle(fontSize: 12), maxLines: 1),
      ]);
    } else if (g.isTeen) {
      final filled = count > 0;
      deco = BoxDecoration(
        color: filled ? scheme.primary.withValues(alpha: .10 + box * .05) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hl ? scheme.primary : scheme.outlineVariant, width: hl ? 2 : 1),
      );
      inner = Center(child: Text('$count', style: textStyle));
    } else {
      const wood = Color(0xFFB07A48);
      deco = BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(wood, Colors.white, .25)!, wood],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hl ? AppColors.gold : const Color(0xFF7A4E2A), width: hl ? 3 : 1.5),
        boxShadow: [BoxShadow(color: wood.withValues(alpha: .3), blurRadius: 8, offset: const Offset(0, 4))],
      );
      inner = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
            width: 22,
            height: 4,
            decoration: BoxDecoration(color: Colors.white70, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 6),
        Text('$count', style: textStyle?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
      ]);
    }
    return AnimatedContainer(
      duration: motion(context, const Duration(milliseconds: 300)),
      decoration: deco,
      child: inner,
    )
        .animate(key: ValueKey('box$box-$count'))
        .scaleXY(begin: 1.12, end: 1, duration: motion(context, 380.ms), curve: Curves.elasticOut);
  }
}

/// Đếm số thẻ trong mỗi ngăn (1..5) của một tập thẻ.
List<int> boxCounts(Iterable<String> ids) {
  final c = List.filled(5, 0);
  for (final id in ids) {
    final b = AppState.i.boxOf(id);
    if (b >= 1 && b <= 5) c[b - 1]++;
  }
  return c;
}

/// Vòng đồng hồ đếm ngược (Chơi nhanh 60 giây, Rung Chuông Vàng): xanh → cam → đỏ, nhịp đập ở 10 giây cuối.
class TimerRing extends StatelessWidget {
  final Animation<double> elapsed;
  final int seconds;
  final double size;
  const TimerRing({super.key, required this.elapsed, required this.seconds, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: elapsed,
      builder: (context, _) {
        final left = (1 - elapsed.value).clamp(0.0, 1.0);
        final secs = (left * seconds).ceil();
        final color = left > .5
            ? Color.lerp(const Color(0xFFF2A65A), AppColors.leaf, (left - .5) * 2)!
            : Color.lerp(const Color(0xFFE5484D), const Color(0xFFF2A65A), left * 2)!;
        final pulse = secs <= 10 && secs > 0 ? 1 + .06 * sin(elapsed.value * seconds * 2 * pi) : 1.0;
        return Transform.scale(
          scale: pulse,
          child: SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _RingPainter(left, color, Theme.of(context).colorScheme.surfaceContainerHighest),
              child: Center(
                child: Text('$secs',
                    style: TextStyle(fontSize: size * .34, fontWeight: FontWeight.w900, color: color, height: 1)),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  final double left;
  final Color color;
  final Color track;
  _RingPainter(this.left, this.color, this.track);
  @override
  void paint(Canvas canvas, Size s) {
    final stroke = s.width * .11;
    final rect = Offset.zero & s;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(
        r,
        0,
        2 * pi,
        false,
        Paint()
          ..color = track
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke);
    canvas.drawArc(
        r,
        -pi / 2,
        2 * pi * left,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke);
    // Đốm sáng ở đầu kim.
    final a = -pi / 2 + 2 * pi * left;
    final tip = r.center + Offset(cos(a), sin(a)) * r.width / 2;
    canvas.drawCircle(tip, stroke * .7, Paint()..color = Colors.white.withValues(alpha: .9));
    canvas.drawCircle(tip, stroke * .45, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.left != left || old.color != color;
}

/// Thanh các bước (giáo án 5 bước, các lượt chữ mờ dần…): bước hiện tại phồng lên, bước xong có dấu ✓.
class StepBar extends StatelessWidget {
  final List<String> emojis;
  final int current;
  final void Function(int)? onTap;
  const StepBar({super.key, required this.emojis, required this.current, this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(children: [
      for (var i = 0; i < emojis.length; i++) ...[
        if (i > 0)
          Expanded(
            child: AnimatedContainer(
              duration: motion(context, const Duration(milliseconds: 400)),
              height: 3,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: i <= current ? scheme.primary : scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        Semantics(
          button: onTap != null,
          label: 'Bước ${i + 1}',
          child: Bouncy(
            onTap: onTap == null ? null : () => onTap!(i),
            child: AnimatedContainer(
              duration: motion(context, const Duration(milliseconds: 350)),
              curve: Curves.easeOutCubic,
              width: i == current ? 44 : 34,
              height: i == current ? 44 : 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < current
                    ? scheme.primary
                    : i == current
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                border: i == current ? Border.all(color: scheme.primary, width: 2) : null,
                boxShadow:
                    i == current ? [BoxShadow(color: scheme.primary.withValues(alpha: .3), blurRadius: 12)] : null,
              ),
              child: i < current
                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                  : Text(emojis[i], style: TextStyle(fontSize: i == current ? 20 : 15)),
            ),
          ),
        ),
      ],
    ]);
  }
}

/// Hiệu ứng "nổi bật" lặp lại (bài hiện tại, hạt đang lần…). Tắt khi giảm chuyển động.
extension GlowX on Widget {
  Widget glowPulse(BuildContext context, {Color? color}) {
    if (reduceMotionOf(context)) return this;
    return animate(onPlay: (c) => c.repeat(reverse: true))
        .scaleXY(begin: 1, end: 1.025, duration: 1100.ms, curve: Curves.easeInOut)
        .shimmer(duration: 1800.ms, color: (color ?? Colors.white).withValues(alpha: .35));
  }
}

/// Lời chào kết thúc nhẹ nhàng: phiên tự kết thúc, đưa trẻ ra đời thật.
class DoneView extends StatelessWidget {
  final String emoji;
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  const DoneView({super.key, required this.emoji, required this.title, this.subtitle, this.actions = const []});
  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(height: 12),
      AnimatedAsset('star',
          width: 120,
          height: 120,
          repeat: false,
          fallback: Center(
            child: Text(emoji, style: const TextStyle(fontSize: 72))
                .animate()
                .scale(begin: const Offset(.3, .3), duration: motion(context, 700.ms), curve: Curves.elasticOut)
                .then()
                .shake(hz: 2, rotation: .06, duration: motion(context, 600.ms)),
          )),
      const SizedBox(height: 8),
      Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall)
          .animate()
          .fadeIn(delay: motion(context, 200.ms))
          .slideY(begin: .3),
      if (subtitle != null) ...[
        const SizedBox(height: 8),
        Text(subtitle!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge)
            .animate()
            .fadeIn(delay: motion(context, 350.ms)),
      ],
      const SizedBox(height: 20),
      for (final a in actions) Padding(padding: const EdgeInsets.only(bottom: 10), child: a),
    ]);
  }
}
