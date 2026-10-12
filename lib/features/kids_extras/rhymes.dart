// #73 Câu vè cho 7 Bí tích và 10 Điều Răn (bản nháp, đúng tên theo hỏi–đáp GLCG.190 và Kinh Mười Điều Răn)
// + chế độ luyện "điền chữ còn thiếu". Vè là móc nhớ — luôn có nút xem NGUYÊN VĂN để đối chiếu.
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

class RhymeScreen extends StatefulWidget {
  final String? initial;
  const RhymeScreen({super.key, this.initial});
  @override
  State<RhymeScreen> createState() => _RhymeScreenState();
}

class _RhymeScreenState extends State<RhymeScreen> {
  String? _id;
  bool _practice = false;
  bool _official = false;

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final all = KidsExtras.data.rhymes;
        if (all.isEmpty) {
          return const AppPage(title: 'Câu vè', children: [EmptyHint(emoji: '✍️', text: 'Câu vè đang được soạn.')]);
        }
        _id ??= widget.initial ?? all.first.id;
        final r = all.firstWhere((x) => x.id == _id, orElse: () => all.first);
        final t = Theme.of(context).textTheme;
        return AppPage(
          title: 'Câu vè dễ nhớ',
          children: [
            Row(children: [
              for (final x in all) ...[
                if (x != all.first) const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    key: ValueKey('rhyme-${x.id}'),
                    avatar: Text(x.emoji),
                    label: Text(x.title, overflow: TextOverflow.ellipsis),
                    selected: x.id == r.id,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() {
                      _id = x.id;
                      _official = false;
                    }),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 10),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Đọc vè'), icon: Text('🎵')),
                ButtonSegment(value: true, label: Text('Điền chữ'), icon: Text('✏️')),
              ],
              selected: {_practice},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _practice = v.first),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: kxDur(context, const Duration(milliseconds: 350)),
              child: _practice
                  ? _RhymePractice(key: ValueKey('p${r.id}'), rhyme: r)
                  : Column(key: ValueKey('r${r.id}'), crossAxisAlignment: CrossAxisAlignment.start, children: [
                      KxGuide(r.intro),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: Text('${r.emoji} ${r.title}', style: t.titleLarge)),
                        SpeakButton(r.lines.map((l) => l.text).join(' '), size: 44),
                      ]),
                      const SizedBox(height: 8),
                      ...staggered([for (var i = 0; i < r.lines.length; i++) _RhymeLineTile(line: r.lines[i], index: i)], stepMs: 70),
                      const SizedBox(height: 8),
                      const DraftTag(),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const ValueKey('rhyme-official'),
                        onPressed: () => setState(() => _official = !_official),
                        icon: Icon(_official ? Icons.expand_less_rounded : Icons.menu_book_rounded),
                        label: Text(_official ? 'Ẩn nguyên văn' : 'Xem nguyên văn để đối chiếu'),
                      ),
                      AnimatedSize(
                        duration: kxDur(context, const Duration(milliseconds: 300)),
                        child: _official ? _Official(rhyme: r) : const SizedBox(width: double.infinity),
                      ),
                    ]),
            ),
          ],
        );
      });
}

class _RhymeLineTile extends StatelessWidget {
  final KxRhymeLine line;
  final int index;
  const _RhymeLineTile({required this.line, required this.index});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = colorFor('${line.blank}$index');
    final i = line.text.indexOf(line.blank);
    final sheep = AppState.i.group == AgeGroup.chienCon;
    final style = (sheep ? t.titleLarge : t.titleMedium)?.copyWith(fontWeight: FontWeight.w600, height: 1.35);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Speech.i.speak(line.text),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(children: [
              Floaty(amount: 3, ms: 1800 + index * 120, child: Text(line.emoji, style: const TextStyle(fontSize: 26))),
              const SizedBox(width: 10),
              Expanded(
                child: i < 0
                    ? Text(line.text, style: style)
                    : Text.rich(TextSpan(style: style, children: [
                        TextSpan(text: line.text.substring(0, i)),
                        TextSpan(text: line.blank, style: TextStyle(color: Color.lerp(c, Colors.black, .2), fontWeight: FontWeight.w900)),
                        TextSpan(text: line.text.substring(i + line.blank.length)),
                      ])),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Official extends StatelessWidget {
  final KxRhyme rhyme;
  const _Official({required this.rhyme});
  @override
  Widget build(BuildContext context) {
    final qa = kxQa(rhyme.officialQaId);
    final prayer = rhyme.officialPrayerId == null ? null : Content.i.prayer(rhyme.officialPrayerId!);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(children: [
        if (qa != null) KxQaCard(qa),
        if (prayer != null) KxQuote(prayer.text, source: prayer.title),
        if (qa == null && prayer == null) const Text('Chưa tìm thấy nguyên văn trong dữ liệu.'),
      ]),
    );
  }
}

class _RhymePractice extends StatefulWidget {
  final KxRhyme rhyme;
  const _RhymePractice({super.key, required this.rhyme});
  @override
  State<_RhymePractice> createState() => _RhymePracticeState();
}

class _RhymePracticeState extends State<_RhymePractice> {
  int _i = 0;
  String? _picked;
  bool _correct = false;
  int _shake = 0;
  int _right = 0;
  Timer? _next;

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  List<String> _options(int i) {
    final lines = widget.rhyme.lines;
    final answer = lines[i].blank;
    final pool = {for (final l in lines) l.blank}..remove(answer);
    final rnd = Random(i * 31 + lines.length);
    final others = pool.toList()..shuffle(rnd);
    final opts = [answer, ...others.take(2)]..shuffle(rnd);
    return opts;
  }

  void _choose(String o) {
    if (_correct) return;
    final ok = o == widget.rhyme.lines[_i].blank;
    setState(() {
      _picked = o;
      _correct = ok;
      if (!ok) _shake++;
    });
    if (ok) {
      HapticFeedback.lightImpact();
      _right++;
      _next = Timer(kxDur(context, const Duration(milliseconds: 900)), () {
        if (!mounted) return;
        setState(() {
          _i++;
          _picked = null;
          _correct = false;
        });
        if (_i >= widget.rhyme.lines.length) {
          final g = AppState.i.group;
          AppState.i.celebrate(widget.rhyme.emoji, g == AgeGroup.monDe ? 'Hoàn thành' : 'Con thuộc vè rồi!', widget.rhyme.title);
        }
      });
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.rhyme.lines;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (_i >= lines.length) {
      return Column(children: [
        const SizedBox(height: 12),
        const Text('🎉', style: TextStyle(fontSize: 64)).animate().scale(duration: kxDur(context, 600.ms), curve: Curves.elasticOut),
        const SizedBox(height: 8),
        Text('Xong ${lines.length} dòng!', style: t.titleLarge),
        Text('$_right lần chọn đúng ngay.', style: t.bodyMedium),
        const SizedBox(height: 16),
        BigButton('Luyện lại', key: const ValueKey('rhyme-again'), emoji: '🔁', onPressed: () => setState(() {
              _i = 0;
              _right = 0;
            })),
      ]);
    }
    final line = lines[_i];
    final idx = line.text.indexOf(line.blank);
    final before = idx < 0 ? line.text : line.text.substring(0, idx);
    final after = idx < 0 ? '' : line.text.substring(idx + line.blank.length);
    final style = t.titleLarge?.copyWith(height: 1.5);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: StepDots(count: lines.length, index: _i, color: scheme.primary)),
        Text('${_i + 1}/${lines.length}', style: t.labelLarge),
      ]),
      const SizedBox(height: 14),
      KxPanel(
        key: ValueKey('rhyme-line-$_i'),
        child: Column(children: [
          Text(line.emoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(style: style, children: [
              TextSpan(text: before),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: AnimatedContainer(
                  duration: kxDur(context, const Duration(milliseconds: 250)),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: _correct ? AppColors.leaf.withValues(alpha: .25) : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _correct ? AppColors.leaf : scheme.primary, width: 2),
                  ),
                  child: Text(_correct ? line.blank : '  ?  ', style: style?.copyWith(fontWeight: FontWeight.w900)),
                ),
              ),
              TextSpan(text: after),
            ]),
            textAlign: TextAlign.center,
          ),
        ]),
      ).animate(key: ValueKey('s$_shake$_i')).shakeX(hz: _shake == 0 ? 0 : 5, amount: 6, duration: 350.ms),
      const SizedBox(height: 14),
      for (final o in _options(_i))
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: BigButton(
            o,
            key: ValueKey('opt-$o'),
            outlined: !(_picked == o && _correct),
            color: _picked == o ? (_correct ? AppColors.leaf : null) : null,
            onPressed: () => _choose(o),
          ),
        ),
      AnimatedSwitcher(
        duration: kxDur(context, const Duration(milliseconds: 250)),
        child: _picked != null && !_correct
            ? Text('Gần đúng rồi, thử lại nhé!', key: const ValueKey('retry'), textAlign: TextAlign.center, style: t.bodyMedium)
            : const SizedBox(height: 20),
      ),
    ]);
  }
}
