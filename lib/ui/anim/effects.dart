import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../core/content.dart';
import 'rive_slot.dart';

/// Chọn animation theo thứ tự ưu tiên: Rive (.riv) → Lottie (.json) → hoạt cảnh vẽ bằng code.
/// Thả file vào `assets/animations/rive/<name>.riv` hoặc `assets/animations/lottie/<name>.json` là app tự dùng.
class AnimatedAsset extends StatelessWidget {
  final String name;
  final Widget fallback;
  final double? width;
  final double? height;
  final bool repeat;
  final String? stateMachine;
  const AnimatedAsset(this.name,
      {super.key, required this.fallback, this.width, this.height, this.repeat = true, this.stateMachine});

  @override
  Widget build(BuildContext context) {
    final rivePath = 'assets/animations/rive/$name.riv';
    final lottiePath = 'assets/animations/lottie/$name.json';
    final Widget nonRive = Content.i.hasAsset(lottiePath)
        ? Lottie.asset(
            lottiePath,
            repeat: repeat,
            fit: BoxFit.contain,
            frameRate: FrameRate.max,
            errorBuilder: (_, __, ___) => fallback,
          )
        : fallback;
    // Rive nạp bất đồng bộ: trong lúc nạp (hoặc nếu file hỏng) hiện bản Lottie / vẽ bằng code.
    final rive = Content.i.hasAsset(rivePath) ? buildRive(rivePath, stateMachine: stateMachine, placeholder: nonRive) : null;
    return SizedBox(width: width, height: height, child: rive ?? nonRive);
  }
}

/// Ngọn nến lung linh (vòng nến Mùa Vọng, Phút Gặp Chúa buổi tối, tháng Các Linh Hồn).
class Candle extends StatefulWidget {
  final bool lit;
  final Color wax;
  final double height;
  final VoidCallback? onTap;
  const Candle({super.key, this.lit = true, this.wax = const Color(0xFF8E6CC4), this.height = 120, this.onTap});

  @override
  State<Candle> createState() => _CandleState();
}

class _CandleState extends State<Candle> with TickerProviderStateMixin {
  late final AnimationController _flicker =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  late final AnimationController _ignite =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700), value: widget.lit ? 1 : 0);

  @override
  void didUpdateWidget(Candle old) {
    super.didUpdateWidget(old);
    if (widget.lit != old.lit) widget.lit ? _ignite.forward(from: 0) : _ignite.reverse();
  }

  @override
  void dispose() {
    _flicker.dispose();
    _ignite.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: SizedBox(
        width: widget.height * .5,
        height: widget.height,
        child: AnimatedBuilder(
          animation: Listenable.merge([_flicker, _ignite]),
          builder: (_, __) => CustomPaint(
            painter: _CandlePainter(_flicker.value, Curves.elasticOut.transform(_ignite.value), widget.wax),
          ),
        ),
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  final double t;
  final double lit;
  final Color wax;
  _CandlePainter(this.t, this.lit, this.wax);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final body = Rect.fromLTWH(w * .28, h * .42, w * .44, h * .56);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(w * .08)),
      Paint()
        ..shader = LinearGradient(colors: [Color.lerp(wax, Colors.white, .35)!, wax, Color.lerp(wax, Colors.black, .2)!])
            .createShader(body),
    );
    // Giọt sáp.
    canvas.drawOval(Rect.fromLTWH(w * .3, h * .41, w * .4, h * .04), Paint()..color = Color.lerp(wax, Colors.white, .5)!);
    // Bấc.
    canvas.drawLine(Offset(w * .5, h * .42), Offset(w * .5, h * .36),
        Paint()
          ..color = const Color(0xFF3B2A20)
          ..strokeWidth = 2.2);
    if (lit <= 0.01) return;
    final flick = sin(t * 2 * pi * 3) * .06 + sin(t * 2 * pi * 7) * .03;
    final fh = h * .2 * lit * (1 + flick);
    final fw = w * .2 * lit;
    final base = Offset(w * .5, h * .37);
    // Quầng sáng.
    canvas.drawCircle(
      base - Offset(0, fh * .5),
      w * .55 * lit,
      Paint()
        ..shader = RadialGradient(colors: [const Color(0xFFFFE08A).withValues(alpha: .55), const Color(0x00FFE08A)])
            .createShader(Rect.fromCircle(center: base - Offset(0, fh * .5), radius: w * .55)),
    );
    final sway = sin(t * 2 * pi * 2) * fw * .15;
    Path flame(double scale) => Path()
      ..moveTo(base.dx, base.dy)
      ..cubicTo(base.dx - fw * scale, base.dy - fh * .3 * scale, base.dx - fw * .4 * scale + sway, base.dy - fh * .8 * scale,
          base.dx + sway * 1.4, base.dy - fh * scale)
      ..cubicTo(base.dx + fw * .4 * scale + sway, base.dy - fh * .8 * scale, base.dx + fw * scale, base.dy - fh * .3 * scale,
          base.dx, base.dy);
    canvas.drawPath(flame(1), Paint()..color = const Color(0xFFFFA62B));
    canvas.drawPath(flame(.62), Paint()..color = const Color(0xFFFFE27A));
    canvas.drawPath(flame(.3), Paint()..color = Colors.white.withValues(alpha: .9));
  }

  @override
  bool shouldRepaint(_CandlePainter old) => old.t != t || old.lit != lit || old.wax != wax;
}

/// Vòng thở: "Hít vào… Thở ra…" — bước mở đầu Phút Gặp Chúa ("Con đang ở trước mặt Chúa").
class BreathingCircle extends StatefulWidget {
  final int cycles;
  final Color color;
  final VoidCallback? onDone;
  final double size;
  const BreathingCircle({super.key, this.cycles = 3, required this.color, this.onDone, this.size = 220});

  @override
  State<BreathingCircle> createState() => _BreathingCircleState();
}

class _BreathingCircleState extends State<BreathingCircle> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 8));
  int _done = 0;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _done++;
        if (_done >= widget.cycles) {
          widget.onDone?.call();
        } else {
          _c.forward(from: 0);
        }
      }
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final v = _c.value;
        final inhale = v < .5;
        final k = Curves.easeInOut.transform(inhale ? v * 2 : 2 - v * 2);
        final scale = .55 + .45 * k;
        // Vòng ngoài cùng lớn nhất = 1.36 × lõi → lõi chỉ chiếm size/1.36 để mọi vòng nằm gọn trong khung.
        final core = widget.size / 1.36;
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(alignment: Alignment.center, children: [
            for (var i = 3; i >= 1; i--)
              Transform.scale(
                scale: scale * (1 + i * .12),
                child: Container(
                  width: core,
                  height: core,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withValues(alpha: .08 * i)),
                ),
              ),
            Transform.scale(
              scale: scale,
              child: Container(
                width: core,
                height: core,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Colors.white, widget.color.withValues(alpha: .55)]),
                  boxShadow: [BoxShadow(color: widget.color.withValues(alpha: .35), blurRadius: 30 * k + 6)],
                ),
              ),
            ),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(inhale ? 'Hít vào…' : 'Thở ra…',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(color: const Color(0xFF2B2440))),
              const SizedBox(height: 4),
              Text('${min(_done + 1, widget.cycles)} / ${widget.cycles}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: const Color(0xFF6B6480))),
            ]),
          ]),
        );
      },
    );
  }
}

/// "Thiên Thần Nhỏ" — người dẫn đường hoạt hình cho 🐑🕊️ (không bao giờ nói thay Chúa).
/// Ưu tiên file Rive/Lottie tên "angel"; nếu chưa có thì vẽ bằng code: cánh vỗ, vầng sáng, nhún nhảy.
class AngelMascot extends StatelessWidget {
  final double size;
  const AngelMascot({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) => AnimatedAsset('angel',
      width: size, height: size, stateMachine: 'State Machine 1', fallback: _PaintedAngel(size: size));
}

class _PaintedAngel extends StatefulWidget {
  final double size;
  const _PaintedAngel({required this.size});
  @override
  State<_PaintedAngel> createState() => _PaintedAngelState();
}

class _PaintedAngelState extends State<_PaintedAngel> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(size: Size.square(widget.size), painter: _AngelPainter(_c.value)),
      );
}

class _AngelPainter extends CustomPainter {
  final double t;
  _AngelPainter(this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final u = s.width / 100;
    final bob = sin(t * 2 * pi) * 3 * u;
    final flap = sin(t * 2 * pi * 2) * .25;
    canvas.translate(0, bob);
    // Cánh.
    for (final dir in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(50 * u + dir * 12 * u, 52 * u);
      canvas.rotate(dir * (.35 + flap));
      final wing = Path()
        ..moveTo(0, 0)
        ..cubicTo(dir * 30 * u, -26 * u, dir * 44 * u, -6 * u, dir * 36 * u, 12 * u)
        ..cubicTo(dir * 26 * u, 6 * u, dir * 18 * u, 16 * u, 0, 8 * u)
        ..close();
      canvas.drawPath(wing, Paint()..color = const Color(0xFFEAF4FF));
      canvas.drawPath(
          wing,
          Paint()
            ..color = const Color(0xFFB9D6F2)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6 * u);
      canvas.restore();
    }
    // Áo.
    final robe = Path()
      ..moveTo(50 * u, 40 * u)
      ..quadraticBezierTo(70 * u, 62 * u, 72 * u, 92 * u)
      ..quadraticBezierTo(50 * u, 98 * u, 28 * u, 92 * u)
      ..quadraticBezierTo(30 * u, 62 * u, 50 * u, 40 * u);
    canvas.drawPath(
        robe,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xFFFFFFFF), Color(0xFFDDE9FF)])
              .createShader(Rect.fromLTWH(28 * u, 40 * u, 44 * u, 58 * u)));
    canvas.drawLine(Offset(40 * u, 66 * u), Offset(60 * u, 66 * u),
        Paint()
          ..color = const Color(0xFFE9B949)
          ..strokeWidth = 3 * u
          ..strokeCap = StrokeCap.round);
    // Đầu.
    final head = Offset(50 * u, 34 * u);
    canvas.drawCircle(head, 15 * u, Paint()..color = const Color(0xFFFFE0C2));
    final hair = Path()
      ..addArc(Rect.fromCircle(center: head, radius: 15.5 * u), pi * 1.05, pi * .9);
    canvas.drawPath(
        hair,
        Paint()
          ..color = const Color(0xFF8A5A3B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * u);
    // Mắt cười + má hồng.
    final eye = Paint()
      ..color = const Color(0xFF3B2A20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * u
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCircle(center: head + Offset(-5.5 * u, 1 * u), radius: 2.6 * u), pi, pi, false, eye);
    canvas.drawArc(Rect.fromCircle(center: head + Offset(5.5 * u, 1 * u), radius: 2.6 * u), pi, pi, false, eye);
    canvas.drawArc(Rect.fromCircle(center: head + Offset(0, 6 * u), radius: 4 * u), .2, pi - .4, false, eye);
    final cheek = Paint()..color = const Color(0xFFFF9EB1).withValues(alpha: .6);
    canvas.drawCircle(head + Offset(-9 * u, 6 * u), 2.6 * u, cheek);
    canvas.drawCircle(head + Offset(9 * u, 6 * u), 2.6 * u, cheek);
    // Vầng sáng phát quang.
    final glow = .6 + .4 * sin(t * 2 * pi * 2).abs();
    final halo = Rect.fromCenter(center: head - Offset(0, 21 * u), width: 26 * u, height: 7 * u);
    canvas.drawOval(halo.inflate(4 * u * glow), Paint()..color = const Color(0xFFFFE27A).withValues(alpha: .35 * glow));
    canvas.drawOval(
        halo,
        Paint()
          ..color = const Color(0xFFE9B949)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 * u);
  }

  @override
  bool shouldRepaint(_AngelPainter old) => old.t != t;
}

/// Bong bóng lời nói của Thiên Thần Nhỏ, chữ hiện dần.
class AngelSays extends StatelessWidget {
  final String text;
  final double mascotSize;
  const AngelSays(this.text, {super.key, this.mascotSize = 72});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      AngelMascot(size: mascotSize),
      const SizedBox(width: 6),
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomRight: Radius.circular(18),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: TypewriterText(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: scheme.onPrimaryContainer)),
        ),
      ),
    ]);
  }
}

/// Chữ hiện dần từng ký tự.
class TypewriterText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration perChar;
  const TypewriterText(this.text, {super.key, this.style, this.perChar = const Duration(milliseconds: 22)});
  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.perChar * max(1, widget.text.length))..forward();
  }

  @override
  void didUpdateWidget(TypewriterText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _c.duration = widget.perChar * max(1, widget.text.length);
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final n = (widget.text.characters.length * _c.value).round();
          final shown = widget.text.characters.take(n).toString();
          final hidden = widget.text.characters.skip(n).toString();
          return Text.rich(TextSpan(children: [
            TextSpan(text: shown),
            TextSpan(text: hidden, style: const TextStyle(color: Colors.transparent)),
          ]), style: widget.style);
        },
      );
}

/// Thẻ lật 3D (flashcard hỏi–đáp).
class FlipCard extends StatefulWidget {
  final Widget front;
  final Widget back;
  final bool flipped;
  final VoidCallback? onTap;
  const FlipCard({super.key, required this.front, required this.back, required this.flipped, this.onTap});
  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 520), value: widget.flipped ? 1 : 0);
  @override
  void didUpdateWidget(FlipCard old) {
    super.didUpdateWidget(old);
    if (widget.flipped != old.flipped) widget.flipped ? _c.forward() : _c.reverse();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final v = Curves.easeInOutBack.transform(_c.value).clamp(0.0, 1.0);
          final angle = v * pi;
          final showBack = angle > pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: showBack
                ? Transform(alignment: Alignment.center, transform: Matrix4.identity()..rotateY(pi), child: widget.back)
                : widget.front,
          );
        },
      ),
    );
  }
}

/// Nền mềm chuyển động: các đốm màu trôi chậm + sao lấp lánh (buổi tối).
class FloatingBackground extends StatefulWidget {
  final Color color;
  final bool stars;
  final Widget? child;
  const FloatingBackground({super.key, required this.color, this.stars = false, this.child});
  @override
  State<FloatingBackground> createState() => _FloatingBackgroundState();
}

class _FloatingBackgroundState extends State<FloatingBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => CustomPaint(painter: _BlobPainter(_c.value, widget.color, widget.stars)),
          ),
        ),
        if (widget.child != null) widget.child!,
      ]);
}

class _BlobPainter extends CustomPainter {
  final double t;
  final Color color;
  final bool stars;
  _BlobPainter(this.t, this.color, this.stars);
  @override
  void paint(Canvas canvas, Size s) {
    final tau = 2 * pi * t;
    final blobs = [
      (Offset(s.width * (.2 + .08 * sin(tau)), s.height * (.18 + .05 * cos(tau))), s.width * .5, .16),
      (Offset(s.width * (.85 + .06 * cos(tau)), s.height * (.4 + .06 * sin(tau))), s.width * .45, .12),
      (Offset(s.width * (.4 + .07 * sin(tau + 2)), s.height * (.85 + .04 * cos(tau + 1))), s.width * .55, .1),
    ];
    for (final (c, r, a) in blobs) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [color.withValues(alpha: a), color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
    if (stars) {
      final rnd = Random(3);
      for (var i = 0; i < 40; i++) {
        final p = Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height);
        final tw = (sin(tau * 4 + i * 1.7) + 1) / 2;
        canvas.drawCircle(p, .8 + tw * 1.6, Paint()..color = Colors.white.withValues(alpha: .25 + tw * .6));
      }
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.t != t || old.color != color;
}

/// Ngôi sao lấp lánh nhỏ trang trí (vd. quanh huy hiệu mới).
class Twinkle extends StatefulWidget {
  final double size;
  final Color color;
  const Twinkle({super.key, this.size = 18, this.color = const Color(0xFFFFD45A)});
  @override
  State<Twinkle> createState() => _TwinkleState();
}

class _TwinkleState extends State<Twinkle> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: Duration(milliseconds: 1200 + Random().nextInt(900)))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: CurvedAnimation(parent: _c, curve: Curves.easeInOut).drive(Tween(begin: .5, end: 1.0)),
        child: RotationTransition(
          turns: _c.drive(Tween(begin: 0, end: .12)),
          child: Icon(Icons.auto_awesome, size: widget.size, color: widget.color),
        ),
      );
}
