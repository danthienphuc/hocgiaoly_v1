import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../core/models.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../rewards/reward_common.dart';
import 'christmas.dart' show RealLifeTip;
import 'months.dart' show DeceasedList;

const _tetRed = Color(0xFFD64545);
const _gold = Color(0xFFE9B949);

/// Tết (#96): "Hái lộc Lời Chúa" — chạm cây mai/đào, một bao lì xì rơi xuống, mở ra một câu Lời Chúa
/// nguyên văn. Mỗi ngày Tết một lộc, không hái lại; lộc không gắn với phần thưởng nào.
class TetView extends StatefulWidget {
  final DateTime today;
  const TetView({super.key, required this.today});
  @override
  State<TetView> createState() => _TetViewState();
}

class _TetViewState extends State<TetView> with TickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 8));
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  late final AnimationController _fall = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  Verse? _shown;
  bool _opened = false;
  String? _note;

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
  void dispose() {
    _ambient.dispose();
    _shake.dispose();
    _fall.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _loc => Map<String, dynamic>.from(AppState.i.extraGet<Map>('tetLoc') ?? const {});

  Verse? _todayLoc() {
    final v = _loc[ymd(widget.today)];
    if (v is Map) return Verse(v['t']?.toString() ?? '', v['r']?.toString() ?? '');
    return null;
  }

  bool get _canPick => Liturgy.of(widget.today).special != null;

  void _tapTree() {
    final off = motionOff(context);
    if (!off) _shake.forward(from: 0);
    final g = AppState.i.group;
    if (!_canPick) {
      setState(() => _note = 'Hái lộc Lời Chúa mở từ Giao thừa tới Mồng Ba Tết.');
      return;
    }
    final existing = _todayLoc();
    if (existing != null) {
      _reveal(existing, 'Mỗi ngày Tết một lộc — đây là lộc hôm nay của ${g.you}.');
      return;
    }
    final verses = Content.i.allVerses;
    if (verses.isEmpty) {
      setState(() => _note = 'Lời Chúa đang được soạn.');
      return;
    }
    final v = verses[Random().nextInt(verses.length)].$1;
    final m = _loc..[ymd(widget.today)] = {'t': v.text, 'r': v.ref};
    AppState.i.extraSet('tetLoc', m);
    _reveal(v, null);
  }

  void _reveal(Verse v, String? note) {
    setState(() {
      _shown = v;
      _opened = false;
      _note = note;
    });
    if (motionOff(context)) {
      setState(() => _opened = true);
    } else {
      _fall.forward(from: 0).whenComplete(() {
        if (mounted) setState(() => _opened = true);
      });
    }
  }

  void _showAll() {
    final verses = Content.i.allVerses;
    showAppSheet(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Cả cây lộc Lời Chúa', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Câu nào cũng là quà — không có câu "tốt hơn".', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        for (final (v, _) in verses)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .5))),
            ),
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '“${v.text}” ', style: const TextStyle(fontFamily: scriptureFont, fontSize: 17)),
              TextSpan(text: '(${v.ref})', style: const TextStyle(fontWeight: FontWeight.w700)),
            ])),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final lit = Liturgy.of(widget.today);
    final mai = (s.extraGet<String>('tetTree') ?? 'mai') == 'mai';
    final picked = _todayLoc();
    final mine = _loc.entries.toList()..sort((a, b) => b.key.compareTo(a.key));
    final isMung2 = lit.special?.startsWith('Mùng Hai') ?? false;
    final intro = switch (g) {
      AgeGroup.chienCon => 'Chạm vào cây để hái một lộc Lời Chúa đầu năm!',
      AgeGroup.chungNhan => 'Chạm vào cây để hái lộc Lời Chúa. Năm nay mình sống câu này thế nào?',
      AgeGroup.monDe => 'Hái một lộc Lời Chúa để suy niệm đầu năm.',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(lit.special ?? (Liturgy.isTetPeriod(widget.today) ? 'Những ngày Tết' : 'Tết Nguyên Đán'),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(intro, style: Theme.of(context).textTheme.bodyLarge)),
        if (g.readAloudEverywhere) SpeakButton(intro),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        ChoiceChip(
          key: const Key('tet-mai'),
          selected: mai,
          label: const Text('🌼 Cây mai'),
          onSelected: (_) => AppState.i.extraSet('tetTree', 'mai'),
        ),
        ChoiceChip(
          key: const Key('tet-dao'),
          selected: !mai,
          label: const Text('🌸 Cây đào'),
          onSelected: (_) => AppState.i.extraSet('tetTree', 'dao'),
        ),
      ]),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        child: SizedBox(
          height: g == AgeGroup.chienCon ? 320 : 290,
          child: LayoutBuilder(builder: (context, c) {
            return Stack(children: [
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: 'Chạm để hái lộc',
                  child: GestureDetector(
                    key: const Key('tet-tree'),
                    behavior: HitTestBehavior.opaque,
                    onTap: _tapTree,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_ambient, _shake]),
                      builder: (_, __) => CustomPaint(
                        painter: _TetTreePainter(mai: mai, t: _ambient.value, shake: _shake.isAnimating ? _shake.value : 0),
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _fall,
                builder: (_, __) {
                  if (!_fall.isAnimating) return const SizedBox();
                  final v = _fall.value;
                  final p = Curves.bounceOut.transform(v);
                  final y = c.maxHeight * .25 + (c.maxHeight * .62) * p;
                  return Positioned(
                    left: c.maxWidth * .5 - 26 + sin(v * pi * 3) * 20 * (1 - v),
                    top: y - 36,
                    child: IgnorePointer(child: Transform.rotate(angle: sin(v * pi * 4) * .4 * (1 - v), child: const _Envelope(size: 52))),
                  );
                },
              ),
              Positioned(
                left: 12,
                bottom: 10,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(20)),
                    child: Text(picked == null ? '👆 Chạm vào cây' : '🧧 Đã hái lộc hôm nay',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
                  ),
                ),
              ),
            ]);
          }),
        ),
      ),
      if (_note != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_note!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium)
              .animate(key: ValueKey(_note))
              .fadeIn(),
        ),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        transitionBuilder: (child, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: child),
        child: _shown != null && _opened
            ? Padding(
                key: ValueKey(_shown!.text),
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppSpace.radius),
                    gradient: const LinearGradient(colors: [_tetRed, Color(0xFFB83232)]),
                    boxShadow: [BoxShadow(color: _tetRed.withValues(alpha: .35), blurRadius: 16, offset: const Offset(0, 6))],
                  ),
                  child: Column(children: [
                    const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Twinkle(size: 14, color: _gold),
                      SizedBox(width: 6),
                      Text('Lộc Lời Chúa', style: TextStyle(color: _gold, fontWeight: FontWeight.w800, fontSize: 16)),
                      SizedBox(width: 6),
                      Twinkle(size: 14, color: _gold),
                    ]),
                    const SizedBox(height: 8),
                    ScriptureCard.verse(_shown!, label: 'Năm mới bên Chúa', color: _gold),
                    if (g == AgeGroup.chungNhan)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Năm nay mình sống câu này thế nào?',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                      ),
                  ]),
                ),
              )
            : const SizedBox(key: ValueKey('none')),
      ),
      const SizedBox(height: 12),
      SoftPanel(
        color: _gold,
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          const Text('🎁', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Lời Chúa là quà tặng, không phải quẻ bói. Câu nào cũng là lời Chúa mời mình sống tốt hơn.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
      if (picked != null) ...[
        const SizedBox(height: 10),
        BigButton('Xem cả cây lộc', key: const Key('tet-all'), emoji: '🌳', outlined: true, onPressed: _showAll),
      ],
      if (mine.isNotEmpty) ...[
        SectionTitle('Lộc của ${g.you}', emoji: '🧧'),
        for (final e in mine)
          if (e.value is Map)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '${vnDate(e.key)}  ', style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: '“${(e.value as Map)['t']}” ', style: const TextStyle(fontFamily: scriptureFont, fontSize: 17)),
                TextSpan(text: '(${(e.value as Map)['r']})'),
              ])),
            ),
      ],
      if (isMung2) ...[
        const SectionTitle('Mùng Hai: kính nhớ ông bà tổ tiên', emoji: '🕯️'),
        DeceasedList(today: widget.today),
      ],
      const SizedBox(height: 16),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Trong bữa cơm Mồng Một, mỗi người đọc lộc của mình cho cả nhà nghe.',
          AgeGroup.chungNhan => 'Chép câu lộc vào một tấm thiệp chúc Tết tặng ông bà.',
          AgeGroup.monDe => 'Viết một quyết tâm năm mới từ câu lộc của bạn.',
        },
      ),
    ]);
  }
}

/// Bao lì xì đỏ vẽ bằng code.
class _Envelope extends StatelessWidget {
  final double size;
  const _Envelope({required this.size});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size * 1.35, child: CustomPaint(painter: _EnvelopePainter()));
}

class _EnvelopePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.width * .12));
    canvas.drawShadow(Path()..addRRect(r), Colors.black, 3, false);
    canvas.drawRRect(r, Paint()..color = _tetRed);
    canvas.drawRRect(r.deflate(3), Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    final flap = Path()
      ..moveTo(0, s.height * .18)
      ..quadraticBezierTo(s.width / 2, s.height * .5, s.width, s.height * .18)
      ..lineTo(s.width, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(flap, Paint()..color = const Color(0xFFB83232));
    canvas.drawCircle(Offset(s.width / 2, s.height * .4), s.width * .16, Paint()..color = _gold);
    canvas.drawCircle(Offset(s.width / 2, s.height * .4), s.width * .1, Paint()..color = const Color(0xFFFFF1B0));
  }

  @override
  bool shouldRepaint(_EnvelopePainter old) => false;
}

class _TetTreePainter extends CustomPainter {
  final bool mai;
  final double t;
  final double shake;
  _TetTreePainter({required this.mai, required this.t, required this.shake});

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
          colors: mai ? const [Color(0xFFFFF4D6), Color(0xFFFFE1B0)] : const [Color(0xFFFFEEF3), Color(0xFFFFD6E2)],
        ).createShader(Offset.zero & s),
    );
    // Chậu cây.
    final pot = Path()
      ..moveTo(w * .38, h * .86)
      ..lineTo(w * .62, h * .86)
      ..lineTo(w * .58, h * .99)
      ..lineTo(w * .42, h * .99)
      ..close();
    canvas.drawPath(pot, Paint()..color = const Color(0xFF2E6FA8));
    canvas.drawRect(Rect.fromLTRB(w * .36, h * .84, w * .64, h * .875), Paint()..color = const Color(0xFF245A8A));

    // Cây lắc khi chạm (xoay quanh gốc).
    canvas.save();
    final base = Offset(w * .5, h * .85);
    canvas.translate(base.dx, base.dy);
    canvas.rotate(sin(shake * pi * 6) * .045 * (1 - shake));
    canvas.translate(-base.dx, -base.dy);
    final rnd = Random(7);
    final tips = <Offset>[];
    final bark = Paint()
      ..color = const Color(0xFF5A3A26)
      ..strokeCap = StrokeCap.round;
    void branch(Offset p, double ang, double len, int depth) {
      final sway = sin(tau + depth * .7) * .02 * (6 - depth);
      final a = ang + sway;
      final end = p + Offset(cos(a), sin(a)) * len;
      bark.strokeWidth = 1.2 + depth * 1.5;
      canvas.drawLine(p, end, bark);
      if (depth == 0) {
        tips.add(end);
        return;
      }
      final spread = .35 + rnd.nextDouble() * .3;
      branch(end, a - spread, len * (.68 + rnd.nextDouble() * .1), depth - 1);
      branch(end, a + spread * .9, len * (.66 + rnd.nextDouble() * .1), depth - 1);
    }

    branch(base, -pi / 2, h * .2, 6);
    // Hoa mai (vàng) / đào (hồng) ở đầu cành.
    final petal = Paint()..color = mai ? const Color(0xFFFFC928) : const Color(0xFFFF8FB1);
    final center = Paint()..color = mai ? const Color(0xFFE08A00) : const Color(0xFFD94C7A);
    for (var i = 0; i < tips.length; i++) {
      final tp = tips[i];
      final r = 4.2 + (i % 3) * .8 + shake * 1.5;
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * pi / 5 + i;
        canvas.drawCircle(tp + Offset(cos(a), sin(a)) * r * .8, r * .62, petal);
      }
      canvas.drawCircle(tp, r * .35, center);
    }
    // Bao lì xì treo trên cành.
    for (var i = 2; i < tips.length; i += 9) {
      final tp = tips[i];
      final swing = sin(tau * 2 + i) * .18 + sin(shake * pi * 8) * .3 * (1 - shake);
      canvas.save();
      canvas.translate(tp.dx, tp.dy);
      canvas.rotate(swing);
      canvas.drawLine(Offset.zero, const Offset(0, 10), Paint()
        ..color = _gold
        ..strokeWidth = 1);
      final env = RRect.fromRectAndRadius(const Rect.fromLTWH(-7, 10, 14, 19), const Radius.circular(2.5));
      canvas.drawRRect(env, Paint()..color = _tetRed);
      canvas.drawCircle(const Offset(0, 18), 3, Paint()..color = _gold);
      canvas.restore();
    }
    canvas.restore();
    // Cánh hoa bay.
    for (var i = 0; i < 12; i++) {
      final r = Random(i * 5 + 3);
      final x = (r.nextDouble() * w + sin(tau * 2 + i) * 20) % w;
      final y = ((t * (0.8 + r.nextDouble() * .5) + i / 12) % 1) * h;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(tau * 2 + i);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 7, height: 4), petal);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_TetTreePainter old) => old.t != t || old.shake != shake || old.mai != mai;
}
