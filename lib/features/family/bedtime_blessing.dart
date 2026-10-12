import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../ui/anim/effects.dart';
import '../../ui/widgets.dart';
import '../explore/common/explore_common.dart';

const _night = Color(0xFF0D1030);
const _moon = Color(0xFFFFF1C1);
const _soft = Color(0xFFE8E4FF);

/// Lời chúc mẫu dạng cầu xin (cha mẹ là giáo dân) — bản nháp idea/08 §6.3, cần cha xứ duyệt.
const _defaultBlessings = <AgeGroup, String>{
  AgeGroup.chienCon:
      'Con yêu, xin Chúa chúc lành cho con và gìn giữ con đêm nay. Xin thiên thần bản mệnh ở bên con. Nhân danh Cha và Con và Thánh Thần.',
  AgeGroup.chungNhan:
      'Xin Chúa chúc lành cho con. Xin Chúa Thánh Thần ở với con trong giấc ngủ và giúp con ngày mai sống tốt. Nhân danh Cha và Con và Thánh Thần.',
  AgeGroup.monDe: 'Bố mẹ cầu cho con tối nay. Xin Chúa giữ gìn con và soi sáng con.',
};

List<String> bedtimeBlessings() {
  final c = Content.i.family.bedtimeBlessings;
  if (c.isNotEmpty) {
    // Đưa lời chúc của ngày lên đầu, giữ các lời còn lại để cha mẹ chọn.
    final first = pickForDay(c, AppState.i.today);
    return [first, ...c.where((x) => x != first)];
  }
  final g = AppState.i.group;
  return [_defaultBlessings[g]!, ..._defaultBlessings.entries.where((e) => e.key != g).map((e) => e.value)];
}

/// #109 Chúc lành cho con trước khi ngủ: màn đêm sao, hướng dẫn cha mẹ từng bước, dấu thánh giá vẽ dần trên trán.
class BedtimeBlessingScreen extends StatefulWidget {
  const BedtimeBlessingScreen({super.key});
  @override
  State<BedtimeBlessingScreen> createState() => _BedtimeBlessingScreenState();
}

class _BedtimeBlessingScreenState extends State<BedtimeBlessingScreen> {
  late final List<String> _blessings = bedtimeBlessings();
  int _step = 0;
  int _which = 0;
  int _replay = 0;

  static const _steps = 4;

  void _go(int i) {
    if (i < 0 || i > _steps) return;
    HapticFeedback.selectionClick();
    setState(() => _step = i);
  }

  @override
  Widget build(BuildContext context) {
    final done = _step >= _steps;
    return Scaffold(
      backgroundColor: _night,
      body: Stack(children: [
        Positioned.fill(
          child: AnimatedOpacity(
            opacity: done ? .25 : 1,
            duration: const Duration(seconds: 2),
            child: const FloatingBackground(color: Color(0xFF3A3F9E), stars: true),
          ),
        ),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(children: [
                Row(children: [
                  IconButton(
                    tooltip: 'Đóng',
                    color: _soft,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text('Chúc lành trước khi ngủ',
                        textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: _soft)),
                  ),
                  const SizedBox(width: 48),
                ]),
                if (!done) StepDots(count: _steps, index: _step, color: _moon),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 700),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                          position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(a), child: child),
                    ),
                    child: KeyedSubtree(key: ValueKey('bless-$_step'), child: _body(context)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: done
                      ? BigButton('Chúc con ngủ ngon',
                          emoji: '🌙', color: const Color(0xFF3A3F9E), onPressed: () => Navigator.of(context).maybePop())
                      : Row(children: [
                          SizedBox(
                            width: 64,
                            child: OutlinedButton(
                              onPressed: _step == 0 ? null : () => _go(_step - 1),
                              style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  foregroundColor: _soft,
                                  side: const BorderSide(color: Colors.white30)),
                              child: const Icon(Icons.arrow_back_rounded),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: BigButton(
                              _step == _steps - 1 ? 'A-men' : 'Tiếp',
                              key: const ValueKey('bless-next'),
                              emoji: _step == _steps - 1 ? '🙏' : '👉',
                              color: const Color(0xFF3A3F9E),
                              onPressed: () => _go(_step + 1),
                            ),
                          ),
                        ]),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _guide(BuildContext context, String emoji, String text, {Widget? art}) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              art ?? Floaty(amount: 8, child: Text(emoji, style: const TextStyle(fontSize: 72))),
              const SizedBox(height: 18),
              Text(text,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: _soft, fontWeight: FontWeight.w600, height: 1.45))
                  .animate()
                  .fadeIn(duration: 700.ms),
            ]),
          ),
        ),
      );

  Widget _body(BuildContext context) {
    switch (_step) {
      case 0:
        return _guide(context, '🌙', 'Bố mẹ ngồi cạnh giường con.\nTắt đèn lớn, giọng nhỏ lại.',
            art: SizedBox(width: 150, height: 150, child: AnimatedAsset('star', fallback: const _Moon())));
      case 1:
        return _guide(
          context,
          '✝️',
          'Đặt tay nhẹ lên đầu con, hoặc dùng ngón cái vạch một dấu thánh giá nhỏ trên trán con.',
          art: GestureDetector(
            onTap: () => setState(() => _replay++),
            child: SizedBox(width: 220, height: 200, child: _ForeheadCross(key: ValueKey('cross-$_replay'))),
          ),
        );
      case 2:
        final text = _blessings[_which % _blessings.length];
        final many = _blessings.length > 1;
        void shift(int d) => setState(() => _which = (_which + d) % _blessings.length);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(children: [
            Text('Bố mẹ đọc lời chúc:',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: _soft.withValues(alpha: .75))),
            if (many)
              // Mũi tên cố định phía trên — không bị đẩy khỏi màn khi lời chúc dài.
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(
                  key: const ValueKey('bless-prev'),
                  tooltip: 'Lời chúc trước',
                  color: _soft,
                  onPressed: () => shift(_blessings.length - 1),
                  icon: const Icon(Icons.chevron_left_rounded, size: 30),
                ),
                Text('${_which % _blessings.length + 1}/${_blessings.length}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: _soft)),
                IconButton(
                  key: const ValueKey('bless-other'),
                  tooltip: 'Lời chúc khác',
                  color: _soft,
                  onPressed: () => shift(1),
                  icon: const Icon(Icons.chevron_right_rounded, size: 30),
                ),
              ]),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: !many
                    ? null
                    : (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (v < -200) shift(1);
                        if (v > 200) shift(_blessings.length - 1);
                      },
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight - 16),
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 500),
                          transitionBuilder: (child, a) => FadeTransition(
                            opacity: a,
                            child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(a), child: child),
                          ),
                          child: Text(
                            text,
                            key: ValueKey('blessing-${_which % _blessings.length}'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontFamily: 'GodsWord', fontSize: 27, height: 1.5, color: _moon),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        );
      case 3:
        return _guide(context, '🙏', 'Con thưa: “A-men.”\n\n(Nếu muốn) con chúc lại bố mẹ một câu.');
      default:
        return _guide(context, '💤', 'Chúc con ngủ ngon trong vòng tay Chúa.\nBây giờ mình tắt máy nhé.');
    }
  }
}

class _Moon extends StatefulWidget {
  const _Moon();
  @override
  State<_Moon> createState() => _MoonState();
}

class _MoonState extends State<_Moon> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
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
        builder: (_, __) => CustomPaint(painter: _MoonPainter(_c.value)),
      );
}

class _MoonPainter extends CustomPainter {
  final double t;
  _MoonPainter(this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final r = s.shortestSide * .3;
    canvas.drawCircle(
        c,
        r * (1.9 + t * .2),
        Paint()
          ..shader = RadialGradient(colors: [_moon.withValues(alpha: .35), _moon.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: c, radius: r * 2.1)));
    canvas.drawCircle(c, r, Paint()..color = _moon);
    canvas.drawCircle(c + Offset(r * .45, -r * .2), r * .88, Paint()..color = _night);
  }

  @override
  bool shouldRepaint(_MoonPainter old) => old.t != t;
}

/// Gương mặt em bé đang ngủ (thở nhẹ) + dấu thánh giá được vẽ dần trên trán.
class _ForeheadCross extends StatefulWidget {
  const _ForeheadCross({super.key});
  @override
  State<_ForeheadCross> createState() => _ForeheadCrossState();
}

class _ForeheadCrossState extends State<_ForeheadCross> with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  late final AnimationController _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _draw.value = 1;
      _breath.stop();
    } else {
      if (!_draw.isAnimating && _draw.value == 0) _draw.forward();
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    _breath.dispose();
    super.dispose();
  }

  Path _cross(Size s) {
    final cx = s.width / 2;
    final fy = s.height * .4;
    final u = s.shortestSide;
    return Path()
      ..moveTo(cx, fy - u * .11)
      ..lineTo(cx, fy + u * .03)
      ..moveTo(cx - u * .065, fy - u * .055)
      ..lineTo(cx + u * .065, fy - u * .055);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_draw, _breath]),
        builder: (_, __) => Stack(fit: StackFit.expand, children: [
          CustomPaint(painter: _FacePainter(_breath.value)),
          CustomPaint(
            painter: PathDrawPainter(
              build: _cross,
              t: Curves.easeInOut.transform(_draw.value),
              color: const Color(0xFFFFE08A),
              width: 5,
            ),
          ),
          Positioned(
            right: 18,
            top: 10 - _breath.value * 8,
            child: Opacity(opacity: .4 + _breath.value * .5, child: const Text('💤', style: TextStyle(fontSize: 22))),
          ),
        ]),
      );
}

class _FacePainter extends CustomPainter {
  final double breath;
  _FacePainter(this.breath);
  @override
  void paint(Canvas canvas, Size s) {
    final u = s.shortestSide;
    final c = Offset(s.width / 2, s.height * .5);
    // Gối.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, u * .2), width: u * .95, height: u * .42), Radius.circular(u * .2)),
        Paint()..color = const Color(0xFF5A5FB8));
    // Chăn.
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(s.width * .08, c.dy + u * .26, s.width * .84, u * .3), Radius.circular(u * .08)),
        Paint()..color = const Color(0xFF7A80D9));
    final scale = 1 + breath * .012;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(scale);
    canvas.translate(-c.dx, -c.dy);
    final r = u * .3;
    // Tóc + mặt.
    canvas.drawCircle(c - Offset(0, r * .12), r * 1.04, Paint()..color = const Color(0xFF5B3A29));
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFFDDBF));
    canvas.drawArc(
        Rect.fromCircle(center: c - Offset(0, r * .2), radius: r * 1.02),
        pi * 1.08,
        pi * .84,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .32
          ..color = const Color(0xFF5B3A29));
    // Mắt nhắm.
    final eye = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * .012
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF3B2A20);
    canvas.drawArc(Rect.fromCircle(center: c + Offset(-r * .36, r * .12), radius: r * .14), .2, pi - .4, false, eye);
    canvas.drawArc(Rect.fromCircle(center: c + Offset(r * .36, r * .12), radius: r * .14), .2, pi - .4, false, eye);
    // Miệng mỉm cười + má hồng.
    canvas.drawArc(Rect.fromCircle(center: c + Offset(0, r * .42), radius: r * .12), .3, pi - .6, false, eye);
    final cheek = Paint()..color = const Color(0xFFFF9EB1).withValues(alpha: .55);
    canvas.drawCircle(c + Offset(-r * .55, r * .38), r * .12, cheek);
    canvas.drawCircle(c + Offset(r * .55, r * .38), r * .12, cheek);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.breath != breath;
}
