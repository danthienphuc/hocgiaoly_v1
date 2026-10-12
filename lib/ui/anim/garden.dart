import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/app_state.dart';

/// Vườn Nho của con (#98, Ga 15,5): cây nho lớn dần theo số ngày cầu nguyện,
/// việc lành nở hoa, học thuộc kết chùm nho. Cây không bao giờ héo — chỉ "chờ con".
/// Toàn bộ vẽ bằng code: lá đung đưa, mây trôi, nắng xoay, bướm bay, tưới nước.
class VineGarden extends StatefulWidget {
  final GardenState state;

  /// Tăng giá trị này để phát hoạt cảnh tưới nước (vd. sau Phút Gặp Chúa).
  final int waterTick;
  final bool night;
  final Color accent;
  final bool reduceMotion;
  const VineGarden({
    super.key,
    required this.state,
    this.waterTick = 0,
    this.night = false,
    this.accent = const Color(0xFF3BA776),
    this.reduceMotion = false,
  });

  @override
  State<VineGarden> createState() => _VineGardenState();
}

class _VineGardenState extends State<VineGarden> with TickerProviderStateMixin {
  late final AnimationController _ambient =
      AnimationController(vsync: this, duration: const Duration(seconds: 12));
  late final AnimationController _water =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  late final AnimationController _grow =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();

  @override
  void initState() {
    super.initState();
    if (!widget.reduceMotion) _ambient.repeat();
  }

  @override
  void didUpdateWidget(VineGarden old) {
    super.didUpdateWidget(old);
    if (widget.waterTick != old.waterTick) {
      _water.forward(from: 0);
      _grow.forward(from: .55);
    }
    if (widget.reduceMotion != old.reduceMotion) {
      widget.reduceMotion ? _ambient.stop() : _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _ambient.dispose();
    _water.dispose();
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_ambient, _water, _grow]),
        builder: (context, _) => CustomPaint(
          painter: _GardenPainter(
            state: widget.state,
            t: _ambient.value,
            water: _water.isAnimating ? _water.value : (_water.value == 1 ? 0 : _water.value),
            grow: Curves.easeOutBack.transform(_grow.value.clamp(0.0, 1.0)),
            night: widget.night,
            accent: widget.accent,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _GardenPainter extends CustomPainter {
  final GardenState state;
  final double t;
  final double water;
  final double grow;
  final bool night;
  final Color accent;
  _GardenPainter({
    required this.state,
    required this.t,
    required this.water,
    required this.grow,
    required this.night,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final tau = 2 * pi * t;

    // Bầu trời.
    final sky = night
        ? const [Color(0xFF1B1840), Color(0xFF3A2F6B), Color(0xFF6B4E8F)]
        : const [Color(0xFF9ED8FF), Color(0xFFCDEBFF), Color(0xFFFFF4DA)];
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sky).createShader(Offset.zero & size),
    );

    // Mặt trời / mặt trăng với tia nắng xoay.
    final sunC = Offset(w * .82, h * .2);
    if (night) {
      canvas.drawCircle(sunC, h * .07, Paint()..color = const Color(0xFFFFF3C4));
      canvas.drawCircle(sunC + Offset(h * .03, -h * .015), h * .062, Paint()..color = const Color(0xFF2E2660));
      final r = Random(7);
      for (var i = 0; i < 26; i++) {
        final p = Offset(r.nextDouble() * w, r.nextDouble() * h * .5);
        final tw = (sin(tau * 2 + i) + 1) / 2;
        canvas.drawCircle(p, 1 + tw * 1.4, Paint()..color = Colors.white.withValues(alpha: .4 + tw * .6));
      }
    } else {
      final glow = Paint()
        ..shader = RadialGradient(colors: [const Color(0xFFFFE27A).withValues(alpha: .8), const Color(0x00FFE27A)])
            .createShader(Rect.fromCircle(center: sunC, radius: h * .22));
      canvas.drawCircle(sunC, h * .22, glow);
      canvas.save();
      canvas.translate(sunC.dx, sunC.dy);
      canvas.rotate(tau / 3);
      final ray = Paint()
        ..color = const Color(0xFFFFD45A).withValues(alpha: .55)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 12; i++) {
        final a = i * pi / 6;
        canvas.drawLine(Offset(cos(a), sin(a)) * h * .085, Offset(cos(a), sin(a)) * h * .12, ray);
      }
      canvas.restore();
      canvas.drawCircle(sunC, h * .07, Paint()..color = const Color(0xFFFFD45A));

      // Mây trôi.
      for (var i = 0; i < 3; i++) {
        final cx = ((t * (0.6 + i * .25) + i * .37) % 1.3 - .15) * w;
        _cloud(canvas, Offset(cx, h * (.12 + i * .09)), h * (.05 + i * .01));
      }
    }

    // Đồi cỏ.
    final hill = Path()
      ..moveTo(0, h * .78)
      ..quadraticBezierTo(w * .3, h * .68, w * .55, h * .76)
      ..quadraticBezierTo(w * .8, h * .84, w, h * .74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      hill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: night ? const [Color(0xFF2F5D45), Color(0xFF1C3A2C)] : const [Color(0xFF8FD694), Color(0xFF4FA866)],
        ).createShader(Rect.fromLTWH(0, h * .65, w, h * .35)),
    );

    // Giàn nho: 2 cọc + 2 dây.
    final postPaint = Paint()..color = const Color(0xFF8A5A3B);
    final leftX = w * .14, rightX = w * .86;
    final topY = h * .36, wire2 = h * .52, groundY = h * .8;
    for (final x in [leftX, rightX]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x - 4, topY - 6, x + 4, groundY), const Radius.circular(3)), postPaint);
    }
    final wire = Paint()
      ..color = const Color(0xFF6E4A33).withValues(alpha: .7)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(leftX, topY), Offset(rightX, topY), wire);
    canvas.drawLine(Offset(leftX, wire2), Offset(rightX, wire2), wire);

    // Thân nho mọc từ giữa lên.
    final g = state.growth * grow;
    final trunkTop = Offset(w * .5, groundY - (groundY - topY) * min(1.0, g * 1.6));
    final trunk = Path()
      ..moveTo(w * .5, groundY)
      ..cubicTo(w * .47, groundY - (groundY - trunkTop.dy) * .4, w * .53, groundY - (groundY - trunkTop.dy) * .7, trunkTop.dx, trunkTop.dy);
    canvas.drawPath(
      trunk,
      Paint()
        ..color = const Color(0xFF7A4B2A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7 + 5 * g
        ..strokeCap = StrokeCap.round,
    );

    // Cành bò dọc dây — dài dần theo độ lớn.
    final reach = max(0.0, (g - .3) / .7);
    final branchPts = <Offset>[];
    final branch = Paint()
      ..color = const Color(0xFF7A4B2A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final y in [topY, wire2]) {
      if (trunkTop.dy > y + 4) continue;
      for (final dir in [-1, 1]) {
        final endX = w * .5 + dir * (w * .36) * reach;
        final path = Path()..moveTo(w * .5, y);
        const segs = 14;
        for (var i = 1; i <= segs; i++) {
          final x = w * .5 + (endX - w * .5) * i / segs;
          final yy = y + sin(i * 1.3 + tau) * 2.2;
          path.lineTo(x, yy);
          branchPts.add(Offset(x, yy));
        }
        canvas.drawPath(path, branch);
      }
    }
    // Vài điểm trên thân cũng mọc lá.
    for (var i = 1; i <= 5; i++) {
      branchPts.add(Offset(w * .5 + sin(i * 2.0) * 6, groundY - (groundY - trunkTop.dy) * i / 6));
    }

    // Lá đung đưa.
    final rnd = Random(42);
    final leafCount = min(state.leaves, branchPts.length * 2);
    for (var i = 0; i < leafCount; i++) {
      final base = branchPts[(i * 7) % branchPts.length];
      final side = i.isEven ? -1.0 : 1.0;
      final sway = sin(tau * 2 + i * .7) * .25;
      final size = (9 + rnd.nextDouble() * 7) * (0.6 + .4 * grow);
      _leaf(canvas, base + Offset(rnd.nextDouble() * 6 - 3, side * 4), size, side * (pi / 3) + sway,
          Color.lerp(const Color(0xFF3E9B4F), const Color(0xFF79C66B), rnd.nextDouble())!);
    }

    // Hoa việc lành.
    for (var i = 0; i < min(state.blossoms, branchPts.length); i++) {
      final p = branchPts[(i * 11 + 3) % branchPts.length] + Offset(0, 10 + (i % 3) * 3.0);
      final pulse = 1 + sin(tau * 3 + i) * .08;
      _blossom(canvas, p, 6.0 * pulse, i.isEven ? const Color(0xFFFF9EC4) : const Color(0xFFFFF1A8));
    }

    // Chùm nho học thuộc.
    for (var i = 0; i < min(state.grapes, branchPts.length ~/ 2); i++) {
      final p = branchPts[(i * 5 + 1) % branchPts.length];
      final swing = sin(tau * 2 + i) * 2;
      _grapes(canvas, p + Offset(swing, 14), 4.2);
    }

    // Bướm.
    if (!night) {
      for (var i = 0; i < 2; i++) {
        final bx = w * (.3 + .4 * (sin(tau + i * 2) + 1) / 2);
        final by = h * (.42 + .1 * sin(tau * 2 + i));
        _butterfly(canvas, Offset(bx, by), sin(tau * 16 + i).abs(), i == 0 ? accent : const Color(0xFFFFA94D));
      }
    }

    // Tưới nước: bình tưới + giọt nước rơi.
    if (water > 0 && water < 1) {
      final can = Offset(w * .28, h * .2);
      final tp = TextPainter(text: const TextSpan(text: '🚿', style: TextStyle(fontSize: 34)), textDirection: TextDirection.ltr)
        ..layout();
      canvas.save();
      canvas.translate(can.dx, can.dy);
      canvas.rotate(-.5 * sin(water * pi));
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
      final dropPaint = Paint()..color = const Color(0xFF4FB3FF).withValues(alpha: .85);
      for (var i = 0; i < 18; i++) {
        final phase = (water * 2.2 + i / 18) % 1;
        final x = w * .32 + (i % 6) * w * .05 + sin(i * 3.1) * 6;
        final y = h * .24 + phase * (groundY - h * .24);
        canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: 4, height: 8), dropPaint);
      }
    }
  }

  void _cloud(Canvas c, Offset o, double r) {
    final p = Paint()..color = Colors.white.withValues(alpha: .9);
    c.drawCircle(o, r, p);
    c.drawCircle(o + Offset(r * .9, r * .2), r * .8, p);
    c.drawCircle(o + Offset(-r * .9, r * .25), r * .7, p);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(o.dx - r * 1.6, o.dy, o.dx + r * 1.7, o.dy + r * .9), Radius.circular(r)), p);
  }

  void _leaf(Canvas c, Offset o, double s, double angle, Color color) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(s * .7, -s * .5, s * 1.4, 0)
      ..quadraticBezierTo(s * .7, s * .5, 0, 0);
    c.drawPath(path, Paint()..color = color);
    c.drawLine(Offset.zero, Offset(s * 1.2, 0), Paint()
      ..color = Colors.white.withValues(alpha: .35)
      ..strokeWidth = 1);
    c.restore();
  }

  void _blossom(Canvas c, Offset o, double r, Color petal) {
    final p = Paint()..color = petal;
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * pi / 5;
      c.drawCircle(o + Offset(cos(a), sin(a)) * r * .8, r * .6, p);
    }
    c.drawCircle(o, r * .45, Paint()..color = const Color(0xFFFFC94D));
  }

  void _grapes(Canvas c, Offset o, double r) {
    final p = Paint()..color = const Color(0xFF7A4FB5);
    final hi = Paint()..color = Colors.white.withValues(alpha: .35);
    const rows = [3, 3, 2, 1];
    var y = 0.0;
    for (final n in rows) {
      for (var i = 0; i < n; i++) {
        final x = (i - (n - 1) / 2) * r * 1.7;
        final center = o + Offset(x, y);
        c.drawCircle(center, r, p);
        c.drawCircle(center + Offset(-r * .3, -r * .3), r * .3, hi);
      }
      y += r * 1.5;
    }
  }

  void _butterfly(Canvas c, Offset o, double flap, Color color) {
    final p = Paint()..color = color.withValues(alpha: .9);
    final wspan = 7 + 5 * flap;
    c.drawOval(Rect.fromCenter(center: o + Offset(-wspan / 2, 0), width: wspan, height: 11), p);
    c.drawOval(Rect.fromCenter(center: o + Offset(wspan / 2, 0), width: wspan, height: 11), p);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 2.5, height: 10), const Radius.circular(2)),
        Paint()..color = const Color(0xFF4A3B2A));
  }

  @override
  bool shouldRepaint(_GardenPainter old) =>
      old.t != t || old.water != water || old.grow != grow || old.state != state || old.night != night;
}
