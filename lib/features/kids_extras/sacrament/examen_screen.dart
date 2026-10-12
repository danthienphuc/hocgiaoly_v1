// Xét mình theo tuổi (#10) — chép NGUYÊN VĂN phụ trương "Bản xét mình" (giáo án cấp I, bài 31a).
// QUYỀN RIÊNG TƯ: lựa chọn chỉ nằm trong bộ nhớ của màn này; không lưu, không ghi log, không gửi đi đâu.
// Khi rời màn (hoặc bấm "Xoá & kết thúc") mọi lựa chọn bị xoá. App chỉ ghi "đã tập" (ngày), không ghi nội dung.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../ui/anim/effects.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../kx_common.dart';
import '../kx_data.dart';

class ExamenScreen extends StatefulWidget {
  const ExamenScreen({super.key});
  @override
  State<ExamenScreen> createState() => _ExamenScreenState();
}

class _ExamenScreenState extends State<ExamenScreen> {
  KxExamenSet? _set;

  /// Chỉ trong bộ nhớ — xoá khi rời màn.
  final Set<String> _picked = {};
  bool _done = false;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _picked.clear();
    _scroll.dispose();
    super.dispose();
  }

  void _toggle(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_picked.remove(key)) _picked.add(key);
    });
  }

  void _finish() {
    setState(() => _done = true);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _clearAndLeave() {
    _picked.clear();
    kxMarkPracticed('examen');
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final ex = KidsExtras.data.examen;
        final g = AppState.i.group;
        _set ??= ex.defaultFor(g);
        final set = _set;
        return PopScope(
          onPopInvokedWithResult: (_, __) => _picked.clear(),
          child: AppPage(
            title: 'Xét mình',
            controller: _scroll,
            bottom: set == null
                ? null
                : AnimatedSwitcher(
                    duration: kxDur(context, const Duration(milliseconds: 300)),
                    child: _done
                        ? BigButton('Xoá & kết thúc', key: const ValueKey('examen-clear'), emoji: '🧹', onPressed: _clearAndLeave)
                        : BigButton(
                            g == AgeGroup.monDe ? 'Xong — thưa với Chúa' : 'Xong rồi — mình thưa với Chúa',
                            key: const ValueKey('examen-done'),
                            emoji: '🙏',
                            onPressed: _finish,
                          ),
                  ),
            children: set == null
                ? const [EmptyHint(emoji: '✍️', text: 'Bản xét mình đang được soạn.')]
                : (_done ? _result(context, ex, set) : _list(context, ex, set)),
          ),
        );
      });

  List<Widget> _list(BuildContext context, KxExamen ex, KxExamenSet set) {
    final g = AppState.i.group;
    final t = Theme.of(context).textTheme;
    final kinhXetMinh = Content.i.prayer('kinh_xet_minh');
    return [
      KxPanel(
        key: const ValueKey('examen-privacy'),
        color: AppColors.leaf,
        child: Row(children: [
          const Text('🔒', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(child: Text(ex.privacy, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
        ]),
      ),
      const SizedBox(height: 12),
      KxGuide(byGroup('Mình cùng xin Chúa soi sáng, rồi chạm vào điều con nhớ ra nhé. Không ai xem đâu!',
          'Xin Chúa soi sáng trước, rồi chạm vào những điều con thấy mình chưa sống tốt.', '')),
      if (ex.intro.isNotEmpty) ...[
        const SizedBox(height: 10),
        KxQuote('«… ${ex.intro}»', source: ex.introSource),
      ],
      if (kinhXetMinh != null) ...[
        const SizedBox(height: 10),
        KxQuote(kinhXetMinh.text, source: kinhXetMinh.title, color: Theme.of(context).colorScheme.primary),
      ],
      const SizedBox(height: 14),
      Text(g == AgeGroup.monDe ? 'Chọn cách xét mình' : 'Con chọn cách xét mình', style: t.labelLarge),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 6, children: [
        for (final s in ex.sets)
          ChoiceChip(
            key: ValueKey('examen-set-${s.id}'),
            avatar: Text(s.emoji),
            label: Text(s.title),
            selected: s.id == set.id,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => setState(() => _set = s),
          ),
      ]),
      for (var si = 0; si < set.sections.length; si++) ...[
        SectionTitle(set.sections[si].title),
        if (set.sections[si].note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(set.sections[si].note, style: t.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
          ),
        ...staggered([
          for (var ii = 0; ii < set.sections[si].items.length; ii++)
            _ExamenItem(
              key: ValueKey('examen-item-${set.id}-$si-$ii'),
              text: set.sections[si].items[ii],
              picked: _picked.contains('${set.id}|$si|$ii'),
              onTap: () => _toggle('${set.id}|$si|$ii'),
            ),
        ], stepMs: 30),
      ],
      if (set.closing.isNotEmpty) ...[const SizedBox(height: 12), KxQuote(set.closing, source: set.source)],
      const SizedBox(height: 10),
      SourceTag(set.source),
      if (ex.note.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(ex.note, style: t.bodySmall?.copyWith(color: kxInkSoft(context))),
      ],
    ];
  }

  List<Widget> _result(BuildContext context, KxExamen ex, KxExamenSet set) {
    final g = AppState.i.group;
    final t = Theme.of(context).textTheme;
    final picked = <String>[
      for (var si = 0; si < set.sections.length; si++)
        for (var ii = 0; ii < set.sections[si].items.length; ii++)
          if (_picked.contains('${set.id}|$si|$ii')) set.sections[si].items[ii],
    ];
    final anNan = Content.i.prayer('kinh_an_nan_toi');
    final mercy = kxQa('cap1_b30_q8');
    return [
      const SizedBox(height: 8),
      Center(
        child: SizedBox(
          width: 140,
          height: 140,
          child: AnimatedAsset('dove',
              fallback: const Text('🕊️', style: TextStyle(fontSize: 80))
                  .animate(onPlay: (c) => motionOff(context) ? null : c.repeat(reverse: true))
                  .moveY(begin: -4, end: 4, duration: 1400.ms)),
        ),
      ),
      Text(
        picked.isEmpty
            ? (g == AgeGroup.monDe ? 'Bạn đã dành thời gian đứng trước mặt Chúa.' : 'Con đã ngồi yên trước mặt Chúa. Tốt lắm!')
            : (g == AgeGroup.monDe ? 'Bạn đã nhận ra ${picked.length} điều.' : 'Con đã nhớ ra ${picked.length} điều.'),
        textAlign: TextAlign.center,
        style: t.titleLarge,
      ).animate().fadeIn(duration: kxDur(context, 400.ms)),
      const SizedBox(height: 6),
      Text(
        g == AgeGroup.monDe
            ? 'Chúa luôn chờ đợi và sẵn lòng tha thứ. Danh sách dưới đây sẽ biến mất khi bạn rời màn này.'
            : 'Chúa thương con lắm. Danh sách này sẽ tự xoá khi con rời màn này.',
        textAlign: TextAlign.center,
        style: t.bodyMedium,
      ),
      if (picked.isNotEmpty) ...[
        SectionTitle(g == AgeGroup.chienCon ? 'Để con nhớ khi đi xưng tội' : 'Để nhớ khi đi xưng tội', emoji: '📝'),
        Text('Không lưu · không gửi đi đâu', style: t.labelSmall?.copyWith(color: kxInkSoft(context))),
        const SizedBox(height: 6),
        for (final p in picked)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('•  '),
              Expanded(child: Text(p, style: t.bodyMedium)),
            ]),
          ),
      ],
      if (anNan != null) ...[
        SectionTitle('Thưa với Chúa', emoji: '💗'),
        KxQuote(anNan.text, source: anNan.title, big: g == AgeGroup.chienCon),
      ],
      if (mercy != null) ...[const SizedBox(height: 12), KxQaCard(mercy, color: AppColors.gold)],
      const SizedBox(height: 12),
      if (ex.prayer.isNotEmpty) KxQuote(ex.prayer, source: ex.introSource, color: AppColors.grape),
      const SizedBox(height: 8),
    ];
  }
}

class _ExamenItem extends StatelessWidget {
  final String text;
  final bool picked;
  final VoidCallback onTap;
  const _ExamenItem({super.key, required this.text, required this.picked, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final sheep = AppState.i.group == AgeGroup.chienCon;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: picked,
        label: text,
        child: Bouncy(
          onTap: onTap,
          scale: .98,
          child: AnimatedContainer(
            duration: kxDur(context, const Duration(milliseconds: 220)),
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
            decoration: BoxDecoration(
              color: picked ? scheme.primaryContainer : scheme.surfaceContainerHighest.withValues(alpha: .45),
              borderRadius: BorderRadius.circular(AppSpace.radiusSm),
              border: Border.all(color: picked ? scheme.primary : Colors.transparent, width: 2),
            ),
            child: Row(children: [
              AnimatedScale(
                scale: picked ? 1.15 : 1,
                duration: kxDur(context, const Duration(milliseconds: 250)),
                curve: Curves.easeOutBack,
                child: Icon(picked ? Icons.check_circle_rounded : Icons.circle_outlined,
                    color: picked ? scheme.primary : scheme.outline, size: 26),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: (sheep ? t.bodyLarge : t.bodyMedium)?.copyWith(height: 1.35))),
              if (sheep) SpeakButton(text, size: 44),
            ]),
          ),
        ),
      ),
    );
  }
}
