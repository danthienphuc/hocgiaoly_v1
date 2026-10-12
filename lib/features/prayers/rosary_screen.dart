// #95 Lần hạt Mân Côi: chọn bộ mầu nhiệm (gợi ý theo thứ trong tuần), lần từng chục trên chuỗi hạt vẽ bằng
// code — chạm hạt thì hạt sáng lên, rung nhẹ, đếm Kính Mừng. Lời kinh lấy nguyên văn từ prayers.json.
// Xong một chục: một bông hoa thiêng (Giỏ Hoa Thiêng #99).
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/profile.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart';
import '../learn/learn_widgets.dart';

/// Gợi ý bộ mầu nhiệm theo thứ: Hai & Bảy Vui, Ba & Sáu Thương, Tư & Chúa Nhật Mừng, Năm Sáng.
String rosaryKeyForWeekday(int weekday) => switch (weekday) {
      DateTime.monday || DateTime.saturday => 'vui',
      DateTime.tuesday || DateTime.friday => 'thuong',
      DateTime.thursday => 'sang',
      _ => 'mung',
    };

int suggestedRosaryIndex(DateTime day) {
  final key = rosaryKeyForWeekday(day.weekday);
  final sets = Content.i.rosary;
  final i = sets.indexWhere((s) => foldVi(s.name).contains(key));
  return i < 0 ? 0 : i;
}

class RosaryScreen extends StatefulWidget {
  const RosaryScreen({super.key});
  @override
  State<RosaryScreen> createState() => _RosaryScreenState();
}

class _RosaryScreenState extends State<RosaryScreen> with TickerProviderStateMixin {
  late int _set = suggestedRosaryIndex(AppState.i.today);
  int _decade = 0;
  int _lit = 0;
  bool _five = false;
  final Set<int> _doneDecades = {};
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));

  int get _hailMarys => _five ? 5 : 10;

  /// Lạy Cha + Kính Mừng ×10 (hoặc ×5) + Sáng Danh.
  int get _steps => _hailMarys + 2;
  bool get _decadeDone => _lit >= _steps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _pop.dispose();
    super.dispose();
  }

  String? _prayerIdFor(int step) {
    if (step <= 0) return 'kinh_lay_cha';
    if (step <= _hailMarys) return 'kinh_kinh_mung';
    return 'kinh_sang_danh';
  }

  void _advance() {
    if (_decadeDone) return;
    HapticFeedback.selectionClick();
    setState(() => _lit++);
    _pop.forward(from: 0);
    if (_decadeDone) {
      HapticFeedback.mediumImpact();
      final sets = Content.i.rosary;
      final mystery = sets.isEmpty ? '' : sets[_set].items[_decade.clamp(0, sets[_set].items.length - 1)].mystery;
      _doneDecades.add(_decade);
      AppState.i.addFlower(FlowerKind.rosary, note: 'Một chục Mân Côi · $mystery', celebrate: true);
    }
  }

  void _goDecade(int d) {
    setState(() {
      _decade = d.clamp(0, 4);
      _lit = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final sets = Content.i.rosary;
    final g = AppState.i.group;
    if (sets.isEmpty) {
      return const AppPage(
          title: 'Lần hạt Mân Côi', children: [EmptyHint(emoji: '📿', text: 'Nội dung Mân Côi đang được soạn…')]);
    }
    final set = sets[_set.clamp(0, sets.length - 1)];
    final suggested = suggestedRosaryIndex(AppState.i.today);
    final item = set.items.isEmpty ? null : set.items[_decade.clamp(0, set.items.length - 1)];
    final pid = _prayerIdFor(max(0, _lit - 1));
    final prayer = pid == null ? null : Content.i.prayer(pid);
    final scheme = Theme.of(context).colorScheme;
    final ordinals = ['thứ nhất', 'thứ hai', 'thứ ba', 'thứ bốn', 'thứ năm'];

    return Scaffold(
      appBar: AppBar(title: const Text('Lần hạt Mân Côi')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              SizedBox(
                height: 52,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (var i = 0; i < sets.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(i == suggested ? '${sets[i].name} · hôm nay' : sets[i].name),
                        selected: i == _set,
                        onSelected: (_) => setState(() {
                          _set = i;
                          _doneDecades.clear();
                          _goDecade(0);
                        }),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 8),
              Row(children: [
                for (var d = 0; d < 5; d++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Bouncy(
                      onTap: () => _goDecade(d),
                      child: AnimatedContainer(
                        duration: motion(context, const Duration(milliseconds: 250)),
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _doneDecades.contains(d)
                              ? AppColors.gold
                              : d == _decade
                                  ? scheme.primaryContainer
                                  : scheme.surfaceContainerHighest,
                          border: d == _decade ? Border.all(color: scheme.primary, width: 2) : null,
                        ),
                        child: Text(_doneDecades.contains(d) ? '🌹' : '${d + 1}',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
              ]),
              if (g.isKid)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilterChip(
                      label: const Text('Chỉ 5 hạt (cùng bố mẹ)'),
                      selected: _five,
                      onSelected: (v) => setState(() {
                        _five = v;
                        _lit = 0;
                      }),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: motion(context, const Duration(milliseconds: 400)),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                      position: Tween(begin: const Offset(0, .15), end: Offset.zero).animate(a), child: c),
                ),
                child: item == null
                    ? const SizedBox()
                    : Container(
                        key: ValueKey('m$_set-$_decade'),
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            AppColors.rose.withValues(alpha: .16),
                            AppColors.gold.withValues(alpha: .12),
                          ]),
                          borderRadius: BorderRadius.circular(AppSpace.radius),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${set.name} · Mầu nhiệm ${ordinals[_decade]}',
                              style: Theme.of(context).textTheme.labelLarge),
                          const SizedBox(height: 6),
                          ReadAloudText(item.mystery, style: Theme.of(context).textTheme.titleLarge),
                          if (item.fruit.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(item.fruit,
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic)),
                          ],
                        ]),
                      ),
              ),
              const SizedBox(height: 8),
              Semantics(
                button: true,
                label: 'Chuỗi hạt — chạm để lần hạt tiếp theo',
                child: GestureDetector(
                  onTap: _advance,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_pulse, _pop]),
                      builder: (context, _) => CustomPaint(
                        painter: RosaryPainter(
                          lit: _lit,
                          hailMarys: _hailMarys,
                          pulse: _pulse.value,
                          pop: _pop.value,
                          dark: Theme.of(context).brightness == Brightness.dark,
                        ),
                        child: Center(child: _counter(context)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (prayer != null)
                AnimatedSwitcher(
                  duration: motion(context, const Duration(milliseconds: 300)),
                  child: Container(
                    key: ValueKey(prayer.id),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(alpha: .5),
                      borderRadius: BorderRadius.circular(AppSpace.radius),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(prayer.title, style: Theme.of(context).textTheme.titleMedium)),
                        SpeakButton(prayer.text, size: 44),
                      ]),
                      const SizedBox(height: 6),
                      Text(prayer.text, style: TextStyle(fontSize: g.readingSize - 1, height: 1.5)),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AnimatedSwitcher(
            duration: motion(context, const Duration(milliseconds: 300)),
            child: _decadeDone
                ? (_decade < 4
                    ? BigButton('Chục tiếp theo',
                        key: const ValueKey('next'), emoji: '📿', onPressed: () => _goDecade(_decade + 1))
                    : BigButton('Xong năm chục',
                        key: const ValueKey('end'), emoji: '🌹', onPressed: () => Navigator.of(context).maybePop()))
                : BigButton(_lit == 0 ? 'Bắt đầu: Kinh Lạy Cha' : 'Hạt tiếp theo',
                    key: const ValueKey('bead'), emoji: '✨', onPressed: _advance),
          ),
        ),
      ),
    );
  }

  Widget _counter(BuildContext context) {
    final g = AppState.i.group;
    final hm = (_lit - 1).clamp(0, _hailMarys);
    final String label;
    if (_decadeDone) {
      label = g.isTeen ? 'Xong một chục' : 'Xong một chục!';
    } else if (_lit == 0) {
      label = 'Chạm vào chuỗi hạt';
    } else if (_lit == 1) {
      label = 'Kinh Lạy Cha';
    } else if (_lit <= _hailMarys + 1) {
      label = 'Kính Mừng';
    } else {
      label = 'Sáng Danh';
    }
    return IgnorePointer(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        AnimatedSwitcher(
          duration: motion(context, const Duration(milliseconds: 300)),
          transitionBuilder: (c, a) =>
              ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: c),
          child: Text(
            _decadeDone ? '🌹' : '$hm/$_hailMarys',
            key: ValueKey('c$_lit$_decadeDone'),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
        Text(label, style: Theme.of(context).textTheme.titleMedium),
      ]),
    ).animate(key: ValueKey('done$_decadeDone')).fadeIn(duration: motion(context, 300.ms));
  }
}

/// Chuỗi hạt một chục: dây xuống có Thánh Giá, hạt lớn (Lạy Cha), mề đay (Sáng Danh) và 10 hạt nhỏ quanh vòng.
class RosaryPainter extends CustomPainter {
  final int lit;
  final int hailMarys;
  final double pulse;
  final double pop;
  final bool dark;
  RosaryPainter(
      {required this.lit, required this.hailMarys, required this.pulse, required this.pop, required this.dark});

  /// Vị trí theo thứ tự lần: 0 = hạt Lạy Cha, 1..n = Kính Mừng, n+1 = mề đay (Sáng Danh).
  static List<Offset> positions(Size s, int n) {
    final c = Offset(s.width / 2, s.height * .40);
    final r = s.width * .32;
    final medal = c + Offset(0, r);
    const gap = 54 * pi / 180;
    final out = <Offset>[medal + Offset(0, r * .36)];
    for (var k = 0; k < n; k++) {
      final a = pi / 2 + gap / 2 + k * (2 * pi - gap) / (n - 1);
      out.add(c + Offset(cos(a), sin(a)) * r);
    }
    out.add(medal);
    return out;
  }

  @override
  void paint(Canvas canvas, Size s) {
    final pts = positions(s, hailMarys);
    final medal = pts.last;
    final cross = medal + Offset(0, s.width * .32 * .66);
    final chain = Paint()
      ..color = (dark ? Colors.white : const Color(0xFF8A6A4A)).withValues(alpha: .55)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(cross.dx, cross.dy);
    path.lineTo(pts[0].dx, pts[0].dy);
    path.lineTo(medal.dx, medal.dy);
    for (var k = 1; k <= hailMarys; k++) {
      path.lineTo(pts[k].dx, pts[k].dy);
    }
    path.lineTo(medal.dx, medal.dy);
    canvas.drawPath(path, chain);

    // Thánh Giá.
    final cp = Paint()..color = dark ? const Color(0xFFE9D6A8) : const Color(0xFF8A6A4A);
    final u = s.width * .012;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: cross + Offset(0, 4 * u), width: 2.4 * u, height: 12 * u), Radius.circular(u)),
        cp);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: cross + Offset(0, 1.5 * u), width: 8 * u, height: 2.4 * u), Radius.circular(u)),
        cp);

    final small = s.width * .034;
    for (var i = 0; i < pts.length; i++) {
      final isMedal = i == pts.length - 1;
      final isBig = i == 0;
      final radius = isMedal ? small * 1.35 : (isBig ? small * 1.4 : small);
      final on = i < lit;
      final latest = i == lit - 1;
      final next = i == lit;
      final p = pts[i];
      var rr = radius;
      if (latest && pop < 1) rr = radius * (1 + .45 * sin(pi * pop));
      if (next) rr = radius * (1 + .08 * sin(2 * pi * pulse));
      if (on) {
        final glowA = latest ? .55 * (1 - pop) + .25 : .25;
        canvas.drawCircle(
            p,
            rr * 2.2,
            Paint()
              ..shader =
                  RadialGradient(colors: [const Color(0xFFFFE08A).withValues(alpha: glowA), const Color(0x00FFE08A)])
                      .createShader(Rect.fromCircle(center: p, radius: rr * 2.2)));
      }
      final colors = on
          ? [const Color(0xFFFFF4C2), AppColors.gold, const Color(0xFFB8860B)]
          : dark
              ? [const Color(0xFF8E7FB8), const Color(0xFF5B4E80), const Color(0xFF3B3157)]
              : [const Color(0xFFF2C6D2), const Color(0xFFD27A93), const Color(0xFF9C4D66)];
      final rect = Rect.fromCircle(center: p, radius: rr);
      if (isMedal) {
        final m = Path()
          ..moveTo(p.dx, p.dy - rr)
          ..lineTo(p.dx + rr, p.dy)
          ..lineTo(p.dx, p.dy + rr)
          ..lineTo(p.dx - rr, p.dy)
          ..close();
        canvas.drawPath(
            m, Paint()..shader = RadialGradient(colors: colors, center: const Alignment(-.3, -.4)).createShader(rect));
      } else {
        canvas.drawCircle(p, rr,
            Paint()..shader = RadialGradient(colors: colors, center: const Alignment(-.35, -.4)).createShader(rect));
        canvas.drawCircle(
            p + Offset(-rr * .3, -rr * .35), rr * .22, Paint()..color = Colors.white.withValues(alpha: .7));
      }
      if (next) {
        canvas.drawCircle(
          p,
          rr + 5 + 4 * pulse,
          Paint()
            ..color = AppColors.gold.withValues(alpha: .8 * (1 - pulse))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      }
      if (latest && pop < 1) {
        // Tia sáng lấp lánh khi vừa lần qua hạt.
        final sp = Paint()
          ..color = AppColors.gold.withValues(alpha: 1 - pop)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        for (var k = 0; k < 8; k++) {
          final a = k * pi / 4;
          final d1 = rr + 4 + pop * 10, d2 = rr + 10 + pop * 18;
          canvas.drawLine(p + Offset(cos(a), sin(a)) * d1, p + Offset(cos(a), sin(a)) * d2, sp);
        }
      }
    }
  }

  @override
  bool shouldRepaint(RosaryPainter old) =>
      old.lit != lit || old.pulse != pulse || old.pop != pop || old.hailMarys != hailMarys || old.dark != dark;
}
