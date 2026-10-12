import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/profile.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'reward_common.dart';
import '../../core/hooks.dart';

/// Giỏ Hoa Thiêng (#99) — truyền thống Công giáo Việt Nam. Mỗi kinh, mỗi lần đi lễ, mỗi hy sinh,
/// mỗi việc lành là một bông hoa. Giỏ hoa luôn để DÂNG cho ai đó, không phải để tích trữ.
class FlowerBasketScreen extends StatefulWidget {
  const FlowerBasketScreen({super.key});
  @override
  State<FlowerBasketScreen> createState() => _FlowerBasketScreenState();
}

const _maxVisible = 28;

class _FlowerBasketScreenState extends State<FlowerBasketScreen> with TickerProviderStateMixin {
  late final AnimationController _drop = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final AnimationController _offer = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  int _settled = 0;
  int _shown = 0;
  List<String> _flying = const [];
  String? _offeredTo;

  @override
  void initState() {
    super.initState();
    _shown = min(AppState.i.flowersInBasket, _maxVisible);
    AppState.i.addListener(_onState);
    _drop.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) setState(() => _settled = _shown);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (motionOff(context)) {
        setState(() => _settled = _shown);
      } else {
        _drop.forward(from: 0);
      }
    });
  }

  void _onState() {
    if (!mounted) return;
    final n = min(AppState.i.flowersInBasket, _maxVisible);
    if (n > _shown) {
      _shown = n;
      if (motionOff(context)) {
        _settled = n;
      } else {
        _drop.forward(from: 0);
      }
    } else if (n < _shown) {
      _shown = n;
      _settled = n;
    }
  }

  @override
  void dispose() {
    AppState.i.removeListener(_onState);
    _drop.dispose();
    _offer.dispose();
    super.dispose();
  }

  Future<void> _chooseOccasion() async {
    final g = AppState.i.group;
    final options = <(String, String, String)>[
      ('🌸', 'Tháng Hoa dâng Mẹ', 'Xin Đức Mẹ đón nhận và dâng lên Chúa Giêsu'),
      ('🍞', 'Ngày Rước Lễ Lần Đầu', 'Dâng lên Chúa Giêsu Thánh Thể'),
      if (g == AgeGroup.chungNhan) ('🔥', 'Ngày Thêm Sức', 'Dâng lên Chúa Thánh Thần'),
      ('⛪', 'Lễ quan thầy cha xứ', 'Dâng lời cầu nguyện cho cha xứ'),
      ('👨', 'Sinh nhật bố', 'Dâng lời cầu nguyện lên Chúa cho bố'),
      ('👩', 'Sinh nhật mẹ', 'Dâng lời cầu nguyện lên Chúa cho mẹ'),
    ];
    final picked = await showAppSheet<String>(
      context,
      child: Builder(
        builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Dâng giỏ hoa vào dịp nào?', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('Hoa thiêng là lời cầu nguyện ${g.you} dâng lên Chúa cho người mình thương.',
              style: Theme.of(ctx).textTheme.bodyMedium),
          const SizedBox(height: 12),
          for (final (e, t, sub) in options) ...[
            TapCard(key: Key('occasion-$t'), emoji: e, title: t, subtitle: sub, compact: true, onTap: () => Navigator.pop(ctx, t)),
            const SizedBox(height: 10),
          ],
          TapCard(
            key: const Key('occasion-other'),
            emoji: '✍️',
            title: 'Dịp khác…',
            subtitle: 'Tự ghi dịp hoặc người ${g.you} muốn cầu cho',
            compact: true,
            onTap: () => Navigator.pop(ctx, '__other__'),
          ),
        ]),
      ),
    );
    if (picked == null || !mounted) return;
    var occasion = picked;
    if (picked == '__other__') {
      final t = await askText(context,
          title: 'Dâng giỏ hoa vào dịp nào?', hint: 'Ví dụ: cầu cho ông nội đang bệnh', action: 'Dâng giỏ hoa');
      if (t == null || !mounted) return;
      occasion = t;
    }
    _doOffer(occasion);
  }

  void _doOffer(String occasion) {
    final emojis = [for (final f in flowersInBasket().reversed.take(_maxVisible).toList().reversed) f.kind.emoji];
    final off = motionOff(context);
    setState(() {
      _flying = off ? const [] : emojis;
      _offeredTo = occasion;
    });
    AppState.i.offerFlowers(occasion);
    if (!off) {
      _offer.forward(from: 0).whenComplete(() {
        if (mounted) setState(() => _flying = const []);
      });
    }
  }

  Future<void> _addFlower(FlowerKind kind) async {
    final g = AppState.i.group;
    final what = switch (kind) {
      FlowerKind.mass => '${g.you} đã tham dự Thánh Lễ hôm nay',
      FlowerKind.sacrifice => '${g.you} đã làm một hy sinh nhỏ',
      FlowerKind.deed => '${g.you} đã làm một việc lành',
      FlowerKind.rosary => '${g.you} đã lần một chục kinh Mân Côi',
      _ => '${g.you} đã dâng một lời kinh',
    };
    final ok = await showAppSheet<bool>(
      context,
      child: Builder(
        builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Text(kind.emoji, style: const TextStyle(fontSize: 64)))
              .animate()
              .scale(begin: const Offset(.3, .3), curve: Curves.elasticOut, duration: 700.ms),
          const SizedBox(height: 8),
          Text('Thêm một bông ${kind.label.toLowerCase()}?',
              textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text('Khi $what, hãy đặt một bông hoa vào giỏ.',
              textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.bodyLarge),
          if (g == AgeGroup.chienCon) ...[
            const SizedBox(height: 4),
            Text('Con bấm cùng bố mẹ nhé!', textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.bodyMedium),
          ],
          const SizedBox(height: 16),
          BigButton('Đặt hoa vào giỏ', key: const Key('confirm-add-flower'), emoji: kind.emoji, onPressed: () => Navigator.pop(ctx, true)),
        ]),
      ),
    );
    if (ok != true) return;
    if (kind == FlowerKind.mass) {
      AppState.i.logMass();
    } else {
      AppState.i.addFlower(kind, note: kind.label);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final basket = flowersInBasket();
        final visible = [for (final f in basket.reversed.take(_maxVisible).toList().reversed) f.kind.emoji];
        final intro = 'Mỗi kinh, mỗi lần đi lễ, mỗi hy sinh, mỗi việc lành là một bông hoa thiêng. '
            'Giỏ hoa để dâng lên Chúa, cầu cho người ${g.you} thương.';
        final recent = s.progress.flowers.reversed.take(6).toList();
        final offerings = s.progress.offerings.reversed.toList();
        return AppPage(
          title: g == AgeGroup.chienCon ? 'Giỏ hoa của con' : 'Giỏ Hoa Thiêng',
          bottom: BigButton(
            basket.isEmpty ? 'Giỏ đang chờ hoa mới' : 'Dâng giỏ hoa (${basket.length} bông)',
            key: const Key('offer-basket'),
            emoji: '💐',
            onPressed: basket.isEmpty ? null : _chooseOccasion,
          ),
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(intro, style: Theme.of(context).textTheme.bodyLarge)),
              if (g.readAloudEverywhere) ...[const SizedBox(width: 8), SpeakButton(intro)],
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: g == AgeGroup.chienCon ? 300 : 270,
              child: AnimatedBuilder(
                animation: Listenable.merge([_drop, _offer]),
                builder: (context, _) => _BasketStage(
                  flowers: visible,
                  settled: min(_settled, visible.length),
                  drop: _drop.value,
                  flying: _flying,
                  offer: _offer.value,
                  offeredTo: _offeredTo,
                  big: g == AgeGroup.chienCon,
                  ribbon: Theme.of(context).colorScheme.tertiary,
                ),
              ),
            ),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: Text(
                  basket.isEmpty
                      ? (_offeredTo == null ? 'Giỏ đang trống — mỗi việc tốt là một bông hoa.' : 'Một giỏ mới bắt đầu 🌱')
                      : (g == AgeGroup.chienCon ? '${basket.length} bông hoa 🌸' : '${basket.length} bông hoa trong giỏ'),
                  key: ValueKey('${basket.length}-$_offeredTo'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            const SectionTitle('Thêm hoa sau khi làm việc tốt', emoji: '🌼'),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final k in const [FlowerKind.prayer, FlowerKind.deed, FlowerKind.sacrifice, FlowerKind.rosary, FlowerKind.mass])
                _AddChip(kind: k, onTap: () => _addFlower(k)),
            ]),
            const SectionTitle('Hoa gần đây', emoji: '🌷'),
            if (recent.isEmpty)
              Text('Chưa có hoa nào. Hãy bắt đầu bằng một lời kinh nhỏ nhé!', style: Theme.of(context).textTheme.bodyLarge)
            else
              ...staggered([
                for (final f in recent)
                  _FlowerRow(emoji: f.kind.emoji, title: f.note.isEmpty ? f.kind.label : f.note, sub: '${f.kind.label} · ${vnDate(f.date)}'),
              ]),
            const SectionTitle('Những lần đã dâng', emoji: '🎁'),
            if (offerings.isEmpty)
              Text('Khi dâng giỏ hoa, kỷ niệm sẽ được giữ ở đây. Dâng hoa không phải là mất hoa — là trao tặng.',
                  style: Theme.of(context).textTheme.bodyLarge)
            else
              for (final o in offerings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _FlowerRow(emoji: '💐', title: o.occasion, sub: '${o.count} bông · ${vnDate(o.date)}'),
                ),
            const SizedBox(height: 16),
            Hooks.classBasketPanel?.call(context) ?? SoftPanel(
              color: AppColors.gold,
              child: Row(children: [
                const Text('🏫', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Giỏ hoa của lớp — sắp có. Cả lớp sẽ góp chung một giỏ (cần đồng bộ với lớp giáo lý), '
                    'chỉ cộng dồn, không so sánh ai.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ]),
            ),
          ],
        );
      },
    );
  }
}

class _AddChip extends StatelessWidget {
  final FlowerKind kind;
  final VoidCallback onTap;
  const _AddChip({required this.kind, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return Bouncy(
      key: Key('add-flower-${kind.name}'),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(30)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(kind.emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 6),
          Flexible(child: Text(kind.label, style: Theme.of(context).textTheme.labelLarge)),
        ]),
      ),
    );
  }
}

class _FlowerRow extends StatelessWidget {
  final String emoji;
  final String title;
  final String sub;
  const _FlowerRow({required this.emoji, required this.title, required this.sub});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.rose.withValues(alpha: .12), shape: BoxShape.circle),
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
              Text(sub, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ]),
      );
}

/// Sân khấu giỏ hoa: tay cầm + lòng giỏ (sau), hoa (giữa), thân giỏ đan (trước).
class _BasketStage extends StatelessWidget {
  final List<String> flowers;
  final int settled;
  final double drop;
  final List<String> flying;
  final double offer;
  final String? offeredTo;
  final bool big;
  final Color ribbon;
  const _BasketStage({
    required this.flowers,
    required this.settled,
    required this.drop,
    required this.flying,
    required this.offer,
    required this.offeredTo,
    required this.big,
    required this.ribbon,
  });

  static Offset slot(int i, Size s, double fs) {
    var r = 0, k = i;
    while (true) {
      final cap = max(2, 7 - r);
      if (k < cap) {
        final spread = s.width * (.58 - r * .07);
        final x = s.width / 2 + (cap == 1 ? 0 : (k / (cap - 1) - .5) * spread) + (r.isOdd ? fs * .2 : 0);
        final y = s.height * .47 - r * fs * .62;
        return Offset(x, y);
      }
      k -= cap;
      r++;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      final fs = big ? 34.0 : 29.0;
      final newCount = max(1, flowers.length - settled);
      final children = <Widget>[
        Positioned.fill(child: CustomPaint(painter: _BasketPainter(front: false, ribbon: ribbon))),
      ];
      for (var i = 0; i < flowers.length; i++) {
        final target = slot(i, size, fs);
        var pos = target;
        var rot = (i * 37 % 7 - 3) * .06;
        var opacity = 1.0;
        if (i >= settled) {
          final j = i - settled;
          final start = j * .55 / newCount;
          final p = ((drop - start) / .45).clamp(0.0, 1.0);
          final y = -fs + (target.dy + fs) * Curves.bounceOut.transform(p);
          pos = Offset(target.dx + sin(p * pi * 2) * 14 * (1 - p), y);
          rot += (1 - p) * (j.isEven ? 1.4 : -1.4);
          opacity = p > 0 ? 1 : 0;
        }
        children.add(Positioned(
          left: pos.dx - fs / 2,
          top: pos.dy - fs / 2,
          child: Opacity(
            opacity: opacity,
            child: Transform.rotate(angle: rot, child: Text(flowers[i], style: TextStyle(fontSize: fs))),
          ),
        ));
      }
      children.add(Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _BasketPainter(front: true, ribbon: ribbon)))));
      // Hoạt cảnh dâng: hoa bay lên, toả sáng.
      if (flying.isNotEmpty && offer > 0 && offer < 1) {
        final e = Curves.easeInCubic.transform(offer);
        for (var i = 0; i < flying.length; i++) {
          final from = slot(i, size, fs);
          final delay = (i % 7) * .03;
          final p = ((e - delay) / (1 - delay)).clamp(0.0, 1.0);
          final x = from.dx + (size.width / 2 - from.dx) * p + sin(p * pi * 3 + i) * 18 * p;
          final y = from.dy - (from.dy + 40) * p;
          children.add(Positioned(
            left: x - fs / 2,
            top: y - fs / 2,
            child: Opacity(
              opacity: (1 - p * p).clamp(0.0, 1.0),
              child: Transform.scale(scale: 1 - .35 * p, child: Text(flying[i], style: TextStyle(fontSize: fs))),
            ),
          ));
        }
        children.add(Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Opacity(
            opacity: sin(offer * pi).clamp(0.0, 1.0),
            child: Column(children: [
              AnimatedAsset('sparkle', width: 64, height: 64, fallback: const Center(child: Twinkle(size: 44))),
              if (offeredTo != null)
                Text('Dâng: $offeredTo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: ribbon)),
            ]),
          ),
        ));
      }
      return Stack(clipBehavior: Clip.none, children: children);
    });
  }
}

class _BasketPainter extends CustomPainter {
  final bool front;
  final Color ribbon;
  _BasketPainter({required this.front, required this.ribbon});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final cx = w / 2;
    final topY = h * .50, botY = h * .95;
    final topHalf = min(w * .40, h * .62), botHalf = topHalf * .72;
    const dark = Color(0xFF7A4B2A), mid = Color(0xFFB07A44), light = Color(0xFFDDAA6B);

    if (!front) {
      // Tay cầm đan xoắn.
      final handle = Path()
        ..moveTo(cx - topHalf * .9, topY)
        ..cubicTo(cx - topHalf * .9, h * .02, cx + topHalf * .9, h * .02, cx + topHalf * .9, topY);
      canvas.drawPath(handle, Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15
        ..strokeCap = StrokeCap.round);
      canvas.drawPath(handle, Paint()
        ..color = mid
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round);
      final twist = Paint()
        ..color = light
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (final m in handle.computeMetrics()) {
        for (var d = 6.0; d < m.length - 6; d += 11) {
          final t = m.getTangentForOffset(d)!;
          final n = Offset(-t.vector.dy, t.vector.dx);
          canvas.drawLine(t.position - n * 4 - t.vector * 3, t.position + n * 4 + t.vector * 3, twist);
        }
      }
      // Lòng giỏ.
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, topY), width: topHalf * 2, height: h * .12),
        Paint()..color = const Color(0xFF5A3620),
      );
      return;
    }

    final body = Path()
      ..moveTo(cx - topHalf, topY)
      ..lineTo(cx - botHalf, botY - 14)
      ..quadraticBezierTo(cx - botHalf, botY, cx - botHalf + 14, botY)
      ..lineTo(cx + botHalf - 14, botY)
      ..quadraticBezierTo(cx + botHalf, botY, cx + botHalf, botY - 14)
      ..lineTo(cx + topHalf, topY)
      ..close();
    final bounds = Rect.fromLTRB(cx - topHalf, topY, cx + topHalf, botY);
    canvas.drawShadow(body, Colors.black, 6, false);
    canvas.drawPath(body, Paint()..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [light, mid],
        ).createShader(bounds));

    // Đan nan: hàng ngang so le + nan dọc.
    canvas.save();
    canvas.clipPath(body);
    const rowH = 13.0;
    var row = 0;
    for (var y = topY; y < botY; y += rowH, row++) {
      for (var x = cx - topHalf - 20 + (row.isOdd ? 11 : 0); x < cx + topHalf + 20; x += 22) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y + 1.5, 18, rowH - 3), const Radius.circular(5)),
          Paint()..color = (row.isEven ? light : const Color(0xFFC99158)),
        );
      }
    }
    final slat = Paint()
      ..color = dark.withValues(alpha: .35)
      ..strokeWidth = 2;
    for (var k = -6; k <= 6; k++) {
      final xt = cx + k * topHalf / 6.5, xb = cx + k * botHalf / 6.5;
      canvas.drawLine(Offset(xt, topY), Offset(xb, botY), slat);
    }
    // Đổ bóng hai bên cho tròn.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(colors: [
          Colors.black.withValues(alpha: .28),
          Colors.transparent,
          Colors.transparent,
          Colors.black.withValues(alpha: .28),
        ], stops: const [0, .25, .75, 1]).createShader(bounds),
    );
    canvas.restore();

    // Vành giỏ xoắn.
    final rim = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, topY + 2), width: topHalf * 2 + 14, height: 20),
      const Radius.circular(10),
    );
    canvas.drawRRect(rim, Paint()..color = dark);
    final twist = Paint()
      ..color = light
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = rim.left + 8; x < rim.right - 6; x += 10) {
      canvas.drawLine(Offset(x, rim.top + 4), Offset(x + 6, rim.bottom - 4), twist);
    }

    // Nơ ruy băng màu áo lễ.
    final knot = Offset(cx - topHalf * .62, topY + 12);
    final bow = Paint()..color = ribbon;
    for (final dir in [-1.0, 1.0]) {
      final loop = Path()
        ..moveTo(knot.dx, knot.dy)
        ..cubicTo(knot.dx + dir * 22, knot.dy - 16, knot.dx + dir * 26, knot.dy + 14, knot.dx, knot.dy)
        ..close();
      canvas.drawPath(loop, bow);
      canvas.drawLine(knot, knot + Offset(dir * 10, 24), Paint()
        ..color = ribbon
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round);
    }
    canvas.drawCircle(knot, 5, Paint()..color = Color.lerp(ribbon, Colors.black, .2)!);
  }

  @override
  bool shouldRepaint(_BasketPainter old) => old.front != front || old.ribbon != ribbon;
}
