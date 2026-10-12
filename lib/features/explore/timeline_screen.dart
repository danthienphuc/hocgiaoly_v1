import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'common/explore_common.dart';

const timelineSeenKey = 'timelineSeen';

/// #60 Dòng thời gian Lịch sử Cứu độ: cuộn ngang, đường nối vẽ dần, mỗi mốc là thẻ chạm mở chi tiết.
class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});
  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> with SingleTickerProviderStateMixin {
  static const _gap = 176.0;
  static const _lead = 96.0;
  late final List<TimelineEvent> _events = Content.i.explore.timeline;
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 700 + 420 * max(1, _events.length)),
  );
  final ScrollController _scroll = ScrollController();
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (motionOff(context)) {
      _draw.value = 1;
    } else {
      _draw.forward();
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _replay() {
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
    if (motionOff(context)) return;
    _draw.forward(from: 0);
  }

  void _jumpToEra(String era) {
    final i = _events.indexWhere((e) => e.era == era);
    if (i < 0 || !_scroll.hasClients) return;
    final target = (_lead + i * _gap - 80).clamp(0.0, _scroll.position.maxScrollExtent);
    _scroll.animateTo(target, duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
  }

  Offset _node(int i, double h) => Offset(_lead + i * _gap, h / 2 + (i.isEven ? -1 : 1) * h * .07);

  @override
  Widget build(BuildContext context) {
    final eras = <String>[];
    for (final e in _events) {
      if (e.era.isNotEmpty && !eras.contains(e.era)) eras.add(e.era);
    }
    final seen = extraIds(timelineSeenKey);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch sử Cứu độ'),
        actions: [
          if (_events.isNotEmpty) IconButton(tooltip: 'Vẽ lại', onPressed: _replay, icon: const Icon(Icons.replay_rounded)),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _events.isEmpty
            ? ListView(padding: const EdgeInsets.all(16), children: const [ComingSoon(emoji: '📜')])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Text(
                    byGroup(
                        'Chúa yêu thương loài người từ lúc tạo dựng đến hôm nay. Vuốt sang để xem nhé!',
                        'Từ lúc tạo dựng đến Hội Thánh hôm nay. Vuốt ngang và chạm vào từng mốc.',
                        'Mạch mặc khải: từ tạo dựng, các tổ phụ, ngôn sứ đến Chúa Giê-su và Hội Thánh.'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                if (eras.length > 1)
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      scrollDirection: Axis.horizontal,
                      itemCount: eras.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) => ActionChip(
                        avatar: CircleAvatar(backgroundColor: colorFor(eras[i]), radius: 6),
                        label: Text(eras[i]),
                        onPressed: () => _jumpToEra(eras[i]),
                      ),
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(builder: (context, box) {
                    final h = box.maxHeight.clamp(300.0, 520.0);
                    final width = _lead * 2 + (_events.length - 1) * _gap;
                    return SingleChildScrollView(
                      controller: _scroll,
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: width,
                        height: min(h, box.maxHeight),
                        child: AnimatedBuilder(
                          animation: _draw,
                          builder: (context, _) {
                            final hh = min(h, box.maxHeight);
                            final p = Curves.easeInOut.transform(_draw.value);
                            return Stack(clipBehavior: Clip.none, children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _TimelinePainter(
                                    progress: p,
                                    nodes: [for (var i = 0; i < _events.length; i++) _node(i, hh)],
                                    colors: [for (final e in _events) colorFor(e.era)],
                                    track: scheme.outlineVariant,
                                  ),
                                ),
                              ),
                              for (var i = 0; i < _events.length; i++) _placed(context, i, hh, p, seen.contains(_events[i].id)),
                            ]);
                          },
                        ),
                      ),
                    );
                  }),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(children: [
                    const Text('👈👉', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Đã xem ${_events.where((e) => seen.contains(e.id)).length}/${_events.length} mốc',
                          style: Theme.of(context).textTheme.labelLarge),
                    ),
                  ]),
                ),
              ]),
      ),
    );
  }

  Widget _placed(BuildContext context, int i, double h, double p, bool seen) {
    final n = _events.length;
    final reveal = ((p * n) - i + .3).clamp(0.0, 1.0);
    final k = Curves.easeOutBack.transform(reveal);
    final node = _node(i, h);
    final e = _events[i];
    final up = i.isEven;
    const cardW = 156.0;
    final cardH = min(150.0, h * .36);
    final top = up ? node.dy - 34 - cardH : node.dy + 34;
    return Positioned(
      left: node.dx - cardW / 2,
      top: top,
      width: cardW,
      height: cardH,
      child: Opacity(
        opacity: reveal,
        child: Transform.translate(
          offset: Offset(0, (1 - k) * (up ? -20 : 20)),
          child: Transform.scale(
            scale: .7 + .3 * k,
            child: _EventCard(
              key: ValueKey('tl-${e.id}'),
              event: e,
              seen: seen,
              onTap: () async {
                extraAddId(timelineSeenKey, e.id);
                await pushPage(context, TimelineDetailScreen(events: _events, index: i));
                if (mounted) setState(() {});
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final TimelineEvent event;
  final bool seen;
  final VoidCallback onTap;
  const _EventCard({super.key, required this.event, required this.seen, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = colorFor(event.era);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Bouncy(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: dark ? Color.lerp(const Color(0xFF221D30), c, .2) : Color.lerp(Colors.white, c, .1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.withValues(alpha: seen ? .7 : .3), width: seen ? 2 : 1),
          boxShadow: dark ? null : [BoxShadow(color: c.withValues(alpha: .18), blurRadius: 12, offset: const Offset(0, 5))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Hero(
              tag: 'tl-emoji-${event.id}',
              child: Material(type: MaterialType.transparency, child: Text(event.emoji, style: const TextStyle(fontSize: 28))),
            ),
            const Spacer(),
            if (seen) const Text('✅', style: TextStyle(fontSize: 14)),
          ]),
          const SizedBox(height: 2),
          if (event.era.isNotEmpty)
            Text(event.era,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: c, fontWeight: FontWeight.w800),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          Flexible(
            child: Text(event.title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ),
          if (event.ref.isNotEmpty)
            Text('📖 ${event.ref}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  final double progress;
  final List<Offset> nodes;
  final List<Color> colors;
  final Color track;
  _TimelinePainter({required this.progress, required this.nodes, required this.colors, required this.track});

  Path _path() {
    final path = Path();
    if (nodes.isEmpty) return path;
    path.moveTo(nodes.first.dx - 70, nodes.first.dy);
    path.lineTo(nodes.first.dx, nodes.first.dy);
    for (var i = 1; i < nodes.length; i++) {
      final a = nodes[i - 1], b = nodes[i];
      final mx = (a.dx + b.dx) / 2;
      path.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    path.lineTo(nodes.last.dx + 70, nodes.last.dy);
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _path();
    // Đường mờ (đích) để biết còn bao xa.
    canvas.drawPath(
        path,
        Paint()
          ..color = track.withValues(alpha: .35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    // Đường màu vẽ dần.
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final m = metrics.first;
    final len = m.length * progress;
    final drawn = m.extractPath(0, len);
    final grad = Paint()
      ..shader = LinearGradient(colors: colors.length >= 2 ? colors : [colors.first, colors.first])
          .createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(drawn, grad);
    // Các nút mốc: chấm sáng khi đường đi tới.
    for (var i = 0; i < nodes.length; i++) {
      final reached = (progress * nodes.length) - i + .3 > 0;
      final c = colors[i];
      canvas.drawCircle(nodes[i], 13, Paint()..color = reached ? c.withValues(alpha: .25) : track.withValues(alpha: .15));
      canvas.drawCircle(nodes[i], 7, Paint()..color = reached ? c : track.withValues(alpha: .5));
      canvas.drawCircle(nodes[i], 3, Paint()..color = Colors.white);
      // Cuống nối nút với thẻ.
      final up = i.isEven;
      canvas.drawLine(
          nodes[i] + Offset(0, up ? -13 : 13),
          nodes[i] + Offset(0, up ? -34 : 34),
          Paint()
            ..color = reached ? c.withValues(alpha: .6) : track.withValues(alpha: .3)
            ..strokeWidth = 2);
    }
    // Đầu bút sáng.
    if (progress < 1) {
      final tip = m.getTangentForOffset(len)?.position;
      if (tip != null) {
        canvas.drawCircle(
            tip,
            12,
            Paint()
              ..color = const Color(0xFFFFE27A).withValues(alpha: .6)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
        canvas.drawCircle(tip, 4, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(_TimelinePainter old) => old.progress != progress || old.nodes.length != nodes.length;
}

/// Chi tiết một mốc — vuốt ngang để sang mốc kế tiếp.
class TimelineDetailScreen extends StatefulWidget {
  final List<TimelineEvent> events;
  final int index;
  const TimelineDetailScreen({super.key, required this.events, required this.index});
  @override
  State<TimelineDetailScreen> createState() => _TimelineDetailScreenState();
}

class _TimelineDetailScreenState extends State<TimelineDetailScreen> {
  late final PageController _pc = PageController(initialPage: widget.index);
  late int _i = widget.index;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.events[_i];
    return Scaffold(
      appBar: AppBar(title: Text(e.era.isEmpty ? 'Lịch sử Cứu độ' : e.era)),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: PageView.builder(
              controller: _pc,
              itemCount: widget.events.length,
              onPageChanged: (i) {
                setState(() => _i = i);
                extraAddId(timelineSeenKey, widget.events[i].id);
              },
              itemBuilder: (context, i) => _detail(context, widget.events[i]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(children: [
              SizedBox(
                width: 64,
                child: OutlinedButton(
                  onPressed: _i == 0 ? null : () => _pc.previousPage(duration: 400.ms, curve: Curves.easeOutCubic),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Icon(Icons.arrow_back_rounded),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('${_i + 1} / ${widget.events.length}',
                    textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 64,
                child: OutlinedButton(
                  onPressed:
                      _i >= widget.events.length - 1 ? null : () => _pc.nextPage(duration: 400.ms, curve: Curves.easeOutCubic),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Icon(Icons.arrow_forward_rounded),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _detail(BuildContext context, TimelineEvent e) {
    final c = colorFor(e.era);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final g = AppState.i.group;
    final speech = '${e.title}. ${e.text}';
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Container(
        height: 170,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          gradient: RadialGradient(
            colors: dark
                ? [Color.lerp(const Color(0xFF221D30), c, .55)!, const Color(0xFF221D30)]
                : [Color.lerp(Colors.white, c, .45)!, Colors.white],
          ),
        ),
        alignment: Alignment.center,
        child: Floaty(
          amount: 10,
          child: Hero(
            tag: 'tl-emoji-${e.id}',
            child: Material(type: MaterialType.transparency, child: Text(e.emoji, style: const TextStyle(fontSize: 84))),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Text(e.title, style: Theme.of(context).textTheme.headlineSmall).animate().fadeIn(duration: 350.ms).slideX(begin: .05),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (e.era.isNotEmpty) Chip(label: Text(e.era), backgroundColor: c.withValues(alpha: .15), side: BorderSide.none),
        if (e.ref.isNotEmpty) Chip(avatar: const Text('📖'), label: Text(e.ref), side: BorderSide.none),
      ]),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Text(e.text.isEmpty ? 'Nội dung đang được soạn.' : e.text,
              style: g.readAloudEverywhere
                  ? Theme.of(context).textTheme.titleMedium?.copyWith(height: 1.5)
                  : Theme.of(context).textTheme.bodyLarge),
        ),
        const SizedBox(width: 8),
        SpeakButton(speech),
      ]).animate().fadeIn(delay: 150.ms, duration: 400.ms),
    ]);
  }
}
