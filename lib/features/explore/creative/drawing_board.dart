import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../ui/anim/confetti.dart';
import '../../../ui/theme.dart';
import '../common/explore_common.dart';
import 'drawing.dart';

enum DrawTool { brush, fill, eraser, stamp }

const drawPalette = <Color>[
  Color(0xFFD64545),
  Color(0xFFF2994A),
  Color(0xFFF2C94C),
  Color(0xFFE9B949),
  Color(0xFF8BD17C),
  Color(0xFF3BA776),
  Color(0xFF56CCF2),
  Color(0xFF2F80ED),
  Color(0xFF9B51E0),
  Color(0xFFF78FB3),
  Color(0xFF8D5B3A),
  Color(0xFF2B2440),
];
const brushSizes = <double>[.012, .024, .04, .065];
const stampEmojis = <String>['✝️', '⭐', '🌸', '🕊️', '❤️', '🌈'];

/// Bảng vẽ / tô màu (#65): cọ, tô vùng (tranh mẫu), tẩy, con dấu, hoàn tác; lưu dạng danh sách nét.
class DrawingBoardScreen extends StatefulWidget {
  final Drawing? existing;
  final String template;

  /// Kho lưu tranh (mặc định thư viện tranh; nhật ký #84 dùng kho riêng).
  final String storeKey;

  /// Gọi sau mỗi lần lưu (isNew = tranh mới) — vd. nhật ký tạo mục "Tranh vẽ".
  final void Function(Drawing drawing, bool isNew)? onSaved;
  const DrawingBoardScreen({super.key, this.existing, this.template = 'blank', this.storeKey = drawingsKey, this.onSaved});
  @override
  State<DrawingBoardScreen> createState() => _DrawingBoardScreenState();
}

class _DrawingBoardScreenState extends State<DrawingBoardScreen> {
  late final Drawing _d = widget.existing ?? Drawing.blank(widget.template);
  late final ColoringTemplate _tpl = templateById(_d.template);
  late DrawTool _tool = _tpl.id != 'blank' && AppState.i.group == AgeGroup.chienCon ? DrawTool.fill : DrawTool.brush;
  Color _color = drawPalette[0];
  double _width = brushSizes[1];
  String _stamp = stampEmojis[0];
  StrokeItem? _live;
  int? _pointer;
  Offset? _downAt;
  int _version = 0;
  int _tick = 0;
  bool _dirty = false;
  bool _warnedFull = false;
  int _burst = 0;
  Size _size = Size.zero;

  bool get _full => _d.items.length >= maxDrawItems || _d.pointCount >= maxDrawPoints;

  void _bump() => setState(() {
        _version++;
        _dirty = true;
      });

  void _warnFull() {
    if (_warnedFull) return;
    _warnedFull = true;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Bức tranh đã nhiều nét lắm rồi — ${AppState.i.group.you} lưu lại rồi vẽ tranh mới nhé!'),
    ));
  }

  Offset _norm(Offset local) => Offset((local.dx / _size.width).clamp(0.0, 1.0), (local.dy / _size.height).clamp(0.0, 1.0));

  void _down(PointerDownEvent e) {
    if (_pointer != null) return;
    _pointer = e.pointer;
    _downAt = e.localPosition;
    if (_tool == DrawTool.brush || _tool == DrawTool.eraser) {
      if (_full) {
        _warnFull();
        return;
      }
      setState(() {
        _live = StrokeItem(_color.toARGB32(), _tool == DrawTool.eraser ? _width * 1.6 : _width, [_norm(e.localPosition)],
            eraser: _tool == DrawTool.eraser);
        _tick++;
      });
    }
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    final live = _live;
    if (live == null) return;
    final p = _norm(e.localPosition);
    if ((p - live.pts.last).distance < .006) return;
    if (live.pts.length >= 400 || _d.pointCount + live.pts.length >= maxDrawPoints) {
      _commitLive();
      if (_full) {
        _warnFull();
        return;
      }
      _live = StrokeItem(live.color, live.width, [p], eraser: live.eraser);
    } else {
      live.pts.add(p);
    }
    setState(() => _tick++);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    final moved = _downAt == null ? 0.0 : (e.localPosition - _downAt!).distance;
    if (_live != null) {
      _commitLive();
      return;
    }
    if (moved > 18 || e is PointerCancelEvent) return;
    if (_tool == DrawTool.fill) {
      final r = hitRegion(_tpl, _size, e.localPosition);
      if (r == null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
              const SnackBar(content: Text('Chạm vào bên trong một ô có viền để tô nhé!'), duration: Duration(seconds: 2)));
        return;
      }
      HapticFeedback.lightImpact();
      _d.items.add(FillItem(r, _color.toARGB32()));
      _bump();
    } else if (_tool == DrawTool.stamp) {
      if (_full) {
        _warnFull();
        return;
      }
      HapticFeedback.lightImpact();
      _d.items.add(StampItem(_stamp, _norm(e.localPosition), .12));
      _bump();
    }
  }

  void _commitLive() {
    final live = _live;
    _live = null;
    if (live == null || live.pts.isEmpty) return;
    if (_d.items.length < maxDrawItems) _d.items.add(live);
    _bump();
  }

  void _undo() {
    if (_d.items.isEmpty) return;
    HapticFeedback.selectionClick();
    _d.items.removeLast();
    _warnedFull = false;
    _bump();
  }

  Future<void> _clear() async {
    if (_d.items.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá hết bức tranh?'),
        content: Text('${AppState.i.group.youCap} sẽ bắt đầu lại từ tờ giấy trắng.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Thôi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá hết')),
        ],
      ),
    );
    if (ok != true) return;
    _d.items.clear();
    _warnedFull = false;
    _bump();
  }

  void _save({bool quiet = false}) {
    if (_d.items.isEmpty) return;
    final first = saveDrawing(_d, key: widget.storeKey);
    widget.onSaved?.call(_d, first);
    _dirty = false;
    if (quiet) return;
    setState(() => _burst++);
    if (first) {
      AppState.i.celebrate('🎨', byGroup('Bức tranh thật đẹp!', 'Đã lưu bức tranh!', 'Đã lưu'),
          'Trong thư viện tranh của ${AppState.i.group.you}.');
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Đã lưu vào thư viện tranh.'), duration: Duration(seconds: 2)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        // Tự lưu khi rời trang để không mất tranh của trẻ.
        if (didPop && _dirty) _save(quiet: true);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_tpl.id == 'blank' ? 'Vẽ tự do' : 'Tô màu: ${_tpl.name}'),
          actions: [
            IconButton(tooltip: 'Hoàn tác', onPressed: _d.items.isEmpty ? null : _undo, icon: const Icon(Icons.undo_rounded)),
            IconButton(
                tooltip: 'Xoá hết', onPressed: _d.items.isEmpty ? null : _clear, icon: const Icon(Icons.delete_sweep_outlined)),
            IconButton(
              key: const ValueKey('draw-save'),
              tooltip: 'Lưu',
              onPressed: _d.items.isEmpty ? null : _save,
              icon: const Icon(Icons.check_circle_rounded),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Stack(children: [
            Column(children: [
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  final side = max(120.0, min(box.maxWidth - 24, box.maxHeight - 16));
                  _size = Size(side, side);
                  return Center(
                    child: Container(
                      width: side,
                      height: side,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 18, offset: const Offset(0, 8))
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Hero(
                          tag: 'drawing-${_d.id}',
                          child: Listener(
                            key: const ValueKey('draw-canvas'),
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: _down,
                            onPointerMove: _move,
                            onPointerUp: _up,
                            onPointerCancel: _up,
                            child: Stack(fit: StackFit.expand, children: [
                              RepaintBoundary(child: CustomPaint(painter: DrawingPainter(_d, version: _version, outline: false))),
                              RepaintBoundary(child: CustomPaint(painter: LiveStrokePainter(_live, _tick))),
                              IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: OutlinePainter(_tpl)))),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              _toolbar(context),
            ]),
            if (_burst > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: ConfettiBurst(key: ValueKey('burst$_burst'), count: 40, emojis: const ['🎨', '⭐', '🌸']),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _toolbar(BuildContext context) {
    final tools = [
      (DrawTool.brush, '🖌️', 'Cọ'),
      if (_tpl.id != 'blank') (DrawTool.fill, '🪣', 'Tô ô'),
      (DrawTool.eraser, '🧽', 'Tẩy'),
      (DrawTool.stamp, '🌟', 'Con dấu'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          for (final (tool, emoji, label) in tools)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: _ToolButton(
                  key: ValueKey('tool-${tool.name}'),
                  emoji: emoji,
                  label: label,
                  selected: _tool == tool,
                  onTap: () => setState(() => _tool = tool),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 52,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (c, a) =>
                FadeTransition(opacity: a, child: SizeTransition(sizeFactor: a, axis: Axis.horizontal, child: c)),
            child: switch (_tool) {
              DrawTool.stamp => ListView(
                  key: const ValueKey('stamps'),
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final e in stampEmojis)
                      _Choice(
                        selected: _stamp == e,
                        onTap: () => setState(() => _stamp = e),
                        child: Text(e, style: const TextStyle(fontSize: 26)),
                      ),
                  ],
                ),
              DrawTool.fill => Center(
                  key: const ValueKey('fillhint'),
                  child: Text('Chọn màu rồi chạm vào một ô để tô 🪣',
                      style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
                ),
              _ => Row(key: const ValueKey('sizes'), mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (final w in brushSizes)
                    _Choice(
                      selected: _width == w,
                      onTap: () => setState(() => _width = w),
                      child: Container(
                        width: 6 + w * 260,
                        height: 6 + w * 260,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _tool == DrawTool.eraser ? Colors.grey.shade400 : _color,
                        ),
                      ),
                    ),
                ]),
            },
          ),
        ),
        if (_tool != DrawTool.eraser) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final c in drawPalette)
                  _ColorDot(
                    key: ValueKey('color-${c.toARGB32()}'),
                    color: c,
                    selected: _color == c,
                    onTap: () => setState(() {
                      _color = c;
                      if (_tool == DrawTool.stamp) _tool = DrawTool.brush;
                    }),
                  ),
              ],
            ),
          ),
        ],
      ]),
    );
  }
}

class _ToolButton extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ToolButton({super.key, required this.emoji, required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          height: 56,
          decoration: BoxDecoration(
            color: selected ? scheme.primaryContainer : scheme.surfaceContainerHighest.withValues(alpha: .6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? scheme.primary : Colors.transparent, width: 2),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedScale(
              scale: selected ? 1.18 : 1,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: Text(emoji, style: const TextStyle(fontSize: 22)),
            ),
            Text(label, style: Theme.of(context).textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  const _Choice({required this.selected, required this.onTap, required this.child});
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 52,
          height: 52,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: selected ? Theme.of(context).colorScheme.primary : Colors.transparent, width: 2.5),
            color: selected ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .6) : null,
          ),
          child: child,
        ),
      );
}

class _ColorDot extends StatelessWidget {
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _ColorDot({super.key, required this.color, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    Widget dot = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      width: selected ? 44 : 34,
      height: selected ? 44 : 34,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: selected ? 3 : 2),
        boxShadow: [BoxShadow(color: color.withValues(alpha: selected ? .6 : .25), blurRadius: selected ? 10 : 4)],
      ),
      child: selected ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : null,
    );
    if (selected && !motionOff(context)) {
      dot = dot.animate().shake(hz: 4, rotation: .06, duration: 300.ms);
    }
    return Semantics(
      button: true,
      selected: selected,
      label: 'Màu',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: SizedBox(width: 50, height: 52, child: Center(child: dot)),
      ),
    );
  }
}

/// Ô xem trước tranh mẫu (vẽ nét viền bằng code).
class TemplatePreview extends StatelessWidget {
  final ColoringTemplate template;
  const TemplatePreview(this.template, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.inkSoft.withValues(alpha: .2))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: template.id == 'blank'
              ? const Center(child: Text('🎨', style: TextStyle(fontSize: 40)))
              : CustomPaint(painter: OutlinePainter(template), child: const SizedBox.expand()),
        ),
      );
}
