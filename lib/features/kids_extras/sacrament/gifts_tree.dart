// #60 (c) Cây 7 ơn Chúa Thánh Thần — tương tác. Danh sách 7 ơn: nguyên văn GLCG.320 (thủ bản cấp II bài 09);
// lời giới thiệu: nguyên văn giáo án cấp II bài 9. Ý nghĩa / ví dụ đời thường / câu hỏi: bản nháp, cần GLV duyệt.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../ui/anim/effects.dart';
import '../../../ui/widgets.dart';
import '../kx_common.dart';
import '../kx_data.dart';

const _seenKey = 'kx_gifts_seen';

class GiftsTreeScreen extends StatefulWidget {
  const GiftsTreeScreen({super.key});
  @override
  State<GiftsTreeScreen> createState() => _GiftsTreeScreenState();
}

class _GiftsTreeScreenState extends State<GiftsTreeScreen> with TickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  late final AnimationController _flame = AnimationController(vsync: this, duration: const Duration(seconds: 2));
  int? _active;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (motionOff(context)) {
      _grow.value = 1;
      _flame.value = .5;
    } else {
      _grow.forward();
      _flame.repeat();
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    _flame.dispose();
    super.dispose();
  }

  Future<void> _open(KxGifts gifts, int i) async {
    HapticFeedback.selectionClick();
    setState(() => _active = i);
    final isNew = extraAddId(_seenKey, gifts.items[i].name);
    final seen = extraIds(_seenKey).length;
    await showAppSheet<void>(context, child: _GiftSheet(gift: gifts.items[i], index: i));
    if (!mounted) return;
    setState(() => _active = null);
    if (isNew && seen >= gifts.items.length) {
      final g = AppState.i.group;
      AppState.i.celebrate('🕊️', g == AgeGroup.monDe ? 'Bạn đã tìm hiểu đủ 7 ơn' : 'Con đã khám phá đủ 7 ơn!',
          'Trước khi bắt đầu một việc, nhớ xin Chúa Thánh Thần nhé.');
    }
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final gifts = KidsExtras.data.gifts;
        final seen = extraIds(_seenKey);
        final qa = kxQa(gifts.qaId);
        final t = Theme.of(context).textTheme;
        return AppPage(
          title: 'Cây 7 ơn Chúa Thánh Thần',
          children: [
            if (gifts.items.isEmpty)
              const EmptyHint(emoji: '✍️', text: 'Nội dung đang được soạn.')
            else ...[
              KxGuide(byGroup('Chạm vào từng cành để xem ơn Chúa Thánh Thần ban cho con!',
                  'Mỗi cành là một ơn. Chạm để xem ý nghĩa, ví dụ và câu hỏi.', '')),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 1.05,
                child: LayoutBuilder(builder: (context, box) {
                  final size = Size(box.maxWidth, box.maxHeight);
                  return GestureDetector(
                    key: const ValueKey('gifts-canvas'),
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) {
                      final pos = giftPositions(size, gifts.items.length);
                      final r = bubbleRadius(size);
                      for (var i = 0; i < pos.length; i++) {
                        if ((pos[i] - d.localPosition).distance <= r * 1.4) {
                          _open(gifts, i);
                          return;
                        }
                      }
                    },
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_grow, _flame]),
                        builder: (context, _) => CustomPaint(
                          painter: GiftsTreePainter(
                            gifts: gifts.items,
                            grow: _grow.value,
                            flame: _flame.value,
                            seen: {for (var i = 0; i < gifts.items.length; i++) if (seen.contains(gifts.items[i].name)) i},
                            active: _active,
                            dark: Theme.of(context).brightness == Brightness.dark,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              Center(child: Text('${seen.length}/${gifts.items.length} ơn đã khám phá', style: t.labelLarge)),
              const SizedBox(height: 8),
              ...staggered([
                for (var i = 0; i < gifts.items.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TapCard(
                      key: ValueKey('gift-$i'),
                      emoji: gifts.items[i].emoji,
                      title: '${i + 1}. ${gifts.items[i].title}',
                      subtitle: AppState.i.group == AgeGroup.chienCon ? null : gifts.items[i].meaning,
                      color: gifts.items[i].color,
                      compact: true,
                      trailing: seen.contains(gifts.items[i].name) ? const Text('✨', style: TextStyle(fontSize: 20)) : null,
                      onTap: () => _open(gifts, i),
                    ),
                  ),
              ]),
              if (gifts.intro.isNotEmpty) ...[const SizedBox(height: 8), KxQuote(gifts.intro, source: gifts.introSource)],
              if (qa != null) ...[const SizedBox(height: 10), KxQaCard(qa, color: const Color(0xFFD64545))],
              if (gifts.practice.isNotEmpty) ...[
                const SizedBox(height: 10),
                KxQuote(gifts.practice, source: '${gifts.introSource} — Thực hành', color: const Color(0xFFD64545)),
              ],
            ],
          ],
        );
      });
}

/// Vị trí 7 "quả" trên cây (dùng chung cho vẽ và chạm).
List<Offset> giftPositions(Size s, int n) {
  final top = Offset(s.width / 2, s.height * .56);
  final r = min(s.width * .4, s.height * .42);
  final out = <Offset>[];
  for (var i = 0; i < n; i++) {
    final a = (-162 + 144 * (n == 1 ? .5 : i / (n - 1))) * pi / 180;
    out.add(top + Offset(cos(a) * r, sin(a) * r * .95));
  }
  return out;
}

double bubbleRadius(Size s) => (min(s.width, s.height) * .075).clamp(22.0, 36.0);

class GiftsTreePainter extends CustomPainter {
  final List<KxGift> gifts;
  final double grow;
  final double flame;
  final Set<int> seen;
  final int? active;
  final bool dark;
  GiftsTreePainter({required this.gifts, required this.grow, required this.flame, required this.seen, this.active, this.dark = false});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final base = Offset(w / 2, h * .95);
    final top = Offset(w / 2, h * .56);
    // Mặt đất.
    canvas.drawOval(Rect.fromCenter(center: base, width: w * .7, height: h * .07),
        Paint()..color = (dark ? const Color(0xFF2E5B3A) : const Color(0xFFBFE3B4)).withValues(alpha: .9));
    // Thân cây (thon dần).
    final trunkTop = Offset.lerp(base, top, Curves.easeOut.transform(min(1, grow * 1.6)))!;
    final trunk = Path()
      ..moveTo(base.dx - w * .05, base.dy)
      ..quadraticBezierTo(base.dx - w * .02, (base.dy + trunkTop.dy) / 2, trunkTop.dx - w * .018, trunkTop.dy)
      ..lineTo(trunkTop.dx + w * .018, trunkTop.dy)
      ..quadraticBezierTo(base.dx + w * .02, (base.dy + trunkTop.dy) / 2, base.dx + w * .05, base.dy)
      ..close();
    canvas.drawPath(trunk, Paint()..color = const Color(0xFF8D5B3A));
    // Ngọn lửa Thánh Thần trên đỉnh thân cây.
    if (grow > .5) {
      final k = ((grow - .5) * 2).clamp(0.0, 1.0);
      final fh = h * .1 * k * (1 + .08 * sin(flame * 2 * pi * 2));
      final f = Path()
        ..moveTo(top.dx, top.dy - fh * 1.2)
        ..quadraticBezierTo(top.dx + w * .05, top.dy - fh * .3, top.dx, top.dy + 2)
        ..quadraticBezierTo(top.dx - w * .05, top.dy - fh * .3, top.dx, top.dy - fh * 1.2);
      canvas.drawPath(f, Paint()
        ..color = const Color(0xFFFF9F43).withValues(alpha: .4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      canvas.drawPath(f, Paint()..color = const Color(0xFFFF7A2F));
      canvas.drawCircle(top.translate(0, -fh * .35), fh * .22, Paint()..color = const Color(0xFFFFE08A));
    }
    final pos = giftPositions(s, gifts.length);
    final r = bubbleRadius(s);
    for (var i = 0; i < gifts.length; i++) {
      final k = Curves.easeOutBack.transform(((grow * 1.6 - .5 - i * .08)).clamp(0.0, 1.0));
      if (k <= 0) continue;
      final tip = Offset.lerp(top, pos[i], k)!;
      // Cành cong.
      final ctrl = Offset((top.dx + tip.dx) / 2, min(top.dy, tip.dy) - h * .02);
      canvas.drawPath(
        Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy),
        Paint()
          ..color = const Color(0xFF8D5B3A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(3, w * .014)
          ..strokeCap = StrokeCap.round,
      );
      // Lá nhỏ dọc cành.
      final leaf = Offset.lerp(top, tip, .55)!;
      canvas.drawOval(Rect.fromCenter(center: leaf.translate(0, -6), width: 14, height: 8), Paint()..color = const Color(0xFF59B36B));
      final c = gifts[i].color;
      final on = seen.contains(i) || active == i;
      final rr = r * k * (active == i ? 1.15 : 1);
      if (on) {
        canvas.drawCircle(tip, rr * (1.35 + .1 * sin(flame * 2 * pi + i)),
            Paint()
              ..color = c.withValues(alpha: .35)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      }
      canvas.drawCircle(tip, rr, Paint()..color = on ? c : Color.lerp(c, Colors.white, dark ? .2 : .55)!);
      canvas.drawCircle(tip, rr, Paint()
        ..color = Colors.white.withValues(alpha: .9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5);
      final tp = TextPainter(text: TextSpan(text: gifts[i].emoji, style: TextStyle(fontSize: rr * .95)), textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, tip - Offset(tp.width / 2, tp.height / 2));
      final num = TextPainter(
        text: TextSpan(text: '${i + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      final badge = tip + Offset(rr * .72, -rr * .72);
      canvas.drawCircle(badge, 9, Paint()..color = const Color(0xFF2B2440));
      num.paint(canvas, badge - Offset(num.width / 2, num.height / 2));
    }
  }

  @override
  bool shouldRepaint(GiftsTreePainter old) =>
      old.grow != grow || old.flame != flame || old.active != active || old.seen.length != seen.length || old.dark != dark;
}

class _GiftSheet extends StatelessWidget {
  final KxGift gift;
  final int index;
  const _GiftSheet({required this.gift, required this.index});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final g = AppState.i.group;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: gift.color.withValues(alpha: .2), shape: BoxShape.circle),
          child: Text(gift.emoji, style: const TextStyle(fontSize: 34)),
        ).animate().scale(begin: const Offset(.3, .3), duration: kxDur(context, 500.ms), curve: Curves.elasticOut),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Ơn thứ ${index + 1}', style: t.labelLarge?.copyWith(color: gift.color)),
            Text(gift.title, style: t.headlineSmall),
          ]),
        ),
      ]),
      const SizedBox(height: 14),
      if (g.showMascot) AngelSays(gift.meaning, mascotSize: 60) else KxPanel(color: gift.color, child: Text(gift.meaning, style: t.bodyLarge)),
      const SizedBox(height: 12),
      _Row(emoji: '🏡', title: 'Ví dụ đời thường', text: gift.example, color: gift.color),
      const SizedBox(height: 10),
      _Row(emoji: '❓', title: g == AgeGroup.monDe ? 'Câu hỏi cho bạn' : 'Câu hỏi cho con', text: gift.question, color: gift.color),
      const SizedBox(height: 12),
      const DraftTag(compact: true),
      const SizedBox(height: 8),
    ]);
  }
}

class _Row extends StatelessWidget {
  final String emoji;
  final String title;
  final String text;
  final Color color;
  const _Row({required this.emoji, required this.title, required this.text, required this.color});
  @override
  Widget build(BuildContext context) => KxPanel(
        color: color,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$emoji  $title', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          KxSpeakText(text, speak: true),
        ]),
      ).animate().fadeIn(duration: kxDur(context, 350.ms)).slideY(begin: .1);
}
