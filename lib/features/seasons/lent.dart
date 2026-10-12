import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../prayers/stations_screen.dart';
import '../rewards/reward_common.dart';
import 'christmas.dart' show RealLifeTip;
import 'season_mode.dart';

/// Toạ độ chỗ nằm của hạt thứ [k] trong lọ (0..1 theo khung lọ): xếp từng hàng từ đáy lên.
Offset beanSlot(int k) {
  const perRow = 7;
  final row = k ~/ perRow, col = k % perRow;
  final r = Random(k * 13 + 5);
  final x = .285 + col * .072 + (row.isOdd ? .036 : 0) + (r.nextDouble() - .5) * .012;
  final y = (.885 - row * .046 - r.nextDouble() * .008).clamp(.34, 1.0);
  return Offset(x.clamp(.25, .75), y);
}

class _Bean {
  final int slot;
  final double x;
  double y;
  double vy;
  double rot;
  double vr;
  bool done = false;
  _Bean(this.slot, this.x, this.y, this.vy, this.rot, this.vr);
}

/// Lọ hạt hy sinh vẽ bằng code; hạt mới rơi có vật lý đơn giản (trọng lực + nảy).
/// [bloom] 0..1: sáng Phục Sinh, hạt nở thành hoa.
class BeanJar extends StatefulWidget {
  final int beans;
  final double bloom;
  final bool showCount;
  final double height;
  const BeanJar({super.key, required this.beans, this.bloom = 0, this.showCount = false, this.height = 260});
  @override
  State<BeanJar> createState() => _BeanJarState();
}

class _BeanJarState extends State<BeanJar> with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  final List<_Bean> _falling = [];
  Duration _last = Duration.zero;
  final _rnd = Random();

  static const _g = 4.2; // khung lọ / giây²
  static const _restitution = .36;

  @override
  void didUpdateWidget(BeanJar old) {
    super.didUpdateWidget(old);
    if (widget.beans > old.beans) {
      if (motionOff(context)) {
        _falling.clear();
        return;
      }
      for (var k = old.beans; k < widget.beans; k++) {
        final slot = beanSlot(k);
        _falling.add(_Bean(k, slot.dx, -.08 - (k - old.beans) * .12, 0, _rnd.nextDouble() * pi, (_rnd.nextDouble() - .5) * 14));
      }
      final ticker = _ticker ??= createTicker(_tick);
      if (!ticker.isActive) {
        _last = Duration.zero;
        ticker.start();
      }
    } else if (widget.beans < old.beans) {
      _falling.clear();
    }
  }

  void _tick(Duration elapsed) {
    final dt = min(1 / 30, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    for (final b in _falling) {
      b.vy += _g * dt;
      b.y += b.vy * dt;
      b.rot += b.vr * dt;
      final target = beanSlot(b.slot).dy;
      if (b.y >= target) {
        b.y = target;
        if (b.vy.abs() < .32) {
          b.done = true;
        } else {
          b.vy = -b.vy * _restitution;
          b.vr *= .5;
        }
      }
    }
    _falling.removeWhere((b) => b.done);
    if (_falling.isEmpty) _ticker?.stop();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fallingSlots = {for (final b in _falling) b.slot};
    return SizedBox(
      height: widget.height,
      child: Stack(alignment: Alignment.center, children: [
        AspectRatio(
          aspectRatio: .78,
          child: CustomPaint(
            painter: _JarPainter(
              settled: [for (var k = 0; k < widget.beans; k++) if (!fallingSlots.contains(k)) k],
              falling: [for (final b in _falling) (Offset(b.x, b.y), b.rot)],
              bloom: widget.bloom,
            ),
          ),
        ),
        if (widget.showCount)
          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF8A63B8), borderRadius: BorderRadius.circular(20)),
              child: Text('${widget.beans} hạt', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
          ),
      ]),
    );
  }
}

class _JarPainter extends CustomPainter {
  final List<int> settled;
  final List<(Offset, double)> falling;
  final double bloom;
  _JarPainter({required this.settled, required this.falling, required this.bloom});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final body = RRect.fromRectAndRadius(Rect.fromLTRB(w * .18, h * .27, w * .82, h * .95), Radius.circular(w * .12));
    final neck = RRect.fromRectAndRadius(Rect.fromLTRB(w * .3, h * .17, w * .7, h * .29), Radius.circular(w * .04));
    // Bóng đổ.
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, h * .96), width: w * .72, height: h * .05),
        Paint()..color = Colors.black.withValues(alpha: .12));
    // Thân thuỷ tinh (lớp sau).
    final glass = Paint()..color = const Color(0xFFDDEFFF).withValues(alpha: .35);
    canvas.drawRRect(body, glass);
    canvas.drawRRect(neck, glass);
    // Hạt đã nằm yên.
    canvas.save();
    canvas.clipRRect(body.inflate(2));
    for (final k in settled) {
      final p = beanSlot(k);
      _bean(canvas, Offset(p.dx * w, p.dy * h), w, Random(k).nextDouble() * pi, k);
    }
    canvas.restore();
    // Hạt đang rơi.
    for (final (p, rot) in falling) {
      _bean(canvas, Offset(p.dx * w, p.dy * h), w, rot, 0, falling: true);
    }
    // Viền & ánh phản chiếu (lớp trước).
    final rim = Paint()
      ..color = Colors.white.withValues(alpha: .85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawRRect(body, rim);
    canvas.drawRRect(neck, rim);
    canvas.drawLine(Offset(w * .25, h * .36), Offset(w * .25, h * .82), Paint()
      ..color = Colors.white.withValues(alpha: .55)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round);
    canvas.drawLine(Offset(w * .3, h * .34), Offset(w * .3, h * .45), Paint()
      ..color = Colors.white.withValues(alpha: .4)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round);
    // Nắp nút bần.
    final cork = RRect.fromRectAndRadius(Rect.fromLTRB(w * .33, h * .08, w * .67, h * .18), Radius.circular(w * .03));
    canvas.drawRRect(cork, Paint()..color = const Color(0xFFB98A5A));
    for (var i = 0; i < 6; i++) {
      final r = Random(i + 40);
      canvas.drawCircle(Offset(w * (.36 + r.nextDouble() * .28), h * (.1 + r.nextDouble() * .06)), 1.4,
          Paint()..color = const Color(0xFF8A5A3B));
    }
    // Nhãn lọ.
    final label = RRect.fromRectAndRadius(Rect.fromLTRB(w * .36, h * .5, w * .64, h * .6), const Radius.circular(6));
    canvas.drawRRect(label, Paint()..color = const Color(0xFFFFF8EC).withValues(alpha: .9));
    final tp = TextPainter(
      text: const TextSpan(text: 'Hy sinh', style: TextStyle(color: Color(0xFF6A4FA0), fontWeight: FontWeight.w800, fontSize: 12)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w * .28);
    tp.paint(canvas, Offset(w / 2 - tp.width / 2, h * .55 - tp.height / 2));
  }

  void _bean(Canvas c, Offset o, double w, double rot, int k, {bool falling = false}) {
    final bw = w * .075, bh = w * .045;
    if (bloom > 0 && !falling) {
      // Hạt nở thành hoa trắng / hồng.
      final r = bw * .55 * bloom + bh * .3;
      final petal = Paint()..color = (k.isEven ? Colors.white : const Color(0xFFFFC6DD));
      for (var i = 0; i < 5; i++) {
        final a = rot + i * 2 * pi / 5;
        c.drawCircle(o + Offset(cos(a), sin(a)) * r * .7, r * .55, petal);
      }
      c.drawCircle(o, r * .4, Paint()..color = const Color(0xFFFFC94D));
      if (bloom >= 1) return;
    }
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(rot);
    final scale = bloom > 0 && !falling ? 1 - bloom : 1.0;
    final rect = Rect.fromCenter(center: Offset.zero, width: bw * scale, height: bh * scale);
    c.drawOval(rect, Paint()
      ..shader = const RadialGradient(center: Alignment(-.3, -.4), colors: [Color(0xFFB27A47), Color(0xFF6E4122)]).createShader(rect));
    c.drawLine(Offset(-bw * .2 * scale, 0), Offset(bw * .2 * scale, 0), Paint()
      ..color = Colors.white.withValues(alpha: .35)
      ..strokeWidth = 1);
    c.restore();
  }

  @override
  bool shouldRepaint(_JarPainter old) => true;
}

/// Mùa Chay 40 ngày (#93): lịch 40 ngày, ý hy sinh hôm nay, lọ hạt, Đàng Thánh Giá.
class LentView extends StatefulWidget {
  final DateTime today;
  const LentView({super.key, required this.today});
  @override
  State<LentView> createState() => _LentViewState();
}

class _LentViewState extends State<LentView> {
  int _salt = 0;

  Future<void> _ownIdea() async {
    final t = await askText(context,
        title: 'Hy sinh nhỏ ${AppState.i.group.you} tự nghĩ', hint: 'Ví dụ: nhường em chọn chương trình TV', action: 'Chọn ý này');
    if (t == null || !mounted) return;
    AppState.i.extraSet('lentOwnIdea', {'d': ymd(widget.today), 't': t});
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final today = widget.today;
    final year = lentYearFor(today);
    final days = lentDays(year);
    final easter = Liturgy.easter(year);
    final ash = days.first;
    final inLent = !today.isBefore(ash) && today.isBefore(easter);
    final dayIdx = days.indexOf(today);
    final goodFriday = today == easter.subtract(const Duration(days: 2));
    final isSunday = today.weekday == DateTime.sunday;
    final ideas = Content.i.seasons.lentSacrifices[g] ?? const <String>[];
    final own = s.extraGet<Map>('lentOwnIdea');
    final ownToday = own != null && own['d'] == ymd(today) ? own['t']?.toString() : null;
    final idea = ownToday ?? (ideas.isEmpty ? null : pickForDay(ideas, today, salt: _salt));
    final beans = beansInLent(year);
    final stations = TapCard(
      key: const Key('open-stations'),
      emoji: '✝️',
      title: 'Đàng Thánh Giá',
      subtitle: today.weekday == DateTime.friday ? 'Hôm nay là thứ Sáu — cùng đi Đàng Thánh Giá' : 'Mỗi thứ Sáu Mùa Chay',
      color: const Color(0xFF8A63B8),
      onTap: () => pushPage(context, const StationsScreen()),
    );

    if (goodFriday) {
      // Thứ Sáu Tuần Thánh: màn hình tĩnh, thinh lặng, không trò chơi.
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SoftPanel(
          color: const Color(0xFFD64545),
          child: Column(children: [
            const Text('✝️', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 8),
            Text('Thứ Sáu Tuần Thánh', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text('Hôm nay mình thinh lặng ở bên Chúa Giêsu chịu chết vì yêu thương ${g.you}.',
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          ]),
        ),
        const SizedBox(height: 16),
        stations,
      ]);
    }

    final header = !inLent
        ? (today.isBefore(ash)
            ? 'Mùa Chay bắt đầu Thứ Tư Lễ Tro, ${dayMonth(ash)}.'
            : 'Mùa Chay đã qua — mừng Chúa Phục Sinh!')
        : (dayIdx >= 0 ? 'Ngày ${dayIdx + 1}/40 Mùa Chay' : 'Chúa Nhật Mùa Chay — một "Phục Sinh nhỏ", ngày mừng.');
    final intro = switch (g) {
      AgeGroup.chienCon => 'Mỗi ngày một hy sinh nhỏ vì thương Chúa Giêsu. Mỗi hy sinh là một hạt bỏ vào lọ.',
      AgeGroup.chungNhan => 'Bốn mươi ngày cùng Chúa Giêsu trong hoang địa: mỗi ngày một hy sinh nhỏ, một hạt bỏ vào lọ.',
      AgeGroup.monDe => 'Bốn mươi ngày cầu nguyện, hy sinh và bác ái. Hy sinh nhỏ mà thật, không cần ai thấy.',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(header, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(intro, style: Theme.of(context).textTheme.bodyLarge)),
        if (g.readAloudEverywhere) SpeakButton(intro),
      ]),
      const SizedBox(height: 12),
      _LentCalendar(days: days, today: today),
      SectionTitle('Hy sinh nhỏ hôm nay', emoji: '🌱'),
      SoftPanel(
        color: const Color(0xFF8A63B8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (isSunday && inLent)
            Text('Chúa Nhật là ngày mừng — hôm nay không cần hy sinh, ${g.you} hãy vui với gia đình nhé!',
                style: Theme.of(context).textTheme.bodyLarge)
          else if (idea != null)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(position: Tween(begin: const Offset(.1, 0), end: Offset.zero).animate(a), child: c),
              ),
              child: Row(key: ValueKey(idea), children: [
                const Text('🫘', style: TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(child: Text(idea, style: Theme.of(context).textTheme.titleMedium)),
                if (g.readAloudEverywhere) SpeakButton(idea, size: 40),
              ]),
            )
          else ...[
            const ContentPending('Ý hy sinh Mùa Chay', emoji: '🌵'),
            const SizedBox(height: 6),
            Text('${g.youCap} có thể tự nghĩ một hy sinh nhỏ.', style: Theme.of(context).textTheme.bodyMedium),
          ],
          if (!(isSunday && inLent)) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              if (ideas.length > 1 && ownToday == null)
                TextButton.icon(
                  key: const Key('lent-other-idea'),
                  onPressed: () => setState(() => _salt++),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Ý khác'),
                ),
              TextButton.icon(
                onPressed: _ownIdea,
                icon: const Icon(Icons.edit_rounded),
                label: Text('${g.youCap} tự nghĩ'),
              ),
            ]),
          ],
        ]),
      ),
      const SizedBox(height: 16),
      if (g != AgeGroup.monDe) ...[
        BeanJar(beans: beans, showCount: g == AgeGroup.chungNhan, height: g == AgeGroup.chienCon ? 280 : 250),
        const SizedBox(height: 12),
        BigButton(
          '${g.youCap} đã hy sinh — bỏ một hạt vào lọ',
          key: const Key('lent-add-bean'),
          emoji: '🫘',
          onPressed: inLent ? AppState.i.addLentBean : null,
        ),
        const SizedBox(height: 6),
        Text(
          inLent
              ? 'Sáng Phục Sinh, mọi hạt sẽ nở thành hoa — một hạt hay bốn mươi hạt đều nở.'
              : 'Lọ hạt mở trong Mùa Chay.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ] else ...[
        _SacrificeLog(year: year),
        const SizedBox(height: 10),
        BigButton('Ghi một hy sinh hôm nay',
            key: const Key('lent-add-bean'), emoji: '✍️', outlined: true, onPressed: inLent ? AppState.i.addLentBean : null),
      ],
      const SizedBox(height: 16),
      stations,
      const SizedBox(height: 16),
      RealLifeTip(
        text: switch (g) {
          AgeGroup.chienCon => 'Cả nhà làm một lọ hạt thật bằng hạt đậu. Sáng Phục Sinh thay hạt bằng hoa thật dâng lên bàn thờ gia đình.',
          AgeGroup.chungNhan => 'Đi Đàng Thánh Giá ở nhà thờ chiều thứ Sáu cùng gia đình.',
          AgeGroup.monDe => 'Bớt chi tiêu một món ăn vặt để góp vào quỹ bác ái giáo xứ.',
        },
      ),
    ]);
  }
}

class _LentCalendar extends StatelessWidget {
  final List<DateTime> days;
  final DateTime today;
  const _LentCalendar({required this.days, required this.today});
  @override
  Widget build(BuildContext context) {
    final beans = AppState.i.progress.lentBeans;
    final scheme = Theme.of(context).colorScheme;
    const purple = Color(0xFF8A63B8);
    final off = motionOff(context);
    return LayoutBuilder(builder: (context, c) {
      const cols = 8, gap = 5.0;
      final cw = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (var i = 0; i < days.length; i++)
          Builder(builder: (context) {
            final d = days[i];
            final n = beans[ymd(d)] ?? 0;
            final isToday = d == today;
            final future = d.isAfter(today);
            Widget cell = Container(
              width: cw,
              height: cw * 1.1,
              decoration: BoxDecoration(
                color: n > 0 ? purple.withValues(alpha: .85) : (future ? scheme.onSurface.withValues(alpha: .04) : purple.withValues(alpha: .12)),
                borderRadius: BorderRadius.circular(8),
                border: isToday ? Border.all(color: AppColors.gold, width: 2.5) : null,
              ),
              child: Stack(children: [
                Center(
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: n > 0
                          ? const Text('🫘', style: TextStyle(fontSize: 16))
                          : Text('${i + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: future ? scheme.onSurface.withValues(alpha: .4) : scheme.onSurface,
                              )),
                    ),
                  ),
                ),
                if (d.weekday == DateTime.friday)
                  const Positioned(right: 2, top: 0, child: Text('✝', style: TextStyle(fontSize: 9, color: Color(0xFFD64545)))),
              ]),
            );
            if (isToday && !off) {
              cell = cell.animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: 1, end: 1.08, duration: 900.ms);
            }
            return cell;
          }),
      ]);
    });
  }
}

/// 🔥: không có lọ — danh sách hy sinh dạng chữ.
class _SacrificeLog extends StatelessWidget {
  final int year;
  const _SacrificeLog({required this.year});
  @override
  Widget build(BuildContext context) {
    final e = Liturgy.easter(year);
    final ash = e.subtract(const Duration(days: 46));
    final entries = AppState.i.progress.lentBeans.entries.where((x) {
      try {
        final d = parseYmd(x.key);
        return !d.isBefore(ash) && d.isBefore(e);
      } catch (_) {
        return false;
      }
    }).toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    if (entries.isEmpty) {
      return Text('Những hy sinh của bạn trong Mùa Chay sẽ được ghi lại ở đây — chỉ mình bạn thấy.',
          style: Theme.of(context).textTheme.bodyLarge);
    }
    return Column(children: [
      for (final x in entries.take(10))
        Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .5))),
          ),
          child: Row(children: [
            Expanded(child: Text(vnDate(x.key), style: Theme.of(context).textTheme.bodyLarge)),
            Text('${x.value} hy sinh', style: Theme.of(context).textTheme.labelLarge),
          ]),
        ),
    ]);
  }
}
