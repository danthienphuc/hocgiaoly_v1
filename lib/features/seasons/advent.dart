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
import 'christmas.dart';

const _purpleWax = Color(0xFF7B5EA7);
const _roseWax = Color(0xFFE57FA8);

/// Số nến Mùa Vọng đã thắp trong năm phụng vụ hiện tại.
int adventCandlesLit(DateTime today) {
  final s = AppState.i;
  final year = Liturgy.liturgicalYear(today);
  final stored = s.extraGet<num>('adventYear')?.toInt();
  return stored == year ? (s.extraGet<num>('adventCandles')?.toInt() ?? 0) : 0;
}

/// Nến được phép thắp tới tuần nào (Chúa Nhật nào thì thắp nến của Chúa Nhật đó).
int adventCandlesAllowed(DateTime today) {
  final lit = Liturgy.of(today);
  if (lit.season == Season.advent) return lit.week.clamp(1, 4);
  if (lit.season == Season.christmas) return 4;
  return 0;
}

/// Cây Giêsê: ngày 1/12–24/12 mỗi ngày mở 1 biểu tượng (ngày lỡ thì treo bù).
int jesseAvailable(DateTime today) {
  if (today.month == 12) return min(today.day, 24);
  final lit = Liturgy.of(today);
  if (lit.season == Season.christmas) return 24;
  return 0;
}

/// Chúa Nhật I Mùa Vọng sắp tới (hoặc đang diễn ra) tính từ [today].
DateTime nextAdvent(DateTime today) {
  final a = Liturgy.advent1(today.year);
  return today.isAfter(DateTime(today.year, 12, 24)) ? Liturgy.advent1(today.year + 1) : a;
}

bool jesseStar(DateTime today) {
  final lit = Liturgy.of(today);
  return lit.season == Season.christmas;
}

/// Mùa Vọng (#91): vòng nến 4 cây + Cây Giêsê + máng cỏ chờ Chúa Hài Đồng.
class AdventView extends StatelessWidget {
  final DateTime today;
  const AdventView({super.key, required this.today});

  void _light(BuildContext context, int n) {
    final lit = adventCandlesLit(today);
    final allowed = adventCandlesAllowed(today);
    final themes = Content.i.seasons.adventWeekThemes;
    if (n <= lit) {
      final theme = n - 1 < themes.length ? themes[n - 1] : null;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(theme == null ? 'Nến tuần ${roman(n)} đang sáng.' : 'Nến tuần ${roman(n)}: $theme'),
      ));
      return;
    }
    if (n > allowed) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(allowed == 0
            ? 'Vòng nến được thắp từ Chúa Nhật I Mùa Vọng (${dayMonth(Liturgy.advent1(today.year))}).'
            : 'Nến tuần ${roman(n)} sẽ được thắp vào Chúa Nhật ${roman(n)} Mùa Vọng.'),
      ));
      return;
    }
    final s = AppState.i;
    s.extraSet('adventYear', Liturgy.liturgicalYear(today));
    s.extraSet('adventCandles', n);
    if (n == 4) s.celebrate('🕯️', 'Bốn nến đã sáng!', 'Chúa Giêsu sắp đến rồi.');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final lit = Liturgy.of(today);
    final inAdvent = lit.season == Season.advent;
    final litCount = adventCandlesLit(today);
    final allowed = adventCandlesAllowed(today);
    final themes = Content.i.seasons.adventWeekThemes;
    final week = inAdvent ? lit.week.clamp(1, 4) : 0;
    final intro = switch (g) {
      AgeGroup.chienCon => 'Mùa Vọng là mùa chờ đón Chúa Giêsu. Mỗi Chúa Nhật mình thắp thêm một cây nến.',
      AgeGroup.chungNhan => 'Mùa Vọng là bốn tuần dọn lòng đón Chúa Giêsu. Mỗi Chúa Nhật thắp thêm một nến, mỗi ngày treo một biểu tượng lên Cây Giêsê.',
      AgeGroup.monDe => 'Mùa Vọng: bốn tuần tỉnh thức và chuẩn bị. Mỗi ngày một nhân vật trong dòng dõi chờ đợi Đấng Cứu Thế.',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        inAdvent ? 'Mùa Vọng · tuần ${roman(week)}' : 'Mùa Vọng bắt đầu Chúa Nhật ${dayMonth(nextAdvent(today))}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 4),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(intro, style: Theme.of(context).textTheme.bodyLarge)),
        if (g.readAloudEverywhere) SpeakButton(intro),
      ]),
      const SizedBox(height: 8),
      AdventWreath(lit: litCount, allowed: allowed, onLight: (n) => _light(context, n), compact: g == AgeGroup.monDe),
      if (week > 0 && week - 1 < themes.length)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('Tuần ${roman(week)}: ${themes[week - 1]}',
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleSmall),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          allowed > litCount ? 'Chạm vào nến để thắp.' : (litCount == 0 ? 'Chưa tới Chúa Nhật I Mùa Vọng.' : 'Nến tuần này đã sáng.'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
      SectionTitle('Cây Giêsê', emoji: '🌳', trailing: Text('(Is 11,1)', style: Theme.of(context).textTheme.labelMedium)),
      JesseTreeView(today: today),
      if (g != AgeGroup.monDe) ...[
        const SectionTitle('Máng cỏ chờ Chúa Hài Đồng', emoji: '🌾'),
        Text('Mỗi việc lành trong Mùa Vọng là một cọng rơm cho máng cỏ thêm êm.', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 10),
        MangerSection(canAdd: inAdvent || lit.season == Season.christmas),
      ],
      const SizedBox(height: 16),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Cả nhà làm vòng nến thật và thắp trong giờ kinh tối Chúa Nhật.',
          AgeGroup.chungNhan => 'Cùng em nhỏ làm một Cây Giêsê bằng giấy, mỗi ngày treo một biểu tượng.',
          AgeGroup.monDe => 'Mỗi tuần một việc chuẩn bị đón Chúa: đi xưng tội trước Giáng Sinh, giúp xứ trang trí hang đá.',
        },
      ),
    ]);
  }
}

/// Vòng nến Mùa Vọng: vòng lá vẽ bằng code + 4 [Candle] (nến hồng tuần III).
class AdventWreath extends StatefulWidget {
  final int lit;
  final int allowed;
  final ValueChanged<int> onLight;
  final bool compact;
  const AdventWreath({super.key, required this.lit, required this.allowed, required this.onLight, this.compact = false});
  @override
  State<AdventWreath> createState() => _AdventWreathState();
}

class _AdventWreathState extends State<AdventWreath> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 8));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _t.stop();
    } else if (!_t.isAnimating) {
      _t.repeat();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.compact ? 190.0 : 230.0;
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final center = Offset(w / 2, height * .74);
        final rx = min(w * .38, 150.0), ry = rx * .34;
        // (số nến, góc) — vẽ nến phía sau trước.
        const slots = [(1, 240.0), (2, 300.0), (3, 160.0), (4, 20.0)];
        final ordered = [...slots]..sort((a, b) => sin(a.$2 * pi / 180).compareTo(sin(b.$2 * pi / 180)));
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _t,
              builder: (_, __) => CustomPaint(painter: _WreathPainter(center, rx, ry, _t.value, widget.lit)),
            ),
          ),
          for (final (n, deg) in ordered)
            Builder(builder: (context) {
              final a = deg * pi / 180;
              final back = sin(a) < 0;
              final ch = (widget.compact ? 92.0 : 112.0) * (back ? .86 : 1);
              final base = center + Offset(cos(a) * rx, sin(a) * ry);
              final lit = n <= widget.lit;
              final canLight = !lit && n <= widget.allowed;
              Widget candle = Candle(
                key: Key('advent-candle-$n'),
                lit: lit,
                wax: n == 3 ? _roseWax : _purpleWax,
                height: ch,
                onTap: () => widget.onLight(n),
              );
              if (canLight && !motionOff(context)) {
                candle = candle
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scaleXY(begin: 1, end: 1.05, duration: 900.ms, curve: Curves.easeInOut);
              }
              return Positioned(
                left: base.dx - ch * .25,
                top: base.dy - ch + 6,
                child: Semantics(
                  button: true,
                  label: 'Nến tuần ${roman(n)}${lit ? ' đã thắp' : ''}',
                  child: candle,
                ),
              );
            }),
        ]);
      }),
    );
  }
}

class _WreathPainter extends CustomPainter {
  final Offset c;
  final double rx;
  final double ry;
  final double t;
  final int lit;
  _WreathPainter(this.c, this.rx, this.ry, this.t, this.lit);

  @override
  void paint(Canvas canvas, Size size) {
    // Quầng sáng theo số nến đã thắp.
    if (lit > 0) {
      final r = rx * (1.1 + lit * .12);
      canvas.drawOval(
        Rect.fromCenter(center: c - Offset(0, ry), width: r * 2, height: r * 1.3),
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFFFE08A).withValues(alpha: .12 + lit * .06),
            const Color(0x00FFE08A),
          ]).createShader(Rect.fromCenter(center: c - Offset(0, ry), width: r * 2, height: r * 1.3)),
      );
    }
    canvas.drawOval(Rect.fromCenter(center: c + const Offset(0, 8), width: rx * 2.3, height: ry * 2.4),
        Paint()..color = Colors.black.withValues(alpha: .10));
    final rnd = Random(5);
    const greens = [Color(0xFF2E7D4F), Color(0xFF3E9B5F), Color(0xFF1F5F3A), Color(0xFF5DB36F)];
    for (var i = 0; i < 90; i++) {
      final a = i / 90 * 2 * pi;
      final rr = 1 + (rnd.nextDouble() - .5) * .22;
      final p = c + Offset(cos(a) * rx * rr, sin(a) * ry * rr);
      final sway = sin(t * 2 * pi + i) * .08;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a + pi / 2 + (rnd.nextDouble() - .5) * 1.2 + sway);
      final len = 13 + rnd.nextDouble() * 8;
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: len, height: len * .42), Paint()..color = greens[i % greens.length]);
      canvas.restore();
    }
    for (var i = 0; i < 14; i++) {
      final a = i / 14 * 2 * pi + .2;
      final p = c + Offset(cos(a) * rx * 1.02, sin(a) * ry * 1.05);
      canvas.drawCircle(p, 4, Paint()..color = const Color(0xFFD64545));
      canvas.drawCircle(p + const Offset(-1.2, -1.2), 1.3, Paint()..color = Colors.white.withValues(alpha: .7));
    }
    // Nơ tím.
    for (final a in [pi / 2, -pi / 2 + .01]) {
      final p = c + Offset(cos(a) * rx, sin(a) * ry);
      final bow = Paint()..color = _purpleWax;
      canvas.drawOval(Rect.fromCenter(center: p + const Offset(-8, 0), width: 14, height: 9), bow);
      canvas.drawOval(Rect.fromCenter(center: p + const Offset(8, 0), width: 14, height: 9), bow);
      canvas.drawCircle(p, 4, Paint()..color = const Color(0xFF5B3E96));
    }
  }

  @override
  bool shouldRepaint(_WreathPainter old) => old.t != t || old.lit != lit || old.c != c;
}

/// Vị trí 24 biểu tượng trên Cây Giêsê (toạ độ 0..1): đi từ gốc (ông Ađam) lên ngọn (Chúa Giêsu).
Offset jesseAnchor(int day) {
  final i = day - 1;
  final level = i ~/ 4, k = i % 4;
  final y = .78 - level * .118;
  final spread = .74 - level * .09;
  final x = .5 + (k / 3 - .5) * spread + (level.isOdd ? .025 : -.025);
  return Offset(x, y);
}

/// Cây Giêsê (#91): mỗi ngày treo một biểu tượng có hoạt cảnh, ngày lỡ treo bù được.
class JesseTreeView extends StatefulWidget {
  final DateTime today;
  const JesseTreeView({super.key, required this.today});
  @override
  State<JesseTreeView> createState() => _JesseTreeViewState();
}

class _JesseTreeViewState extends State<JesseTreeView> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 5));
  int? _justHung;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _t.stop();
    } else if (!_t.isAnimating) {
      _t.repeat();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  JesseDay? _day(int d) {
    for (final j in Content.i.seasons.jesseTree) {
      if (j.day == d) return j;
    }
    return null;
  }

  Future<void> _open(int d, bool opened) async {
    final g = AppState.i.group;
    final jd = _day(d);
    final story = jd?.story ?? '';
    final hang = await showAppSheet<bool>(
      context,
      child: Builder(
        builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Text(jd?.emoji ?? '⭐', style: const TextStyle(fontSize: 64)))
              .animate()
              .scale(begin: const Offset(.3, .3), curve: Curves.elasticOut, duration: 700.ms),
          const SizedBox(height: 6),
          Text('Ngày $d${jd == null ? '' : ' · ${jd.figure}'}', textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.titleLarge),
          if (jd != null && jd.ref.isNotEmpty)
            Text('(${jd.ref})', textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.labelLarge),
          const SizedBox(height: 12),
          if (story.isEmpty)
            const ContentPending('Câu chuyện Cây Giêsê', emoji: '🌳')
          else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(story, style: Theme.of(ctx).textTheme.bodyLarge)),
              const SizedBox(width: 8),
              SpeakButton(story),
            ]),
          if (g == AgeGroup.monDe) ...[
            const SizedBox(height: 12),
            Text('Nhân vật hôm nay báo trước điều gì về Chúa Giêsu?',
                style: Theme.of(ctx).textTheme.titleSmall?.copyWith(fontStyle: FontStyle.italic)),
          ],
          const SizedBox(height: 16),
          if (opened)
            BigButton('Đóng', outlined: true, onPressed: () => Navigator.pop(ctx))
          else
            BigButton('Treo lên cây', key: const Key('jesse-hang'), emoji: '🌳', onPressed: () => Navigator.pop(ctx, true)),
        ]),
      ),
    );
    if (hang == true && mounted) {
      AppState.i.openJesse(d);
      setState(() => _justHung = d);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final available = jesseAvailable(widget.today);
    final opened = {for (final x in s.progress.jesseOpened) int.tryParse(x) ?? 0};
    final star = jesseStar(widget.today);
    final off = motionOff(context);
    final empty = Content.i.seasons.jesseTree.isEmpty;
    final hungCount = opened.where((d) => d >= 1 && d <= 24).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        available == 0
            ? 'Từ ngày 1/12, mỗi ngày treo một biểu tượng lên cây — đi từ ông Ađam tới Chúa Giêsu.'
            : 'Đã treo $hungCount/24 biểu tượng. Ngày nào lỡ thì treo bù nhé.',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      if (empty) ...[const SizedBox(height: 8), const ContentPending('Câu chuyện Cây Giêsê', emoji: '🌳')],
      const SizedBox(height: 8),
      AspectRatio(
        aspectRatio: g == AgeGroup.chienCon ? .82 : .9,
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth, h = c.maxHeight;
          final o = min(44.0, w * .12);
          return Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _t,
                builder: (_, __) => CustomPaint(
                  painter: _JesseTreePainter(
                    t: _t.value,
                    shown: [for (var d = 1; d <= 24; d++) opened.contains(d) || d <= available],
                  ),
                ),
              ),
            ),
            for (var d = 1; d <= 24; d++)
              Builder(builder: (context) {
                final a = jesseAnchor(d);
                final isOpen = opened.contains(d);
                final can = d <= available;
                final center = Offset(a.dx * w, a.dy * h + o * .62);
                Widget child;
                if (isOpen) {
                  child = _Ornament(emoji: _day(d)?.emoji ?? '⭐', size: o);
                  if (_justHung == d && !off) {
                    child = child
                        .animate()
                        .moveY(begin: -h * .35, end: 0, duration: 900.ms, curve: Curves.bounceOut)
                        .fadeIn(duration: 200.ms)
                        .then()
                        .shake(hz: 4, rotation: .1, duration: 500.ms);
                  } else if (!off) {
                    child = child
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .rotate(begin: -.02, end: .02, alignment: Alignment.topCenter, duration: (1600 + d * 60).ms);
                  }
                } else if (can) {
                  child = _EmptySlot(day: d, size: o, pulse: !off);
                } else {
                  child = Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .5), shape: BoxShape.circle),
                    ),
                  );
                }
                return Positioned(
                  left: center.dx - 24,
                  top: center.dy - 24,
                  width: 48,
                  height: 48,
                  child: GestureDetector(
                    key: Key('jesse-day-$d'),
                    behavior: HitTestBehavior.opaque,
                    onTap: isOpen || can ? () => _open(d, isOpen) : null,
                    child: Center(child: child),
                  ),
                );
              }),
            if (star)
              Positioned(
                left: w / 2 - 28,
                top: h * .02,
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Stack(alignment: Alignment.center, children: [
                    AnimatedAsset('star', width: 56, height: 56, fallback: const Text('⭐', style: TextStyle(fontSize: 40))),
                    const Positioned(right: 0, top: 0, child: Twinkle(size: 14)),
                  ]),
                ),
              ),
          ]);
        }),
      ),
    ]);
  }
}

class _Ornament extends StatelessWidget {
  final String emoji;
  final double size;
  const _Ornament({required this.emoji, required this.size});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [Color(0xFFFFFBEA), Color(0xFFF6D77A)]),
          border: Border.all(color: AppColors.gold, width: 2),
          boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: .5), blurRadius: 8)],
        ),
        child: Text(emoji, style: TextStyle(fontSize: size * .55)),
      );
}

class _EmptySlot extends StatelessWidget {
  final int day;
  final double size;
  final bool pulse;
  const _EmptySlot({required this.day, required this.size, required this.pulse});
  @override
  Widget build(BuildContext context) {
    final w = Container(
      width: size * .82,
      height: size * .82,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: .85),
        border: Border.all(color: AppColors.gold, width: 2),
        boxShadow: [BoxShadow(color: const Color(0xFFFFE27A).withValues(alpha: .8), blurRadius: 10)],
      ),
      child: Text('$day', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink, fontSize: 13)),
    );
    return pulse
        ? w.animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: .9, end: 1.08, duration: 800.ms, curve: Curves.easeInOut)
        : w;
  }
}

class _JesseTreePainter extends CustomPainter {
  final double t;
  final List<bool> shown;
  _JesseTreePainter({required this.t, required this.shown});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final tau = 2 * pi * t;
    final bg = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(AppSpace.radius));
    canvas.drawRRect(
      bg,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3A2F6B), Color(0xFF6B4E8F), Color(0xFFB79CD6)],
        ).createShader(Offset.zero & s),
    );
    // Đồi.
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, h * 1.02), width: w * 1.3, height: h * .22),
        Paint()..color = const Color(0xFF3E7D4F));
    // Gốc cây bị chặt (gốc Giêsê) với vân gỗ.
    final stump = Rect.fromCenter(center: Offset(w / 2, h * .88), width: w * .22, height: h * .1);
    canvas.drawRRect(RRect.fromRectAndRadius(stump, const Radius.circular(8)), Paint()..color = const Color(0xFF7A4B2A));
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, stump.top), width: w * .22, height: h * .04),
        Paint()..color = const Color(0xFFC89B6A));
    for (var k = 1; k <= 3; k++) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w / 2, stump.top), width: w * .22 * k / 4, height: h * .04 * k / 4),
        Paint()
          ..color = const Color(0xFF8A5A3B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    // Chồi non mọc lên thành cây.
    final trunk = Path()
      ..moveTo(w * .5, stump.top)
      ..cubicTo(w * .47, h * .62, w * .53, h * .4, w * .5, h * .1);
    canvas.drawPath(trunk, Paint()
      ..color = const Color(0xFF5B8C3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round);
    final branch = Paint()
      ..color = const Color(0xFF6E9F45)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var d = 1; d <= 24; d++) {
      final a = jesseAnchor(d);
      final from = Offset(w * .5, h * (a.dy + .03));
      final to = Offset(w * a.dx, h * a.dy);
      final sway = sin(tau + d) * 2;
      branch.strokeWidth = 3.2 - (d / 24) * 1.4;
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo((from.dx + to.dx) / 2, from.dy - h * .03, to.dx, to.dy + sway * .3),
        branch,
      );
      // Lá.
      final leafP = Offset((from.dx + to.dx) / 2, from.dy - h * .022);
      canvas.save();
      canvas.translate(leafP.dx, leafP.dy);
      canvas.rotate((to.dx < from.dx ? -1 : 1) * .6 + sway * .05);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 12, height: 5), Paint()..color = const Color(0xFF8BC34A));
      canvas.restore();
      if (shown[d - 1]) {
        canvas.drawLine(to, to + Offset(0, h * .02), Paint()
          ..color = Colors.white.withValues(alpha: .7)
          ..strokeWidth = 1);
      }
    }
  }

  @override
  bool shouldRepaint(_JesseTreePainter old) => old.t != t || old.shown.toString() != shown.toString();
}
