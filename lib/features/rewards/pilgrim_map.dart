import 'dart:math';
import 'dart:ui' show PathMetric, Tangent;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'reward_common.dart';

/// Các chặng trên bản đồ Đất Thánh (#101). Mỗi bài học là một điểm trên đường đi.
const pilgrimRegions = <(String, String, Color)>[
  ('Bêlem', '🌟', Color(0xFFF6E3B4)),
  ('Nadarét', '🏡', Color(0xFFE2F0D0)),
  ('Galilê', '🌊', Color(0xFFD3E9F6)),
  ('Giêrusalem', '🏛️', Color(0xFFF0E1D0)),
  ('Emmau', '🍞', Color(0xFFFADFD2)),
];

const _decor = [
  ['⭐', '🐑', '🌴'],
  ['🏡', '🌳', '🪚'],
  ['⛵', '🐟', '🌊'],
  ['🏛️', '🌿', '🕊️'],
  ['🌄', '🍞', '🛤️'],
];

int regionOf(int i, int n) => n <= 0 ? 0 : (i * pilgrimRegions.length ~/ n).clamp(0, pilgrimRegions.length - 1);

String sacramentEmoji(AgeGroup g) => switch (g) {
      AgeGroup.chienCon => '🍞',
      AgeGroup.chungNhan => '🔥',
      AgeGroup.monDe => '✝️',
    };

/// Hình học đường đi: các điểm uốn lượn + đường cong Catmull-Rom + độ dài cộng dồn tới từng điểm.
class MapGeometry {
  final List<Offset> points;
  final Path path;
  final List<double> dist;
  final PathMetric? metric;
  final double height;
  final List<(int, double)> regionLabelY;
  MapGeometry._(this.points, this.path, this.dist, this.metric, this.height, this.regionLabelY);

  factory MapGeometry.build(int n, double width) {
    const top = 64.0, step = 80.0, regionGap = 54.0;
    final pts = <Offset>[];
    final labels = <(int, double)>[];
    var y = top;
    var last = -1;
    for (var i = 0; i <= n; i++) {
      final r = i == n ? 99 : regionOf(i, n);
      if (r != last) {
        if (i > 0) y += regionGap;
        if (r != 99) labels.add((r, y - 50));
        last = r;
      }
      final amp = i == n ? 0.0 : .30;
      pts.add(Offset(width * (.5 + amp * sin(i * .95)), y));
      y += step;
    }
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    final dist = <double>[0];
    for (var i = 0; i < pts.length - 1; i++) {
      final pm = pts[max(i - 1, 0)], p0 = pts[i], p1 = pts[i + 1], p2 = pts[min(i + 2, pts.length - 1)];
      final c1 = p0 + (p1 - pm) / 6, c2 = p1 - (p2 - p0) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p1.dx, p1.dy);
      final seg = Path()
        ..moveTo(p0.dx, p0.dy)
        ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p1.dx, p1.dy);
      final len = seg.computeMetrics().fold<double>(0, (a, m) => a + m.length);
      dist.add(dist.last + len);
    }
    final metrics = path.computeMetrics().toList();
    return MapGeometry._(pts, path, dist, metrics.isEmpty ? null : metrics.first, pts.last.dy + 120, labels);
  }

  Tangent? tangentAt(double d) => metric?.getTangentForOffset(d.clamp(0, metric!.length));
}

/// Bản đồ hành hương (#101): con đường qua Bêlem → Nadarét → Galilê → Giêrusalem → Emmau,
/// các bài học là điểm trên đường, điểm cuối là bí tích của cấp. 🔥: danh sách mốc tối giản.
class PilgrimMapScreen extends StatefulWidget {
  const PilgrimMapScreen({super.key});
  @override
  State<PilgrimMapScreen> createState() => _PilgrimMapScreenState();
}

class _PilgrimMapScreenState extends State<PilgrimMapScreen> with TickerProviderStateMixin {
  late final AnimationController _walk = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  late final AnimationController _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  final _currentKey = GlobalKey();
  int _from = 0;
  int _to = 0;

  List<Lesson> get _lessons => AppState.i.level?.lessons ?? const [];

  int _currentIdx() {
    final cur = AppState.i.currentLesson;
    final i = cur == null ? -1 : _lessons.indexWhere((l) => l.id == cur.id);
    return max(0, i);
  }

  @override
  void initState() {
    super.initState();
    _to = _currentIdx();
    final seen = (AppState.i.extraGet<num>('mapSeenIdx'))?.toInt();
    _from = seen == null || seen > _to ? max(0, _to - 1) : seen;
    AppState.i.addListener(_onState);
    _walk.addStatusListener((s) {
      if (s == AnimationStatus.completed && AppState.i.extraGet<num>('mapSeenIdx') != _to) {
        AppState.i.extraSet('mapSeenIdx', _to);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (motionOff(context)) {
        _walk.value = 1;
      } else {
        _ambient.repeat();
        _walk.forward(from: 0);
      }
      final ctx = _currentKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            alignment: .45, duration: motionOff(context) ? Duration.zero : const Duration(milliseconds: 900), curve: Curves.easeInOutCubic);
      }
    });
  }

  void _onState() {
    if (!mounted) return;
    final now = _currentIdx();
    if (now != _to) {
      setState(() {
        _from = _to;
        _to = now;
      });
      if (motionOff(context)) {
        _walk.value = 1;
      } else {
        _walk.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    AppState.i.removeListener(_onState);
    _walk.dispose();
    _ambient.dispose();
    super.dispose();
  }

  void _openLesson(Lesson l, int i) {
    final s = AppState.i;
    final g = s.group;
    final done = s.progress.lessonsDone.contains(l.id);
    final isCur = i == _currentIdx();
    final region = pilgrimRegions[regionOf(i, _lessons.length)];
    showAppSheet(
      context,
      child: Builder(
        builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (g != AgeGroup.monDe)
            Align(alignment: Alignment.centerLeft, child: ColorChip(region.$1, color: Color.lerp(region.$3, Colors.black, .35)!, emoji: region.$2)),
          const SizedBox(height: 8),
          Text(l.label, style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(done ? '✓ Đã học' : (isCur ? 'Bài ${g.you} đang học' : 'Chưa học'), style: Theme.of(ctx).textTheme.bodyLarge),
          if (l.verse != null && l.verse!.text.isNotEmpty) ...[
            const SizedBox(height: 12),
            ScriptureCard.verse(l.verse!, label: 'Lời Chúa đầu bài'),
          ],
          const SizedBox(height: 16),
          if (!isCur) ...[
            BigButton('Chọn làm bài đang học', key: const Key('map-set-current'), emoji: '📍', onPressed: () {
              AppState.i.setCurrentLesson(l.id);
              Navigator.pop(ctx);
            }),
            const SizedBox(height: 10),
          ],
          if (!done)
            BigButton(g == AgeGroup.monDe ? 'Đã học bài này ở lớp' : '${g.youCap} đã học bài này ở lớp',
                key: const Key('map-mark-done'), emoji: '✅', outlined: true, onPressed: () {
              AppState.i.completeLesson(l.id);
              Navigator.pop(ctx);
            }),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final lv = s.level;
        final lessons = _lessons;
        final title = g == AgeGroup.monDe ? 'Lộ trình bài học' : 'Bản đồ hành hương';
        if (lv == null || lessons.isEmpty) {
          return AppPage(title: title, children: const [SizedBox(height: 16), ContentPending('Bài học của cấp này', emoji: '🗺️')]);
        }
        final done = s.progress.lessonsDone;
        final doneCount = lessons.where((l) => done.contains(l.id)).length;
        final days = s.daysUntilSacrament();
        final header = <Widget>[
          Text('${lv.short} · ${lv.title}', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('Đã đi $doneCount/${lessons.length} chặng · đích: ${g.sacramentGoal}', style: Theme.of(context).textTheme.bodyLarge),
          if (days != null) ...[const SizedBox(height: 12), _Countdown(days: days, group: g)],
          const SizedBox(height: 8),
        ];
        if (g == AgeGroup.monDe) {
          return AppPage(title: title, children: [
            ...header,
            for (final part in lv.parts)
              if (lv.lessonsInPart(part.num).isNotEmpty) ...[
                SectionTitle(part.title),
                for (final l in lv.lessonsInPart(part.num))
                  _TimelineRow(
                    lesson: l,
                    done: done.contains(l.id),
                    current: lessons.indexOf(l) == _to,
                    onTap: () => _openLesson(l, lessons.indexOf(l)),
                  ),
              ],
            const SizedBox(height: 12),
            SoftPanel(
              color: Theme.of(context).colorScheme.primary,
              child: Row(children: [
                const Icon(Icons.flag_rounded),
                const SizedBox(width: 12),
                Expanded(child: Text('Đích: ${g.sacramentGoal}', style: Theme.of(context).textTheme.titleMedium)),
              ]),
            ),
          ]);
        }
        final accent = Theme.of(context).colorScheme.primary;
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AppPage(title: title, children: [
          ...header,
          LayoutBuilder(builder: (context, c) {
            final geo = MapGeometry.build(lessons.length, c.maxWidth);
            final doneFlags = [for (final l in lessons) done.contains(l.id)];
            return SizedBox(
              height: geo.height,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _ambient,
                      builder: (_, __) => CustomPaint(
                        painter: _MapPainter(geo, doneFlags, _to, _ambient.value, accent, dark),
                      ),
                    ),
                  ),
                ),
                for (final (r, y) in geo.regionLabelY)
                  Positioned(
                    top: y,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _RegionChip(name: pilgrimRegions[r].$1, emoji: pilgrimRegions[r].$2, color: pilgrimRegions[r].$3),
                    ),
                  ),
                for (var i = 0; i < lessons.length; i++)
                  Positioned(
                    left: geo.points[i].dx - 24,
                    top: geo.points[i].dy - 24,
                    width: 48,
                    height: 48,
                    child: Semantics(
                      button: true,
                      label: lessons[i].label,
                      child: GestureDetector(
                        key: i == _to ? _currentKey : Key('map-point-$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _openLesson(lessons[i], i),
                      ),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: geo.points.last.dy - 34,
                  child: _Goal(group: g, days: days, animate: !motionOff(context)),
                ),
                AnimatedBuilder(
                  animation: Listenable.merge([_walk, _ambient]),
                  builder: (context, _) {
                    final a = geo.dist[_from.clamp(0, lessons.length - 1)];
                    final b = geo.dist[_to.clamp(0, lessons.length - 1)];
                    final d = a + (b - a) * Curves.easeInOutCubic.transform(_walk.value);
                    final t = geo.tangentAt(d);
                    final pos = t?.position ?? geo.points[_to];
                    final walking = _walk.isAnimating;
                    final bob = sin(_ambient.value * 2 * pi * (walking ? 6 : 2)) * (walking ? 4 : 2);
                    final faceLeft = (t?.vector.dx ?? 1) < 0 && (b >= a);
                    return Positioned(
                      left: pos.dx - 20,
                      top: pos.dy - 58 + bob,
                      child: IgnorePointer(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Transform.flip(flipX: faceLeft, child: Text(g.emoji, style: const TextStyle(fontSize: 32))),
                          Container(
                            width: 22,
                            height: 5,
                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .15), borderRadius: BorderRadius.circular(5)),
                          ),
                        ]),
                      ),
                    );
                  },
                ),
              ]),
            );
          }),
        ]);
      },
    );
  }
}

class _RegionChip extends StatelessWidget {
  final String name;
  final String emoji;
  final Color color;
  const _RegionChip({required this.name, required this.emoji, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Color.lerp(color, Colors.white, .3),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Color.lerp(color, Colors.black, .25)!),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Text('$emoji  $name', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink, fontSize: 15)),
      );
}

class _Goal extends StatelessWidget {
  final AgeGroup group;
  final int? days;
  final bool animate;
  const _Goal({required this.group, required this.days, required this.animate});
  @override
  Widget build(BuildContext context) {
    Widget emoji = Text(sacramentEmoji(group), style: const TextStyle(fontSize: 40));
    if (animate) {
      emoji = emoji
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(begin: .92, end: 1.1, duration: 1200.ms, curve: Curves.easeInOut);
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      emoji,
      const SizedBox(height: 22),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(30)),
        child: Text('Đích: ${group.sacramentGoal}',
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
      ),
      if (days != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(days == 0 ? 'Hôm nay là ngày trọng đại!' : 'Còn $days ngày', style: Theme.of(context).textTheme.labelLarge),
        ),
    ]);
  }
}

class _Countdown extends StatelessWidget {
  final int days;
  final AgeGroup group;
  const _Countdown({required this.days, required this.group});
  @override
  Widget build(BuildContext context) => SoftPanel(
        color: AppColors.gold,
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          ProgressRing(
            value: (1 - days / 120).clamp(0.05, 1.0),
            size: 58,
            color: AppColors.gold,
            center: Text('$days', style: Theme.of(context).textTheme.titleMedium),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              days == 0 ? 'Hôm nay ${group.you} lãnh ${group.sacramentGoal}!' : 'Còn $days ngày tới ngày ${group.you} lãnh ${group.sacramentGoal}.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ]),
      );
}

class _TimelineRow extends StatelessWidget {
  final Lesson lesson;
  final bool done;
  final bool current;
  final VoidCallback onTap;
  const _TimelineRow({required this.lesson, required this.done, required this.current, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      key: Key('map-row-${lesson.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(children: [
          SizedBox(
            width: 28,
            child: Center(
              child: Container(
                width: current ? 16 : 12,
                height: current ? 16 : 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? scheme.primary : (current ? scheme.tertiary : Colors.transparent),
                  border: Border.all(color: done || current ? Colors.transparent : scheme.outline, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(lesson.label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: current ? FontWeight.w800 : null,
                        color: done ? null : (current ? null : scheme.onSurface.withValues(alpha: .7)),
                      )),
            ),
          ),
          if (current) Text('đang học', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.tertiary)),
        ]),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  final MapGeometry geo;
  final List<bool> done;
  final int current;
  final double t;
  final Color accent;
  final bool dark;
  _MapPainter(this.geo, this.done, this.current, this.t, this.accent, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final n = done.length;
    final w = size.width;
    final tau = 2 * pi * t;
    // Các vùng.
    for (var r = 0; r < pilgrimRegions.length; r++) {
      final idx = [for (var i = 0; i < n; i++) if (regionOf(i, n) == r) i];
      if (idx.isEmpty) continue;
      final top = geo.points[idx.first].dy - 62, bottom = geo.points[idx.last].dy + 42;
      final c = pilgrimRegions[r].$3;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(0, top, w, bottom), const Radius.circular(26)),
        Paint()..color = dark ? Color.lerp(c, const Color(0xFF15121F), .72)! : c,
      );
      // Trang trí lắc lư hai bên đường.
      for (var k = 0; k < _decor[r].length; k++) {
        final j = idx[(k * idx.length / _decor[r].length).floor().clamp(0, idx.length - 1)];
        final p = geo.points[j];
        final x = p.dx > w / 2 ? w * .1 : w * .9;
        final tp = TextPainter(text: TextSpan(text: _decor[r][k], style: const TextStyle(fontSize: 22)), textDirection: TextDirection.ltr)
          ..layout();
        canvas.save();
        canvas.translate(x, p.dy + 10);
        canvas.rotate(sin(tau + k + r) * .12);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }
    }
    // Con đường.
    canvas.drawPath(geo.path, Paint()
      ..color = dark ? const Color(0xFF6B5A44) : const Color(0xFFD9BE8C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.round);
    canvas.drawPath(geo.path, Paint()
      ..color = dark ? const Color(0xFF8C7656) : const Color(0xFFF1DDB5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round);
    final m = geo.metric;
    if (m != null) {
      final reached = geo.dist[current.clamp(0, geo.dist.length - 1)];
      if (reached > 0) {
        canvas.drawPath(m.extractPath(0, reached), Paint()
          ..color = accent.withValues(alpha: .85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round);
      }
      final dash = Paint()
        ..color = Colors.white.withValues(alpha: .9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      for (var d = reached + 8; d < m.length; d += 18) {
        canvas.drawPath(m.extractPath(d, min(d + 8, m.length)), dash);
      }
    }
    // Các điểm bài học.
    for (var i = 0; i < n; i++) {
      final p = geo.points[i];
      if (i == current) {
        final pulse = 20 + 5 * (sin(tau * 2) + 1) / 2;
        canvas.drawCircle(p, pulse, Paint()..color = accent.withValues(alpha: .22));
        canvas.drawCircle(p, 16, Paint()..color = accent);
      } else if (done[i]) {
        canvas.drawCircle(p, 15, Paint()..color = AppColors.leaf);
        final check = Path()
          ..moveTo(p.dx - 6, p.dy)
          ..lineTo(p.dx - 1.5, p.dy + 5)
          ..lineTo(p.dx + 7, p.dy - 5);
        canvas.drawPath(check, Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
      } else {
        canvas.drawCircle(p, 14, Paint()..color = Colors.white);
        canvas.drawCircle(p, 14, Paint()
          ..color = const Color(0xFFB9A27A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
      }
      if (!done[i] || i == current) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: i == current ? Colors.white : AppColors.ink),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
      }
    }
    // Đích: vầng sáng vàng.
    final goal = geo.points.last;
    final glow = 34 + 6 * (sin(tau) + 1) / 2;
    canvas.drawCircle(
      goal,
      glow,
      Paint()..shader = RadialGradient(colors: [AppColors.gold.withValues(alpha: .7), AppColors.gold.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: goal, radius: glow)),
    );
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.t != t || old.current != current || old.done != done || old.geo != geo;
}
