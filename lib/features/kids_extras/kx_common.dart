// Khối dùng chung cho module "Chuẩn bị bí tích & tính năng trẻ em" (lib/features/kids_extras).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../explore/common/explore_common.dart';
import 'kx_data.dart';
import 'qa_picture.dart';

export '../explore/common/explore_common.dart'
    show motionOff, byGroup, foldVi, Floaty, FeatureBanner, StepDots, FitTile, extraIds, extraAddId, PathDrawPainter, colorFor;

/// Thời lượng hoạt cảnh (gần 0 khi người dùng tắt chuyển động).
Duration kxDur(BuildContext context, Duration d) => motionOff(context) ? const Duration(milliseconds: 1) : d;

bool get kxSheep => AppState.i.group == AgeGroup.chienCon;
bool get kxTeen => AppState.i.group == AgeGroup.monDe;

Color kxInkSoft(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? Colors.white70 : AppColors.inkSoft;

/// Nhãn "bản nháp" cho mọi câu tự soạn.
class DraftTag extends StatelessWidget {
  final bool compact;
  const DraftTag({super.key, this.compact = false});
  @override
  Widget build(BuildContext context) {
    final text = compact ? '✍️ Bản nháp' : '✍️ ${KidsExtras.data.status}';
    return Semantics(
      label: KidsExtras.data.status,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.gold.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.gold.withValues(alpha: .4)),
        ),
        child: Text(text, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// Nhãn nguồn cho câu nguyên văn.
class SourceTag extends StatelessWidget {
  final String source;
  const SourceTag(this.source, {super.key});
  @override
  Widget build(BuildContext context) => Text('📗 Nguyên văn · $source',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: kxInkSoft(context), fontStyle: FontStyle.italic));
}

/// Chữ + nút loa (🐑 luôn có loa; hồ sơ khác khi [speak] = true).
class KxSpeakText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final bool speak;
  final TextAlign align;
  const KxSpeakText(this.text, {super.key, this.style, this.speak = false, this.align = TextAlign.start});
  @override
  Widget build(BuildContext context) {
    final t = Text(text, style: style ?? Theme.of(context).textTheme.bodyLarge, textAlign: align);
    if (!speak && !AppState.i.group.readAloudEverywhere) return t;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: t),
      const SizedBox(width: 6),
      SpeakButton(text, size: 44),
    ]);
  }
}

/// Khung trích nguyên văn (giáo án, kinh, hỏi–đáp) có nguồn + nút đọc.
class KxQuote extends StatelessWidget {
  final String text;
  final String source;
  final Color? color;
  final bool big;
  const KxQuote(this.text, {super.key, required this.source, this.color, this.big = false});
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.tertiary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: dark ? Color.lerp(const Color(0xFF221D30), c, .18) : Color.lerp(AppColors.cream, c, .08),
        borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        border: Border(left: BorderSide(color: c, width: 4)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text,
                style: (big ? Theme.of(context).textTheme.titleMedium : Theme.of(context).textTheme.bodyLarge)
                    ?.copyWith(height: 1.45)),
            const SizedBox(height: 6),
            SourceTag(source),
          ]),
        ),
        SpeakButton(text, size: 44),
      ]),
    );
  }
}

/// Hỏi–đáp nguyên văn của thủ bản (kèm hình #74).
class KxQaCard extends StatelessWidget {
  final QA qa;
  final Color? color;
  const KxQaCard(this.qa, {super.key, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final t = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: dark ? Color.lerp(const Color(0xFF221D30), c, .14) : Color.lerp(Colors.white, c, .06),
        borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        border: Border.all(color: c.withValues(alpha: .25)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 2, right: 10),
          child: Text(qaPicture(qa), style: const TextStyle(fontSize: 26)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('H. ${qa.q}', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('T. ${qa.a}', style: t.bodyMedium),
            if (qa.ref.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(qa.ref, style: t.labelSmall?.copyWith(color: kxInkSoft(context))),
            ],
          ]),
        ),
        SpeakButton('${qa.q} ${qa.a}', size: 44),
      ]),
    );
  }
}

/// Thiên Thần Nhỏ nói (🐑🕊️) hoặc khung chữ tối giản (🔥 — không có nhân vật).
class KxGuide extends StatelessWidget {
  final String text;
  const KxGuide(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    if (AppState.i.group.showMascot) return AngelSays(text, mascotSize: kxSheep ? 76 : 64);
    return KxPanel(child: Text(text, style: Theme.of(context).textTheme.bodyLarge));
  }
}

/// Khung mềm có màu nhạt.
class KxPanel extends StatelessWidget {
  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  const KxPanel({super.key, required this.child, this.color, this.padding = const EdgeInsets.all(14)});
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: dark ? Color.lerp(const Color(0xFF221D30), c, .16) : Color.lerp(Colors.white, c, .09),
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(color: c.withValues(alpha: .22)),
      ),
      child: child,
    );
  }
}

/// Chờ kids_extras.json nạp xong rồi mới dựng nội dung.
class KxLoader extends StatelessWidget {
  final WidgetBuilder builder;
  const KxLoader({super.key, required this.builder});
  @override
  Widget build(BuildContext context) {
    if (KidsExtras.loaded) return builder(context);
    return FutureBuilder<void>(
      future: KidsExtras.load(),
      builder: (context, snap) => snap.connectionState == ConnectionState.done
          ? builder(context)
          : const Scaffold(body: Center(child: Text('🕊️', style: TextStyle(fontSize: 48)))),
    );
  }
}

QA? kxQa(String? id) => id == null ? null : Content.i.qa(id);

/// Ngày đầu tuần (thứ Hai) của hôm nay — khoá cho "mỗi tuần một nhiệm vụ".
String kxWeekKey() => ymd(AppState.i.weekStart(AppState.i.today));

// ───────────────────────────── Đi từng bước ─────────────────────────────

class KxStep {
  final String emoji;
  final String title;
  final WidgetBuilder builder;

  /// null = luôn cho đi tiếp.
  final bool Function()? canNext;
  final String? nextLabel;
  const KxStep({required this.emoji, required this.title, required this.builder, this.canNext, this.nextLabel});
}

/// Khung "đi từng bước" dùng cho tập xưng tội, tập rước lễ…: chấm tiến độ, cảnh minh hoạ phía trên,
/// nội dung trượt ngang, nút chính ở dưới (56dp).
class KxStepper extends StatefulWidget {
  final String title;
  final List<KxStep> steps;

  /// Cảnh minh hoạ theo bước (có thể null).
  final Widget Function(BuildContext context, int index)? scene;
  final VoidCallback onFinish;
  final String finishLabel;
  final ValueChanged<int>? onStep;
  final Color? color;
  const KxStepper({
    super.key,
    required this.title,
    required this.steps,
    required this.onFinish,
    this.scene,
    this.finishLabel = 'Xong',
    this.onStep,
    this.color,
  });
  @override
  State<KxStepper> createState() => KxStepperState();
}

class KxStepperState extends State<KxStepper> {
  int _i = 0;
  bool _forward = true;
  int get index => _i;

  void go(int to) {
    if (to < 0 || to >= widget.steps.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _forward = to > _i;
      _i = to;
    });
    widget.onStep?.call(to);
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.steps;
    final step = steps[_i.clamp(0, steps.length - 1)];
    final last = _i >= steps.length - 1;
    final can = step.canNext?.call() ?? true;
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: LayoutBuilder(builder: (context, box) {
              final sceneH = (box.maxHeight * .27).clamp(120.0, 210.0);
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Row(children: [
                    Expanded(child: StepDots(count: steps.length, index: _i, color: color)),
                    const SizedBox(width: 8),
                    Text('${_i + 1}/${steps.length}', style: t.labelLarge),
                  ]),
                ),
                if (widget.scene != null)
                  SizedBox(
                    height: sceneH,
                    width: double.infinity,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppSpace.radius),
                        child: widget.scene!(context, _i),
                      ),
                    ),
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: kxDur(context, const Duration(milliseconds: 380)),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: Offset(_forward ? .18 : -.18, 0), end: Offset.zero).animate(a),
                        child: child,
                      ),
                    ),
                    child: ListView(
                      key: ValueKey('kxstep$_i'),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      children: [
                        Row(children: [
                          Text(step.emoji, style: const TextStyle(fontSize: 28))
                              .animate(key: ValueKey('e$_i'))
                              .scale(begin: const Offset(.4, .4), duration: kxDur(context, 420.ms), curve: Curves.elasticOut),
                          const SizedBox(width: 10),
                          Expanded(child: Text(step.title, style: t.titleLarge)),
                        ]),
                        const SizedBox(height: 10),
                        step.builder(context),
                      ],
                    ),
                  ),
                ),
              ]);
            }),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            if (_i > 0) ...[
              SizedBox(
                width: 64,
                height: AppSpace.button,
                child: OutlinedButton(
                  key: const ValueKey('kx-back'),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(56, AppSpace.button)),
                  onPressed: () => go(_i - 1),
                  child: const Icon(Icons.arrow_back_rounded, semanticLabel: 'Quay lại'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: BigButton(
                last ? widget.finishLabel : (step.nextLabel ?? 'Tiếp'),
                key: const ValueKey('kx-next'),
                emoji: last ? '🎉' : '👉',
                onPressed: !can ? null : (last ? widget.onFinish : () => go(_i + 1)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Bàn tay 5 ngón (tập xưng tội theo 5 ngón — GA 31c; mẹo ngón tay #73). Ngón [active] (0..4) sáng lên.
class FiveFingerHand extends StatefulWidget {
  final int active;
  final Color color;
  const FiveFingerHand({super.key, required this.active, required this.color});
  @override
  State<FiveFingerHand> createState() => _FiveFingerHandState();
}

class _FiveFingerHandState extends State<FiveFingerHand> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _c.value = .5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            painter: _HandPainter(widget.active, _c.value, widget.color, Theme.of(context).brightness == Brightness.dark),
            child: const SizedBox.expand(),
          ),
        ),
      );
}

class _HandPainter extends CustomPainter {
  final int active;
  final double t;
  final Color color;
  final bool dark;
  _HandPainter(this.active, this.t, this.color, this.dark);

  @override
  void paint(Canvas canvas, Size s) {
    final u = s.height / 100;
    final cx = s.width / 2;
    final skin = dark ? const Color(0xFFE8C2A0) : const Color(0xFFF6D2B4);
    final line = const Color(0xFFB98563);
    final palm = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, 72 * u), width: 46 * u, height: 40 * u), Radius.circular(14 * u));
    // Ngón: (dx, đáy y, chiều dài, góc)
    final fingers = [
      (-30.0, 74.0, 24.0, -0.95), // cái
      (-15.0, 54.0, 34.0, -0.12),
      (0.0, 52.0, 38.0, 0.0),
      (14.0, 54.0, 34.0, 0.1),
      (25.0, 58.0, 26.0, 0.25), // út
    ];
    for (var i = 0; i < 5; i++) {
      final (dx, by, len, ang) = fingers[i];
      final on = i == active;
      canvas.save();
      canvas.translate(cx + dx * u, by * u);
      canvas.rotate(ang);
      final lift = on ? (4 + 3 * t) * u : 0.0;
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(-5.5 * u, -len * u - lift, 11 * u, len * u + 6 * u), Radius.circular(6 * u));
      if (on) {
        canvas.drawRRect(
            r.inflate(3 * u + 2 * t * u),
            Paint()
              ..color = color.withValues(alpha: .35 + .25 * t)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * u));
      }
      canvas.drawRRect(r, Paint()..color = on ? Color.lerp(skin, color, .35)! : skin);
      canvas.drawRRect(r, Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * u);
      // số thứ tự trên đầu ngón
      final tp = TextPainter(
        text: TextSpan(text: '${i + 1}', style: TextStyle(fontSize: 7 * u, fontWeight: FontWeight.w900, color: on ? Colors.white : line)),
        textDirection: TextDirection.ltr,
      )..layout();
      if (on) canvas.drawCircle(Offset(0, -len * u - lift + 6 * u), 5 * u, Paint()..color = color);
      tp.paint(canvas, Offset(-tp.width / 2, -len * u - lift + 6 * u - tp.height / 2));
      canvas.restore();
    }
    canvas.drawRRect(palm, Paint()..color = skin);
    canvas.drawRRect(palm, Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * u);
  }

  @override
  bool shouldRepaint(_HandPainter old) => old.active != active || old.t != t || old.color != color;
}

/// Ô lối vào nhỏ gọn cho lưới (dùng FitTile — chữ to không tràn).
Widget kxTile(String key, String emoji, String title, String? subtitle, Color color, VoidCallback onTap, {String? badge}) =>
    FitTile(
      key: ValueKey(key),
      emoji: emoji,
      title: title,
      subtitle: AppState.i.group == AgeGroup.chienCon ? null : subtitle,
      color: color,
      badge: badge,
      onTap: onTap,
    );

/// Bật/tắt một id trong tập `progress.extra[key]`.
void kxToggleId(String key, String id) {
  final s = extraIds(key);
  if (!s.remove(id)) s.add(id);
  AppState.i.extraSet(key, s.toList());
}

/// Đánh dấu "đã tập" một hoạt động (chỉ lưu ngày, KHÔNG lưu nội dung).
void kxMarkPracticed(String kind) => AppState.i.extraSet('kx_done_$kind', ymd(AppState.i.today));
bool kxPracticed(String kind) => AppState.i.extraGet<String>('kx_done_$kind') != null;
