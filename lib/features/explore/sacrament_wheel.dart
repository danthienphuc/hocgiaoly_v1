import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'common/explore_common.dart';

/// Ba nhóm bí tích (GLHTCG 1210–1211).
enum SacGroup { initiation, healing, service }

extension SacGroupX on SacGroup {
  String get label => switch (this) {
        SacGroup.initiation => 'Khai tâm',
        SacGroup.healing => 'Chữa lành',
        SacGroup.service => 'Phục vụ hiệp thông',
      };
  String get emoji => switch (this) {
        SacGroup.initiation => '🌱',
        SacGroup.healing => '🩹',
        SacGroup.service => '🤝',
      };
  Color get color => switch (this) {
        SacGroup.initiation => const Color(0xFF3E8ED0),
        SacGroup.healing => const Color(0xFF59B36B),
        SacGroup.service => const Color(0xFFE9A23B),
      };
}

/// Khi explore.json chưa có phần bí tích: chỉ hiện tên (dấu chỉ/ý nghĩa để GLV soạn).
const _fallbackSacraments = [
  SacramentInfo('rua_toi', 'Rửa tội', '💧', 'khai_tam', '', ''),
  SacramentInfo('them_suc', 'Thêm sức', '🔥', 'khai_tam', '', ''),
  SacramentInfo('thanh_the', 'Thánh Thể', '🍞', 'khai_tam', '', ''),
  SacramentInfo('hoa_giai', 'Hòa giải', '🤲', 'chua_lanh', '', ''),
  SacramentInfo('xuc_dau', 'Xức dầu bệnh nhân', '🫒', 'chua_lanh', '', ''),
  SacramentInfo('truyen_chuc', 'Truyền chức thánh', '📿', 'phuc_vu', '', ''),
  SacramentInfo('hon_phoi', 'Hôn phối', '💍', 'phuc_vu', '', ''),
];

SacGroup sacGroupOf(SacramentInfo s) {
  final g = foldVi(s.group);
  if (g.contains('khai') || g.contains('initi')) return SacGroup.initiation;
  if (g.contains('chua') || g.contains('lanh') || g.contains('heal')) return SacGroup.healing;
  if (g.contains('phuc') || g.contains('hiep') || g.contains('serv')) return SacGroup.service;
  final n = foldVi('${s.id} ${s.name}');
  if (n.contains('rua toi') || n.contains('them suc') || n.contains('thanh the')) return SacGroup.initiation;
  if (n.contains('hoa giai') || n.contains('giai toi') || n.contains('xuc dau')) return SacGroup.healing;
  return SacGroup.service;
}

/// Ba bí tích ghi dấu ấn — chỉ lãnh nhận một lần.
bool sacOnce(SacramentInfo s) {
  final n = foldVi('${s.id} ${s.name}');
  return n.contains('rua toi') || n.contains('them suc') || n.contains('truyen chuc');
}

String sacShort(String name) {
  var n = name.replaceFirst(RegExp(r'^\s*Bí tích\s+', caseSensitive: false), '').trim();
  final words = n.split(RegExp(r'\s+'));
  if (words.length > 2) n = words.take(2).join(' ');
  return n;
}

/// "Bánh xe 7 Bí tích": xoay bằng cử chỉ (có quán tính, hít vào múi gần nhất), chạm múi để xem.
class SacramentWheelScreen extends StatefulWidget {
  const SacramentWheelScreen({super.key});
  @override
  State<SacramentWheelScreen> createState() => _SacramentWheelScreenState();
}

class _SacramentWheelScreenState extends State<SacramentWheelScreen> with TickerProviderStateMixin {
  late final List<SacramentInfo> _items;
  late final bool _fromContent;
  late final AnimationController _rot = AnimationController.unbounded(vsync: this);
  late final AnimationController _pointer = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  int _selected = 0;
  SacGroup? _focus;
  Offset? _last;
  double _lastVel = 0;
  DateTime _lastTime = DateTime.now();
  bool _started = false;

  double get _sweep => 2 * pi / _items.length;

  @override
  void initState() {
    super.initState();
    final c = Content.i.explore.sacraments;
    _fromContent = c.isNotEmpty;
    final list = [...(c.isEmpty ? _fallbackSacraments : c)];
    // Giữ thứ tự nội dung trong từng nhóm, nhưng xếp theo nhóm để bánh xe chia 3 mảng liền.
    final indexed = list.asMap().entries.toList()
      ..sort((a, b) {
        final ga = sacGroupOf(a.value).index, gb = sacGroupOf(b.value).index;
        return ga != gb ? ga - gb : a.key - b.key;
      });
    _items = [for (final e in indexed) e.value];
    _rot.addListener(_onRotate);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (motionOff(context)) return;
    _pointer.repeat(reverse: true);
    // Hoạt cảnh mở màn: bánh xe quay một vòng rồi dừng ở múi đầu.
    _rot.value = -2 * pi;
    _rot.animateTo(0, duration: const Duration(milliseconds: 1500), curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _rot.dispose();
    _pointer.dispose();
    super.dispose();
  }

  int _indexAtPointer() {
    final n = _items.length;
    return ((-_rot.value / _sweep).round() % n + n) % n;
  }

  void _onRotate() {
    final i = _indexAtPointer();
    if (i != _selected && _rot.isAnimating) {
      HapticFeedback.selectionClick();
      setState(() => _selected = i);
    }
  }

  void _snapTo(int i) {
    // Góc đích gần nhất với góc hiện tại sao cho múi i nằm dưới kim chỉ.
    final base = -i * _sweep;
    final k = ((_rot.value - base) / (2 * pi)).round();
    final target = base + k * 2 * pi;
    setState(() => _selected = i);
    if (motionOff(context)) {
      _rot.value = target;
    } else {
      _rot.animateTo(target, duration: const Duration(milliseconds: 520), curve: Curves.easeOutBack);
    }
  }

  void _panStart(DragStartDetails d, Offset center) {
    _rot.stop();
    _last = d.localPosition - center;
    _lastTime = DateTime.now();
    _lastVel = 0;
  }

  void _panUpdate(DragUpdateDetails d, Offset center) {
    final now = d.localPosition - center;
    final prev = _last;
    _last = now;
    if (prev == null || now.distance < 12) return;
    var delta = now.direction - prev.direction;
    if (delta > pi) delta -= 2 * pi;
    if (delta < -pi) delta += 2 * pi;
    final t = DateTime.now();
    final dt = max(1, t.difference(_lastTime).inMicroseconds) / 1e6;
    _lastTime = t;
    _lastVel = (_lastVel * .6) + (delta / dt) * .4;
    _rot.value += delta;
    final i = _indexAtPointer();
    if (i != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = i);
    }
  }

  void _panEnd(DragEndDetails d) {
    final v = _lastVel.clamp(-14.0, 14.0);
    if (v.abs() < .4 || motionOff(context)) {
      _snapTo(_indexAtPointer());
      return;
    }
    _rot.animateWith(FrictionSimulation(.25, _rot.value, v)).whenCompleteOrCancel(() {
      if (mounted) _snapTo(_indexAtPointer());
    });
  }

  void _tapUp(TapUpDetails d, Offset center, double rIn, double rOut) {
    final p = d.localPosition - center;
    if (p.distance < rIn || p.distance > rOut + 16) return;
    final local = p.direction - _rot.value; // góc trong hệ của bánh xe
    final start = -pi / 2 - _sweep / 2;
    final n = _items.length;
    final i = (((local - start) / _sweep).floor() % n + n) % n;
    HapticFeedback.lightImpact();
    _snapTo(i);
  }

  @override
  Widget build(BuildContext context) {
    final s = _items[_selected];
    return Scaffold(
      appBar: AppBar(title: const Text('Bánh xe 7 Bí tích')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Wrap(spacing: 8, runSpacing: 6, alignment: WrapAlignment.center, children: [
                  for (final g in SacGroup.values)
                    FilterChip(
                      selected: _focus == g,
                      showCheckmark: false,
                      avatar: Text(g.emoji),
                      label: Text(g.label),
                      selectedColor: g.color.withValues(alpha: .25),
                      side: BorderSide(color: g.color.withValues(alpha: .5)),
                      onSelected: (v) {
                        setState(() => _focus = v ? g : null);
                        if (v) {
                          final i = _items.indexWhere((x) => sacGroupOf(x) == g);
                          if (i >= 0) _snapTo(i);
                        }
                      },
                    ),
                ]),
              ),
              Expanded(
                flex: 6,
                child: LayoutBuilder(builder: (context, box) {
                  final d = min(box.maxWidth - 40, box.maxHeight - 24).clamp(160.0, 420.0);
                  final rOut = d / 2;
                  final rIn = rOut * .3;
                  return Center(
                    child: SizedBox(
                      width: d + 24,
                      height: d + 24,
                      child: LayoutBuilder(builder: (context, b2) {
                        final center = Offset(b2.maxWidth / 2, b2.maxHeight / 2 + 6);
                        return GestureDetector(
                          key: const ValueKey('sacrament-wheel'),
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (dd) => _panStart(dd, center),
                          onPanUpdate: (dd) => _panUpdate(dd, center),
                          onPanEnd: _panEnd,
                          onTapUp: (dd) => _tapUp(dd, center, rIn, rOut),
                          child: AnimatedBuilder(
                            animation: Listenable.merge([_rot, _pointer]),
                            builder: (context, _) => CustomPaint(
                              size: Size(b2.maxWidth, b2.maxHeight),
                              painter: _WheelPainter(
                                items: _items,
                                rotation: _rot.value,
                                selected: _selected,
                                focus: _focus,
                                center: center,
                                rIn: rIn,
                                rOut: rOut,
                                pointerBob: _pointer.value,
                                dark: Theme.of(context).brightness == Brightness.dark,
                                labelStyle: Theme.of(context).textTheme.labelSmall!,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              ),
              Flexible(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(a), child: child),
                    ),
                    child: _SacPanel(key: ValueKey(s.id), s: s, fromContent: _fromContent),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SacPanel extends StatelessWidget {
  final SacramentInfo s;
  final bool fromContent;
  const _SacPanel({super.key, required this.s, required this.fromContent});

  @override
  Widget build(BuildContext context) {
    final g = sacGroupOf(s);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final speech = [
      s.name,
      if (s.sign.isNotEmpty) 'Dấu chỉ: ${s.sign}',
      if (s.meaning.isNotEmpty) 'Ý nghĩa: ${s.meaning}',
    ].join('. ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: dark ? Color.lerp(const Color(0xFF221D30), g.color, .15) : Color.lerp(Colors.white, g.color, .08),
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(color: g.color.withValues(alpha: .35)),
      ),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(s.emoji, style: const TextStyle(fontSize: 34))
                .animate()
                .scale(begin: const Offset(.4, .4), curve: Curves.elasticOut, duration: 600.ms),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: Theme.of(context).textTheme.titleLarge),
                Text('Nhóm ${g.label}', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: g.color)),
              ]),
            ),
            SpeakButton(speech),
          ]),
          if (sacOnce(s)) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: .2), borderRadius: BorderRadius.circular(30)),
              child: const Text('🔏 Chỉ lãnh nhận một lần', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
          const SizedBox(height: 8),
          if (s.sign.isEmpty && s.meaning.isEmpty)
            Text(fromContent ? 'Phần giải thích đang được soạn.' : 'Dấu chỉ và ý nghĩa đang được soạn — nội dung đang được soạn.',
                style: Theme.of(context).textTheme.bodyMedium)
          else ...[
            if (s.sign.isNotEmpty) _row(context, '✨ Dấu chỉ', s.sign),
            if (s.meaning.isNotEmpty) _row(context, '💡 Ý nghĩa', s.meaning),
          ],
        ]),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String text) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 2),
          Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ]),
      );
}

class _WheelPainter extends CustomPainter {
  final List<SacramentInfo> items;
  final double rotation;
  final int selected;
  final SacGroup? focus;
  final Offset center;
  final double rIn;
  final double rOut;
  final double pointerBob;
  final bool dark;
  final TextStyle labelStyle;
  _WheelPainter({
    required this.items,
    required this.rotation,
    required this.selected,
    required this.focus,
    required this.center,
    required this.rIn,
    required this.rOut,
    required this.pointerBob,
    required this.dark,
    required this.labelStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final n = items.length;
    final sweep = 2 * pi / n;
    final start0 = -pi / 2 - sweep / 2 + rotation;
    // Bóng đổ.
    canvas.drawCircle(
        center + const Offset(0, 6),
        rOut + 4,
        Paint()
          ..color = Colors.black.withValues(alpha: .12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    for (var i = 0; i < n; i++) {
      final g = sacGroupOf(items[i]);
      final a0 = start0 + i * sweep;
      final mid = a0 + sweep / 2;
      final isSel = i == selected;
      final dim = focus != null && focus != g;
      final pop = isSel ? 10.0 : 0.0;
      final off = Offset(cos(mid), sin(mid)) * pop;
      final outer = Rect.fromCircle(center: center + off, radius: rOut);
      final inner = Rect.fromCircle(center: center + off, radius: rIn);
      final path = Path()
        ..arcTo(outer, a0, sweep, true)
        ..arcTo(inner, a0 + sweep, -sweep, false)
        ..close();
      final base = g.color;
      final fill = Color.lerp(base, Colors.white, i.isEven ? .1 : .28)!;
      canvas.drawPath(
          path,
          Paint()
            ..shader = RadialGradient(colors: [Color.lerp(fill, Colors.white, .35)!, fill])
                .createShader(Rect.fromCircle(center: center, radius: rOut))
            ..color = fill);
      if (dim) canvas.drawPath(path, Paint()..color = (dark ? Colors.black : Colors.white).withValues(alpha: .55));
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSel ? 4 : 2
            ..color = isSel ? Colors.white : Colors.white.withValues(alpha: .8));
      // Viền ngoài theo nhóm.
      canvas.drawArc(
          Rect.fromCircle(center: center + off, radius: rOut + 6),
          a0 + .02,
          sweep - .04,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round
            ..color = base.withValues(alpha: dim ? .25 : .9));
      // Emoji + tên ngắn, luôn đứng thẳng.
      final rm = (rIn + rOut) / 2 + pop;
      final pos = center + Offset(cos(mid), sin(mid)) * rm;
      final emojiSize = (rOut - rIn) * .34;
      final tp = TextPainter(
        text: TextSpan(text: items[i].emoji, style: TextStyle(fontSize: emojiSize)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height * .85));
      final lp = TextPainter(
        text: TextSpan(
          text: sacShort(items[i].name),
          style: labelStyle.copyWith(
              fontSize: max(10.0, (rOut - rIn) * .13),
              fontWeight: FontWeight.w800,
              color: const Color(0xFF2B2440).withValues(alpha: dim ? .4 : 1)),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 2,
      )..layout(maxWidth: max(40, sweep * rm * .95));
      lp.paint(canvas, pos + Offset(-lp.width / 2, tp.height * .2));
    }
    // Trục giữa.
    canvas.drawCircle(center, rIn - 4, Paint()..color = dark ? const Color(0xFF2B2440) : Colors.white);
    canvas.drawCircle(
        center,
        rIn - 4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.gold);
    final hub = TextPainter(
      text: TextSpan(children: [
        TextSpan(
            text: '7\n', style: TextStyle(fontSize: rIn * .55, fontWeight: FontWeight.w900, color: AppColors.gold, height: 1)),
        TextSpan(
            text: 'Bí tích',
            style: TextStyle(
                fontSize: max(10.0, rIn * .22), fontWeight: FontWeight.w800, color: dark ? Colors.white : AppColors.ink)),
      ]),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    hub.paint(canvas, center - Offset(hub.width / 2, hub.height / 2));
    // Kim chỉ ở đỉnh (nảy nhẹ).
    final tipY = center.dy - rOut - 2 + pointerBob * 4;
    final tri = Path()
      ..moveTo(center.dx, tipY + 4)
      ..lineTo(center.dx - 12, tipY - 18)
      ..lineTo(center.dx + 12, tipY - 18)
      ..close();
    canvas.drawPath(tri, Paint()..color = const Color(0xFFD64545));
    canvas.drawPath(
        tri,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white);
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.rotation != rotation ||
      old.selected != selected ||
      old.focus != focus ||
      old.pointerBob != pointerBob ||
      old.rOut != rOut;
}

/// Lời gợi ý cho hồ sơ (dùng ở hub).
String sacramentHint() => byGroup('Xoay bánh xe!', 'Xoay để học', '3 nhóm bí tích');
