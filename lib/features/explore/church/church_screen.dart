import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../core/liturgy.dart';
import '../../../core/models.dart';
import '../../../ui/anim/effects.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../common/explore_common.dart';
import 'church_painter.dart';

const churchSeenKey = 'churchSeen';

/// #61 Khám phá nhà thờ: hình nội thất vẽ bằng code + điểm nóng nhấp nháy + bảng giải thích.
class ChurchScreen extends StatefulWidget {
  const ChurchScreen({super.key});
  @override
  State<ChurchScreen> createState() => _ChurchScreenState();
}

class _ChurchScreenState extends State<ChurchScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 6));
  ChurchSpot? _selected;
  late Set<String> _seen = extraIds(churchSeenKey);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _t.stop();
      _t.value = .3;
    } else if (!_t.isAnimating) {
      _t.repeat();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _tap(ChurchSpot s) {
    HapticFeedback.selectionClick();
    final spots = Content.i.explore.churchSpots;
    setState(() => _selected = _selected?.id == s.id ? null : s);
    if (extraAddId(churchSeenKey, s.id)) {
      _seen = extraIds(churchSeenKey);
      if (spots.isNotEmpty && spots.every((x) => _seen.contains(x.id))) {
        AppState.i.celebrate('⛪', byGroup('Con đã khám phá cả nhà thờ!', 'Khám phá trọn nhà thờ!', 'Đã khám phá hết'),
            '${spots.length}/${spots.length} điểm');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final spots = Content.i.explore.churchSpots;
    final pos = layoutChurchSpots(spots);
    final lit = Liturgy.of(AppState.i.today);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final seenCount = spots.where((s) => _seen.contains(s.id)).length;
    final mq = MediaQuery.sizeOf(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Khám phá nhà thờ')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(children: [
                  Expanded(child: _LitChip(day: lit)),
                  if (spots.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    _SeenCounter(seen: seenCount, total: spots.length),
                  ],
                ]),
              ),
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  final w = min(box.maxWidth - 32, box.maxHeight * 3 / 4);
                  final h = w * 4 / 3;
                  return Center(
                    child: SizedBox(
                      width: w,
                      height: h,
                      child: Stack(clipBehavior: Clip.none, children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: _t,
                                builder: (_, __) => CustomPaint(
                                  painter: ChurchPainter(t: _t.value, litColor: lit.color.color, dark: dark),
                                ),
                              ),
                            ),
                          ),
                        ),
                        for (var i = 0; i < spots.length; i++)
                          Positioned(
                            left: pos[spots[i].id]!.dx * w - 24,
                            top: pos[spots[i].id]!.dy * h - 24,
                            child: _Hotspot(
                              key: ValueKey('spot-${spots[i].id}'),
                              spot: spots[i],
                              seen: _seen.contains(spots[i].id),
                              selected: _selected?.id == spots[i].id,
                              delayMs: i * 90,
                              onTap: () => _tap(spots[i]),
                            ),
                          ),
                      ]),
                    ).animate().fadeIn(duration: 500.ms).scale(begin: const Offset(.96, .96), curve: Curves.easeOutCubic),
                  );
                }),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: mq.height * .4),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                            position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(a), child: child),
                      ),
                      child: spots.isEmpty
                          ? const ComingSoon(
                              key: ValueKey('empty'),
                              emoji: '⛪',
                              compact: true,
                              title: 'Các điểm khám phá đang được soạn',
                            )
                          : _selected == null
                              ? _Hint(key: const ValueKey('hint'), seen: seenCount, total: spots.length)
                              : _SpotPanel(
                                  key: ValueKey('panel-${_selected!.id}'),
                                  spot: _selected!,
                                  onClose: () => setState(() => _selected = null),
                                ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  final int seen;
  final int total;
  const _Hint({super.key, required this.seen, required this.total});
  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final text = seen >= total
        ? byGroup(
            'Con giỏi quá! Chúa Nhật này con tìm các chỗ ấy trong nhà thờ thật nhé.',
            'Đã khám phá hết! Chúa Nhật này con thử tìm từng chỗ trong nhà thờ giáo xứ nhé.',
            'Bạn đã xem hết các điểm. Lần tới đi lễ, hãy để ý từng nơi này.')
        : byGroup('Con chạm vào chấm sáng để xem nhé!', 'Chạm vào các chấm sáng để khám phá nhà thờ.',
            'Chạm vào một điểm để xem giải thích.');
    return Row(children: [
      if (g.showMascot) const AngelMascot(size: 56) else const Text('👆', style: TextStyle(fontSize: 26)),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
      if (g.readAloudEverywhere) SpeakButton(text),
    ]);
  }
}

class _SpotPanel extends StatelessWidget {
  final ChurchSpot spot;
  final VoidCallback onClose;
  const _SpotPanel({super.key, required this.spot, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final showMore = g != AgeGroup.chienCon && spot.more.trim().isNotEmpty;
    final speech = showMore ? '${spot.name}. ${spot.short} ${spot.more}' : '${spot.name}. ${spot.short}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF221D30) : Colors.white,
        borderRadius: BorderRadius.circular(AppSpace.radius),
        boxShadow:
            dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(spot.emoji, style: const TextStyle(fontSize: 34))
                .animate()
                .scale(begin: const Offset(.3, .3), duration: 450.ms, curve: Curves.elasticOut),
            const SizedBox(width: 10),
            Expanded(child: Text(spot.name, style: Theme.of(context).textTheme.titleLarge)),
            SpeakButton(speech),
            IconButton(tooltip: 'Đóng', onPressed: onClose, icon: const Icon(Icons.close_rounded)),
          ]),
          const SizedBox(height: 6),
          Text(spot.short,
              style: g == AgeGroup.chienCon
                  ? Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.4)
                  : Theme.of(context).textTheme.bodyLarge),
          if (showMore) ...[
            const SizedBox(height: 8),
            Text(spot.more, style: Theme.of(context).textTheme.bodyMedium),
          ],
          if (g != AgeGroup.monDe) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.tertiary.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                const Text('🔎', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Chúa Nhật này ${g.you} tìm chỗ này trong nhà thờ thật nhé!',
                      style: Theme.of(context).textTheme.bodyMedium),
                ),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Điểm nóng: vòng sáng lan toả lặp lại, đổi sang dấu ✓ khi đã xem.
class _Hotspot extends StatefulWidget {
  final ChurchSpot spot;
  final bool seen;
  final bool selected;
  final int delayMs;
  final VoidCallback onTap;
  const _Hotspot(
      {super.key, required this.spot, required this.seen, required this.selected, required this.delayMs, required this.onTap});
  @override
  State<_Hotspot> createState() => _HotspotState();
}

class _HotspotState extends State<_Hotspot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _c.stop();
      _c.value = .5;
    } else if (!_c.isAnimating) {
      _c.value = (widget.delayMs % 1600) / 1600;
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
    final gold = const Color(0xFFFFC94D);
    final ring = widget.seen ? AppColors.leaf : gold;
    return Semantics(
      button: true,
      label: widget.spot.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final v = _c.value;
              final pulse = widget.seen ? .5 : 1.0;
              return Stack(alignment: Alignment.center, children: [
                Transform.scale(
                  scale: 1 + v * .9 * pulse,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: ring.withValues(alpha: (1 - v) * .9), width: 3),
                    ),
                  ),
                ),
                AnimatedScale(
                  scale: widget.selected ? 1.25 : 1,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: .92),
                      border: Border.all(color: widget.selected ? Theme.of(context).colorScheme.primary : ring, width: 2.5),
                      boxShadow: [BoxShadow(color: ring.withValues(alpha: .55), blurRadius: 10 + 6 * sin(v * pi))],
                    ),
                    child: Text(widget.spot.emoji, style: const TextStyle(fontSize: 16)),
                  ),
                ),
                if (widget.seen)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(color: AppColors.leaf, shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, size: 12, color: Colors.white),
                    ),
                  ),
              ]);
            },
          ),
        ),
      ),
    );
  }
}

class _SeenCounter extends StatelessWidget {
  final int seen;
  final int total;
  const _SeenCounter({required this.seen, required this.total});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      ProgressRing(
        value: total == 0 ? 0 : seen / total,
        size: 44,
        stroke: 5,
        color: AppColors.leaf,
        center: Text('$seen', style: Theme.of(context).textTheme.titleMedium),
      ),
      const SizedBox(width: 6),
      Text('/$total\nđã xem', style: Theme.of(context).textTheme.labelSmall),
    ]);
  }
}

/// "Màu áo lễ hôm nay" — áo lễ vẽ bằng code đung đưa, chạm để xem ý nghĩa các màu.
class _LitChip extends StatefulWidget {
  final LiturgicalDay day;
  const _LitChip({required this.day});
  @override
  State<_LitChip> createState() => _LitChipState();
}

class _LitChipState extends State<_LitChip> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _info() {
    final rows = const [
      (LitColor.green, 'Mùa Thường Niên — lớn lên trong đức tin, như cây xanh.'),
      (LitColor.purple, 'Mùa Vọng, Mùa Chay — chờ đợi, sám hối, dọn lòng.'),
      (LitColor.white, 'Giáng Sinh, Phục Sinh, lễ Chúa, lễ Đức Mẹ — vui mừng.'),
      (LitColor.red, 'Lễ Chúa Thánh Thần, các thánh tử đạo — lửa yêu mến.'),
      (LitColor.rose, 'Chúa Nhật III Mùa Vọng, IV Mùa Chay — niềm vui sắp đến.'),
    ];
    showAppSheet(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Màu áo lễ', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Mỗi mùa phụng vụ có một màu riêng. Hôm nay: ${widget.day.color.label} (${widget.day.season.label}).',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        ...staggered([
          for (final (c, text) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                SizedBox(width: 36, height: 40, child: CustomPaint(painter: VestmentPainter(c.color, 0))),
                const SizedBox(width: 12),
                Expanded(child: Text('${c.label}: $text', style: Theme.of(context).textTheme.bodyLarge)),
              ]),
            ),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.day.color;
    return Bouncy(
      onTap: _info,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: c.color.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.color.withValues(alpha: .35)),
        ),
        child: Row(children: [
          SizedBox(
            width: 30,
            height: 36,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => CustomPaint(painter: VestmentPainter(c.color, _c.value * 2 - 1)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('Màu áo lễ hôm nay: ${c.label}',
                  style: Theme.of(context).textTheme.labelLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(widget.day.season.label,
                  style: Theme.of(context).textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          const Icon(Icons.info_outline_rounded, size: 18),
        ]),
      ),
    );
  }
}
