// #86 Chuông Kinh Truyền Tin: tiếng chuông tổng hợp nguyên bản (tool/make_bell.py → assets/audio/bell.wav)
// + Kinh Truyền Tin NGUYÊN VĂN prayers.json `kinh_truyen_tin` (chế độ xướng–đáp). Thẻ hiện quanh 6h · 12h · 18h.
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'kx_common.dart';
import 'kx_data.dart';

/// Phát tiếng chuông (audioplayers, asset trong gói app).
class BellPlayer {
  BellPlayer._();
  static AudioPlayer? _p;

  /// Test thay bằng hàm giả (không gọi plugin âm thanh).
  @visibleForTesting
  static Future<void> Function()? playOverride;

  static Future<bool> ring() async {
    final o = playOverride;
    if (o != null) {
      await o();
      return true;
    }
    if (!AppState.i.soundOn) return false;
    try {
      final p = _p ??= AudioPlayer();
      await p.stop();
      await p.play(AssetSource('audio/bell.wav'));
      return true;
    } catch (e) {
      debugPrint('Không phát được chuông: $e');
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await _p?.stop();
    } catch (_) {}
  }
}

/// Đang trong khoảng quanh giờ Truyền Tin (5:30–7:00, 11:30–13:00, 17:30–19:00)?
bool isAngelusTime(DateTime now) {
  final m = now.hour * 60 + now.minute;
  for (final h in const [6, 12, 18]) {
    if (m >= h * 60 - 30 && m < h * 60 + 60) return true;
  }
  return false;
}

/// Thẻ "Chuông Truyền Tin" (cho Hooks.homeCards / prayCards) — null khi không đúng giờ.
Widget? angelusCard(BuildContext context, {bool compact = false}) {
  final now = AppState.i.clock();
  if (!isAngelusTime(now)) return null;
  final g = AppState.i.group;
  final h = now.hour < 9 ? '6 giờ sáng' : (now.hour < 15 ? '12 giờ trưa' : '6 giờ chiều');
  return Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TapCard(
      key: const ValueKey('angelus-card'),
      emoji: '🔔',
      title: 'Chuông Kinh Truyền Tin',
      subtitle: g == AgeGroup.monDe ? 'Dừng lại một chút lúc $h.' : 'Đến giờ $h rồi — mình cùng đọc Kinh Truyền Tin nhé!',
      color: AppColors.gold,
      compact: compact,
      trailing: motionOff(context)
          ? const Text('🔔', style: TextStyle(fontSize: 22))
          : const Text('🔔', style: TextStyle(fontSize: 22))
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .rotate(begin: -.04, end: .04, duration: 600.ms),
      onTap: () => pushPage(context, const AngelusScreen()),
    ),
  );
}

class AngelusScreen extends StatefulWidget {
  const AngelusScreen({super.key});
  @override
  State<AngelusScreen> createState() => _AngelusScreenState();
}

class _AngelusScreenState extends State<AngelusScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ring = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));

  @override
  void dispose() {
    _ring.dispose();
    BellPlayer.stop();
    super.dispose();
  }

  Future<void> _ringBell() async {
    HapticFeedback.mediumImpact();
    if (!motionOff(context)) _ring.forward(from: 0);
    final ok = await BellPlayer.ring();
    if (!ok && mounted && !AppState.i.soundOn) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Âm thanh đang tắt trong cài đặt.')));
    }
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final d = KidsExtras.data;
        final g = AppState.i.group;
        final p = Content.i.prayer(d.angelusPrayerId);
        final t = Theme.of(context).textTheme;
        final scheme = Theme.of(context).colorScheme;
        final easter = Liturgy.of(AppState.i.today).season == Season.easter;
        final prayedToday = AppState.i.todayLog.prayed.contains(d.angelusPrayerId);
        return AppPage(
          title: 'Kinh Truyền Tin',
          bottom: p == null
              ? null
              : BigButton(
                  prayedToday ? 'Đã đọc hôm nay 🌸' : (g == AgeGroup.monDe ? 'Tôi đã đọc' : 'Con đã đọc Kinh Truyền Tin'),
                  key: const ValueKey('angelus-done'),
                  emoji: prayedToday ? null : '🙏',
                  outlined: prayedToday,
                  onPressed: prayedToday
                      ? null
                      : () {
                          AppState.i.logPrayer(d.angelusPrayerId);
                          setState(() {});
                        },
                ),
          children: [
            Bouncy(
              key: const ValueKey('angelus-bell'),
              onTap: _ringBell,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpace.radius),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: Theme.of(context).brightness == Brightness.dark
                        ? [const Color(0xFF2B3A67), const Color(0xFF1C1828)]
                        : [const Color(0xFFBFE3FF), const Color(0xFFFFF1D6)],
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _ring,
                        builder: (context, _) => CustomPaint(painter: BellTowerPainter(_ring.value, _ring.isAnimating)),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .9), borderRadius: BorderRadius.circular(20)),
                      child: Text('🔔 Chạm để rung chuông', style: t.labelLarge?.copyWith(color: AppColors.ink)),
                    ),
                  ),
                ]),
              ),
            ).animate().fadeIn(duration: kxDur(context, 400.ms)),
            const SizedBox(height: 12),
            KxGuide(g == AgeGroup.monDe ? '' : (d.angelusIntro[g] ?? '')),
            if (g == AgeGroup.monDe) KxPanel(child: Text(d.angelusIntro[g] ?? '', style: t.bodyLarge)),
            if (easter && d.angelusEasterNote.isNotEmpty) ...[
              const SizedBox(height: 10),
              KxPanel(color: AppColors.gold, child: Text('🌅 ${d.angelusEasterNote}', style: t.bodyMedium)),
            ],
            const SizedBox(height: 12),
            if (p == null)
              const EmptyHint(emoji: '🔎', text: 'Chưa có bản văn Kinh Truyền Tin.')
            else
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF221D30) : AppColors.cream,
                  borderRadius: BorderRadius.circular(AppSpace.radius),
                  border: Border.all(color: AppColors.gold.withValues(alpha: .4)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(p.title, style: t.titleLarge)),
                    SpeakButton(p.text, size: 44),
                  ]),
                  const SizedBox(height: 10),
                  for (final line in p.text.split('\n').where((l) => l.trim().isNotEmpty))
                    Padding(padding: const EdgeInsets.only(bottom: 8), child: _RoleLine(line: line, scheme: scheme)),
                  const SizedBox(height: 4),
                  Text('Nguyên văn · Những kinh cần thuộc (thủ bản cấp II)', style: t.labelSmall?.copyWith(color: kxInkSoft(context))),
                ]),
              ),
            const SizedBox(height: 10),
            Text('ℹ️ ${d.bellNote}', style: t.bodySmall?.copyWith(color: kxInkSoft(context))),
          ],
        );
      });
}

class _RoleLine extends StatelessWidget {
  final String line;
  final ColorScheme scheme;
  const _RoleLine({required this.line, required this.scheme});
  @override
  Widget build(BuildContext context) {
    final l = line.trim();
    final lead = l.startsWith('–') || l.startsWith('-');
    final resp = l.startsWith('+');
    final body = lead || resp ? l.substring(1).trim() : l;
    final size = AppState.i.group == AgeGroup.chienCon ? 20.0 : 18.0;
    final text = Text(body, style: TextStyle(fontSize: size, height: 1.5, fontWeight: resp ? FontWeight.w700 : FontWeight.w500));
    if (!lead && !resp) return text;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        margin: const EdgeInsets.only(top: 4, right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: (resp ? scheme.tertiary : scheme.primary).withValues(alpha: .15),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(resp ? 'Thưa' : 'Xướng', style: Theme.of(context).textTheme.labelSmall),
      ),
      Expanded(child: text),
    ]);
  }
}

/// Tháp chuông: quả chuông đung đưa tắt dần, sóng âm lan ra khi rung.
class BellTowerPainter extends CustomPainter {
  final double t;
  final bool ringing;
  BellTowerPainter(this.t, this.ringing);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final cx = w * .32;
    // Tháp.
    final tower = Path()
      ..moveTo(cx - w * .12, h)
      ..lineTo(cx - w * .12, h * .32)
      ..lineTo(cx, h * .08)
      ..lineTo(cx + w * .12, h * .32)
      ..lineTo(cx + w * .12, h)
      ..close();
    canvas.drawPath(tower, Paint()..color = const Color(0xFFF5E6CF));
    canvas.drawPath(tower, Paint()
      ..color = const Color(0xFFB98563)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    // Thánh giá trên đỉnh.
    final cp = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, h * .08), Offset(cx, h * -.02), cp);
    canvas.drawLine(Offset(cx - 6, h * .015), Offset(cx + 6, h * .015), cp);
    // Ô cửa vòm.
    final arch = RRect.fromRectAndCorners(Rect.fromCenter(center: Offset(cx, h * .5), width: w * .14, height: h * .3),
        topLeft: Radius.circular(w * .07), topRight: Radius.circular(w * .07));
    canvas.drawRRect(arch, Paint()..color = const Color(0xFF6B4F3A));
    // Chuông đung đưa.
    final swing = ringing ? sin(t * 2 * pi * 4) * .45 * (1 - t) : 0.0;
    canvas.save();
    canvas.translate(cx, h * .4);
    canvas.rotate(swing);
    final bw = w * .1, bh = h * .2;
    final bell = Path()
      ..moveTo(-bw * .3, 0)
      ..quadraticBezierTo(-bw * .45, bh * .5, -bw * .55, bh * .85)
      ..lineTo(bw * .55, bh * .85)
      ..quadraticBezierTo(bw * .45, bh * .5, bw * .3, 0)
      ..close();
    canvas.drawPath(bell, Paint()..color = AppColors.gold);
    canvas.drawPath(bell, Paint()
      ..color = const Color(0xFFB8860B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    canvas.drawCircle(Offset(0, bh * .92), bw * .1, Paint()..color = const Color(0xFF8D5B3A));
    canvas.restore();
    // Sóng âm.
    if (ringing) {
      for (var k = 0; k < 3; k++) {
        final v = (t * 3 + k / 3) % 1.0;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, h * .5), radius: w * .1 + v * w * .45),
          -pi / 4,
          pi / 2,
          false,
          Paint()
            ..color = AppColors.gold.withValues(alpha: (1 - v) * .7 * (1 - t))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    // Đồi + mặt trời / trăng nhỏ.
    canvas.drawOval(Rect.fromCenter(center: Offset(w * .75, h * 1.05), width: w * .9, height: h * .4), Paint()..color = const Color(0xFF9BD08A));
    canvas.drawCircle(Offset(w * .85, h * .22), h * .08, Paint()..color = const Color(0xFFFFD45A));
  }

  @override
  bool shouldRepaint(BellTowerPainter old) => old.t != t || old.ringing != ringing;
}
