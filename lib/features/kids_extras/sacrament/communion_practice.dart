// Tập rước lễ (#59 + lộ trình 🐑): giữ chay 1 giờ → xếp hàng → chắp tay → cúi đầu → «Mình Thánh Chúa Kitô» — «Amen»
// → rước bằng tay / bằng lưỡi → về chỗ cảm tạ. Có hoạt cảnh vẽ bằng code cho từng bước.
// Câu trích nguyên văn từ giáo án cấp I bài 34 (có ghi nguồn); phần mô tả từng bước là bản nháp.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../kx_common.dart';
import '../kx_data.dart';

class CommunionPracticeScreen extends StatefulWidget {
  const CommunionPracticeScreen({super.key});
  @override
  State<CommunionPracticeScreen> createState() => _CommunionPracticeScreenState();
}

class _CommunionPracticeScreenState extends State<CommunionPracticeScreen> {
  bool _amen = false;
  String _mode = 'hand';

  void _finish() {
    kxMarkPracticed('communion');
    final g = AppState.i.group;
    AppState.i.celebrate('🍞', g == AgeGroup.monDe ? 'Đã tập xong cách rước lễ' : 'Con đã tập rước lễ!',
        g == AgeGroup.monDe ? null : 'Mình cùng dọn lòng thật đẹp để đón Chúa Giêsu nhé.');
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final d = KidsExtras.data;
        final steps = d.communionSteps;
        if (steps.isEmpty) {
          return const AppPage(title: 'Tập rước lễ', children: [EmptyHint(emoji: '✍️', text: 'Bài tập đang được soạn.')]);
        }
        final g = AppState.i.group;
        const color = Color(0xFFF2A65A);
        return KxStepper(
          title: 'Tập rước lễ',
          color: color,
          finishLabel: g == AgeGroup.monDe ? 'Hoàn tất' : 'Con tập xong rồi',
          onFinish: _finish,
          scene: (context, i) => CommunionScene(stage: steps[i].id, mode: _mode, amen: _amen),
          steps: [
            for (var i = 0; i < steps.length; i++)
              KxStep(
                emoji: steps[i].emoji,
                title: steps[i].title,
                canNext: steps[i].id == 'amen' ? () => _amen : null,
                builder: (context) => _body(context, steps[i], i == 0 ? d.communionIntro : null),
              ),
          ],
        );
      });

  Widget _body(BuildContext context, KxCommunionStep s, String? intro) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (intro != null && intro.isNotEmpty) ...[KxGuide(intro), const SizedBox(height: 10)],
      if (s.id == 'amen') ...[
        _Line('Cha', s.priest ?? '', mine: false),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: kxDur(context, const Duration(milliseconds: 350)),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: _amen
              ? _Line(AppState.i.group == AgeGroup.monDe ? 'Bạn' : 'Con', s.reply ?? 'Amen', mine: true, key: const ValueKey('said'))
              : SizedBox(
                  key: const ValueKey('say'),
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('say-amen'),
                    style: FilledButton.styleFrom(minimumSize: const Size(64, 64), backgroundColor: AppColors.gold),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      setState(() => _amen = true);
                    },
                    icon: const Text('🙏', style: TextStyle(fontSize: 22)),
                    label: Text('Thưa: «${s.reply ?? 'Amen'}»', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  ),
                ),
        ),
        const SizedBox(height: 10),
      ],
      KxSpeakText(s.text),
      if (s.id == 'receive') ...[
        const SizedBox(height: 10),
        Row(children: [
          for (final (m, e, label) in const [('hand', '✋', 'Bằng tay'), ('tongue', '👅', 'Bằng lưỡi')]) ...[
            if (m == 'tongue') const SizedBox(width: 10),
            Expanded(
              child: Bouncy(
                key: ValueKey('receive-$m'),
                onTap: () => setState(() => _mode = m),
                child: AnimatedContainer(
                  duration: kxDur(context, const Duration(milliseconds: 250)),
                  constraints: const BoxConstraints(minHeight: 56),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _mode == m ? scheme.primaryContainer : scheme.surfaceContainerHighest.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _mode == m ? scheme.primary : Colors.transparent, width: 2),
                  ),
                  child: Text('$e  $label', style: t.titleSmall),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: kxDur(context, const Duration(milliseconds: 300)),
          child: KxSpeakText(_mode == 'hand' ? (s.hand ?? '') : (s.tongue ?? ''), key: ValueKey(_mode)),
        ),
      ],
      if (s.qaId != null && kxQa(s.qaId) != null) ...[const SizedBox(height: 10), KxQaCard(kxQa(s.qaId)!)],
      if (s.prayer != null) ...[
        const SizedBox(height: 10),
        KxPanel(
          color: AppColors.rose,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            KxSpeakText(s.prayer!, speak: true, style: t.titleMedium),
            const SizedBox(height: 6),
            const DraftTag(compact: true),
          ]),
        ),
      ],
      if (s.quote != null) ...[const SizedBox(height: 10), KxQuote(s.quote!, source: s.quoteSource)],
      if (s.id == 'thanks' && KidsExtras.data.communionPrayer.isNotEmpty) ...[
        const SizedBox(height: 10),
        KxQuote(KidsExtras.data.communionPrayer, source: KidsExtras.data.communionPrayerSource, color: AppColors.grape),
      ],
    ]);
  }
}

class _Line extends StatelessWidget {
  final String who;
  final String text;
  final bool mine;
  const _Line(this.who, this.text, {super.key, required this.mine});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        decoration: BoxDecoration(
          color: mine ? scheme.primaryContainer : scheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('$who: ', style: Theme.of(context).textTheme.labelLarge),
          Flexible(child: Text('«$text»', style: Theme.of(context).textTheme.titleMedium)),
          SpeakButton(text, size: 44),
        ]),
      ),
    ).animate().fadeIn(duration: kxDur(context, 300.ms)).slideY(begin: .2);
  }
}

// ───────────────────────────── Hoạt cảnh ─────────────────────────────

/// Cảnh nhà thờ vẽ bằng code: bàn thờ, nến, cha, hàng các em; mỗi bước một chuyển động.
class CommunionScene extends StatefulWidget {
  final String stage;
  final String mode;
  final bool amen;
  const CommunionScene({super.key, required this.stage, this.mode = 'hand', this.amen = false});
  @override
  State<CommunionScene> createState() => _CommunionSceneState();
}

class _CommunionSceneState extends State<CommunionScene> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (motionOff(context)) {
      _c.value = 1;
      _loop.value = .3;
    } else {
      _c.forward();
      _loop.repeat();
    }
  }

  @override
  void didUpdateWidget(CommunionScene old) {
    super.didUpdateWidget(old);
    if (old.stage != widget.stage || old.mode != widget.mode) {
      if (motionOff(context)) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_c, _loop]),
          builder: (context, _) => CustomPaint(
            painter: _ChurchPainter(
              stage: widget.stage,
              t: Curves.easeInOut.transform(_c.value),
              loop: _loop.value,
              mode: widget.mode,
              amen: widget.amen,
              kid: Theme.of(context).colorScheme.primary,
              dark: Theme.of(context).brightness == Brightness.dark,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );
}

class _ChurchPainter extends CustomPainter {
  final String stage;
  final double t;
  final double loop;
  final String mode;
  final bool amen;
  final Color kid;
  final bool dark;
  _ChurchPainter({
    required this.stage,
    required this.t,
    required this.loop,
    required this.mode,
    required this.amen,
    required this.kid,
    required this.dark,
  });

  static const _skin = Color(0xFFF6D2B4);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // Nền: ánh sáng ấm từ cung thánh.
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? [const Color(0xFF3A2F55), const Color(0xFF221D30)] : [const Color(0xFFFFF4D6), const Color(0xFFFCE3C0)],
        ).createShader(Offset.zero & s),
    );
    canvas.drawRect(Rect.fromLTWH(0, h * .76, w, h * .24), Paint()..color = dark ? const Color(0xFF3B3150) : const Color(0xFFE8C9A0));
    // Thánh giá + bàn thờ + nến.
    final cx = w * .55;
    final crossP = Paint()
      ..color = const Color(0xFF8D5B3A)
      ..strokeWidth = max(3, w * .012)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, h * .06), Offset(cx, h * .3), crossP);
    canvas.drawLine(Offset(cx - h * .07, h * .12), Offset(cx + h * .07, h * .12), crossP);
    final altar = Rect.fromCenter(center: Offset(cx, h * .46), width: w * .34, height: h * .14);
    canvas.drawRRect(RRect.fromRectAndRadius(altar, const Radius.circular(4)), Paint()..color = Colors.white);
    canvas.drawRect(Rect.fromLTWH(altar.left, altar.top, altar.width, h * .025), Paint()..color = AppColors.gold);
    for (final x in [altar.left + w * .03, altar.right - w * .03]) {
      canvas.drawRect(Rect.fromCenter(center: Offset(x, altar.top - h * .05), width: w * .014, height: h * .1),
          Paint()..color = const Color(0xFFFFF8E7));
      final fl = 1 + .15 * sin(loop * 2 * pi * 3 + x);
      canvas.drawOval(Rect.fromCenter(center: Offset(x, altar.top - h * .12), width: w * .018, height: h * .05 * fl),
          Paint()..color = const Color(0xFFFFB13B));
      canvas.drawCircle(Offset(x, altar.top - h * .12), h * .05,
          Paint()
            ..color = const Color(0xFFFFD27A).withValues(alpha: .25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    }

    final base = h * .9;
    final kidH = h * .42;
    final priestX = w * .66;
    // Vị trí em đang tập theo bước.
    double kidX = w * .44;
    double arms = 0, bow = 0, kneel = 0;
    Offset? host;
    var hostGlow = false;
    switch (stage) {
      case 'fast':
        kidX = w * .2;
        _clock(canvas, Offset(w * .4, h * .42), h * .16, t);
      case 'line':
        kidX = w * (.12 + .3 * t);
        for (var k = 1; k <= 2; k++) {
          _person(canvas, Offset(kidX - w * .12 * k, base), kidH * .96, colorFor('k$k'), arms: 1, alpha: .75);
        }
      case 'hands':
        arms = t;
      case 'bow':
        arms = 1;
        bow = sin(pi * t);
      case 'amen':
        arms = 1;
        host = Offset(priestX - w * .06, base - kidH * (.9 + .25 * t));
        hostGlow = amen;
      case 'receive':
        arms = mode == 'hand' ? 2 : 1;
        final start = Offset(priestX - w * .06, base - kidH * 1.1);
        final mouth = Offset(kidX, base - kidH * .82);
        final hands = Offset(kidX + w * .02, base - kidH * .5);
        if (mode == 'hand') {
          host = t < .5 ? Offset.lerp(start, hands, t * 2) : Offset.lerp(hands, mouth, (t - .5) * 2);
        } else {
          host = Offset.lerp(start, mouth, t);
        }
        if (t > .97) host = null;
      case 'thanks':
        arms = 1;
        kidX = w * (.44 - .28 * min(1, t / .6));
        kneel = t < .6 ? 0 : (t - .6) / .4;
        // ghế
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .05, base - h * .14, w * .26, h * .05), const Radius.circular(4)),
            Paint()..color = const Color(0xFFB07A4F));
        for (var k = 0; k < 4; k++) {
          final y = base - kidH * 1.1 - ((loop + k / 4) % 1) * h * .4;
          final tp = TextPainter(text: const TextSpan(text: '💛', style: TextStyle(fontSize: 14)), textDirection: TextDirection.ltr)
            ..layout();
          tp.paint(canvas, Offset(kidX + (k.isEven ? -1 : 1) * w * .05 - 7, y));
        }
    }
    // Cha (áo trắng, dây stola vàng) — không có lời nào của cha được vẽ trong cảnh.
    _person(canvas, Offset(priestX, base), h * .6, Colors.white, arms: 1, priest: true);
    _person(canvas, Offset(kidX, base), kidH, kid, arms: arms, bow: bow, kneel: kneel, glow: true);
    if (host != null) {
      if (hostGlow || stage == 'receive') {
        canvas.drawCircle(host, h * .06,
            Paint()
              ..color = AppColors.gold.withValues(alpha: .35 + .2 * sin(loop * 2 * pi))
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      }
      canvas.drawCircle(host, h * .028, Paint()..color = Colors.white);
      canvas.drawCircle(host, h * .028, Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
      final cp = Paint()
        ..color = AppColors.gold
        ..strokeWidth = 1.2;
      canvas.drawLine(host.translate(0, -h * .015), host.translate(0, h * .015), cp);
      canvas.drawLine(host.translate(-h * .012, -h * .004), host.translate(h * .012, -h * .004), cp);
    }
  }

  void _clock(Canvas canvas, Offset c, double r, double t) {
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    canvas.drawCircle(c, r, Paint()
      ..color = const Color(0xFF6B6480)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    // Cung 60 phút đã trôi.
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * .82), -pi / 2, 2 * pi * t, true,
        Paint()..color = AppColors.leaf.withValues(alpha: .35));
    for (var i = 0; i < 12; i++) {
      final a = i * pi / 6;
      canvas.drawLine(c + Offset(cos(a), sin(a)) * r * .82, c + Offset(cos(a), sin(a)) * r * .95, Paint()
        ..color = const Color(0xFF6B6480)
        ..strokeWidth = 2);
    }
    final a = -pi / 2 + 2 * pi * t;
    canvas.drawLine(c, c + Offset(cos(a), sin(a)) * r * .75, Paint()
      ..color = const Color(0xFFD64545)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round);
    final tp = TextPainter(
      text: TextSpan(text: '1 giờ', style: TextStyle(fontSize: r * .32, fontWeight: FontWeight.w900, color: const Color(0xFF2B2440))),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c + Offset(-tp.width / 2, r * .25));
  }

  /// Hình người đơn giản nhìn chính diện. arms: 0 buông · 1 chắp tay · 2 đưa ra đón (tay trái trên tay phải).
  void _person(Canvas canvas, Offset base, double h, Color body,
      {double arms = 0, double bow = 0, double kneel = 0, bool priest = false, bool glow = false, double alpha = 1}) {
    final legH = h * .3 * (1 - .45 * kneel);
    final bodyH = h * .5;
    final headR = h * .12;
    final hip = base.translate(0, -legH);
    final shoulder = hip.translate(0, -bodyH);
    final head = shoulder.translate(h * .06 * bow, -headR * .9 + h * .05 * bow);
    int a(int v) => (v * alpha).round();
    if (glow) {
      canvas.drawCircle(hip.translate(0, -bodyH * .4), h * .38,
          Paint()
            ..color = body.withValues(alpha: .18)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    }
    // chân
    final legP = Paint()
      ..color = Color.fromARGB(a(255), 90, 70, 60)
      ..strokeWidth = h * .06
      ..strokeCap = StrokeCap.round;
    if (kneel > 0) {
      canvas.drawLine(hip.translate(-h * .05, 0), base.translate(-h * .05 - h * .1 * kneel, 0), legP);
      canvas.drawLine(hip.translate(h * .05, 0), base.translate(h * .08 * kneel, 0), legP);
    } else {
      canvas.drawLine(hip.translate(-h * .05, 0), base.translate(-h * .05, 0), legP);
      canvas.drawLine(hip.translate(h * .05, 0), base.translate(h * .05, 0), legP);
    }
    // thân (áo hình thang)
    final robe = Path()
      ..moveTo(shoulder.dx - h * .1, shoulder.dy)
      ..lineTo(shoulder.dx + h * .1, shoulder.dy)
      ..lineTo(hip.dx + h * (priest ? .2 : .15), hip.dy + (priest ? legH * .85 : 0))
      ..lineTo(hip.dx - h * (priest ? .2 : .15), hip.dy + (priest ? legH * .85 : 0))
      ..close();
    canvas.drawPath(robe, Paint()..color = body.withAlpha(a(255)));
    canvas.drawPath(robe, Paint()
      ..color = Colors.black.withValues(alpha: .12 * alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2);
    if (priest) {
      final stole = Paint()
        ..color = AppColors.gold
        ..strokeWidth = h * .035;
      canvas.drawLine(shoulder.translate(-h * .05, 0), hip.translate(-h * .07, legH * .5), stole);
      canvas.drawLine(shoulder.translate(h * .05, 0), hip.translate(h * .07, legH * .5), stole);
    }
    // tay
    final armP = Paint()
      ..color = _skin.withAlpha(a(255))
      ..strokeWidth = h * .05
      ..strokeCap = StrokeCap.round;
    final ls = shoulder.translate(-h * .09, h * .03), rs = shoulder.translate(h * .09, h * .03);
    final chest = shoulder.translate(0, bodyH * .35);
    Offset lHand, rHand;
    if (arms <= 1) {
      final k = arms.clamp(0.0, 1.0);
      lHand = Offset.lerp(ls.translate(-h * .05, bodyH * .7), chest.translate(-h * .015, 0), k)!;
      rHand = Offset.lerp(rs.translate(h * .05, bodyH * .7), chest.translate(h * .015, 0), k)!;
    } else {
      lHand = chest.translate(h * .05, h * .1);
      rHand = chest.translate(h * .05, h * .13);
    }
    canvas.drawLine(ls, lHand, armP);
    canvas.drawLine(rs, rHand, armP);
    canvas.drawCircle(lHand, h * .035, Paint()..color = _skin.withAlpha(a(255)));
    canvas.drawCircle(rHand, h * .035, Paint()..color = _skin.withAlpha(a(255)));
    // đầu
    canvas.drawCircle(head, headR, Paint()..color = _skin.withAlpha(a(255)));
    final hair = Path()..addArc(Rect.fromCircle(center: head, radius: headR), pi, pi);
    canvas.drawPath(hair, Paint()..color = (priest ? const Color(0xFF6B6480) : const Color(0xFF3B2A22)).withAlpha(a(255)));
    final eye = Paint()..color = const Color(0xFF2B2440).withAlpha(a(255));
    canvas.drawCircle(head.translate(-headR * .35, headR * .15 + headR * .3 * bow), headR * .1, eye);
    canvas.drawCircle(head.translate(headR * .35, headR * .15 + headR * .3 * bow), headR * .1, eye);
  }

  @override
  bool shouldRepaint(_ChurchPainter old) =>
      old.stage != stage || old.t != t || old.loop != loop || old.mode != mode || old.amen != amen || old.dark != dark;
}
