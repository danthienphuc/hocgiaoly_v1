// #59 Cử điệu & thân thể (ưu tiên 🐑): làm dấu thánh giá, bái gối, chắp tay, cúi đầu — hình động vẽ bằng code.
// Bạn nhỏ làm mẫu QUAY LƯNG về phía màn hình (idea/02 §5): tay phải của bạn ấy trùng tay phải của trẻ, không bị ngược.
// Lời Dấu Thánh Giá: NGUYÊN VĂN prayers.json `dau_thanh_gia`. Phụ huynh bấm "Con làm đúng rồi" — không dùng camera.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/speech.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'kx_common.dart';
import 'kx_data.dart';

/// Tách lời Dấu Thánh Giá thành 3 nhịp ("Nhân danh Chúa Cha" · "và Chúa Con" · "và Chúa Thánh Thần.") — giữ nguyên chữ.
List<String> crossBeats(String text) {
  final t = text.trim();
  final parts = t.split(RegExp(r'\s+(?=và\s)'));
  return parts.length >= 3 ? parts : [t];
}

class GestureScreen extends StatefulWidget {
  final String? initial;
  const GestureScreen({super.key, this.initial});
  @override
  State<GestureScreen> createState() => _GestureScreenState();
}

class _GestureScreenState extends State<GestureScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  String? _id;
  int _beat = 0;
  int _from = 0;
  bool _playing = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  KxGesture? _gesture(List<KxGesture> all) {
    _id ??= widget.initial ?? (all.isEmpty ? null : all.first.id);
    for (final g in all) {
      if (g.id == _id) return g;
    }
    return all.isEmpty ? null : all.first;
  }

  int _beatCount(KxGesture g) => g.cues.length;

  void _goBeat(KxGesture g, int b, {bool speak = true}) {
    final n = _beatCount(g);
    if (n == 0) return;
    setState(() {
      _from = _beat;
      _beat = b.clamp(0, n - 1);
    });
    if (motionOff(context)) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
    if (speak && AppState.i.group.readAloudEverywhere) {
      final words = _words(g);
      final say = g.id == 'cross' && _beat < words.length ? words[_beat] : g.cues[_beat];
      Speech.i.speak(say);
    }
  }

  List<String> _words(KxGesture g) {
    if (g.id != 'cross') return const [];
    final p = Content.i.prayer(g.prayerId ?? 'dau_thanh_gia');
    return p == null ? const [] : crossBeats(p.text);
  }

  void _play(KxGesture g) {
    _timer?.cancel();
    if (_playing) {
      setState(() => _playing = false);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _playing = true;
      _beat = 0;
      _from = 0;
    });
    _goBeat(g, 0);
    var b = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 1700), (tm) {
      if (!mounted) return tm.cancel();
      b++;
      if (b >= _beatCount(g)) {
        tm.cancel();
        setState(() => _playing = false);
        return;
      }
      _goBeat(g, b);
    });
  }

  void _select(KxGesture g) {
    _timer?.cancel();
    setState(() {
      _id = g.id;
      _beat = 0;
      _from = 0;
      _playing = false;
    });
    _c.value = 0;
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final all = KidsExtras.data.gestures;
        final g = _gesture(all);
        final age = AppState.i.group;
        final t = Theme.of(context).textTheme;
        if (g == null) {
          return const AppPage(title: 'Cử điệu', children: [EmptyHint(emoji: '✍️', text: 'Nội dung đang được soạn.')]);
        }
        final words = _words(g);
        final prayer = g.prayerId == null ? null : Content.i.prayer(g.prayerId!);
        return AppPage(
          title: age == AgeGroup.monDe ? 'Cử chỉ cầu nguyện' : 'Cử điệu cầu nguyện',
          bottom: Row(children: [
            Expanded(
              child: BigButton(_playing ? 'Dừng' : 'Làm mẫu',
                  key: const ValueKey('gesture-play'), emoji: _playing ? '⏹️' : '▶️', onPressed: () => _play(g)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BigButton(age == AgeGroup.monDe ? 'Đã làm được' : 'Con làm đúng rồi',
                  key: const ValueKey('gesture-ok'), emoji: '👍', outlined: true, onPressed: () {
                kxMarkPracticed('gesture');
                AppState.i.celebrate(g.emoji, age == AgeGroup.monDe ? 'Tốt lắm.' : 'Con làm đúng rồi!',
                    age == AgeGroup.monDe ? null : 'Bố mẹ đã xem con làm ${g.title.toLowerCase()}.');
              }),
            ),
          ]),
          children: [
            SizedBox(
              height: 56,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final x in all)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: ValueKey('gesture-${x.id}'),
                      avatar: Text(x.emoji),
                      label: Text(x.title),
                      selected: x.id == g.id,
                      onSelected: (_) => _select(x),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            AspectRatio(
              aspectRatio: 1.25,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpace.radius),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: Theme.of(context).brightness == Brightness.dark
                        ? [const Color(0xFF2E2745), const Color(0xFF1C1828)]
                        : [const Color(0xFFEAF4FF), const Color(0xFFFFF4E0)],
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _c,
                        builder: (context, _) => CustomPaint(
                          painter: GestureFigurePainter(
                            gesture: g.id,
                            from: _from,
                            beat: _beat,
                            t: Curves.easeInOutCubic.transform(_c.value),
                            body: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: AnimatedSwitcher(
                      duration: kxDur(context, const Duration(milliseconds: 300)),
                      child: Container(
                        key: ValueKey('cue$_beat${g.id}'),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          g.id == 'cross' && _beat < words.length ? '«${words[_beat]}» — ${g.cues[_beat]}' : g.cues[_beat],
                          textAlign: TextAlign.center,
                          style: t.titleSmall?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ).animate().fadeIn(duration: kxDur(context, 400.ms)).scale(begin: const Offset(.96, .96)),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
              for (var i = 0; i < g.cues.length; i++)
                ChoiceChip(
                  key: ValueKey('beat-$i'),
                  label: Text('Nhịp ${i + 1}'),
                  selected: i == _beat,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) {
                    _timer?.cancel();
                    setState(() => _playing = false);
                    _goBeat(g, i);
                  },
                ),
            ]),
            const SizedBox(height: 10),
            KxGuide(age == AgeGroup.monDe ? '' : g.text),
            if (age == AgeGroup.monDe) KxPanel(child: Text(g.text, style: t.bodyLarge)),
            if (prayer != null) ...[
              const SizedBox(height: 10),
              KxQuote(prayer.text, source: '${prayer.title} — thủ bản cấp I', big: true),
            ],
            if (g.qaId != null && kxQa(g.qaId) != null) ...[const SizedBox(height: 10), KxQaCard(kxQa(g.qaId)!)],
            if (g.quote != null) ...[const SizedBox(height: 10), KxQuote(g.quote!, source: g.quoteSource)],
            if (g.note != null) ...[
              const SizedBox(height: 10),
              Text('ℹ️ ${g.note}', style: t.bodySmall?.copyWith(color: kxInkSoft(context))),
            ],
            const SizedBox(height: 10),
            const Center(child: DraftTag(compact: true)),
          ],
        );
      });
}

// ───────────────────────────── Hình người nhìn từ phía sau ─────────────────────────────

/// Toạ độ khớp trong hộp 100×100 (x sang phải màn hình = bên PHẢI của nhân vật vì nhân vật quay lưng).
class _Pose {
  final Offset lHand, lElbow, rHand, rElbow, lKnee, lFoot, rKnee, rFoot;
  final double drop;
  final double bow;
  const _Pose({
    required this.lHand,
    required this.lElbow,
    required this.rHand,
    required this.rElbow,
    this.lKnee = const Offset(45, 79),
    this.lFoot = const Offset(45, 95),
    this.rKnee = const Offset(55, 79),
    this.rFoot = const Offset(55, 95),
    this.drop = 0,
    this.bow = 0,
  });

  static _Pose lerp(_Pose a, _Pose b, double t) => _Pose(
        lHand: Offset.lerp(a.lHand, b.lHand, t)!,
        lElbow: Offset.lerp(a.lElbow, b.lElbow, t)!,
        rHand: Offset.lerp(a.rHand, b.rHand, t)!,
        rElbow: Offset.lerp(a.rElbow, b.rElbow, t)!,
        lKnee: Offset.lerp(a.lKnee, b.lKnee, t)!,
        lFoot: Offset.lerp(a.lFoot, b.lFoot, t)!,
        rKnee: Offset.lerp(a.rKnee, b.rKnee, t)!,
        rFoot: Offset.lerp(a.rFoot, b.rFoot, t)!,
        drop: a.drop + (b.drop - a.drop) * t,
        bow: a.bow + (b.bow - a.bow) * t,
      );
}

const _neutral = _Pose(lHand: Offset(34, 60), lElbow: Offset(35, 48), rHand: Offset(66, 60), rElbow: Offset(65, 48));
const _folded = _Pose(lHand: Offset(48.5, 43), lElbow: Offset(39, 50), rHand: Offset(51.5, 43), rElbow: Offset(61, 50));
const _forehead = _Pose(lHand: Offset(34, 60), lElbow: Offset(35, 48), rHand: Offset(52, 16), rElbow: Offset(65, 32));
const _chest = _Pose(lHand: Offset(34, 60), lElbow: Offset(35, 48), rHand: Offset(50, 44), rElbow: Offset(64, 50));
const _lShoulder = _Pose(lHand: Offset(34, 60), lElbow: Offset(35, 48), rHand: Offset(40, 35), rElbow: Offset(58, 46));
const _rShoulder = _Pose(lHand: Offset(34, 60), lElbow: Offset(35, 48), rHand: Offset(60, 35), rElbow: Offset(69, 45));
const _kneelDown = _Pose(
  lHand: Offset(48.5, 51),
  lElbow: Offset(39, 58),
  rHand: Offset(51.5, 51),
  rElbow: Offset(61, 58),
  lKnee: Offset(43, 80),
  lFoot: Offset(43, 95),
  rKnee: Offset(57, 95),
  rFoot: Offset(66, 96),
  drop: 9,
);
const _handsLow = _Pose(lHand: Offset(46, 58), lElbow: Offset(37, 52), rHand: Offset(54, 58), rElbow: Offset(63, 52));
const _bowed = _Pose(lHand: Offset(48.5, 45), lElbow: Offset(39, 52), rHand: Offset(51.5, 45), rElbow: Offset(61, 52), bow: 1);

/// Tư thế đích của từng nhịp.
_Pose _poseFor(String gesture, int beat) => switch (gesture) {
      'cross' => switch (beat) { 0 => _forehead, 1 => _chest, 2 => _rShoulder, _ => _folded },
      'genuflect' => switch (beat) { 0 => _folded, 1 => _kneelDown, _ => _folded },
      'hands' => switch (beat) { 0 => _handsLow, 1 => _folded, _ => _bowed },
      'bow' => switch (beat) { 0 => _folded, 1 => _bowed, _ => _folded },
      _ => _neutral,
    };

class GestureFigurePainter extends CustomPainter {
  final String gesture;
  final int from;
  final int beat;
  final double t;
  final Color body;
  GestureFigurePainter({required this.gesture, required this.from, required this.beat, required this.t, required this.body});

  _Pose _pose() {
    final start = from == beat ? (beat == 0 ? (gesture == 'cross' ? _neutral : _folded) : _poseFor(gesture, beat - 1)) : _poseFor(gesture, from);
    if (gesture == 'cross' && beat == 2) {
      // Vai trái rồi vai phải trong cùng một nhịp.
      return t < .5 ? _Pose.lerp(start, _lShoulder, t * 2) : _Pose.lerp(_lShoulder, _rShoulder, (t - .5) * 2);
    }
    return _Pose.lerp(start, _poseFor(gesture, beat), t);
  }

  @override
  void paint(Canvas canvas, Size s) {
    final side = min(s.width, s.height * 1.05);
    final u = side / 100;
    final ox = (s.width - side) / 2;
    Offset p(Offset o) => Offset(ox + o.dx * u, o.dy * u * .98);
    final pose = _pose();
    final d = pose.drop;
    // Bóng sàn.
    canvas.drawOval(Rect.fromCenter(center: p(const Offset(50, 96)), width: 34 * u, height: 5 * u), Paint()..color = Colors.black.withValues(alpha: .08));
    // Nhà Tạm nhỏ phía xa khi bái gối.
    if (gesture == 'genuflect') {
      final r = Rect.fromCenter(center: p(const Offset(84, 30)), width: 10 * u, height: 12 * u);
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(2 * u)), Paint()..color = AppColors.gold);
      canvas.drawCircle(p(const Offset(84, 18)), 2 * u, Paint()..color = const Color(0xFFD64545));
    }
    final skin = const Color(0xFFF6D2B4);
    final legP = Paint()
      ..color = const Color(0xFF4A5A7A)
      ..strokeWidth = 6 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final hipL = Offset(45, 62 + d), hipR = Offset(55, 62 + d);
    canvas.drawPath(Path()..moveTo(p(hipL).dx, p(hipL).dy)..lineTo(p(pose.lKnee).dx, p(pose.lKnee).dy)..lineTo(p(pose.lFoot).dx, p(pose.lFoot).dy), legP);
    canvas.drawPath(Path()..moveTo(p(hipR).dx, p(hipR).dy)..lineTo(p(pose.rKnee).dx, p(pose.rKnee).dy)..lineTo(p(pose.rFoot).dx, p(pose.rFoot).dy), legP);
    // Thân áo (nhìn từ sau).
    final sy = 34 + d + pose.bow * 3;
    final torso = Path()
      ..moveTo(p(Offset(37, sy)).dx, p(Offset(37, sy)).dy)
      ..lineTo(p(Offset(63, sy)).dx, p(Offset(63, sy)).dy)
      ..lineTo(p(Offset(60, 64 + d)).dx, p(Offset(60, 64 + d)).dy)
      ..lineTo(p(Offset(40, 64 + d)).dx, p(Offset(40, 64 + d)).dy)
      ..close();
    canvas.drawPath(torso, Paint()..color = body);
    // Đường dấu thánh giá mờ trên lưng — sáng dần theo nhịp.
    if (gesture == 'cross') {
      final glow = Paint()
        ..color = AppColors.gold.withValues(alpha: .85)
        ..strokeWidth = 2.6 * u
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.5 * u);
      final faint = Paint()
        ..color = Colors.white.withValues(alpha: .35)
        ..strokeWidth = 2 * u
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p(Offset(50, 12 + d)), p(Offset(50, 48 + d)), faint);
      canvas.drawLine(p(Offset(39, 37 + d)), p(Offset(61, 37 + d)), faint);
      final vert = beat == 0 ? 0.0 : (beat == 1 ? t : 1.0);
      if (vert > 0) canvas.drawLine(p(Offset(50, 12 + d)), p(Offset(50, 12 + d + 36 * vert)), glow);
      final hor = beat < 2 ? 0.0 : (beat == 2 ? max(0.0, (t - .5) * 2) : 1.0);
      if (hor > 0) canvas.drawLine(p(Offset(39, 37 + d)), p(Offset(39 + 22 * hor, 37 + d)), glow);
    }
    // Tay (vai cố định theo thân).
    final armP = Paint()
      ..color = body.withValues(alpha: .95)
      ..strokeWidth = 5.5 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    Offset dd(Offset o) => o.translate(0, d);
    final ls = Offset(38, sy + 2), rs = Offset(62, sy + 2);
    canvas.drawPath(Path()..moveTo(p(ls).dx, p(ls).dy)..lineTo(p(dd(pose.lElbow)).dx, p(dd(pose.lElbow)).dy)..lineTo(p(dd(pose.lHand)).dx, p(dd(pose.lHand)).dy), armP);
    // Đầu (tóc — nhìn từ phía sau, không có mặt).
    final head = p(Offset(50, 22 + d + pose.bow * 6));
    canvas.drawCircle(head.translate(0, 9 * u), 4 * u, Paint()..color = skin); // cổ
    canvas.drawCircle(head, 11 * u * (1 - .06 * pose.bow), Paint()..color = const Color(0xFF3B2A22));
    canvas.drawCircle(head.translate(-10.5 * u, 1 * u), 2.4 * u, Paint()..color = skin); // tai
    canvas.drawCircle(head.translate(10.5 * u, 1 * u), 2.4 * u, Paint()..color = skin);
    // Tay phải vẽ sau cùng (đưa lên trán thì nằm trên đầu).
    canvas.drawPath(Path()..moveTo(p(rs).dx, p(rs).dy)..lineTo(p(dd(pose.rElbow)).dx, p(dd(pose.rElbow)).dy)..lineTo(p(dd(pose.rHand)).dx, p(dd(pose.rHand)).dy), armP);
    for (final h in [pose.lHand, pose.rHand]) {
      canvas.drawCircle(p(dd(h)), 3.2 * u, Paint()..color = skin);
    }
    // Nhãn tay phải / trái để trẻ khỏi nhầm.
    final tpR = TextPainter(text: TextSpan(text: 'phải', style: TextStyle(fontSize: 4 * u, color: const Color(0xFF6B6480), fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr)..layout();
    tpR.paint(canvas, p(const Offset(72, 66)));
    final tpL = TextPainter(text: TextSpan(text: 'trái', style: TextStyle(fontSize: 4 * u, color: const Color(0xFF6B6480), fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr)..layout();
    tpL.paint(canvas, p(const Offset(21, 66)));
  }

  @override
  bool shouldRepaint(GestureFigurePainter old) =>
      old.gesture != gesture || old.beat != beat || old.from != from || old.t != t || old.body != body;
}
