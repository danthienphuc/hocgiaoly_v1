// Tập xưng tội bằng đóng vai — theo 5 ngón tay của giáo án cấp I, bài 31c (nguyên văn).
// QUY TẮC: chỉ dùng tội MẪU của một nhân vật hư cấu (bạn Bin); không có ô nhập tội thật; không ghi âm; không lưu nội dung.
// TUYỆT ĐỐI không mô phỏng công thức xá giải của linh mục: bước tha tội chỉ ghi
// "(Cha đọc lời tha tội. Con làm dấu thánh giá và thưa «Amen».)".
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../kx_common.dart';
import '../kx_data.dart';

class ConfessionPracticeScreen extends StatefulWidget {
  const ConfessionPracticeScreen({super.key});
  @override
  State<ConfessionPracticeScreen> createState() => _ConfessionPracticeScreenState();
}

class _ConfessionPracticeScreenState extends State<ConfessionPracticeScreen> {
  bool _firstTime = true;
  int _months = 1;
  final Set<int> _heavy = {};
  final Set<int> _light = {};

  /// Ngón tay sáng lên ở từng bước (−1 = không ngón nào).
  static const _fingerAt = {2: 0, 3: 1, 4: 2, 5: 3, 9: 4};

  void _finish() {
    _heavy.clear();
    _light.clear();
    kxMarkPracticed('confession');
    final g = AppState.i.group;
    AppState.i.celebrate('🕊️', g == AgeGroup.monDe ? 'Bạn đã tập xong' : 'Con đã tập xong!',
        'Khi xưng tội thật, ${g.you} cứ bình tĩnh và thành thật nhé.');
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final c = KidsExtras.data.confession;
        if (c.isEmpty) {
          return const AppPage(title: 'Tập xưng tội', children: [EmptyHint(emoji: '✍️', text: 'Bài tập đang được soạn.')]);
        }
        final g = AppState.i.group;
        final color = const Color(0xFF59B36B);
        final fingers = c.fingers;
        final heavy = c.heavy;
        final light = c.light;
        String sins(Set<int> idx, List<KxSample> list) => [for (final i in idx.toList()..sort()) list[i].text].join(' ');
        return KxStepper(
          title: 'Tập xưng tội',
          color: color,
          finishLabel: g == AgeGroup.monDe ? 'Hoàn tất' : 'Con tập xong rồi',
          onFinish: _finish,
          scene: (context, i) => _HandScene(active: _fingerAt[i] ?? -1, color: color, step: i),
          steps: [
            KxStep(
              emoji: '🎭',
              title: 'Mình tập đóng vai',
              builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                KxGuide(c.t('intro')),
                const SizedBox(height: 10),
                if (kxQa('cap1_b31_q1') != null) KxQaCard(kxQa('cap1_b31_q1')!, color: color),
                const SizedBox(height: 10),
                const DraftTag(compact: true),
              ]),
            ),
            KxStep(
              emoji: '✝️',
              title: 'Làm dấu Thánh Giá',
              builder: (context) {
                final p = Content.i.prayer('dau_thanh_gia');
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(g == AgeGroup.monDe ? 'Quỳ xuống trong tòa giải tội và làm dấu thánh giá.' : 'Con quỳ xuống trong tòa giải tội và làm dấu thánh giá.',
                      style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 10),
                  if (p != null) KxQuote(p.text, source: '${p.title} — thủ bản cấp I', big: true),
                ]);
              },
            ),
            KxStep(
              emoji: '☝️',
              title: 'Ngón 1 · Thưa cha…',
              builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 6, children: [
                  ChoiceChip(
                    key: const ValueKey('conf-first'),
                    label: const Text('Lần đầu'),
                    selected: _firstTime,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() => _firstTime = true),
                  ),
                  ChoiceChip(
                    key: const ValueKey('conf-again'),
                    label: const Text('Đã xưng tội rồi'),
                    selected: !_firstTime,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() => _firstTime = false),
                  ),
                ]),
                if (!_firstTime) ...[
                  const SizedBox(height: 8),
                  Text('Lần trước cách đây mấy tháng?', style: Theme.of(context).textTheme.labelLarge),
                  Wrap(spacing: 6, children: [
                    for (final m in const [1, 2, 3, 6])
                      ChoiceChip(
                        label: Text('$m tháng'),
                        selected: _months == m,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) => setState(() => _months = m),
                      ),
                  ]),
                ],
                const SizedBox(height: 12),
                _Bubble(
                  _firstTime ? '${c.t('firstTime')}.' : 'Thưa cha, con đã xưng tội $_months tháng.',
                  who: g == AgeGroup.monDe ? 'Bạn nói' : 'Con nói',
                  mine: true,
                ),
                const SizedBox(height: 8),
                SourceTag(c.t('fingersSource')),
                Text(fingers[0], style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
            KxStep(
              emoji: '✌️',
              title: 'Ngón 2 · ${fingers[1].replaceAll(' : ....', '')}',
              builder: (context) => _sampleStep(context, c, 'heavy', heavy, _heavy, fingers[1], color,
                  'Con xưng tội trọng: ${sins(_heavy, heavy)}'),
            ),
            KxStep(
              emoji: '🤟',
              title: 'Ngón 3 · ${fingers[2].replaceAll(' : ....', '')}',
              canNext: () => _heavy.isNotEmpty || _light.isNotEmpty,
              builder: (context) => _sampleStep(context, c, 'light', light, _light, fingers[2], color,
                  'Con xưng tội nhẹ: ${sins(_light, light)}', tip: c.t('clearTip')),
            ),
            KxStep(
              emoji: '🖐️',
              title: 'Ngón 4 · ${fingers[3]}',
              builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _Bubble(fingers[3], who: 'Bạn Bin (tập)', mine: true),
                const SizedBox(height: 10),
                KxQuote(c.t('countTip'), source: c.t('source')),
              ]),
            ),
            KxStep(
              emoji: '👂',
              title: 'Nghe cha khuyên',
              builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                KxQuote(c.t('listen'), source: c.t('source')),
                const SizedBox(height: 12),
                _Bubble(c.t('advice'), who: 'Cha khuyên (câu mẫu)', mine: false),
                const SizedBox(height: 6),
                Text(c.t('adviceNote'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                const DraftTag(compact: true),
              ]),
            ),
            KxStep(
              emoji: '💝',
              title: 'Nhận việc đền tội',
              builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _Bubble(c.t('penance'), who: 'Cha chỉ việc đền tội (mẫu)', mine: false),
                const SizedBox(height: 6),
                Text(c.t('penanceNote'), style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 10),
                if (kxQa('cap1_b31_q6') != null) KxQaCard(kxQa('cap1_b31_q6')!, color: color),
                const SizedBox(height: 6),
                const DraftTag(compact: true),
              ]),
            ),
            KxStep(
              emoji: '💗',
              title: 'Đọc Kinh Ăn Năn Tội',
              builder: (context) {
                final p = Content.i.prayer('kinh_an_nan_toi');
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  KxSpeakText(c.t('contritionCue')),
                  const SizedBox(height: 10),
                  if (p != null) KxQuote(p.text, source: p.title, big: g == AgeGroup.chienCon),
                ]);
              },
            ),
            KxStep(
              emoji: '🕊️',
              title: 'Ngón 5 · ${fingers[4]}',
              builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                KxPanel(
                  key: const ValueKey('conf-absolution'),
                  color: AppColors.grape,
                  child: Text(c.t('absolution'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontStyle: FontStyle.italic)),
                ),
                const SizedBox(height: 6),
                Text(c.t('absolutionNote'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                _Bubble(fingers[4], who: g == AgeGroup.monDe ? 'Bạn thưa' : 'Con thưa', mine: true),
              ]),
            ),
            KxStep(
              emoji: '🌈',
              title: 'Ra về bình an',
              builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                KxSpeakText(c.t('after')),
                const SizedBox(height: 10),
                KxQuote(c.t('reassure'), source: c.t('source'), color: AppColors.gold),
                const SizedBox(height: 10),
                if (kxQa('cap1_b30_q8') != null) KxQaCard(kxQa('cap1_b30_q8')!, color: AppColors.gold),
                const SizedBox(height: 10),
                KxQuote(c.t('prayer'), source: c.t('source'), color: AppColors.grape),
              ]),
            ),
          ],
        );
      });

  Widget _sampleStep(BuildContext context, KxConfession c, String kind, List<KxSample> list, Set<int> picked, String finger, Color color,
      String line,
      {String? tip}) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      KxPanel(
        color: AppColors.gold,
        child: Row(children: [
          const Text('🧒', style: TextStyle(fontSize: 26)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Tội MẪU của bạn Bin — nhân vật tập, không phải của con. Chạm để chọn câu tập nói.',
              style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      for (var i = 0; i < list.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Bouncy(
            key: ValueKey('sample-$kind-$i'),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (!picked.remove(i)) picked.add(i);
              });
            },
            child: AnimatedContainer(
              duration: kxDur(context, const Duration(milliseconds: 220)),
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: picked.contains(i) ? color.withValues(alpha: .2) : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .5),
                borderRadius: BorderRadius.circular(AppSpace.radiusSm),
                border: Border.all(color: picked.contains(i) ? color : Colors.transparent, width: 2),
              ),
              child: Row(children: [
                Icon(picked.contains(i) ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(list[i].text, style: t.bodyLarge),
                    Text(list[i].isDraft ? '✍️ mẫu nháp' : '📗 ${list[i].source}', style: t.labelSmall),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      const SizedBox(height: 6),
      AnimatedSwitcher(
        duration: kxDur(context, const Duration(milliseconds: 300)),
        child: picked.isEmpty
            ? Text(finger, key: const ValueKey('empty'), style: t.bodyMedium?.copyWith(color: kxInkSoft(context)))
            : _Bubble(line, key: ValueKey(line), who: 'Bạn Bin (tập)', mine: true),
      ),
      if (tip != null && tip.isNotEmpty) ...[const SizedBox(height: 10), KxQuote(tip, source: c.t('source'))],
    ]);
  }
}

/// Bong bóng lời nói trong buổi tập (bên phải: người tập; bên trái: lời mẫu của cha — chỉ lời khuyên/đền tội mẫu).
class _Bubble extends StatelessWidget {
  final String text;
  final String who;
  final bool mine;
  const _Bubble(this.text, {super.key, required this.who, required this.mine});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final bg = mine ? scheme.primaryContainer : scheme.tertiaryContainer;
    final fg = mine ? scheme.onPrimaryContainer : scheme.onTertiaryContainer;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
          Text(who, style: t.labelSmall),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(mine ? 18 : 4),
                bottomRight: Radius.circular(mine ? 4 : 18),
              ),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Text(text, style: t.bodyLarge?.copyWith(color: fg, fontWeight: FontWeight.w600))),
              const SizedBox(width: 4),
              SpeakButton(text, size: 44),
            ]),
          ),
        ]),
      ),
    ).animate().fadeIn(duration: kxDur(context, 300.ms)).slideY(begin: .2, curve: Curves.easeOutBack);
  }
}

/// Cảnh: bàn tay 5 ngón trên nền ấm, ngón đang tập sáng lên; mỗi bước nảy nhẹ.
class _HandScene extends StatelessWidget {
  final int active;
  final Color color;
  final int step;
  const _HandScene({required this.active, required this.color, required this.step});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? [const Color(0xFF2A2340), const Color(0xFF1C1828)] : [const Color(0xFFFFF3DC), const Color(0xFFE9F7EC)],
        ),
      ),
      child: Stack(children: [
        Positioned.fill(child: FiveFingerHand(active: active, color: color)),
        Positioned(
          left: 12,
          top: 10,
          child: Text(active >= 0 ? 'Ngón ${active + 1}' : '✋', style: Theme.of(context).textTheme.titleMedium)
              .animate(key: ValueKey(step))
              .fadeIn(duration: kxDur(context, 300.ms))
              .slideX(begin: -.3),
        ),
      ]),
    );
  }
}
