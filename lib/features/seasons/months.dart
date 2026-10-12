import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../core/models.dart';
import '../../core/profile.dart';
import '../../ui/anim/effects.dart';
import '../../ui/anim/garden.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../prayers/rosary_screen.dart';
import '../rewards/flower_basket.dart';
import '../rewards/reward_common.dart';
import '../rewards/saints_album.dart';
import 'christmas.dart' show RealLifeTip;
import 'season_mode.dart';

/// Mở một kinh (nguyên văn từ prayers.json) trong bảng dưới.
Future<void> showPrayerSheet(BuildContext context, String prayerId) {
  final p = Content.i.prayer(prayerId);
  return showAppSheet(
    context,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(p?.title ?? 'Kinh', style: Theme.of(context).textTheme.titleLarge)),
        if (p != null) SpeakButton(p.text),
      ]),
      const SizedBox(height: 12),
      if (p == null)
        const ContentPending('Lời kinh này', emoji: '🙏')
      else
        Text(p.text, style: const TextStyle(fontFamily: scriptureFont, fontSize: 19, height: 1.5)),
      const SizedBox(height: 16),
      Builder(builder: (ctx) => BigButton('Amen', outlined: true, onPressed: () => Navigator.pop(ctx))),
    ]),
  );
}

class _DevotionHeader extends StatelessWidget {
  final int month;
  final String fallbackPractice;
  const _DevotionHeader({required this.month, required this.fallbackPractice});
  @override
  Widget build(BuildContext context) {
    final d = devotionFor(month);
    final g = AppState.i.group;
    final text = (d?.practice.isNotEmpty ?? false) ? d!.practice : fallbackPractice;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (d != null) Text(d.title, style: Theme.of(context).textTheme.titleMedium),
          Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ]),
      ),
      if (g.readAloudEverywhere) SpeakButton(text),
    ]);
  }
}

// ─────────────────────────── Tháng 5: Tháng Hoa ───────────────────────────

/// Tháng Hoa (#95): mỗi ngày dâng một bông hoa lên Đức Mẹ; hoa cắm dần vào bình trước tượng Mẹ.
class MayView extends StatefulWidget {
  final DateTime today;
  const MayView({super.key, required this.today});
  @override
  State<MayView> createState() => _MayViewState();
}

class _MayViewState extends State<MayView> with TickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 6));
  late final AnimationController _float = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _ambient.stop();
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _ambient.dispose();
    _float.dispose();
    super.dispose();
  }

  List<String> get _list => [for (final x in AppState.i.extraGet<List>('mayFlowers') ?? const []) x.toString()];

  void _offer() {
    final s = AppState.i;
    s.addFlower(FlowerKind.prayer, note: 'Dâng hoa Đức Mẹ tháng Hoa');
    s.extraSet('mayFlowers', [..._list, ymd(widget.today)]);
    if (!motionOff(context)) _float.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final today = widget.today;
    final inMay = today.month == 5;
    final list = _list;
    final count = list.where((d) => d.startsWith('${today.year}-05')).length;
    final offered = list.contains(ymd(today));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const _DevotionHeader(month: 5, fallbackPractice: 'Dâng hoa thiêng lên Đức Mẹ mỗi ngày.'),
      const SizedBox(height: 6),
      Text('Dâng hoa Đức Mẹ là xin Mẹ đón nhận và đem lời cầu nguyện của ${g.you} lên Chúa Giêsu.',
          style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 12),
      ClipRRect(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        child: SizedBox(
          height: g == AgeGroup.chienCon ? 280 : 250,
          child: LayoutBuilder(builder: (context, c) {
            return Stack(children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _ambient,
                  builder: (_, __) => CustomPaint(painter: _AltarPainter(count: count, t: _ambient.value)),
                ),
              ),
              AnimatedBuilder(
                animation: _float,
                builder: (_, __) {
                  if (!_float.isAnimating) return const SizedBox();
                  final p = Curves.easeInOutCubic.transform(_float.value);
                  final x = c.maxWidth * (.5 + .3 * (1 - p) * sin(p * pi * 2));
                  final y = c.maxHeight * (1 - .25 * p) - 30 - c.maxHeight * .2 * sin(p * pi);
                  return Positioned(
                    left: x - 18,
                    top: y - 18,
                    child: Opacity(
                      opacity: (1 - (p - .8).clamp(0.0, .2) * 5).clamp(0.0, 1.0),
                      child: Transform.rotate(angle: p * 4, child: const Text('🌸', style: TextStyle(fontSize: 36))),
                    ),
                  );
                },
              ),
            ]);
          }),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        g == AgeGroup.chienCon ? 'Bình hoa dâng Mẹ 🌸' : '$count bông hoa đã dâng Mẹ trong tháng này',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 10),
      BigButton(
        offered ? 'Hôm nay ${g.you} đã dâng hoa rồi' : 'Dâng một bông hoa lên Đức Mẹ',
        key: const Key('may-offer'),
        emoji: '🌸',
        onPressed: inMay && !offered ? _offer : null,
      ),
      if (!inMay)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('Tháng Hoa là tháng 5.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        ),
      const SizedBox(height: 14),
      TapCard(
        compact: true,
        emoji: '🙏',
        title: 'Kinh Kính Mừng',
        subtitle: 'Mỗi tối một Kinh Kính Mừng dâng Mẹ',
        onTap: () => showPrayerSheet(context, 'kinh_kinh_mung'),
      ),
      const SizedBox(height: 10),
      if (g != AgeGroup.monDe)
        TapCard(
          compact: true,
          emoji: '💐',
          title: 'Giỏ Hoa Thiêng',
          subtitle: 'Cuối tháng, dâng cả giỏ hoa lên Mẹ',
          color: AppColors.rose,
          onTap: () => pushPage(context, const FlowerBasketScreen()),
        ),
      const SizedBox(height: 14),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Mỗi tối cả nhà đọc một Kinh Kính Mừng trước bàn thờ Đức Mẹ.',
          AgeGroup.chungNhan => 'Tập dâng hoa cùng các bạn ở giáo xứ.',
          AgeGroup.monDe => 'Mỗi tuần tập sống một nhân đức của Mẹ: khiêm nhường, vâng phục, phục vụ.',
        },
      ),
    ]);
  }
}

class _AltarPainter extends CustomPainter {
  final int count;
  final double t;
  _AltarPainter({required this.count, required this.t});
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final tau = 2 * pi * t;
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDCEBFF), Color(0xFFFFF4E0)],
        ).createShader(Offset.zero & s),
    );
    // Hốc tường hình vòm.
    final cx = w / 2;
    final nw = min(w * .42, 170.0);
    final niche = Path()
      ..moveTo(cx - nw / 2, h * .82)
      ..lineTo(cx - nw / 2, h * .3)
      ..arcToPoint(Offset(cx + nw / 2, h * .3), radius: Radius.circular(nw / 2))
      ..lineTo(cx + nw / 2, h * .82)
      ..close();
    canvas.drawPath(niche, Paint()..color = const Color(0xFF4F8FD9).withValues(alpha: .35));
    // Tượng Đức Mẹ (đơn giản): áo trắng, choàng xanh, vầng sáng 12 ngôi sao.
    final head = Offset(cx, h * .26);
    final robe = Path()
      ..moveTo(cx, h * .3)
      ..quadraticBezierTo(cx + nw * .32, h * .5, cx + nw * .26, h * .8)
      ..lineTo(cx - nw * .26, h * .8)
      ..quadraticBezierTo(cx - nw * .32, h * .5, cx, h * .3);
    canvas.drawPath(robe, Paint()..color = Colors.white);
    final mantle = Path()
      ..moveTo(cx, h * .19)
      ..quadraticBezierTo(cx + nw * .36, h * .34, cx + nw * .3, h * .8)
      ..lineTo(cx + nw * .18, h * .8)
      ..quadraticBezierTo(cx + nw * .2, h * .45, cx, h * .31)
      ..quadraticBezierTo(cx - nw * .2, h * .45, cx - nw * .18, h * .8)
      ..lineTo(cx - nw * .3, h * .8)
      ..quadraticBezierTo(cx - nw * .36, h * .34, cx, h * .19);
    canvas.drawPath(mantle, Paint()..color = const Color(0xFF4F8FD9));
    canvas.drawCircle(head, h * .045, Paint()..color = const Color(0xFFFFE6CF));
    // Hai bàn tay chắp.
    canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * .45), width: 10, height: 16), Paint()..color = const Color(0xFFFFE6CF));
    for (var i = 0; i < 12; i++) {
      final a = -pi + i * pi / 11;
      final p = head + Offset(cos(a), sin(a)) * h * .085;
      final tw = (sin(tau * 2 + i) + 1) / 2;
      canvas.drawCircle(p, 1.6 + tw * 1.6, Paint()..color = const Color(0xFFE9B949).withValues(alpha: .6 + tw * .4));
    }
    // Bàn thờ.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(w * .08, h * .8, w * .92, h * .92), const Radius.circular(6)),
      Paint()..color = const Color(0xFFB07A44),
    );
    canvas.drawRect(Rect.fromLTRB(w * .08, h * .8, w * .92, h * .83), Paint()..color = Colors.white);
    // Hai bình hoa, hoa cắm dần theo số ngày đã dâng.
    for (final side in [-1.0, 1.0]) {
      final base = Offset(cx + side * (nw / 2 + w * .1), h * .8);
      final vase = Path()
        ..moveTo(base.dx - 12, base.dy)
        ..quadraticBezierTo(base.dx - 18, base.dy - 22, base.dx - 8, base.dy - 34)
        ..lineTo(base.dx + 8, base.dy - 34)
        ..quadraticBezierTo(base.dx + 18, base.dy - 22, base.dx + 12, base.dy)
        ..close();
      canvas.drawPath(vase, Paint()..color = const Color(0xFFE9B949));
      final mine = side < 0 ? (count + 1) ~/ 2 : count ~/ 2;
      for (var i = 0; i < min(mine, 16); i++) {
        final r = Random(i * 3 + (side < 0 ? 0 : 50));
        final a = -pi / 2 + (r.nextDouble() - .5) * 1.6;
        final len = 26 + r.nextDouble() * 34;
        final tip = base + Offset(0, -34) + Offset(cos(a), sin(a)) * len + Offset(sin(tau + i) * 1.5, 0);
        canvas.drawLine(base + const Offset(0, -34), tip, Paint()
          ..color = const Color(0xFF3E9B4F)
          ..strokeWidth = 1.4);
        final col = [Colors.white, const Color(0xFFFFB3C7), const Color(0xFFFFE08A)][i % 3];
        for (var k = 0; k < 5; k++) {
          final pa = k * 2 * pi / 5;
          canvas.drawCircle(tip + Offset(cos(pa), sin(pa)) * 4, 3.4, Paint()..color = col);
        }
        canvas.drawCircle(tip, 2.2, Paint()..color = const Color(0xFFFFC94D));
      }
    }
  }

  @override
  bool shouldRepaint(_AltarPainter old) => old.t != t || old.count != count;
}

// ─────────────────────────── Tháng 10: Mân Côi ───────────────────────────

RosarySet? rosarySetFor(DateTime d) {
  final key = switch (d.weekday) {
    DateTime.monday || DateTime.saturday => 'vui',
    DateTime.tuesday || DateTime.friday => 'thương',
    DateTime.thursday => 'sáng',
    _ => 'mừng',
  };
  for (final r in Content.i.rosary) {
    if (r.name.toLowerCase().contains(key)) return r;
  }
  return null;
}

/// Tháng Mân Côi (#95): mỗi ngày một chục kinh; chuỗi hạt sáng lần lượt.
class RosaryMonthView extends StatefulWidget {
  final DateTime today;
  const RosaryMonthView({super.key, required this.today});
  @override
  State<RosaryMonthView> createState() => _RosaryMonthViewState();
}

class _RosaryMonthViewState extends State<RosaryMonthView> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 11));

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
    final s = AppState.i;
    final g = s.group;
    final today = widget.today;
    final set = rosarySetFor(today);
    final idx = ((today.day - 1) ~/ 7).clamp(0, 4);
    final mystery = set != null && idx < set.items.length ? set.items[idx] : null;
    final monthKey = '${today.year}-10';
    final rosaryDays = {for (final f in s.progress.flowers) if (f.kind == FlowerKind.rosary && f.date.startsWith(monthKey)) f.date};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const _DevotionHeader(month: 10, fallbackPractice: 'Mỗi ngày lần một chục kinh Mân Côi.'),
      const SizedBox(height: 12),
      SizedBox(
        height: 220,
        child: AnimatedBuilder(
          animation: _t,
          builder: (_, __) => CustomPaint(painter: _RosaryPainter(_t.value)),
        ),
      ),
      if (set != null) ...[
        const SizedBox(height: 8),
        SoftPanel(
          color: const Color(0xFF3E7CC0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hôm nay ${weekdayName(today).toLowerCase()}: ${set.name}', style: Theme.of(context).textTheme.titleMedium),
            if (mystery != null && !(set.name.toLowerCase().contains('thương') && mystery.mystery.contains('sống lại'))) ...[
              const SizedBox(height: 6),
              Text('Thứ ${idx + 1}: ${mystery.mystery}. ${mystery.fruit}', style: Theme.of(context).textTheme.bodyLarge),
            ],
          ]),
        ),
      ] else
        const ContentPending('Các mầu nhiệm Mân Côi', emoji: '📿'),
      const SizedBox(height: 12),
      if (today.month == 10) ...[
        Text(
          g == AgeGroup.chienCon ? 'Những ngày con đã lần hạt tháng này:' : 'Tháng này ${g.you} đã lần hạt ${rosaryDays.length} ngày:',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 4, runSpacing: 4, children: [
          for (var d = 1; d <= 31; d++)
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: rosaryDays.contains(ymd(DateTime(today.year, 10, d)))
                    ? const Color(0xFFE76F8A)
                    : Theme.of(context).colorScheme.onSurface.withValues(alpha: d > today.day ? .04 : .1),
                border: d == today.day ? Border.all(color: AppColors.gold, width: 2) : null,
              ),
              child: rosaryDays.contains(ymd(DateTime(today.year, 10, d))) ? const Text('🌹', style: TextStyle(fontSize: 11)) : null,
            ),
        ]),
        const SizedBox(height: 14),
      ],
      BigButton('Lần hạt Mân Côi', key: const Key('open-rosary'), emoji: '📿', onPressed: () => pushPage(context, const RosaryScreen())),
      const SizedBox(height: 10),
      Text('7/10: lễ Đức Mẹ Mân Côi.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 14),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Lần một chục kinh cùng gia đình tối thứ Bảy.',
          AgeGroup.chungNhan => 'Đọc kinh Mân Côi ở nhà thờ hoặc ở xóm đạo.',
          AgeGroup.monDe => 'Dẫn một chục kinh trong giờ kinh gia đình.',
        },
      ),
    ]);
  }
}

class _RosaryPainter extends CustomPainter {
  final double t;
  _RosaryPainter(this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height * .42);
    final r = min(s.width * .3, s.height * .36);
    final lit = (t * 12).floor() % 12;
    final chain = Paint()
      ..color = const Color(0xFFB9A27A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(c, r, chain);
    final bottom = c + Offset(0, r);
    canvas.drawLine(bottom, bottom + Offset(0, s.height * .3), chain);
    for (var i = 0; i < 10; i++) {
      final a = pi / 2 + (i + 1) * 2 * pi / 11;
      final p = c + Offset(cos(a), sin(a)) * r;
      final on = i == lit;
      if (on) {
        canvas.drawCircle(p, 16, Paint()..color = const Color(0xFFFFE08A).withValues(alpha: .6));
      }
      canvas.drawCircle(p, on ? 9 : 7.5, Paint()..color = on ? const Color(0xFFE76F8A) : const Color(0xFF3E7CC0));
      canvas.drawCircle(p + const Offset(-2, -2), 2, Paint()..color = Colors.white.withValues(alpha: .6));
    }
    // Hạt Lạy Cha + thánh giá.
    final big = bottom + Offset(0, s.height * .12);
    canvas.drawCircle(big, lit == 10 ? 11 : 9.5, Paint()..color = lit == 10 ? const Color(0xFFE76F8A) : const Color(0xFF2E5C93));
    final cross = bottom + Offset(0, s.height * .3);
    final cp = Paint()
      ..color = const Color(0xFFE9B949)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(cross, cross + const Offset(0, 26), cp);
    canvas.drawLine(cross + const Offset(-9, 8), cross + const Offset(9, 8), cp);
  }

  @override
  bool shouldRepaint(_RosaryPainter old) => old.t != t;
}

// ─────────────────────────── Tháng 11: Các Linh Hồn ───────────────────────────

/// Danh sách ông bà tổ tiên đã qua đời (chỉ lưu trong máy), mỗi người một ngọn nến lung linh.
class DeceasedList extends StatelessWidget {
  final DateTime today;
  const DeceasedList({super.key, required this.today});

  Future<void> _add(BuildContext context) async {
    final t = await askText(context,
        title: 'Thêm tên người thân đã qua đời', hint: 'Ví dụ: Giuse Nguyễn Văn A — ông nội', action: 'Thêm', maxLines: 2);
    if (t == null) return;
    AppState.i.addDeceased(t);
  }

  Future<void> _remove(BuildContext context, String name) async {
    final ok = await showAppSheet<bool>(
      context,
      child: Builder(
        builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Bỏ "$name" khỏi danh sách?', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 16),
          BigButton('Bỏ khỏi danh sách', key: const Key('deceased-confirm-remove'), onPressed: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 8),
          BigButton('Giữ lại', outlined: true, onPressed: () => Navigator.pop(ctx, false)),
        ]),
      ),
    );
    if (ok == true) AppState.i.removeDeceased(name);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final list = s.progress.deceased;
    final todayName = list.isEmpty ? null : pickForDay(list, today);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        child: SizedBox(
          height: 150,
          child: FloatingBackground(
            color: const Color(0xFF6C5A99),
            stars: true,
            child: Container(
              color: const Color(0xFF2A2350).withValues(alpha: .75),
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                const Candle(height: 110, wax: Color(0xFFF4EEE2)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    todayName == null ? 'Mình cùng cầu nguyện cho ông bà tổ tiên đã qua đời.' : 'Hôm nay mình nhớ:\n$todayName',
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, height: 1.4),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (list.isEmpty)
        Text('Chưa có tên nào. ${g.youCap} có thể cùng bố mẹ thêm tên ông bà, tổ tiên.', style: Theme.of(context).textTheme.bodyLarge)
      else
        for (var i = 0; i < list.length; i++)
          Container(
            key: Key('deceased-$i'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF6C5A99).withValues(alpha: .1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              const Candle(height: 52, wax: Color(0xFFF4EEE2)),
              const SizedBox(width: 10),
              Expanded(child: Text(list[i], style: Theme.of(context).textTheme.titleMedium)),
              IconButton(
                tooltip: 'Bỏ khỏi danh sách',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => _remove(context, list[i]),
              ),
            ]),
          ).animate(delay: (50 * min(i, 10)).ms).fadeIn(duration: 300.ms).slideX(begin: .08),
      const SizedBox(height: 8),
      BigButton('Thêm tên ông bà, tổ tiên', key: const Key('deceased-add'), emoji: '🕯️', outlined: true, onPressed: () => _add(context)),
      const SizedBox(height: 6),
      Text('Danh sách chỉ lưu trong máy này.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}

/// Tháng Các Linh Hồn (#95).
class SoulsView extends StatelessWidget {
  final DateTime today;
  const SoulsView({super.key, required this.today});
  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final martyrs = DateTime(today.year, 11, 24);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const _DevotionHeader(month: 11, fallbackPractice: 'Cầu nguyện cho ông bà tổ tiên đã qua đời.'),
      const SizedBox(height: 6),
      Text('1/11: lễ Các Thánh Nam Nữ · 2/11: cầu cho các tín hữu đã qua đời.', style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 12),
      DeceasedList(today: today),
      const SizedBox(height: 16),
      TapCard(
        key: const Key('vn-martyrs'),
        emoji: '🇻🇳',
        title: 'Các Thánh Tử Đạo Việt Nam',
        subtitle: today.month == 11 && !today.isAfter(martyrs)
            ? (today == martyrs ? 'Hôm nay 24/11 — lễ trọng, màu đỏ' : 'Lễ trọng 24/11 · còn ${martyrs.difference(today).inDays} ngày')
            : 'Lễ trọng ngày 24/11',
        color: const Color(0xFFD64545),
        onTap: () => pushPage(context, const SaintsAlbumScreen(vietnamOnly: true)),
      ),
      const SizedBox(height: 14),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Nhìn ảnh ông bà và cùng bố mẹ đọc một Kinh Kính Mừng.',
          AgeGroup.chungNhan => 'Cùng gia đình đi viếng nghĩa trang.',
          AgeGroup.monDe => 'Cầu nguyện cho cả những người không còn ai nhớ tới.',
        },
      ),
    ]);
  }
}

// ─────────────────────────── Tháng 3 & tháng 6 ───────────────────────────

class _FeastCountdown extends StatelessWidget {
  final String label;
  final DateTime date;
  final DateTime today;
  const _FeastCountdown({required this.label, required this.date, required this.today});
  @override
  Widget build(BuildContext context) {
    final days = date.difference(today).inDays;
    final text = days == 0 ? 'Hôm nay: $label' : (days > 0 ? '$label: ${dayMonth(date)} · còn $days ngày' : '$label: ${dayMonth(date)}');
    return ColorChip(text, color: AppColors.gold, emoji: '📅');
  }
}

class _BigEmoji extends StatelessWidget {
  final String emoji;
  final Color color;
  final bool pulse;
  const _BigEmoji({required this.emoji, required this.color, this.pulse = false});
  @override
  Widget build(BuildContext context) {
    Widget e = Text(emoji, style: const TextStyle(fontSize: 72));
    if (!motionOff(context)) {
      e = pulse
          ? e.animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: .92, end: 1.08, duration: 700.ms, curve: Curves.easeInOut)
          : e.animate(onPlay: (c) => c.repeat(reverse: true)).rotate(begin: -.04, end: .04, duration: 1200.ms);
    }
    return Container(
      height: 150,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        gradient: RadialGradient(colors: [color.withValues(alpha: .35), color.withValues(alpha: .05)]),
      ),
      child: Stack(alignment: Alignment.center, children: [
        e,
        const Positioned(right: 40, top: 24, child: Twinkle(size: 18)),
        const Positioned(left: 50, bottom: 26, child: Twinkle(size: 12)),
      ]),
    );
  }
}

/// Tháng kính Thánh Giuse (#95).
class JosephView extends StatelessWidget {
  final DateTime today;
  const JosephView({super.key, required this.today});
  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const _BigEmoji(emoji: '🪚', color: Color(0xFFB07A44)),
      const SizedBox(height: 12),
      const _DevotionHeader(month: 3, fallbackPractice: 'Mỗi ngày cầu xin Thánh Giuse gìn giữ gia đình.'),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: _FeastCountdown(label: 'Lễ Thánh Giuse', date: DateTime(today.month > 3 ? today.year + 1 : today.year, 3, 19), today: today),
      ),
      const SizedBox(height: 12),
      TapCard(
        compact: true,
        emoji: '🙏',
        title: Content.i.prayer('kinh_thanh_giu_se')?.title ?? 'Kinh Thánh Giuse',
        subtitle: 'Đọc kinh cầu Thánh Giuse',
        onTap: () => showPrayerSheet(context, 'kinh_thanh_giu_se'),
      ),
      const SizedBox(height: 14),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Giúp bố một việc nhà, như Chúa Giêsu giúp Thánh Giuse làm mộc.',
          AgeGroup.chungNhan => 'Tìm hiểu vì sao Thánh Giuse là bổn mạng của Giáo hội Việt Nam.',
          AgeGroup.monDe => 'Cầu nguyện cho công ăn việc làm của bố mẹ.',
        },
      ),
    ]);
  }
}

/// Tháng kính Thánh Tâm Chúa Giêsu (#95).
class SacredHeartView extends StatelessWidget {
  final DateTime today;
  const SacredHeartView({super.key, required this.today});
  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    var feast = Liturgy.easter(today.year).add(const Duration(days: 68));
    if (today.isAfter(feast)) feast = Liturgy.easter(today.year + 1).add(const Duration(days: 68));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 150,
        child: AnimatedAsset('heart',
            fallback: const _BigEmoji(emoji: '❤️', color: Color(0xFFD64545), pulse: true)),
      ),
      const SizedBox(height: 12),
      const _DevotionHeader(month: 6, fallbackPractice: 'Dâng trái tim mình cho Chúa Giêsu.'),
      const SizedBox(height: 8),
      Align(alignment: Alignment.centerLeft, child: _FeastCountdown(label: 'Lễ Thánh Tâm', date: feast, today: today)),
      const SizedBox(height: 12),
      TapCard(
        compact: true,
        emoji: '🌅',
        title: Content.i.prayer('kinh_dang_minh_khi_thuc_day')?.title ?? 'Kinh Dâng Mình Khi Thức Dậy',
        subtitle: 'Mỗi sáng dâng ngày sống cho Chúa',
        onTap: () => showPrayerSheet(context, 'kinh_dang_minh_khi_thuc_day'),
      ),
      const SizedBox(height: 14),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Trái tim Chúa thương con: hôm nay con ôm bố mẹ và nói "Con thương bố mẹ".',
          AgeGroup.chungNhan => 'Mỗi ngày một việc tốt "dâng Trái Tim Chúa".',
          AgeGroup.monDe => 'Thử đọc Kinh Dâng Mình mỗi sáng trong tháng 6.',
        },
      ),
    ]);
  }
}

// ─────────────────────────── Mùa Thường Niên ───────────────────────────

/// Mùa Thường Niên: mùa lớn lên trong đời thường; vườn nho xanh tươi.
class OrdinaryView extends StatelessWidget {
  final DateTime today;
  const OrdinaryView({super.key, required this.today});
  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final lit = Liturgy.of(today);
    final ash = Liturgy.easter(today.year).subtract(const Duration(days: 46));
    final adv = Liturgy.advent1(today.year);
    final (nextName, nextDate) = today.isBefore(ash) ? ('Mùa Chay', ash) : ('Mùa Vọng', today.isBefore(adv) ? adv : Liturgy.advent1(today.year + 1));
    final intro = switch (g) {
      AgeGroup.chienCon => 'Mùa Thường Niên là mùa lớn lên. Màu xanh như cây lá: mỗi ngày con lớn thêm trong tình thương của Chúa.',
      AgeGroup.chungNhan => 'Mùa Thường Niên là mùa theo Chúa Giêsu trong những ngày bình thường: đi học, giúp việc nhà, chơi với bạn.',
      AgeGroup.monDe => 'Mùa Thường Niên: sống Tin Mừng trong những ngày bình thường — nơi đức tin lớn lên lặng lẽ.',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (g != AgeGroup.monDe)
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          child: SizedBox(
            height: 190,
            child: VineGarden(state: s.garden, accent: lit.color.color, reduceMotion: motionOff(context)),
          ),
        ),
      const SizedBox(height: 12),
      Text(lit.season == Season.ordinary ? 'Tuần ${roman(lit.week)} Mùa Thường Niên' : 'Mùa Thường Niên',
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(intro, style: Theme.of(context).textTheme.bodyLarge)),
        if (g.readAloudEverywhere) SpeakButton(intro),
      ]),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerLeft,
        child: ColorChip('$nextName bắt đầu ${dayMonth(nextDate)} · còn ${nextDate.difference(today).inDays} ngày',
            color: const Color(0xFF7B5EA7), emoji: '⏳'),
      ),
    ]);
  }
}
