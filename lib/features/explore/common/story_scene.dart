import 'dart:math';

import 'package:flutter/material.dart';

import 'explore_common.dart';

/// Bảng màu cho một "cảnh" (trời, đồi xa, đồi gần, mặt trời/trăng).
class ScenePalette {
  final Color skyTop;
  final Color skyBottom;
  final Color hillFar;
  final Color hillNear;
  final Color orb;
  final bool isNight;
  const ScenePalette(this.skyTop, this.skyBottom, this.hillFar, this.hillNear, this.orb, {this.isNight = false});

  static const dawn = ScenePalette(Color(0xFFFFC3A0), Color(0xFFFFF1D6), Color(0xFFE9A97B), Color(0xFFC98B5E), Color(0xFFFFE08A));
  static const day = ScenePalette(Color(0xFF8FD3FF), Color(0xFFE6F7FF), Color(0xFF9ED39A), Color(0xFF59B36B), Color(0xFFFFE27A));
  static const desert =
      ScenePalette(Color(0xFFFFD58A), Color(0xFFFFF4DC), Color(0xFFE8C37E), Color(0xFFCFA15A), Color(0xFFFFF0B3));
  static const sea = ScenePalette(Color(0xFF7FC8F8), Color(0xFFDDF3FF), Color(0xFF5AA9E6), Color(0xFF2F7DC0), Color(0xFFFFF4B0));
  static const meadow =
      ScenePalette(Color(0xFFB8E1FF), Color(0xFFF5FFF0), Color(0xFFB5E08C), Color(0xFF7CC26B), Color(0xFFFFE9A0));
  static const sunset =
      ScenePalette(Color(0xFFFF9A8B), Color(0xFFFFE3C2), Color(0xFFD9777A), Color(0xFF9B5C7A), Color(0xFFFFD27A));
  static const night =
      ScenePalette(Color(0xFF1B1F4B), Color(0xFF3B3F7A), Color(0xFF2C2F5E), Color(0xFF1E2148), Color(0xFFFFF6D5), isNight: true);
  static const dusk = ScenePalette(Color(0xFF6C5B9E), Color(0xFFE7C6D9), Color(0xFF7E6AA8), Color(0xFF594A86), Color(0xFFFFE3B0));

  static const all = [day, dawn, meadow, desert, sea, sunset, dusk];

  /// Chọn bảng màu theo nội dung emoji (trăng/sao → đêm, sóng/thuyền → biển…) hoặc theo thứ tự trang.
  static ScenePalette pick(String emoji, int seed) {
    if (RegExp('🌙|⭐|🌟|🌃|🌌|✨🌙|🕯').hasMatch(emoji)) return night;
    if (RegExp('🌊|⛵|🚣|🐟|🐠|🎣|🛶').hasMatch(emoji)) return sea;
    if (RegExp('🐪|🏜|🌴').hasMatch(emoji)) return desert;
    if (RegExp('🌅|🌄').hasMatch(emoji)) return dawn;
    return all[seed.abs() % all.length];
  }
}

/// "Tranh" của một trang truyện: nền chuyển màu + đồi + mây trôi + emoji lớn nảy nhẹ.
/// [parallax] (≈ -1..1) là độ lệch so với trang đang xem — các lớp trượt với tốc độ khác nhau.
class StoryScene extends StatefulWidget {
  final String emoji;
  final int seed;
  final double parallax;
  final ScenePalette? palette;
  final double emojiScale;
  const StoryScene({super.key, required this.emoji, this.seed = 0, this.parallax = 0, this.palette, this.emojiScale = 1});

  @override
  State<StoryScene> createState() => _StorySceneState();
}

class _StorySceneState extends State<StoryScene> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 8));
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = motionOff(context);
    if (_still) {
      _c.stop();
      _c.value = .25;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette ?? ScenePalette.pick(widget.emoji, widget.seed);
    final glyphs =
        widget.emoji.trim().isEmpty ? const ['✨'] : widget.emoji.trim().characters.where((c) => c.trim().isNotEmpty).toList();
    final decor = _decorFor(palette, widget.seed);
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      final big = min(h * .34, (w * .78) / max(1, glyphs.length)) * widget.emojiScale;
      return AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final px = widget.parallax;
          return Stack(clipBehavior: Clip.hardEdge, children: [
            Positioned.fill(child: CustomPaint(painter: _ScenePainter(palette, t, px, widget.seed))),
            // Lớp trang trí ở giữa: trôi chậm, lệch theo parallax vừa phải.
            for (var i = 0; i < decor.length; i++)
              Positioned(
                left: w * decor[i].$2 + sin(t * 2 * pi + i) * 10 - px * w * .35,
                top: h * decor[i].$3 + cos(t * 2 * pi * (i.isEven ? 1 : 2) + i) * 6,
                child: Opacity(
                  opacity: .75,
                  child: Text(decor[i].$1, style: TextStyle(fontSize: h * .075 + i * 2)),
                ),
              ),
            // Nhân vật chính: emoji lớn, nảy nhẹ, lệch mạnh nhất theo parallax.
            Positioned.fill(
              child: Transform.translate(
                offset: Offset(-px * w * .55, h * .04),
                child: Center(
                  // FittedBox: emoji ghép (ZWJ) có thể hiện thành nhiều ký tự trên máy thiếu glyph → không tràn.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < glyphs.length; i++)
                        Transform.translate(
                          offset: Offset(0, -((sin(t * 2 * pi * 2 + i * 1.3) + 1) / 2) * h * .035),
                          child: Transform.rotate(
                            angle: sin(t * 2 * pi + i) * .05,
                            child: Transform.scale(
                              scaleY: 1 + sin(t * 2 * pi * 2 + i * 1.3) * .025,
                              child: Text(glyphs[i], style: TextStyle(fontSize: big, height: 1.1)),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
            ),
          ]);
        },
      );
    });
  }

  List<(String, double, double)> _decorFor(ScenePalette p, int seed) {
    final rnd = Random(seed * 13 + 7);
    final pool = p.isNight ? const ['⭐', '✨', '🌟'] : const ['☁️', '🕊️', '🌿', '🌸', '🦋', '☁️'];
    return List.generate(3, (i) {
      final e = pool[rnd.nextInt(pool.length)];
      return (e, .05 + rnd.nextDouble() * .8, .06 + rnd.nextDouble() * .25);
    });
  }
}

class _ScenePainter extends CustomPainter {
  final ScenePalette p;
  final double t;
  final double px;
  final int seed;
  _ScenePainter(this.p, this.t, this.px, this.seed);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final rect = Offset.zero & s;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.skyTop, p.skyBottom])
              .createShader(rect));

    // Mặt trời / mặt trăng: lớp xa nhất, gần như đứng yên.
    final orbC = Offset(w * (.78 - px * .08), h * (.2 + sin(t * 2 * pi) * .01));
    canvas.drawCircle(
        orbC,
        h * .22,
        Paint()
          ..shader = RadialGradient(colors: [p.orb.withValues(alpha: .55), p.orb.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: orbC, radius: h * .22)));
    canvas.drawCircle(orbC, h * .075, Paint()..color = p.orb);
    if (p.isNight) {
      canvas.drawCircle(orbC + Offset(h * .03, -h * .015), h * .065, Paint()..color = p.skyTop);
      final rnd = Random(seed);
      for (var i = 0; i < 26; i++) {
        final pt = Offset(rnd.nextDouble() * w - px * w * .05, rnd.nextDouble() * h * .55);
        final tw = (sin(t * 2 * pi * 3 + i) + 1) / 2;
        canvas.drawCircle(pt, .8 + tw * 1.5, Paint()..color = Colors.white.withValues(alpha: .3 + tw * .6));
      }
    }

    // Mây trôi (lớp xa).
    if (!p.isNight) {
      final cloud = Paint()..color = Colors.white.withValues(alpha: .85);
      for (var i = 0; i < 3; i++) {
        final speed = .5 + i * .25;
        final x = ((t * speed + i * .37) % 1.2 - .1) * w - px * w * .15;
        final y = h * (.12 + i * .1);
        final r = h * (.045 + i * .01);
        canvas.drawCircle(Offset(x, y), r, cloud);
        canvas.drawCircle(Offset(x + r * 1.1, y + r * .2), r * .85, cloud);
        canvas.drawCircle(Offset(x - r * 1.0, y + r * .25), r * .7, cloud);
      }
    }

    // Đồi xa & đồi gần — trượt ngang với tốc độ khác nhau (parallax).
    void hill(Color c, double baseY, double amp, double shift, double freq) {
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w + 8; x += 8) {
        final y = h * baseY + sin((x / w) * pi * freq + shift) * h * amp;
        path.lineTo(x, y);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, Paint()..color = c);
    }

    hill(p.hillFar, .7, .05, seed * .7 + px * 1.2, 2.2);
    hill(p.hillNear, .82, .04, seed * 1.3 + px * 2.6 + 1, 3.1);
    // Cỏ / gợn nhỏ ở tiền cảnh.
    final blade = Paint()
      ..color = Color.lerp(p.hillNear, Colors.white, .25)!.withValues(alpha: .7)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 14; i++) {
      final x = ((i / 14) * w - px * w * .9) % (w + 20);
      final y = h * .93 + (i % 3) * 3;
      final sway = sin(t * 2 * pi * 2 + i) * 3;
      canvas.drawLine(Offset(x, y), Offset(x + sway, y - 9), blade);
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.t != t || old.px != px || old.p != p;
}
