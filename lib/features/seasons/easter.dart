import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../rewards/reward_common.dart';
import 'christmas.dart' show RealLifeTip;
import 'lent.dart';
import 'season_mode.dart';

/// Ngày Phục Sinh để hiển thị: Phục Sinh năm nay nếu chưa hết 50 ngày, nếu không thì năm sau.
DateTime easterFor(DateTime today) {
  final e = Liturgy.easter(today.year);
  return today.isAfter(e.add(const Duration(days: 49))) ? Liturgy.easter(today.year + 1) : e;
}

/// Mùa Phục Sinh (#94): vườn nở hoa, đếm 50 ngày Alleluia, chuỗi niềm vui, lọ hạt nở hoa.
class EasterView extends StatefulWidget {
  final DateTime today;
  const EasterView({super.key, required this.today});
  @override
  State<EasterView> createState() => _EasterViewState();
}

class _EasterViewState extends State<EasterView> with TickerProviderStateMixin {
  late final AnimationController _bloom = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  late final AnimationController _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 7));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _bloom.value = 1;
      _ambient.stop();
    } else {
      if (_bloom.value == 0) _bloom.forward();
      if (!_ambient.isAnimating) _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _bloom.dispose();
    _ambient.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _joys => Map<String, dynamic>.from(AppState.i.extraGet<Map>('alleluiaJoys') ?? const {});

  Future<void> _addJoy() async {
    final g = AppState.i.group;
    final t = await askText(
      context,
      title: g == AgeGroup.chienCon ? 'Hôm nay con vui vì điều gì? (bố mẹ ghi giúp con)' : 'Một niềm vui hôm nay',
      hint: 'Ví dụ: được cả nhà đi lễ cùng nhau',
      action: 'Alleluia!',
    );
    if (t == null || !mounted) return;
    final m = _joys..[ymd(widget.today)] = t;
    AppState.i.extraSet('alleluiaJoys', m);
    AppState.i.celebrate('🌅', 'Alleluia!', t);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final today = widget.today;
    final e = easterFor(today);
    final pentecost = e.add(const Duration(days: 49));
    final inEaster = !today.isBefore(e) && !today.isAfter(pentecost);
    final day = today.difference(e).inDays + 1;
    final beans = beansInLent(e.year);
    final joys = _joys.entries.toList()..sort((a, b) => b.key.compareTo(a.key));
    final ascension = e.add(const Duration(days: 42));
    final waitingSpirit = !today.isBefore(ascension) && today.isBefore(pentecost);
    final intro = switch (g) {
      AgeGroup.chienCon => 'Chúa Giêsu đã sống lại! Vườn nở đầy hoa. Mỗi ngày mình hát "Alleluia" và kể một niềm vui.',
      AgeGroup.chungNhan => 'Năm mươi ngày mừng Chúa sống lại — mỗi ngày ghi một niềm vui vào chuỗi Alleluia.',
      AgeGroup.monDe => 'Năm mươi ngày Phục Sinh: tập nhận ra Chúa Phục Sinh trong những niềm vui thường ngày.',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        child: SizedBox(
          height: g == AgeGroup.chienCon ? 250 : 220,
          child: Stack(children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([_bloom, _ambient]),
                builder: (_, __) => CustomPaint(
                  painter: _EasterGardenPainter(bloom: Curves.easeOut.transform(_bloom.value), t: _ambient.value, extra: min(beans, 30)),
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: AnimatedAsset('sunrise', width: 72, height: 72, fallback: const SizedBox()),
            ),
            const Positioned(left: 30, top: 24, child: Twinkle(size: 14, color: Colors.white)),
            const Positioned(left: 120, top: 46, child: Twinkle(size: 10, color: Colors.white)),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Row(children: [
        ProgressRing(
          value: inEaster ? day / 50 : 0,
          size: 72,
          color: const Color(0xFFF0B429),
          center: Text(inEaster ? '$day' : '🌅', style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              inEaster ? 'Ngày thứ $day trong 50 ngày Alleluia' : 'Phục Sinh năm nay: ${dayMonth(e)}/${e.year}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              inEaster
                  ? (day < 50 ? 'Còn ${50 - day} ngày tới lễ Chúa Thánh Thần Hiện Xuống.' : 'Hôm nay lễ Chúa Thánh Thần Hiện Xuống!')
                  : 'Còn ${e.difference(today).inDays} ngày nữa.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ]),
        ),
      ]),
      const SizedBox(height: 10),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(intro, style: Theme.of(context).textTheme.bodyLarge)),
        if (g.readAloudEverywhere) SpeakButton(intro),
      ]),
      if (waitingSpirit) ...[
        const SizedBox(height: 14),
        SoftPanel(
          color: const Color(0xFFD64545),
          child: Row(children: [
            AnimatedAsset('dove', width: 56, height: 56, fallback: const Text('🕊️', style: TextStyle(fontSize: 36))),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Chín ngày chờ Chúa Thánh Thần: mỗi ngày tìm hiểu một ơn Chúa Thánh Thần.',
                  style: Theme.of(context).textTheme.bodyLarge),
            ),
          ]),
        ),
      ],
      if (beans > 0) ...[
        const SectionTitle('Lọ hạt đã nở hoa', emoji: '🌸'),
        AnimatedBuilder(
          animation: _bloom,
          builder: (_, __) => BeanJar(beans: beans, bloom: inEaster ? Curves.easeInOut.transform(_bloom.value) : 0, height: 220),
        ),
        Text('Mỗi hy sinh Mùa Chay đã nở thành một bông hoa.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
      ],
      const SectionTitle('Chuỗi Alleluia', emoji: '🎶'),
      if (joys.isEmpty)
        Text('Chưa có niềm vui nào trong chuỗi. Hôm nay ${g.you} vui vì điều gì?', style: Theme.of(context).textTheme.bodyLarge)
      else
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < joys.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF0B429).withValues(alpha: .16),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text('${vnDate(joys[i].key)} · ${joys[i].value}', style: Theme.of(context).textTheme.bodyMedium),
            ).animate(delay: (40 * min(i, 10)).ms).fadeIn().scaleXY(begin: .8, curve: Curves.easeOutBack),
        ]),
      const SizedBox(height: 12),
      BigButton(
        joys.any((x) => x.key == ymd(today)) ? 'Đổi niềm vui hôm nay' : 'Ghi một niềm vui hôm nay',
        key: const Key('alleluia-add'),
        emoji: '🌅',
        onPressed: inEaster ? _addJoy : null,
      ),
      const SizedBox(height: 16),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Kể cho ông bà nghe: Chúa Giêsu đã sống lại!',
          AgeGroup.chungNhan => 'Mời một người bạn cùng đi lễ Hiện Xuống.',
          AgeGroup.monDe => 'Tham gia một việc phục vụ của giới trẻ giáo xứ.',
        },
      ),
    ]);
  }
}

class _EasterGardenPainter extends CustomPainter {
  final double bloom;
  final double t;
  final int extra;
  _EasterGardenPainter({required this.bloom, required this.t, required this.extra});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final tau = 2 * pi * t;
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xFF6B4E8F), const Color(0xFF8FD3FF), bloom)!,
            Color.lerp(const Color(0xFFE59AA0), const Color(0xFFFFF1C9), bloom)!,
          ],
        ).createShader(Offset.zero & s),
    );
    // Mặt trời mọc.
    final sun = Offset(w * .3, h * (.75 - .45 * bloom));
    canvas.drawCircle(
      sun,
      h * .3,
      Paint()
        ..shader = RadialGradient(colors: [const Color(0xFFFFE27A).withValues(alpha: .8), const Color(0x00FFE27A)])
            .createShader(Rect.fromCircle(center: sun, radius: h * .3)),
    );
    canvas.save();
    canvas.translate(sun.dx, sun.dy);
    canvas.rotate(tau / 4);
    final ray = Paint()
      ..color = const Color(0xFFFFD45A).withValues(alpha: .5)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = i * pi / 6;
      canvas.drawLine(Offset(cos(a), sin(a)) * h * .12, Offset(cos(a), sin(a)) * h * .17, ray);
    }
    canvas.restore();
    canvas.drawCircle(sun, h * .09, Paint()..color = const Color(0xFFFFD45A));
    // Đồi + ngôi mộ trống, tảng đá đã lăn ra.
    final hill = Path()
      ..moveTo(0, h * .72)
      ..quadraticBezierTo(w * .35, h * .6, w * .7, h * .66)
      ..quadraticBezierTo(w * .9, h * .7, w, h * .64)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill, Paint()..color = const Color(0xFF6CC27A));
    final tomb = Offset(w * .78, h * .6);
    canvas.drawOval(Rect.fromCenter(center: tomb, width: w * .26, height: h * .3), Paint()..color = const Color(0xFF9E9A92));
    canvas.drawOval(Rect.fromCenter(center: tomb + Offset(0, h * .04), width: w * .1, height: h * .14), Paint()..color = const Color(0xFF3B3530));
    canvas.drawCircle(tomb + Offset(w * .12, h * .08), h * .08, Paint()..color = const Color(0xFFB5B0A7));
    // Hoa huệ trắng nở dần.
    final n = 16 + extra;
    for (var i = 0; i < n; i++) {
      final r = Random(i * 7 + 1);
      final x = r.nextDouble() * w;
      final y = h * (.74 + r.nextDouble() * .24);
      final p = ((bloom - i / n * .5) / .5).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final sway = sin(tau * 2 + i) * 2;
      canvas.drawLine(Offset(x, y), Offset(x + sway, y - 12 * p), Paint()
        ..color = const Color(0xFF3E9B4F)
        ..strokeWidth = 1.6);
      final c = Offset(x + sway, y - 12 * p);
      final petal = Paint()..color = i.isEven ? Colors.white : const Color(0xFFFFF1A8);
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * pi / 5 + tau * .1;
        canvas.drawCircle(c + Offset(cos(a), sin(a)) * 4 * p, 3.2 * p, petal);
      }
      canvas.drawCircle(c, 2 * p, Paint()..color = const Color(0xFFFFC94D));
    }
    // Bướm.
    for (var i = 0; i < 3; i++) {
      final bx = w * (.2 + .6 * (sin(tau + i * 2) + 1) / 2);
      final by = h * (.35 + .12 * sin(tau * 2 + i));
      final flap = sin(tau * 14 + i).abs();
      final col = [const Color(0xFFFFA94D), const Color(0xFFB79CFF), const Color(0xFFFF7EA8)][i];
      final paint = Paint()..color = col.withValues(alpha: .9 * bloom);
      final span = 5 + 4 * flap;
      canvas.drawOval(Rect.fromCenter(center: Offset(bx - span / 2, by), width: span, height: 9), paint);
      canvas.drawOval(Rect.fromCenter(center: Offset(bx + span / 2, by), width: span, height: 9), paint);
    }
  }

  @override
  bool shouldRepaint(_EasterGardenPainter old) => old.bloom != bloom || old.t != t || old.extra != extra;
}
