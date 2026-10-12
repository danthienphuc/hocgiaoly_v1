import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/profile.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../explore/common/explore_common.dart';
import 'bedtime_blessing.dart';
import 'dinner_cards.dart';
import 'family_prayer.dart';
import 'grandparent_voices.dart';

/// Bài đang học của một hồ sơ bất kỳ trong máy (không chỉ hồ sơ đang mở).
Lesson? lessonOfProfile(ChildProfile p) {
  final lv = Content.i.level(p.levelId);
  if (lv == null || lv.lessons.isEmpty) return null;
  final done = AppState.i.progressOf(p.id).lessonsDone;
  return lv.lessons.firstWhere(
    (l) => l.id == p.currentLessonId,
    orElse: () => lv.lessons.firstWhere((l) => !done.contains(l.id), orElse: () => lv.lessons.first),
  );
}

/// "Gia đình là Hội Thánh tại gia" (#106–#110).
class FamilyHubScreen extends StatelessWidget {
  const FamilyHubScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: AppState.i, builder: (context, _) => const _FamilyHubBody());
}

class _FamilyHubBody extends StatelessWidget {
  const _FamilyHubBody();

  @override
  Widget build(BuildContext context) {
    final nights = familyPrayerNightsThisWeek();
    final voices = voicesAvailable ? loadVoices().length : 0;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppPage(
      title: 'Gia đình',
      children: [
        const _HomeBanner(),
        const SectionTitle('Hôm nay cả nhà học gì', emoji: '📚'),
        const _FamilyLessons(),
        const SectionTitle('Cùng nhau', emoji: '🤝'),
        TileGrid(tiles: [
          FitTile(
            key: const ValueKey('fam-prayer'),
            emoji: '🕯️',
            title: 'Giờ kinh gia đình',
            subtitle: nights == 0 ? 'Chiếu lên TV' : 'Tuần này: $nights tối',
            color: const Color(0xFF8E6CC4),
            onTap: () => pushPage(context, const FamilyPrayerScreen()),
          ),
          FitTile(
            key: const ValueKey('fam-dinner'),
            emoji: '🍚',
            title: 'Thẻ bữa cơm',
            subtitle: 'Câu hỏi hôm nay',
            color: const Color(0xFFF2A65A),
            onTap: () => pushPage(context, const DinnerCardsScreen()),
          ),
          FitTile(
            key: const ValueKey('fam-bedtime'),
            emoji: '🌙',
            title: 'Chúc lành tối',
            subtitle: 'Trước khi con ngủ',
            color: const Color(0xFF3A3F9E),
            onTap: () => pushPage(context, const BedtimeBlessingScreen()),
          ),
          FitTile(
            key: const ValueKey('fam-voices'),
            emoji: '🎙️',
            title: 'Giọng ông bà',
            subtitle: voicesAvailable ? (voices == 0 ? 'Ghi âm kỷ niệm' : '$voices bản ghi') : 'Chỉ trên điện thoại',
            color: const Color(0xFFB07A4F),
            onTap: () => pushPage(context, const GrandparentVoicesScreen()),
          ),
        ]),
        const SizedBox(height: 18),
        Text('🔒 Mọi dữ liệu chỉ lưu trong máy này. Không chấm điểm, không so sánh gia đình.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft)),
      ],
    );
  }
}

/// Ngôi nhà vẽ bằng code: cửa sổ sáng ấm (lung linh), thánh giá trên mái, trăng sao buổi tối / mặt trời ban ngày.
class _HomeBanner extends StatefulWidget {
  const _HomeBanner();
  @override
  State<_HomeBanner> createState() => _HomeBannerState();
}

class _HomeBannerState extends State<_HomeBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 5));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _c.stop();
      _c.value = .3;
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
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final night = hour >= 18 || hour < 6;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpace.radius),
      child: SizedBox(
        height: 150,
        child: Stack(children: [
          Positioned.fill(
              child: AnimatedBuilder(animation: _c, builder: (_, __) => CustomPaint(painter: _HousePainter(_c.value, night)))),
          Positioned(
            left: 16,
            top: 14,
            right: 150,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hội Thánh tại gia',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(color: night ? Colors.white : AppColors.ink)),
              const SizedBox(height: 4),
              Text(
                  night
                      ? 'Tối nay cả nhà mình cùng ngồi lại bên Chúa nhé.'
                      : 'Mỗi ngày một chút, cả nhà cùng lớn lên trong Chúa.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: night ? Colors.white70 : AppColors.inkSoft)),
            ]),
          ),
        ]),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -.05);
  }
}

class _HousePainter extends CustomPainter {
  final double t;
  final bool night;
  _HousePainter(this.t, this.night);
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: night ? const [Color(0xFF1E2050), Color(0xFF3A3F7A)] : const [Color(0xFFBFE6FF), Color(0xFFFFF4DC)],
          ).createShader(rect));
    final tau = 2 * pi * t;
    if (night) {
      final rnd = Random(4);
      for (var i = 0; i < 22; i++) {
        final p = Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height * .6);
        final tw = (sin(tau * 2 + i) + 1) / 2;
        canvas.drawCircle(p, .8 + tw * 1.4, Paint()..color = Colors.white.withValues(alpha: .3 + tw * .6));
      }
      final m = Offset(s.width - 40, 30);
      canvas.drawCircle(m, 14, Paint()..color = const Color(0xFFFFF1C1));
      canvas.drawCircle(m + const Offset(6, -3), 12, Paint()..color = const Color(0xFF1E2050));
    } else {
      final sun = Offset(s.width - 36, 30);
      canvas.drawCircle(sun, 26 + sin(tau) * 2, Paint()..color = const Color(0xFFFFE27A).withValues(alpha: .35));
      canvas.drawCircle(sun, 14, Paint()..color = const Color(0xFFFFD24D));
    }
    // Đồi.
    final hill = Path()
      ..moveTo(0, s.height * .82)
      ..quadraticBezierTo(s.width * .5, s.height * .66, s.width, s.height * .8)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(hill, Paint()..color = night ? const Color(0xFF2C5A45) : const Color(0xFF8BD17C));
    // Ngôi nhà.
    final hx = s.width - 120.0, hy = s.height * .42;
    const hw = 96.0;
    final hh = s.height * .36;
    canvas.drawRect(Rect.fromLTWH(hx, hy, hw, hh), Paint()..color = night ? const Color(0xFFE8D5BC) : const Color(0xFFFFF1DD));
    final roof = Path()
      ..moveTo(hx - 10, hy + 2)
      ..lineTo(hx + hw / 2, hy - 34)
      ..lineTo(hx + hw + 10, hy + 2)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFFC8553D));
    // Thánh giá trên mái.
    final cross = Paint()
      ..color = const Color(0xFFE9B949)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(hx + hw / 2, hy - 34), Offset(hx + hw / 2, hy - 52), cross);
    canvas.drawLine(Offset(hx + hw / 2 - 7, hy - 46), Offset(hx + hw / 2 + 7, hy - 46), cross);
    // Cửa sổ sáng ấm, lung linh như ánh nến.
    final glow = .75 + .25 * sin(tau * 3) * sin(tau * 7);
    final win = Rect.fromLTWH(hx + 12, hy + 12, 30, 26);
    canvas.drawCircle(win.center, 30, Paint()..color = const Color(0xFFFFD27A).withValues(alpha: .25 * glow));
    canvas.drawRect(win, Paint()..color = Color.lerp(const Color(0xFFFFC35A), const Color(0xFFFFE9A8), glow)!);
    final frame = Paint()
      ..color = const Color(0xFF8A5A36)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(win.center.dx, win.top), Offset(win.center.dx, win.bottom), frame);
    canvas.drawLine(Offset(win.left, win.center.dy), Offset(win.right, win.center.dy), frame);
    // Cửa.
    canvas.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(hx + 56, hy + hh - 40, 26, 40),
            topLeft: const Radius.circular(12), topRight: const Radius.circular(12)),
        Paint()..color = const Color(0xFF8A5A36));
    // Cây nhỏ.
    final tx = hx - 30;
    canvas.drawRect(Rect.fromLTWH(tx - 3, s.height * .66, 6, 18), Paint()..color = const Color(0xFF7A4E2D));
    canvas.drawCircle(Offset(tx + sin(tau) * 1.5, s.height * .62), 16,
        Paint()..color = night ? const Color(0xFF3E7D5A) : const Color(0xFF59B36B));
  }

  @override
  bool shouldRepaint(_HousePainter old) => old.t != t || old.night != night;
}

/// "Hôm nay cả nhà học gì": bài hiện tại của từng hồ sơ trong máy để bố mẹ hỏi bài.
class _FamilyLessons extends StatelessWidget {
  const _FamilyLessons();

  @override
  Widget build(BuildContext context) {
    final profiles = AppState.i.profiles;
    if (profiles.isEmpty) {
      return const EmptyHint(emoji: '👨‍👩‍👧', text: 'Chưa có hồ sơ nào trong máy.');
    }
    return Column(
      children: staggered([
        for (final p in profiles) Padding(padding: const EdgeInsets.only(bottom: 10), child: _ProfileLessonRow(profile: p)),
      ]),
    );
  }
}

class _ProfileLessonRow extends StatelessWidget {
  final ChildProfile profile;
  const _ProfileLessonRow({required this.profile});

  @override
  Widget build(BuildContext context) {
    final les = lessonOfProfile(profile);
    final g = profile.ageGroup;
    final c = g.seed;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final teen = g == AgeGroup.monDe;
    return Bouncy(
      onTap: les == null ? null : () => _ask(context, les),
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: BoxDecoration(
          color: dark ? Color.lerp(const Color(0xFF221D30), c, .14) : Color.lerp(Colors.white, c, .08),
          borderRadius: BorderRadius.circular(AppSpace.radius),
          border: Border.all(color: c.withValues(alpha: .25)),
        ),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.withValues(alpha: .18), shape: BoxShape.circle),
            child: Text(profile.avatar, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(profile.displayName.isEmpty ? g.label : profile.displayName,
                  style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(les == null ? 'Chưa chọn bài' : les.label,
                  style: Theme.of(context).textTheme.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (teen)
                Text('Hỏi khi bạn ấy muốn chia sẻ',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: dark ? Colors.white60 : AppColors.inkSoft)),
            ]),
          ),
          if (les != null)
            TextButton(
              key: ValueKey('ask-${profile.id}'),
              onPressed: () => _ask(context, les),
              child: const Text('Hỏi bài'),
            ),
        ]),
      ),
    );
  }

  void _ask(BuildContext context, Lesson les) {
    showAppSheet(context, child: _AskSheet(profile: profile, lesson: les));
  }
}

class _AskSheet extends StatefulWidget {
  final ChildProfile profile;
  final Lesson lesson;
  const _AskSheet({required this.profile, required this.lesson});
  @override
  State<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends State<_AskSheet> {
  final Set<int> _open = {};

  @override
  Widget build(BuildContext context) {
    final les = widget.lesson;
    final qa = les.qa.take(4).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${widget.profile.avatar} ${widget.profile.name} · ${les.label}', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 6),
      Text('Hỏi nhẹ nhàng như trò chuyện, không phải kiểm tra. Chạm vào thẻ để xem đáp án nguyên văn thủ bản.',
          style: Theme.of(context).textTheme.bodyMedium),
      if (les.verse != null && les.verse!.text.isNotEmpty) ...[
        const SizedBox(height: 12),
        ScriptureCard.verse(les.verse!, label: 'Lời Chúa của bài'),
      ],
      const SizedBox(height: 12),
      if (qa.isEmpty)
        const ComingSoon(compact: true, emoji: '📘', title: 'Bài này chưa có câu hỏi–đáp')
      else
        for (var i = 0; i < qa.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(
              height: 150,
              child: FlipCard(
                key: ValueKey('qa-$i'),
                flipped: _open.contains(i),
                onTap: () => setState(() => _open.contains(i) ? _open.remove(i) : _open.add(i)),
                front: _QaFace(text: qa[i].q, label: 'Hỏi ${i + 1}', back: false),
                back: _QaFace(text: qa[i].a, label: qa[i].ref.isEmpty ? 'Đáp' : 'Đáp · ${qa[i].ref}', back: true),
              ),
            ),
          ),
      if ((les.practice ?? '').isNotEmpty) ...[
        const SizedBox(height: 4),
        TapCard(emoji: '🤲', title: 'Cả nhà cùng làm', subtitle: les.practice, compact: true, color: AppColors.leaf),
      ],
    ]);
  }
}

class _QaFace extends StatelessWidget {
  final String text;
  final String label;
  final bool back;
  const _QaFace({required this.text, required this.label, required this.back});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: back ? scheme.primary : scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppSpace.radius),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(label,
              style:
                  Theme.of(context).textTheme.labelLarge?.copyWith(color: back ? scheme.onPrimary : scheme.onPrimaryContainer)),
          const Spacer(),
          Icon(Icons.flip_rounded, size: 18, color: back ? scheme.onPrimary : scheme.onPrimaryContainer),
        ]),
        const SizedBox(height: 6),
        Expanded(
          child: SingleChildScrollView(
            child: Text(text,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: back ? scheme.onPrimary : scheme.onPrimaryContainer,
                    fontWeight: back ? FontWeight.w500 : FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}
