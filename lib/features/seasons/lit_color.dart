import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../rewards/reward_common.dart';

/// Ý nghĩa màu áo lễ cho trẻ (#97).
String litMeaning(LitColor c, AgeGroup g) {
  final kid = g == AgeGroup.chienCon;
  return switch (c) {
    LitColor.green => kid
        ? 'Màu xanh như cây lá: mình lớn lên trong tình thương của Chúa mỗi ngày.'
        : 'Xanh là màu hy vọng và lớn lên. Mùa Thường Niên, mình lớn lên trong đức tin qua những ngày bình thường.',
    LitColor.purple => kid
        ? 'Màu tím là màu chờ đợi: mình dọn lòng thật sạch để đón Chúa.'
        : 'Tím là màu chờ đợi và sám hối (Mùa Vọng, Mùa Chay): mình dọn lòng, sửa mình để đón Chúa.',
    LitColor.rose => kid
        ? 'Màu hồng là niềm vui đã gần: sắp tới ngày vui rồi!'
        : 'Hồng là niềm vui đã gần kề, dùng vào Chúa Nhật III Mùa Vọng và Chúa Nhật IV Mùa Chay.',
    LitColor.white => kid
        ? 'Màu trắng là màu vui mừng: mừng Chúa, mừng Đức Mẹ và các thánh.'
        : 'Trắng (trên app là vàng kim) là màu vui mừng và thánh thiện: lễ Chúa, lễ Đức Mẹ, các thánh, Giáng Sinh, Phục Sinh.',
    LitColor.red => kid
        ? 'Màu đỏ là lửa Chúa Thánh Thần và tình yêu của các thánh tử đạo.'
        : 'Đỏ là màu lửa Chúa Thánh Thần và máu các thánh tử đạo: Lễ Lá, Thứ Sáu Tuần Thánh, Hiện Xuống, lễ các thánh tử đạo.',
  };
}

/// Màu áo lễ hôm nay + ý nghĩa + trò "đoán màu ngày mai" (🐑🕊️).
class LitColorCard extends StatelessWidget {
  final DateTime date;
  const LitColorCard({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final lit = Liturgy.of(date);
    final c = lit.color;
    final meaning = litMeaning(c, g);
    if (g == AgeGroup.monDe) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: c.color, width: 4)),
          color: c.color.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Màu áo lễ hôm nay: ${c.label}', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(meaning, style: Theme.of(context).textTheme.bodyMedium),
        ]),
      );
    }
    return SoftPanel(
      color: c.color,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Chasuble(color: c, size: g == AgeGroup.chienCon ? 92 : 78),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hôm nay cha mặc áo lễ', style: Theme.of(context).textTheme.labelLarge),
              Text('Màu ${c.label.toLowerCase()}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Color.lerp(c.color, Colors.black, Theme.of(context).brightness == Brightness.dark ? 0 : .2),
                      )),
              const SizedBox(height: 4),
              Text(meaning, style: Theme.of(context).textTheme.bodyMedium),
            ]),
          ),
          if (g.readAloudEverywhere) SpeakButton('Hôm nay cha mặc áo lễ màu ${c.label}. $meaning', size: 40),
        ]),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('color-quiz'),
          onPressed: () => showColorQuiz(context, date),
          icon: const Text('🎨', style: TextStyle(fontSize: 18)),
          label: const Text('Đoán màu áo lễ ngày mai'),
        ),
      ]),
    );
  }
}

/// Trò "Ngày mai cha mặc áo lễ màu gì?" — đoán sai cũng không sao, chỉ cho biết màu đúng.
Future<void> showColorQuiz(BuildContext context, DateTime date) {
  final tomorrow = dateOnly(date).add(const Duration(days: 1));
  return showAppSheet(context, child: _ColorQuiz(tomorrow: tomorrow));
}

class _ColorQuiz extends StatefulWidget {
  final DateTime tomorrow;
  const _ColorQuiz({required this.tomorrow});
  @override
  State<_ColorQuiz> createState() => _ColorQuizState();
}

class _ColorQuizState extends State<_ColorQuiz> {
  LitColor? _picked;

  @override
  Widget build(BuildContext context) {
    final lit = Liturgy.of(widget.tomorrow);
    final answer = lit.color;
    final g = AppState.i.group;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Ngày mai cha mặc áo lễ màu gì?', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      Text('${weekdayName(widget.tomorrow)} ${dayMonth(widget.tomorrow)}',
          textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 16),
      Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 12, children: [
        for (final c in LitColor.values)
          Bouncy(
            key: Key('quiz-${c.name}'),
            onTap: _picked != null
                ? null
                : () {
                    setState(() => _picked = c);
                    if (c == answer) AppState.i.celebrate('🎨', 'Đúng rồi!', 'Ngày mai áo lễ màu ${answer.label.toLowerCase()}.');
                  },
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c == LitColor.white ? Colors.white : c.color,
                  border: Border.all(
                    color: _picked != null && c == answer ? AppColors.leaf : (c == LitColor.white ? AppColors.gold : Colors.transparent),
                    width: _picked != null && c == answer ? 4 : 2,
                  ),
                  boxShadow: [BoxShadow(color: c.color.withValues(alpha: .35), blurRadius: 8)],
                ),
                child: _picked == c ? Icon(c == answer ? Icons.check_rounded : Icons.close_rounded, color: AppColors.ink) : null,
              ),
              const SizedBox(height: 4),
              Text(c.label, style: Theme.of(context).textTheme.labelLarge),
            ]),
          ),
      ]),
      const SizedBox(height: 16),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: _picked == null
            ? const SizedBox(height: 8)
            : Column(key: const ValueKey('ans'), children: [
                Text(
                  _picked == answer
                      ? 'Đúng rồi! ${lit.headline}: màu ${answer.label.toLowerCase()}.'
                      : 'Ngày mai là màu ${answer.label.toLowerCase()} — ${lit.headline}. Lần sau ${g.you} sẽ nhớ!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 6),
                Text(litMeaning(answer, g), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
              ]).animate().fadeIn().slideY(begin: .2),
      ),
      const SizedBox(height: 16),
      BigButton('Đóng', outlined: true, onPressed: () => Navigator.pop(context)),
    ]);
  }
}

/// Áo lễ vẽ bằng code, đung đưa nhẹ.
class Chasuble extends StatefulWidget {
  final LitColor color;
  final double size;
  const Chasuble({super.key, required this.color, this.size = 80});
  @override
  State<Chasuble> createState() => _ChasubleState();
}

class _ChasubleState extends State<Chasuble> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 3));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.size,
        height: widget.size * 1.15,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Transform.rotate(
            angle: sin(_c.value * 2 * pi) * .04,
            alignment: Alignment.topCenter,
            child: CustomPaint(painter: _ChasublePainter(widget.color)),
          ),
        ),
      );
}

class _ChasublePainter extends CustomPainter {
  final LitColor color;
  _ChasublePainter(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final body = Path()
      ..moveTo(w * .38, h * .05)
      ..quadraticBezierTo(w * .5, h * .15, w * .62, h * .05)
      ..lineTo(w * .95, h * .22)
      ..quadraticBezierTo(w * 1.02, h * .62, w * .9, h * .96)
      ..quadraticBezierTo(w * .5, h * 1.02, w * .1, h * .96)
      ..quadraticBezierTo(-w * .02, h * .62, w * .05, h * .22)
      ..close();
    final base = color == LitColor.white ? Colors.white : color.color;
    canvas.drawShadow(body, Colors.black54, 4, false);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(base, Colors.white, .25)!, base, Color.lerp(base, Colors.black, .15)!],
        ).createShader(Offset.zero & s),
    );
    const gold = Color(0xFFE9B949);
    // Dải trang trí giữa + thánh giá.
    canvas.drawRect(Rect.fromLTWH(w * .45, h * .12, w * .1, h * .84), Paint()..color = gold);
    canvas.drawRect(Rect.fromLTWH(w * .32, h * .3, w * .36, h * .08), Paint()..color = gold);
    canvas.drawPath(
      body,
      Paint()
        ..color = color == LitColor.white ? gold : Color.lerp(base, Colors.black, .25)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_ChasublePainter old) => old.color != color;
}
