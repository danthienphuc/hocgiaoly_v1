import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../core/models.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../rewards/reward_common.dart';

/// Hang đá + máng cỏ vẽ bằng code (#92). Mỗi việc lành là một cọng rơm rơi vào máng cỏ.
/// Hài Nhi luôn đến, dù máng cỏ có ít hay nhiều rơm.
class MangerScene extends StatefulWidget {
  final int straws;
  final bool baby;
  final bool shepherds;
  final bool magi;
  final bool animals;
  final double height;
  const MangerScene({
    super.key,
    required this.straws,
    this.baby = false,
    this.shepherds = false,
    this.magi = false,
    this.animals = true,
    this.height = 260,
  });
  @override
  State<MangerScene> createState() => _MangerSceneState();
}

class _MangerSceneState extends State<MangerScene> with TickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 6));
  late final AnimationController _fall = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  int _seed = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _ambient.stop();
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  @override
  void didUpdateWidget(MangerScene old) {
    super.didUpdateWidget(old);
    if (widget.straws > old.straws && !motionOff(context)) {
      _seed++;
      _fall.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ambient.dispose();
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpace.radius),
      child: SizedBox(
        height: widget.height,
        child: Stack(children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: Listenable.merge([_ambient, _fall]),
                builder: (_, __) {
                  final falling = _fall.isAnimating;
                  return CustomPaint(
                    painter: _MangerPainter(
                      straws: falling ? max(0, widget.straws - 1) : widget.straws,
                      fallT: falling ? _fall.value : -1,
                      seed: _seed,
                      t: _ambient.value,
                      baby: widget.baby,
                    ),
                  );
                },
              ),
            ),
          ),
          const Positioned(left: 24, top: 18, child: Twinkle(size: 12, color: Colors.white)),
          const Positioned(right: 36, top: 54, child: Twinkle(size: 10, color: Colors.white)),
          const Positioned(left: 90, top: 40, child: Twinkle(size: 9, color: Colors.white)),
          if (widget.animals) ...[
            const Positioned(left: 14, bottom: 14, child: Text('🐂', style: TextStyle(fontSize: 34))),
            const Positioned(right: 14, bottom: 14, child: Text('🫏', style: TextStyle(fontSize: 34))),
          ],
          if (widget.shepherds) const Positioned(left: 56, bottom: 8, child: Text('🐑', style: TextStyle(fontSize: 26))),
          if (widget.magi) const Positioned(right: 56, bottom: 54, child: Text('👑 👑 👑', style: TextStyle(fontSize: 18))),
        ]),
      ),
    );
  }
}

class _MangerPainter extends CustomPainter {
  final int straws;
  final double fallT;
  final int seed;
  final double t;
  final bool baby;
  _MangerPainter({required this.straws, required this.fallT, required this.seed, required this.t, required this.baby});

  static const strawColors = [Color(0xFFE8C15A), Color(0xFFD4A63C), Color(0xFFF2D27A)];

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final tau = 2 * pi * t;
    // Trời đêm.
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF15183F), Color(0xFF3A2E6E), Color(0xFF5B4A86)],
        ).createShader(Offset.zero & s),
    );
    final rnd = Random(11);
    for (var i = 0; i < 34; i++) {
      final p = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * .45);
      final tw = (sin(tau * 3 + i * 1.3) + 1) / 2;
      canvas.drawCircle(p, .7 + tw * 1.3, Paint()..color = Colors.white.withValues(alpha: .3 + tw * .6));
    }
    // Ngôi sao Bêlem + tia sáng xoay + luồng sáng xuống hang đá.
    final star = Offset(w * .62, h * .14);
    canvas.drawPath(
      Path()
        ..moveTo(star.dx - 6, star.dy)
        ..lineTo(w * .38, h * .78)
        ..lineTo(w * .62, h * .78)
        ..lineTo(star.dx + 6, star.dy)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFFFF1B0).withValues(alpha: .35), const Color(0x00FFF1B0)],
        ).createShader(Rect.fromLTRB(w * .38, star.dy, w * .62, h * .78)),
    );
    final glowR = h * .14 * (1 + .1 * sin(tau * 2));
    canvas.drawCircle(
      star,
      glowR,
      Paint()
        ..shader = RadialGradient(colors: [const Color(0xFFFFF1B0).withValues(alpha: .8), const Color(0x00FFF1B0)])
            .createShader(Rect.fromCircle(center: star, radius: glowR)),
    );
    canvas.save();
    canvas.translate(star.dx, star.dy);
    canvas.rotate(tau / 6);
    final ray = Paint()
      ..color = const Color(0xFFFFF1B0).withValues(alpha: .6)
      ..strokeWidth = 1.6;
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4;
      canvas.drawLine(Offset(cos(a), sin(a)) * 12, Offset(cos(a), sin(a)) * (i.isEven ? 30 : 20), ray);
    }
    canvas.restore();
    final sp = Path();
    for (var i = 0; i < 8; i++) {
      final r = i.isEven ? 13.0 : 4.5;
      final a = -pi / 2 + i * pi / 4;
      final p = star + Offset(cos(a), sin(a)) * r;
      i == 0 ? sp.moveTo(p.dx, p.dy) : sp.lineTo(p.dx, p.dy);
    }
    sp.close();
    canvas.drawPath(sp, Paint()..color = const Color(0xFFFFE27A));

    // Đất.
    canvas.drawRect(Rect.fromLTWH(0, h * .82, w, h * .18), Paint()..color = const Color(0xFF3B2C46));
    // Hang đá / chuồng: vách sau, cột, mái tranh.
    final cx = w / 2;
    final left = cx - min(w * .36, 150), right = cx + min(w * .36, 150);
    final roofY = h * .36, floorY = h * .84;
    canvas.drawRect(Rect.fromLTRB(left + 8, roofY, right - 8, floorY), Paint()..color = const Color(0xFF4A3426));
    // Ánh sáng ấm trong hang.
    canvas.drawCircle(
      Offset(cx, h * .72),
      w * .3,
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFD27A).withValues(alpha: baby ? .55 : .25),
          const Color(0x00FFD27A),
        ]).createShader(Rect.fromCircle(center: Offset(cx, h * .72), radius: w * .3)),
    );
    final post = Paint()..color = const Color(0xFF6E4A33);
    canvas.drawRect(Rect.fromLTRB(left + 4, roofY, left + 14, floorY), post);
    canvas.drawRect(Rect.fromLTRB(right - 14, roofY, right - 4, floorY), post);
    final roof = Path()
      ..moveTo(left - 16, roofY + 8)
      ..lineTo(cx, h * .2)
      ..lineTo(right + 16, roofY + 8)
      ..lineTo(right + 8, roofY + 18)
      ..lineTo(cx, h * .26)
      ..lineTo(left - 8, roofY + 18)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFFB08A4A));
    final thatch = Paint()
      ..color = const Color(0xFF8A6A34)
      ..strokeWidth = 1.4;
    for (var k = 0; k < 18; k++) {
      final f = k / 17;
      final top = Offset(left - 12 + (cx - left + 12) * f, roofY + 10 - (roofY - h * .2) * f);
      canvas.drawLine(top, top + const Offset(0, 9), thatch);
      final top2 = Offset(right + 12 - (right + 12 - cx) * f, roofY + 10 - (roofY - h * .2) * f);
      canvas.drawLine(top2, top2 + const Offset(0, 9), thatch);
    }

    // Máng cỏ.
    final mw = min(w * .36, 140.0), mh = h * .1;
    final mTop = h * .66;
    final trough = Path()
      ..moveTo(cx - mw / 2, mTop)
      ..lineTo(cx + mw / 2, mTop)
      ..lineTo(cx + mw * .36, mTop + mh)
      ..lineTo(cx - mw * .36, mTop + mh)
      ..close();
    final leg = Paint()
      ..color = const Color(0xFF7A4B2A)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx - mw * .36, mTop + mh * .4), Offset(cx - mw * .1, floorY), leg);
    canvas.drawLine(Offset(cx - mw * .1, mTop + mh * .4), Offset(cx - mw * .4, floorY), leg);
    canvas.drawLine(Offset(cx + mw * .36, mTop + mh * .4), Offset(cx + mw * .1, floorY), leg);
    canvas.drawLine(Offset(cx + mw * .1, mTop + mh * .4), Offset(cx + mw * .4, floorY), leg);

    // Rơm trong máng (lớp sau thành máng).
    final pile = min(1.0, straws / 50) * mh * .9;
    void straw(Canvas c, Offset o, double ang, double len, Color col) {
      c.drawLine(o - Offset(cos(ang), sin(ang)) * len / 2, o + Offset(cos(ang), sin(ang)) * len / 2, Paint()
        ..color = col
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round);
    }

    for (var i = 0; i < min(straws, 90); i++) {
      final r = Random(i * 31 + 7);
      final x = cx + (r.nextDouble() - .5) * mw * .9;
      final y = mTop + 4 - r.nextDouble() * (pile + 3);
      straw(canvas, Offset(x, y), (r.nextDouble() - .5) * 1.2, 12 + r.nextDouble() * 10, strawColors[i % 3]);
    }
    canvas.drawPath(trough, Paint()..color = const Color(0xFF9A6438));
    for (var k = 1; k < 3; k++) {
      canvas.drawLine(Offset(cx - mw * (.5 - k * .045), mTop + mh * k / 3), Offset(cx + mw * (.5 - k * .045), mTop + mh * k / 3),
          Paint()
            ..color = const Color(0xFF7A4B2A)
            ..strokeWidth = 1.5);
    }

    // Hài Nhi trên rơm.
    if (baby) {
      final b = Offset(cx, mTop - pile - 6);
      final halo = 22 + 3 * sin(tau * 2);
      canvas.drawCircle(
        b + const Offset(-14, -2),
        halo,
        Paint()
          ..shader = RadialGradient(colors: [const Color(0xFFFFF1B0).withValues(alpha: .9), const Color(0x00FFF1B0)])
              .createShader(Rect.fromCircle(center: b + const Offset(-14, -2), radius: halo)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: b + const Offset(4, 0), width: 40, height: 16), const Radius.circular(8)),
        Paint()..color = const Color(0xFFFFF8EC),
      );
      canvas.drawLine(b + const Offset(-6, -5), b + const Offset(-6, 5), Paint()
        ..color = const Color(0xFFE6D7BE)
        ..strokeWidth = 1.2);
      canvas.drawCircle(b + const Offset(-14, -2), 7.5, Paint()..color = const Color(0xFFFFDDBE));
    }

    // Cọng rơm đang rơi.
    if (fallT >= 0) {
      final r = Random(seed * 97 + 3);
      final startX = cx + (r.nextDouble() - .5) * w * .5;
      final endX = cx + (r.nextDouble() - .5) * mw * .7;
      final endY = mTop + 2 - pile;
      final p = Curves.easeIn.transform(min(1.0, fallT / .8));
      final bounce = fallT > .8 ? sin((fallT - .8) / .2 * pi) * 6 : 0.0;
      final pos = Offset(startX + (endX - startX) * p, -10 + (endY + 10) * p - bounce);
      straw(canvas, pos, fallT * 9 + r.nextDouble(), 20, const Color(0xFFFFE08A));
      if (fallT > .8) {
        final sparkle = Paint()..color = Colors.white.withValues(alpha: 1 - (fallT - .8) / .2);
        for (var k = 0; k < 6; k++) {
          final a = k * pi / 3;
          canvas.drawCircle(Offset(endX, endY) + Offset(cos(a), sin(a)) * (fallT - .8) * 90, 2, sparkle);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_MangerPainter old) =>
      old.t != t || old.fallT != fallT || old.straws != straws || old.baby != baby || old.seed != seed;
}

/// Khối "máng cỏ" dùng trong Mùa Vọng và Giáng Sinh: cảnh + nút đặt rơm.
class MangerSection extends StatelessWidget {
  final bool baby;
  final bool shepherds;
  final bool magi;
  final bool canAdd;
  const MangerSection({super.key, this.baby = false, this.shepherds = false, this.magi = false, this.canAdd = true});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      MangerScene(
        straws: s.progress.straws,
        baby: baby,
        shepherds: shepherds,
        magi: magi,
        animals: g != AgeGroup.monDe,
        height: g == AgeGroup.chienCon ? 280 : (g == AgeGroup.monDe ? 210 : 250),
      ),
      const SizedBox(height: 10),
      if (g != AgeGroup.chienCon)
        Text(
          s.progress.straws == 0 ? 'Máng cỏ đang chờ cọng rơm đầu tiên.' : '${s.progress.straws} cọng rơm trong máng cỏ.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      const SizedBox(height: 10),
      BigButton(
        g == AgeGroup.monDe ? 'Ghi một việc bác ái — thêm một cọng rơm' : '${g.youCap} vừa làm việc lành — đặt một cọng rơm',
        key: const Key('add-straw'),
        emoji: '🌾',
        onPressed: canAdd ? () => AppState.i.addStraw() : null,
      ),
      if (!canAdd)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('Cọng rơm được đặt trong Mùa Vọng và Mùa Giáng Sinh.',
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        ),
    ]);
  }
}

/// Mùa Giáng Sinh (#92).
class ChristmasView extends StatelessWidget {
  final DateTime today;
  const ChristmasView({super.key, required this.today});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final lit = Liturgy.of(today);
    final cy = today.month == 12 ? today.year : today.year - 1;
    final inSeason = lit.season == Season.christmas || lit.season == Season.advent;
    final baby = lit.season != Season.advent;
    final shepherds = baby && (lit.season != Season.christmas || !today.isBefore(DateTime(cy, 12, 25)));
    final magi = lit.season == Season.christmas && today.month == 1 && !today.isBefore(Liturgy.epiphany(cy + 1));
    final msg = 'Chúa Giêsu đến rồi! Chúa đến vì Chúa thương ${g.you}, chứ không phải vì ${g.you} giỏi. '
        'Mỗi cọng rơm là một lần ${g.you} nói "Con thương Chúa".';
    Verse? verse;
    for (final (v, _) in Content.i.allVerses) {
      if (v.ref.trim().startsWith('Lc 2,')) {
        verse = v;
        break;
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(baby ? msg : 'Hang đá đang chờ Chúa Hài Đồng.', style: Theme.of(context).textTheme.bodyLarge)),
        if (g.readAloudEverywhere) SpeakButton(msg),
      ]),
      const SizedBox(height: 12),
      MangerSection(baby: baby, shepherds: shepherds, magi: magi, canAdd: inSeason),
      if (verse != null) ...[
        const SizedBox(height: 16),
        ScriptureCard.verse(verse, label: 'Lời Chúa mùa Giáng Sinh'),
      ],
      const SizedBox(height: 16),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Cả nhà cùng làm hang đá thật; mỗi việc lành bỏ một cọng rơm giấy vào máng cỏ.',
          AgeGroup.chungNhan => 'Viết thiệp Giáng Sinh tặng ông bà, và hát một bài Giáng Sinh trong giờ kinh gia đình.',
          AgeGroup.monDe => 'Cùng giới trẻ giáo xứ đi thăm hoặc giúp một gia đình khó khăn.',
        },
      ),
    ]);
  }
}

/// Gợi ý "ra đời thật" — mỗi mùa một việc gia đình làm cùng nhau ngoài màn hình.
class RealLifeTip extends StatelessWidget {
  final String text;
  const RealLifeTip({super.key, required this.text});
  @override
  Widget build(BuildContext context) => SoftPanel(
        color: AppColors.leaf,
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('🏡', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ra đời thật', style: Theme.of(context).textTheme.titleSmall),
              Text(text, style: Theme.of(context).textTheme.bodyMedium),
            ]),
          ),
        ]),
      );
}
