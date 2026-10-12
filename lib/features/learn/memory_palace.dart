// #79 Ngôi nhà thờ trí nhớ (🔥): đặt 10 Điều Răn (nguyên văn Kinh Mười Điều Răn trong prayers.json) vào
// 10 chỗ quen thuộc trong nhà thờ giáo xứ, rồi "đi một vòng" để nhớ lại; hỏi nhảy để kiểm tra.
// Lộ trình mặc định là bản nháp (cần GLV duyệt); bạn trẻ có thể đổi tên từng chỗ theo nhà thờ của mình.
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'learn_common.dart';
import 'learn_widgets.dart';
import 'quick_play.dart';

const commandmentsPrayerId = 'kinh_muoi_dieu_ran';

class PalaceStop {
  final String place;
  final String emoji;
  final String hook;
  final String commandment;
  const PalaceStop(this.place, this.emoji, this.hook, this.commandment);
}

const _defaultPlaces = [
  ('Thánh Giá trên đỉnh tháp chuông', '⛪', 'Cao hơn mọi mái nhà: Chúa trên hết mọi sự.'),
  ('Bình nước thánh ở cửa', '💧', 'Chấm nước thánh, làm dấu “Nhân danh…”: gọi Danh Chúa cách kính cẩn.'),
  ('Bảng giờ lễ Chúa Nhật ở cửa', '🕰️', 'Giờ lễ Chúa Nhật.'),
  ('Hàng ghế gia đình bạn hay ngồi', '🪑', 'Chỗ ngồi cạnh bố mẹ.'),
  ('Giếng rửa tội', '🐚', 'Nơi sự sống mới bắt đầu: mọi sự sống là quà của Chúa.'),
  ('Bàn thờ Đức Mẹ', '🌹', 'Gương Đức Trinh Nữ: sống trong sạch.'),
  ('Thùng dâng cúng, thùng bác ái', '🎁', 'Ở đây ta cho đi, không lấy.'),
  ('Tòa giải tội', '🚪', 'Nơi ta nói thật hoàn toàn.'),
  ('Bậc cung thánh, nơi đôi tân hôn trao lời hứa', '💍', 'Lời hứa chung thủy cần được tôn trọng.'),
  ('Nhà Tạm', '🕯️', 'Kho báu thật ở đây rồi, không cần thèm của ai.'),
];

/// Các dòng "Thứ nhất: …" của Kinh Mười Điều Răn (nguyên văn).
List<String> commandmentLines() {
  final p = Content.i.prayer(commandmentsPrayerId);
  if (p == null) return const [];
  return p.text.split('\n').map((l) => l.trim()).where((l) => l.startsWith('Thứ')).take(10).toList();
}

/// Dòng kết của kinh (tóm về hai điều).
String commandmentsSummary() {
  final p = Content.i.prayer(commandmentsPrayerId);
  if (p == null) return '';
  final lines = p.text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
  return lines.isEmpty || lines.last.startsWith('Thứ') ? '' : lines.last;
}

List<PalaceStop> palaceStops() {
  final cmds = commandmentLines();
  if (cmds.length < 10) return const [];
  final custom = (AppState.i.extraGet<List>('palacePlaces') ?? const []).map((e) => e?.toString() ?? '').toList();
  final rooms = Content.i.explore.memoryPalace;
  return [
    for (var i = 0; i < 10; i++)
      () {
        var place = _defaultPlaces[i].$1;
        var emoji = _defaultPlaces[i].$2;
        var hook = _defaultPlaces[i].$3;
        if (rooms.length >= 10) {
          place = rooms[i].place.isEmpty ? place : rooms[i].place;
          final img = rooms[i].image.trim();
          if (img.isNotEmpty && img.runes.length <= 3) {
            emoji = img;
          } else if (img.isNotEmpty) {
            hook = img; // explore.json dùng "image" làm hình ảnh móc nối để nhớ.
          }
        }
        if (i < custom.length && custom[i].isNotEmpty) place = custom[i];
        return PalaceStop(place, emoji, hook, cmds[i]);
      }(),
  ];
}

class MemoryPalaceScreen extends StatefulWidget {
  const MemoryPalaceScreen({super.key});
  @override
  State<MemoryPalaceScreen> createState() => _MemoryPalaceScreenState();
}

enum _Mode { route, walk, jump }

class _MemoryPalaceScreenState extends State<MemoryPalaceScreen> {
  _Mode _mode = _Mode.route;
  int? _open;
  // Đi một vòng.
  int _walk = 0;
  bool _walkFlipped = false;
  int _walkRight = 0;
  bool _walkDone = false;
  // Hỏi nhảy.
  final _rand = Random();
  McqItem? _jump;
  int _jumpSeq = 0;
  int _jumpRight = 0;
  int _jumpTotal = 0;
  bool _jumpAnswered = false;

  Future<void> _rename(int i, List<PalaceStop> stops) async {
    final v = await askText(context,
        title: 'Chỗ thứ ${i + 1} trong nhà thờ của bạn',
        initial: stops[i].place,
        hint: 'Ví dụ: Cột đá bên trái cửa chính');
    if (v == null) return;
    final list = [for (final s in stops) s.place];
    list[i] = v;
    AppState.i.extraSet('palacePlaces', list);
    setState(() {});
  }

  void _newJump(List<PalaceStop> stops) {
    final i = _rand.nextInt(stops.length);
    final askPlace = _rand.nextBool();
    late McqItem item;
    if (askPlace) {
      final others = [
        for (var k = 0; k < stops.length; k++)
          if (k != i) k
      ]..shuffle(_rand);
      final idx = [i, ...others.take(3)]..shuffle(_rand);
      item = McqItem([commandmentsPrayerId], 'Chỗ thứ ${i + 1} trên lộ trình là chỗ nào?',
          [for (final k in idx) '${stops[k].emoji} ${stops[k].place}'], idx.indexOf(i));
    } else {
      final others = [
        for (var k = 0; k < stops.length; k++)
          if (k != i) k
      ]..shuffle(_rand);
      final idx = [i, ...others.take(3)]..shuffle(_rand);
      item = McqItem([commandmentsPrayerId], '${stops[i].emoji} ${stops[i].place} gắn với điều răn nào?',
          [for (final k in idx) stops[k].commandment], idx.indexOf(i));
    }
    setState(() {
      _jump = item;
      _jumpSeq++;
      _jumpAnswered = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final stops = palaceStops();
    if (stops.isEmpty) {
      return const AppPage(
          title: 'Ngôi nhà thờ trí nhớ',
          children: [EmptyHint(emoji: '⛪', text: 'Chưa có Kinh Mười Điều Răn trong dữ liệu.')]);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Ngôi nhà thờ trí nhớ')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: SegmentedButton<_Mode>(
                  segments: const [
                    ButtonSegment(value: _Mode.route, label: Text('Lộ trình')),
                    ButtonSegment(value: _Mode.walk, label: Text('Đi một vòng')),
                    ButtonSegment(value: _Mode.jump, label: Text('Hỏi nhảy')),
                  ],
                  selected: {_mode},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) {
                    setState(() => _mode = s.first);
                    if (_mode == _Mode.jump && _jump == null) _newJump(stops);
                  },
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: motion(context, const Duration(milliseconds: 380)),
                  child: switch (_mode) {
                    _Mode.route => _route(context, stops),
                    _Mode.walk => _walkView(context, stops),
                    _Mode.jump => _jumpView(context, stops),
                  },
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // ───────────── Lộ trình ─────────────

  Widget _route(BuildContext context, List<PalaceStop> stops) {
    final summary = commandmentsSummary();
    final color = Theme.of(context).colorScheme.primary;
    return ListView(key: const ValueKey('route'), padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
      const GuideSays(
          'Đặt mỗi điều răn vào một chỗ quen thuộc trong nhà thờ, theo đúng thứ tự bạn đi từ ngoài vào trong. '
          'Chúa Nhật tới, đi lễ và nhẩm thầm từng chỗ. Chạm ✏️ để đổi theo nhà thờ giáo xứ của bạn.'),
      const SizedBox(height: 12),
      // Đường đi được vẽ dần từ chỗ 1 đến chỗ 10 (mỗi hàng một đoạn, hàng tự cao theo chữ).
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: motion(context, const Duration(milliseconds: 1800)),
        curve: Curves.easeInOutCubic,
        builder: (context, progress, _) => Column(children: [
          for (var i = 0; i < stops.length; i++)
            Stack(children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 72,
                child: CustomPaint(
                  painter: _RailPainter(
                    progress: (progress * stops.length - i).clamp(0.0, 1.0),
                    first: i == 0,
                    last: i == stops.length - 1,
                    bulge: i.isOdd ? 1 : -1,
                    color: color,
                    footsteps: _open == i && progress >= 1,
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 104),
                child: _stopRow(context, stops, i, visible: progress >= i / stops.length),
              ),
            ]),
        ]),
      ),
      if (summary.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: .15), borderRadius: BorderRadius.circular(AppSpace.radius)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Vòng kết — đứng trước Nhà Tạm', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Text(summary, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 6),
            Text('3 chỗ đầu: kính mến Chúa · 7 chỗ sau: yêu người.', style: Theme.of(context).textTheme.bodyMedium),
          ]),
        ),
      const SizedBox(height: 10),
      Text('Lộ trình mẫu — bản nháp, cần GLV duyệt. Điều răn là nguyên văn kinh.',
          style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
    ]);
  }

  Widget _stopRow(BuildContext context, List<PalaceStop> stops, int i, {required bool visible}) {
    final s = stops[i];
    final open = _open == i;
    final scheme = Theme.of(context).colorScheme;
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: motion(context, const Duration(milliseconds: 300)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(width: 8),
        Bouncy(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _open = open ? null : i);
          },
          child: AnimatedContainer(
            duration: motion(context, const Duration(milliseconds: 300)),
            margin: const EdgeInsets.only(top: 10),
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: open ? scheme.primary : scheme.surface,
              border: Border.all(color: scheme.primary, width: 2.5),
              boxShadow: open ? [BoxShadow(color: scheme.primary.withValues(alpha: .4), blurRadius: 16)] : null,
            ),
            child: Text(s.emoji, style: const TextStyle(fontSize: 26)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Bouncy(
            onTap: () => setState(() => _open = open ? null : i),
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('${i + 1}', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: scheme.primary)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(s.place,
                        style: Theme.of(context).textTheme.titleMedium, maxLines: 3, overflow: TextOverflow.ellipsis),
                  ),
                  IconButton(
                    tooltip: 'Đổi tên chỗ này',
                    onPressed: () => _rename(i, stops),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                ]),
                AnimatedSize(
                  duration: motion(context, const Duration(milliseconds: 300)),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topLeft,
                  child: AnimatedSwitcher(
                    duration: motion(context, const Duration(milliseconds: 300)),
                    child: open
                        ? Column(key: const ValueKey('open'), crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s.commandment,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.35)),
                            if (s.hook.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(s.hook,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
                            ],
                          ])
                        : Text('Chạm để xem điều răn ở chỗ này',
                            key: const ValueKey('closed'), style: Theme.of(context).textTheme.bodySmall),
                  ),
                ),
                const SizedBox(height: 12),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  // ───────────── Đi một vòng ─────────────

  Widget _walkView(BuildContext context, List<PalaceStop> stops) {
    if (_walkDone) {
      final all = _walkRight == stops.length;
      return ListView(key: const ValueKey('walkdone'), padding: const EdgeInsets.all(16), children: [
        DoneView(
          emoji: all ? '⛪' : '👣',
          title: all ? 'Đi trọn một vòng!' : 'Nhớ được $_walkRight/${stops.length} chỗ',
          subtitle: all ? 'Chúa Nhật này, đi lễ và nhẩm lại từng chỗ nhé.' : 'Đi thêm một vòng nữa, các chỗ sẽ rõ dần.',
          actions: [
            BigButton('Đi lại từ đầu',
                emoji: '🔁',
                onPressed: () => setState(() {
                      _walk = 0;
                      _walkRight = 0;
                      _walkDone = false;
                      _walkFlipped = false;
                    })),
          ],
        ),
      ]);
    }
    final s = stops[_walk];
    final scheme = Theme.of(context).colorScheme;
    Widget face(bool front) => Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: front ? scheme.primaryContainer : AppColors.gold.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(AppSpace.radius),
            border: Border.all(color: front ? scheme.primary : AppColors.gold, width: 2),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(s.emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 8),
            Text('Chỗ ${_walk + 1}: ${s.place}',
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  front ? 'Điều răn nào được đặt ở đây?' : s.commandment,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: front ? 17 : 19, fontWeight: front ? FontWeight.w500 : FontWeight.w800, height: 1.4),
                ),
              ),
            ),
            if (!front && s.hook.isNotEmpty)
              Text(s.hook, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          ]),
        );
    return Padding(
      key: const ValueKey('walk'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(children: [
        Row(children: [
          for (var i = 0; i < stops.length; i++)
            Expanded(
              child: AnimatedContainer(
                duration: motion(context, const Duration(milliseconds: 300)),
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: i < _walk
                      ? scheme.primary
                      : i == _walk
                          ? scheme.tertiary
                          : scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        Expanded(
          child: AnimatedSwitcher(
            duration: motion(context, const Duration(milliseconds: 350)),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child:
                  SlideTransition(position: Tween(begin: const Offset(0, .15), end: Offset.zero).animate(a), child: c),
            ),
            child: FlipCard(
              key: ValueKey('walk$_walk'),
              flipped: _walkFlipped,
              onTap: () => setState(() => _walkFlipped = !_walkFlipped),
              front: face(true),
              back: face(false),
            ),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: motion(context, const Duration(milliseconds: 250)),
          child: !_walkFlipped
              ? BigButton('Lật xem',
                  key: const ValueKey('flip'), emoji: '🔄', onPressed: () => setState(() => _walkFlipped = true))
              : Row(key: const ValueKey('grade'), children: [
                  Expanded(
                      child:
                          BigButton('Chưa nhớ', emoji: '🤔', outlined: true, onPressed: () => _walkNext(false, stops))),
                  const SizedBox(width: 12),
                  Expanded(child: BigButton('Nhớ được', emoji: '🙂', onPressed: () => _walkNext(true, stops))),
                ]),
        ),
      ]),
    );
  }

  void _walkNext(bool ok, List<PalaceStop> stops) {
    HapticFeedback.selectionClick();
    setState(() {
      if (ok) _walkRight++;
      _walkFlipped = false;
      if (_walk + 1 >= stops.length) {
        _walkDone = true;
      } else {
        _walk++;
      }
    });
    if (_walkDone) {
      final all = _walkRight == stops.length;
      AppState.i.reviewCard(commandmentsPrayerId, all);
      if (all) {
        AppState.i
            .celebrate('⛪', 'Đi trọn một vòng nhà thờ trí nhớ!', 'Mười Điều Răn đã có chỗ trong trí nhớ của bạn.');
      }
    }
  }

  // ───────────── Hỏi nhảy ─────────────

  Widget _jumpView(BuildContext context, List<PalaceStop> stops) {
    final item = _jump;
    return ListView(key: const ValueKey('jump'), padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
      Row(children: [
        const Text('🎯', style: TextStyle(fontSize: 24)),
        const SizedBox(width: 8),
        Expanded(child: Text('Đúng $_jumpRight/$_jumpTotal câu', style: Theme.of(context).textTheme.titleMedium)),
      ]).animate(key: ValueKey('score$_jumpRight')).scaleXY(begin: 1.08, end: 1, duration: motion(context, 300.ms)),
      const SizedBox(height: 10),
      if (item != null)
        McqView(
          key: ValueKey('jump$_jumpSeq'),
          item: item,
          onDone: (ok) => setState(() {
            _jumpAnswered = true;
            _jumpTotal++;
            if (ok) _jumpRight++;
          }),
        ),
      const SizedBox(height: 12),
      AnimatedOpacity(
        opacity: _jumpAnswered ? 1 : 0,
        duration: motion(context, const Duration(milliseconds: 250)),
        child: BigButton('Câu khác', emoji: '🎲', onPressed: _jumpAnswered ? () => _newJump(stops) : null),
      ),
      const SizedBox(height: 16),
      const Center(child: Twinkle(size: 22)),
    ]);
  }
}

/// Một đoạn đường đi uốn lượn qua chỗ của hàng này (nét đứt, vẽ dần), có dấu chân ở chỗ đang chọn.
class _RailPainter extends CustomPainter {
  final double progress;
  final bool first;
  final bool last;
  final int bulge;
  final Color color;
  final bool footsteps;
  _RailPainter({
    required this.progress,
    required this.first,
    required this.last,
    required this.bulge,
    required this.color,
    required this.footsteps,
  });

  static const nodeY = 38.0;
  static const x = 36.0;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final top = first ? nodeY : 0.0;
    final bottom = last ? nodeY : size.height;
    path.moveTo(x, top);
    if (!first) path.quadraticBezierTo(x + 18.0 * bulge, nodeY / 2, x, nodeY);
    if (!last) {
      final h = bottom - nodeY;
      path.cubicTo(x - 22.0 * bulge, nodeY + h * .4, x + 22.0 * bulge, nodeY + h * .7, x, bottom);
    }
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    var total = 0.0;
    for (final m in metrics) {
      total += m.length;
    }
    var budget = total * progress;
    final dashed = Path();
    Offset? head;
    for (final m in metrics) {
      final len = min(m.length, budget);
      var d = 0.0;
      while (d < len) {
        dashed.addPath(m.extractPath(d, min(d + 8, len)), Offset.zero);
        d += 14;
      }
      if (len > 0 && len < m.length) head = m.getTangentForOffset(len)?.position;
      budget -= len;
      if (budget <= 0) break;
    }
    canvas.drawPath(
        dashed,
        Paint()
          ..color = color.withValues(alpha: .55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    if (head != null && progress < 1) canvas.drawCircle(head, 6, Paint()..color = color);
    if (footsteps) {
      final tp = TextPainter(
          text: const TextSpan(text: '👣', style: TextStyle(fontSize: 18)), textDirection: ui.TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, nodeY + 32));
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.progress != progress || old.footsteps != footsteps || old.color != color || old.bulge != bulge;
}
