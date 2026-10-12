// #65 Làm thiệp: thiệp mừng bổn mạng, Giáng Sinh, Phục Sinh, sinh nhật bố/mẹ, Ngày của Mẹ… bằng nền vẽ bằng code
// + sticker emoji (kéo thả được) + lời chúc (bản nháp trong kids_extras.json, 🕊️🔥 tự viết được).
// Chia sẻ ảnh: RepaintBoundary.toImage → share_plus. Với 🐑🕊️ phải qua mã PIN phụ huynh (askParentPin).
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../../kids_extras/kx_common.dart';
import '../../kids_extras/kx_data.dart';

const cardsKey = 'kx_cards';
const _maxCards = 12;

class CardSticker {
  final int id;
  final String emoji;
  Offset pos;
  double scale;
  CardSticker(this.id, this.emoji, this.pos, [this.scale = 1]);
  List<Object> toJson() => [emoji, (pos.dx * 1000).round(), (pos.dy * 1000).round(), (scale * 100).round()];
}

class CardMakerScreen extends StatefulWidget {
  const CardMakerScreen({super.key});
  @override
  State<CardMakerScreen> createState() => _CardMakerScreenState();
}

class _CardMakerScreenState extends State<CardMakerScreen> with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6));
  KxCardOccasion? _occ;
  String _greeting = '';
  final List<CardSticker> _stickers = [];
  int? _selected;
  int _seq = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (motionOff(context)) {
      _loop.value = .3;
    } else {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  void _pick(KxCardOccasion o) {
    HapticFeedback.selectionClick();
    setState(() {
      _occ = o;
      _greeting = o.greetings.isEmpty ? '' : o.greetings.first;
      _stickers.clear();
      _selected = null;
    });
  }

  void _addSticker(String e) {
    HapticFeedback.lightImpact();
    final r = Random(_seq * 7919 + e.hashCode);
    setState(() {
      _stickers.add(CardSticker(_seq++, e, Offset(.15 + r.nextDouble() * .7, .45 + r.nextDouble() * .35)));
      _selected = _stickers.length - 1;
    });
  }

  Future<void> _writeGreeting() async {
    final txt = await askText(context, title: 'Lời chúc của ${AppState.i.group.you}', initial: _greeting, maxLines: 4, action: 'Xong');
    if (txt != null) setState(() => _greeting = txt);
  }

  void _save() {
    final o = _occ;
    if (o == null) return;
    final list = List<Map>.from(AppState.i.extraGet<List>(cardsKey) ?? const []);
    list.insert(0, {'o': o.id, 'g': _greeting, 's': [for (final s in _stickers) s.toJson()], 'd': ymd(AppState.i.today)});
    if (list.length > _maxCards) list.removeRange(_maxCards, list.length);
    AppState.i.extraSet(cardsKey, list);
    AppState.i.celebrate(o.emoji, AppState.i.group == AgeGroup.monDe ? 'Đã lưu thiệp' : 'Thiệp đẹp quá!', 'Đã lưu trong máy.');
    setState(() {});
  }

  void _load(Map m) {
    final occ = KidsExtras.data.cardOccasions.where((o) => o.id == m['o']).firstOrNull;
    if (occ == null) return;
    setState(() {
      _occ = occ;
      _greeting = '${m['g'] ?? ''}';
      _stickers
        ..clear()
        ..addAll([
          for (final s in (m['s'] as List? ?? const []))
            if (s is List && s.length >= 4)
              CardSticker(_seq++, '${s[0]}', Offset((s[1] as num) / 1000, (s[2] as num) / 1000), (s[3] as num) / 100),
        ]);
      _selected = null;
    });
  }

  Future<void> _share() async {
    final g = AppState.i.group;
    if (g != AgeGroup.monDe && !await askParentPin(context, reason: 'Phụ huynh cho phép gửi thiệp')) return;
    setState(() => _selected = null);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    try {
      final obj = _boundary.currentContext?.findRenderObject();
      if (obj is! RenderRepaintBoundary) return;
      final ui.Image img = await obj.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      final bytes = data.buffer.asUint8List();
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, name: 'thiep.png', mimeType: 'image/png')],
        fileNameOverrides: const ['thiep.png'],
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chưa gửi được thiệp, thử lại sau nhé.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final occasions = KidsExtras.data.cardOccasions;
        final g = AppState.i.group;
        final t = Theme.of(context).textTheme;
        if (occasions.isEmpty) {
          return const AppPage(title: 'Làm thiệp', children: [EmptyHint(emoji: '✍️', text: 'Mẫu thiệp đang được soạn.')]);
        }
        final occ = _occ ??= occasions.first;
        if (_greeting.isEmpty && occ.greetings.isNotEmpty && _stickers.isEmpty) _greeting = occ.greetings.first;
        final saved = AppState.i.extraGet<List>(cardsKey) ?? const [];
        final name = AppState.i.active?.name ?? '';
        return AppPage(
          title: 'Làm thiệp',
          bottom: Row(children: [
            Expanded(child: BigButton('Lưu', key: const ValueKey('card-save'), emoji: '💾', outlined: true, onPressed: _save)),
            const SizedBox(width: 10),
            Expanded(child: BigButton('Gửi ảnh', key: const ValueKey('card-share'), emoji: '📤', onPressed: _share)),
          ]),
          children: [
            SizedBox(
              height: 56,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final o in occasions)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: ValueKey('occ-${o.id}'),
                      avatar: Text(o.emoji),
                      label: Text(o.title),
                      selected: o.id == occ.id,
                      onSelected: (_) => _pick(o),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            AspectRatio(
              aspectRatio: 4 / 5,
              child: LayoutBuilder(builder: (context, box) {
                final size = Size(box.maxWidth, box.maxHeight);
                return RepaintBoundary(
                  key: _boundary,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpace.radius),
                    child: Stack(children: [
                      Positioned.fill(
                        child: AnimatedSwitcher(
                          duration: kxDur(context, const Duration(milliseconds: 450)),
                          child: AnimatedBuilder(
                            key: ValueKey(occ.id),
                            animation: _loop,
                            builder: (_, __) => CustomPaint(painter: CardBackgroundPainter(occ.bg, occ.colors, _loop.value)),
                          ),
                        ),
                      ),
                      Positioned(
                        left: size.width * .08,
                        right: size.width * .08,
                        top: size.height * .1,
                        child: GestureDetector(
                          onTap: g == AgeGroup.chienCon ? null : _writeGreeting,
                          child: Text(
                            _greeting,
                            key: const ValueKey('card-greeting'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: scriptureFont,
                              fontSize: (size.width / 15).clamp(16.0, 28.0),
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                              color: _ink(occ),
                              shadows: [Shadow(color: Colors.white.withValues(alpha: .6), blurRadius: 6)],
                            ),
                          ).animate(key: ValueKey(_greeting)).fadeIn(duration: kxDur(context, 400.ms)).slideY(begin: .1),
                        ),
                      ),
                      for (var i = 0; i < _stickers.length; i++) _stickerWidget(i, size),
                      Positioned(
                        right: 14,
                        bottom: 12,
                        child: Text(name.isEmpty ? '' : '— $name',
                            style: TextStyle(fontFamily: scriptureFont, fontSize: 18, fontStyle: FontStyle.italic, color: _ink(occ))),
                      ),
                    ]),
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
            if (_selected != null && _selected! < _stickers.length)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(
                  tooltip: 'Nhỏ hơn',
                  onPressed: () => setState(() => _stickers[_selected!].scale = max(.5, _stickers[_selected!].scale - .2)),
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                IconButton(
                  tooltip: 'To hơn',
                  onPressed: () => setState(() => _stickers[_selected!].scale = min(2.4, _stickers[_selected!].scale + .2)),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
                IconButton(
                  key: const ValueKey('sticker-delete'),
                  tooltip: 'Bỏ hình này',
                  onPressed: () => setState(() {
                    _stickers.removeAt(_selected!);
                    _selected = null;
                  }),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ]),
            Text(g == AgeGroup.chienCon ? 'Chạm hình để dán vào thiệp' : 'Hình dán (chạm để thêm, kéo để di chuyển)', style: t.labelLarge),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final e in occ.stickers)
                Bouncy(
                  key: ValueKey('sticker-$e'),
                  onTap: () => _addSticker(e),
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(e, style: const TextStyle(fontSize: 26)),
                  ),
                ),
            ]),
            const SizedBox(height: 12),
            Text('Lời chúc', style: t.labelLarge),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (var i = 0; i < occ.greetings.length; i++)
                ChoiceChip(
                  key: ValueKey('greet-$i'),
                  label: Text('Mẫu ${i + 1}'),
                  selected: _greeting == occ.greetings[i],
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _greeting = occ.greetings[i]),
                ),
              if (g != AgeGroup.chienCon)
                ActionChip(
                  key: const ValueKey('greet-write'),
                  avatar: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Tự viết'),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onPressed: _writeGreeting,
                ),
            ]),
            const SizedBox(height: 8),
            const DraftTag(compact: true),
            if (saved.isNotEmpty) ...[
              SectionTitle('Thiệp đã làm', emoji: '💌', trailing: Text('${saved.length}', style: t.labelLarge)),
              ...staggered([
                for (final m in saved.whereType<Map>())
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TapCard(
                      emoji: occasions.where((o) => o.id == m['o']).firstOrNull?.emoji ?? '💌',
                      title: '${m['g'] ?? ''}',
                      subtitle: '${m['d'] ?? ''}',
                      compact: true,
                      color: AppColors.rose,
                      onTap: () => _load(m),
                    ),
                  ),
              ]),
            ],
            const SizedBox(height: 8),
            Text(
              g == AgeGroup.monDe ? '🔒 Thiệp lưu trong máy. Bạn tự chọn gửi cho ai.' : '🔒 Thiệp lưu trong máy. Muốn gửi, nhờ bố mẹ nhập mã nhé.',
              textAlign: TextAlign.center,
              style: t.bodySmall,
            ),
          ],
        );
      });

  Color _ink(KxCardOccasion o) => o.bg == 'stars' ? Colors.white : AppColors.ink;

  Widget _stickerWidget(int i, Size size) {
    final s = _stickers[i];
    final px = s.pos.dx * size.width, py = s.pos.dy * size.height;
    final fs = 40.0 * s.scale;
    return Positioned(
      left: px - fs * .65,
      top: py - fs * .65,
      child: GestureDetector(
        key: ValueKey('placed-${s.id}'),
        onTap: () => setState(() => _selected = i),
        onPanStart: (_) => setState(() => _selected = i),
        onPanUpdate: (d) => setState(() {
          s.pos = Offset(
            (s.pos.dx + d.delta.dx / size.width).clamp(0.05, 0.95),
            (s.pos.dy + d.delta.dy / size.height).clamp(0.05, 0.95),
          );
        }),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _selected == i ? Colors.white : Colors.transparent, width: 2),
          ),
          child: Text(s.emoji, style: TextStyle(fontSize: fs)),
        ).animate(key: ValueKey('in${s.id}')).scale(
              begin: const Offset(.2, .2),
              duration: kxDur(context, 500.ms),
              curve: Curves.elasticOut,
            ),
      ),
    );
  }
}

/// Nền thiệp vẽ bằng code: tia sáng, trời sao, bình minh, hoa, bóng bay.
class CardBackgroundPainter extends CustomPainter {
  final String kind;
  final List<Color> colors;
  final double t;
  CardBackgroundPainter(this.kind, this.colors, this.t);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final c1 = colors.isNotEmpty ? colors.first : const Color(0xFFFFF3DC);
    final c2 = colors.length > 1 ? colors[1] : Colors.white;
    canvas.drawRect(Offset.zero & s,
        Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c1, c2]).createShader(Offset.zero & s));
    final rnd = Random(7);
    switch (kind) {
      case 'rays':
        final center = Offset(w / 2, -h * .05);
        for (var i = 0; i < 14; i++) {
          final a = pi * (i / 14) + t * .3;
          final path = Path()
            ..moveTo(center.dx, center.dy)
            ..lineTo(center.dx + cos(a - .05) * h * 1.4, center.dy + sin(a - .05) * h * 1.4)
            ..lineTo(center.dx + cos(a + .05) * h * 1.4, center.dy + sin(a + .05) * h * 1.4)
            ..close();
          canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: .18));
        }
      case 'stars':
        for (var i = 0; i < 40; i++) {
          final p = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * .8);
          final tw = .4 + .6 * (0.5 + 0.5 * sin(t * 2 * pi * 2 + i));
          canvas.drawCircle(p, 1 + rnd.nextDouble() * 1.8, Paint()..color = Colors.white.withValues(alpha: tw));
        }
        _star(canvas, Offset(w * .78, h * .16), h * .06, const Color(0xFFFFE08A));
        canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, h * 1.02), width: w * 1.4, height: h * .25), Paint()..color = const Color(0xFF16284D));
      case 'sunrise':
        final sun = Offset(w / 2, h * .92);
        canvas.drawCircle(sun, h * (.22 + .01 * sin(t * 2 * pi)), Paint()..color = const Color(0xFFFFC94D));
        for (var i = 0; i < 12; i++) {
          final a = pi + pi * (i + .5) / 12;
          canvas.drawLine(sun + Offset(cos(a), sin(a)) * h * .26, sun + Offset(cos(a), sin(a)) * h * (.36 + .02 * sin(t * 2 * pi + i)),
              Paint()
                ..color = const Color(0xFFFFB13B)
                ..strokeWidth = 4
                ..strokeCap = StrokeCap.round);
        }
        canvas.drawRect(Rect.fromLTWH(0, h * .9, w, h * .1), Paint()..color = const Color(0xFF9BD08A));
      case 'flowers':
        for (var i = 0; i < 9; i++) {
          final p = Offset(rnd.nextBool() ? rnd.nextDouble() * w * .25 : w - rnd.nextDouble() * w * .25, h * (.55 + rnd.nextDouble() * .45));
          final r = 10 + rnd.nextDouble() * 10;
          final col = [const Color(0xFFFF8FAB), const Color(0xFFFFC2D1), const Color(0xFFFFB3C6)][i % 3];
          for (var k = 0; k < 5; k++) {
            final a = k * 2 * pi / 5 + t * .5;
            canvas.drawCircle(p + Offset(cos(a), sin(a)) * r * .7, r * .55, Paint()..color = col);
          }
          canvas.drawCircle(p, r * .35, Paint()..color = const Color(0xFFFFD45A));
        }
      case 'balloons':
        for (var i = 0; i < 6; i++) {
          final x = w * (.1 + .16 * i);
          final y = h * (1.1 - ((t + i / 6) % 1.0) * 1.2);
          final col = [const Color(0xFFFF8FAB), const Color(0xFF8FD3FF), const Color(0xFFFFD45A)][i % 3];
          canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: w * .1, height: w * .13), Paint()..color = col.withValues(alpha: .8));
          canvas.drawLine(Offset(x, y + w * .065), Offset(x + 4, y + w * .2), Paint()
            ..color = Colors.black26
            ..strokeWidth = 1);
        }
    }
    // Viền thiệp.
    canvas.drawRRect(RRect.fromRectAndRadius((Offset.zero & s).deflate(8), const Radius.circular(18)), Paint()
      ..color = Colors.white.withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
  }

  void _star(Canvas canvas, Offset c, double r, Color color) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * .45;
      final a = -pi / 2 + i * pi / 5;
      final pt = c + Offset(cos(a), sin(a)) * rr;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    p.close();
    canvas.drawPath(p, Paint()
      ..color = color.withValues(alpha: .4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(CardBackgroundPainter old) => old.kind != kind || old.t != t || old.colors != colors;
}
