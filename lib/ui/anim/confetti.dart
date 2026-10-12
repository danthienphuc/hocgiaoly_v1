import 'dart:math';

import 'package:flutter/material.dart';

/// Pháo giấy nhẹ nhàng (vẽ bằng code, không cần asset). Dùng khi ăn mừng cột mốc.
class ConfettiBurst extends StatefulWidget {
  final int count;
  final Duration duration;
  final List<Color>? colors;

  /// Nếu có, bắn thêm biểu tượng (🌸, ⭐…) thay cho một phần mảnh giấy.
  final List<String> emojis;
  final VoidCallback? onDone;
  const ConfettiBurst({
    super.key,
    this.count = 70,
    this.duration = const Duration(milliseconds: 2600),
    this.colors,
    this.emojis = const [],
    this.onDone,
  });

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _Piece {
  final double angle;
  final double speed;
  final double spin;
  final double size;
  final Color color;
  final String? emoji;
  final double wobble;
  final double startX;
  _Piece(this.angle, this.speed, this.spin, this.size, this.color, this.emoji, this.wobble, this.startX);
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration)
    ..forward().whenComplete(() => widget.onDone?.call());
  late final List<_Piece> _pieces;

  @override
  void initState() {
    super.initState();
    final r = Random();
    final colors = widget.colors ??
        const [Color(0xFFFFC94D), Color(0xFFFF7EA8), Color(0xFF7AD3FF), Color(0xFF8BE28B), Color(0xFFB79CFF)];
    _pieces = List.generate(widget.count, (i) {
      final useEmoji = widget.emojis.isNotEmpty && i % 4 == 0;
      return _Piece(
        -pi / 2 + (r.nextDouble() - .5) * pi * .9,
        420 + r.nextDouble() * 520,
        (r.nextDouble() - .5) * 12,
        6 + r.nextDouble() * 7,
        colors[i % colors.length],
        useEmoji ? widget.emojis[i % widget.emojis.length] : null,
        r.nextDouble() * 2 * pi,
        .3 + r.nextDouble() * .4,
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(painter: _ConfettiPainter(_pieces, _c.value, widget.duration), size: Size.infinite),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_Piece> pieces;
  final double t;
  final Duration duration;
  _ConfettiPainter(this.pieces, this.t, this.duration);

  @override
  void paint(Canvas canvas, Size size) {
    final secs = t * duration.inMilliseconds / 1000;
    const g = 900.0;
    final fade = t < .75 ? 1.0 : (1 - (t - .75) / .25).clamp(0.0, 1.0);
    for (final p in pieces) {
      final x0 = size.width * p.startX;
      final y0 = size.height * .55;
      final dx = cos(p.angle) * p.speed * secs * .8 + sin(secs * 3 + p.wobble) * 18;
      final dy = sin(p.angle) * p.speed * secs + .5 * g * secs * secs * .55;
      final pos = Offset(x0 + dx, y0 + dy);
      if (pos.dy > size.height + 40) continue;
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.spin * secs);
      if (p.emoji != null) {
        final tp = TextPainter(
          text: TextSpan(text: p.emoji, style: TextStyle(fontSize: p.size * 2.6, color: Colors.black.withValues(alpha: fade))),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      } else {
        final paint = Paint()..color = p.color.withValues(alpha: fade);
        final flip = cos(secs * 6 + p.wobble).abs();
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 1.6 * flip + 1),
              const Radius.circular(2)),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
