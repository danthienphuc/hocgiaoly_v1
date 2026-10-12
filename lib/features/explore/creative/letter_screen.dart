import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../ui/anim/effects.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../common/explore_common.dart';

class _Part {
  final String emoji;
  final String prompt;
  final List<String> chips;
  const _Part(this.emoji, this.prompt, this.chips);
}

/// #65 Viết thư gửi Chúa Giê-su: khung Cảm ơn · Xin lỗi · Xin giúp. Chỉ lưu trong máy (nhật ký 'letter').
class LetterScreen extends StatefulWidget {
  const LetterScreen({super.key});
  @override
  State<LetterScreen> createState() => _LetterScreenState();
}

class _LetterScreenState extends State<LetterScreen> with SingleTickerProviderStateMixin {
  late final AgeGroup _g = AppState.i.group;
  late final List<_Part> _parts = _g == AgeGroup.monDe
      ? const [_Part('✍️', 'Điều bạn muốn thưa với Chúa…', [])]
      : [
          _Part(
              '🙏',
              'Con cảm ơn Chúa vì…',
              _g == AgeGroup.chienCon
                  ? const ['bố mẹ', 'ông bà', 'anh chị em', 'bạn bè', 'bữa cơm ngon', 'được đi học']
                  : const []),
          _Part('💧', 'Con xin lỗi Chúa vì…',
              _g == AgeGroup.chienCon ? const ['con chưa vâng lời', 'con giận dỗi', 'con lười học bài'] : const []),
          _Part('🤲', 'Con xin Chúa giúp con…',
              _g == AgeGroup.chienCon ? const ['ngoan hơn', 'ông bà mạnh khoẻ', 'học bài chăm chỉ'] : const []),
        ];
  late final List<TextEditingController> _ctrls = [for (final _ in _parts) TextEditingController()];
  late final AnimationController _send = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  bool _sending = false;

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    _send.dispose();
    super.dispose();
  }

  String get _greeting => _g == AgeGroup.monDe ? 'Lạy Chúa,' : 'Lạy Chúa Giê-su,';
  String get _sign {
    final name = AppState.i.active?.displayName ?? '';
    return _g == AgeGroup.monDe ? (name.isEmpty ? '' : '— $name') : 'Con của Chúa${name.isEmpty ? '' : ', $name'}';
  }

  String _compose() {
    final lines = <String>[_greeting];
    for (var i = 0; i < _parts.length; i++) {
      final t = _ctrls[i].text.trim();
      if (t.isEmpty) continue;
      lines.add(_g == AgeGroup.monDe ? t : '${_parts[i].prompt.replaceAll('…', '')} $t');
    }
    if (_sign.isNotEmpty) lines.add(_sign);
    return lines.join('\n');
  }

  void _addChip(int i, String chip) {
    final c = _ctrls[i];
    final cur = c.text.trim();
    c.text = cur.isEmpty ? chip : '$cur, $chip';
    c.selection = TextSelection.collapsed(offset: c.text.length);
    setState(() {});
  }

  Future<void> _submit() async {
    if (_ctrls.every((c) => c.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              _g == AgeGroup.chienCon ? 'Con viết một chút nhé — bố mẹ có thể giúp con!' : '${_g.youCap} viết một chút nhé!')));
      return;
    }
    FocusScope.of(context).unfocus();
    final text = _compose();
    AppState.i.addJournal('letter', text, emoji: '💌');
    if (motionOff(context)) {
      _done();
      return;
    }
    setState(() => _sending = true);
    await _send.forward(from: 0);
    if (mounted) _done();
  }

  void _done() {
    AppState.i.celebrate('💌', byGroup('Thư của con đã gửi lên Chúa!', 'Đã gửi thư!', 'Đã lưu lời cầu nguyện'),
        byGroup('Chúa luôn lắng nghe con.', 'Chúa luôn lắng nghe con.', 'Chỉ lưu trong máy này.'));
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paper = dark ? const Color(0xFF2A2438) : const Color(0xFFFFF8E8);
    final ink = dark ? Colors.white : AppColors.ink;
    return Stack(children: [
      AppPage(
        title: _g == AgeGroup.monDe ? 'Lời cầu nguyện của bạn' : 'Thư gửi Chúa Giê-su',
        bottom: BigButton(_g == AgeGroup.monDe ? 'Lưu' : 'Gửi thư', emoji: '💌', onPressed: _sending ? null : _submit),
        children: [
          if (_g.showMascot) ...[
            AngelSays(_g == AgeGroup.chienCon
                ? 'Con kể cho Chúa Giê-su nghe nhé. Bố mẹ có thể giúp con viết!'
                : 'Viết cho Chúa Giê-su như viết cho một người bạn thân nhé.'),
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(AppSpace.radius),
              boxShadow: dark
                  ? null
                  : [BoxShadow(color: Colors.brown.withValues(alpha: .12), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(_greeting, style: TextStyle(fontFamily: scriptureFont, fontSize: 26, color: ink))),
                const Text('💌', style: TextStyle(fontSize: 26)),
              ]),
              const SizedBox(height: 8),
              for (var i = 0; i < _parts.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Text('${_parts[i].emoji}  ${_parts[i].prompt}', style: Theme.of(context).textTheme.titleMedium),
                ),
                TextField(
                  key: ValueKey('letter-$i'),
                  controller: _ctrls[i],
                  minLines: _g == AgeGroup.monDe ? 6 : 2,
                  maxLines: _g == AgeGroup.monDe ? 14 : 5,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(fontSize: 18, color: ink, height: 1.4),
                  decoration: InputDecoration(
                    hintText: _g == AgeGroup.chienCon ? 'Chạm vào gợi ý bên dưới hoặc tự viết' : null,
                    fillColor: dark ? Colors.white.withValues(alpha: .05) : Colors.white.withValues(alpha: .7),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (_parts[i].chips.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final c in _parts[i].chips) ActionChip(label: Text(c), onPressed: () => _addChip(i, c)),
                    ]),
                  ),
              ],
              if (_sign.isNotEmpty) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(_sign, style: TextStyle(fontFamily: scriptureFont, fontSize: 20, color: ink)),
                ),
              ],
            ]),
          ).animate().fadeIn(duration: 400.ms).slideY(begin: .06, curve: Curves.easeOutCubic),
          const SizedBox(height: 12),
          Text('🔒 Thư chỉ lưu trong máy này, không gửi đi đâu cả.',
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
      if (_sending)
        Positioned.fill(
          child: AbsorbPointer(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: .35),
              child: AnimatedBuilder(
                animation: _send,
                builder: (_, __) => CustomPaint(painter: _EnvelopePainter(_send.value, paper)),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// Lá thư gấp vào phong bì, đóng nắp, đóng dấu trái tim rồi bay lên cùng những trái tim nhỏ.
class _EnvelopePainter extends CustomPainter {
  final double t;
  final Color paper;
  _EnvelopePainter(this.t, this.paper);

  double _seg(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final w = min(size.width * .7, 320.0);
    final h = w * .62;
    final fly = Curves.easeInCubic.transform(_seg(.66, 1));
    final center = Offset(size.width / 2, size.height * .55 - fly * size.height * .7);
    final opacity = 1 - _seg(.85, 1);
    final env = Rect.fromCenter(center: center, width: w, height: h);
    final envColor = const Color(0xFFF6C1CC).withValues(alpha: opacity);
    final dark = const Color(0xFFE7A0B0).withValues(alpha: opacity);

    // Lá thư trượt vào phong bì.
    final slide = Curves.easeInOutCubic.transform(_seg(0, .35));
    final letterTop = env.top - h * .8 * (1 - slide);
    final letter = Rect.fromLTWH(env.left + w * .08, letterTop, w * .84, h * .9);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, env.top + h * .55));
    canvas.drawRRect(
        RRect.fromRectAndRadius(letter, const Radius.circular(8)), Paint()..color = paper.withValues(alpha: opacity));
    final line = Paint()
      ..color = const Color(0xFFBCA88A).withValues(alpha: opacity)
      ..strokeWidth = 2;
    for (var i = 1; i <= 4; i++) {
      canvas.drawLine(Offset(letter.left + 16, letter.top + i * 16.0), Offset(letter.right - 16, letter.top + i * 16.0), line);
    }
    canvas.restore();

    // Thân phong bì.
    canvas.drawRRect(RRect.fromRectAndRadius(env, const Radius.circular(10)), Paint()..color = envColor);
    final pocket = Path()
      ..moveTo(env.left, env.top)
      ..lineTo(env.center.dx, env.center.dy + h * .12)
      ..lineTo(env.right, env.top)
      ..lineTo(env.right, env.bottom)
      ..lineTo(env.left, env.bottom)
      ..close();
    canvas.drawPath(pocket, Paint()..color = dark);

    // Nắp phong bì: mở (hướng lên) → đóng (hướng xuống).
    final close = Curves.easeInOutBack.transform(_seg(.35, .55));
    final tipY = env.top - h * .45 * (1 - close) + h * .55 * close;
    final flap = Path()
      ..moveTo(env.left, env.top)
      ..lineTo(env.center.dx, tipY)
      ..lineTo(env.right, env.top)
      ..close();
    canvas.drawPath(flap, Paint()..color = Color.lerp(envColor, Colors.white, .15)!);

    // Dấu trái tim.
    final pop = Curves.elasticOut.transform(_seg(.55, .7));
    if (pop > 0) {
      final tp = TextPainter(text: TextSpan(text: '❤️', style: TextStyle(fontSize: 34 * pop)), textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(env.center.dx - tp.width / 2, env.top + h * .5 * close - tp.height / 2 + 8));
    }

    // Trái tim nhỏ bay theo.
    if (fly > 0) {
      final rnd = Random(7);
      for (var i = 0; i < 10; i++) {
        final dx = (rnd.nextDouble() - .5) * w * 1.2;
        final rise = fly * (80 + rnd.nextDouble() * 140);
        final p = Offset(center.dx + dx + sin(fly * 6 + i) * 10, env.bottom + 20 + rnd.nextDouble() * 60 - rise);
        final tp = TextPainter(
          text: TextSpan(text: i.isEven ? '💗' : '✨', style: TextStyle(fontSize: 14 + rnd.nextDouble() * 12)),
          textDirection: TextDirection.ltr,
        )..layout();
        canvas.save();
        canvas.translate(p.dx, p.dy);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_EnvelopePainter old) => old.t != t;
}

/// Thẻ thư đã viết (dùng trong thư viện).
class LetterCard extends StatelessWidget {
  final String text;
  final String date;
  final VoidCallback? onDelete;
  const LetterCard({super.key, required this.text, required this.date, this.onDelete});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return TapCard(
      emoji: '💌',
      title: text.split('\n').skip(1).firstWhere((l) => l.trim().isNotEmpty, orElse: () => text),
      subtitle: date,
      color: AppColors.rose,
      compact: true,
      trailing: onDelete == null
          ? null
          : IconButton(tooltip: 'Xoá', onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded)),
      onTap: () => showAppSheet(
        context,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF2A2438) : const Color(0xFFFFF8E8),
            borderRadius: BorderRadius.circular(AppSpace.radius),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(date, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Text(text,
                style:
                    TextStyle(fontFamily: scriptureFont, fontSize: 21, height: 1.45, color: dark ? Colors.white : AppColors.ink)),
            const SizedBox(height: 8),
            const Align(alignment: Alignment.centerRight, child: Twinkle(size: 20)),
          ]),
        ),
      ),
    );
  }
}
