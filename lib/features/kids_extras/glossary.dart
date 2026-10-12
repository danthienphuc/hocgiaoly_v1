// #54 Từ điển từ khó Hán-Việt (+ #82 Thiên Thần Nhỏ giải thích từ khó).
// Mỗi từ có 3 bản giải thích (🐑 cl · 🕊️ cn · 🔥 md) — bản nháp trong kids_extras.json, cần GLV duyệt.
// Thiên Thần Nhỏ chỉ giải thích chữ, không nói thay Chúa (quy tắc #82).
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../ui/anim/effects.dart';
import '../../ui/widgets.dart';
import 'bible/bible_screens.dart';
import 'kx_common.dart';
import 'kx_data.dart';

String _foldWords(String s) => ' ${foldVi(s).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim()} ';

/// Các từ khó xuất hiện trong một đoạn văn, theo thứ tự xuất hiện.
List<KxTerm> hardWordsIn(String text, {int max = 8}) {
  final f = _foldWords(text);
  final found = <(int, KxTerm)>[];
  for (final term in KidsExtras.data.glossary) {
    var best = -1;
    for (final k in term.keys) {
      final i = f.indexOf(' $k ');
      if (i >= 0 && (best < 0 || i < best)) best = i;
    }
    if (best >= 0) found.add((best, term));
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final f in found.take(max)) f.$2];
}

/// Toàn bộ chữ của một bài (tựa, Lời Chúa, hỏi–đáp, quyết tâm).
String lessonText(Lesson les) =>
    [les.title, les.verse?.text ?? '', for (final q in les.qa) '${q.q} ${q.a}', les.practice ?? ''].join(' \n ');

/// Bảng trượt giải thích một từ khó.
Future<void> showTermSheet(BuildContext context, KxTerm term) =>
    showAppSheet<void>(context, child: _TermSheet(term: term));

class _TermSheet extends StatelessWidget {
  final KxTerm term;
  const _TermSheet({required this.term});
  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final t = Theme.of(context).textTheme;
    final text = term.textFor(g);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Text(term.emoji, style: const TextStyle(fontSize: 40))
            .animate()
            .scale(begin: const Offset(.3, .3), duration: kxDur(context, 500.ms), curve: Curves.elasticOut),
        const SizedBox(width: 12),
        Expanded(child: Text(term.display, style: t.headlineSmall)),
        SpeakButton('${term.display}. $text', size: 44),
      ]),
      const SizedBox(height: 14),
      if (g.showMascot)
        AngelSays(text, mascotSize: g == AgeGroup.chienCon ? 80 : 64)
      else
        KxPanel(child: Text(text, style: t.bodyLarge?.copyWith(height: 1.5))),
      if (term.aliases.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text('Còn gọi là: ${term.aliases.join(', ')}', style: t.bodyMedium?.copyWith(color: kxInkSoft(context))),
      ],
      const SizedBox(height: 12),
      const DraftTag(compact: true),
      const SizedBox(height: 8),
    ]);
  }
}

/// Chip "Từ khó trong bài" — gắn vào màn bài học qua Hooks.lessonExtras.
class LessonKidsExtras extends StatelessWidget {
  final Lesson lesson;
  const LessonKidsExtras({super.key, required this.lesson});
  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: KidsExtras.load(),
        builder: (context, _) {
          if (!KidsExtras.loaded) return const SizedBox.shrink();
          final words = hardWordsIn(lessonText(lesson));
          final ref = lessonVerseRef(lesson);
          if (words.isEmpty && ref == null) return const SizedBox.shrink();
          final g = AppState.i.group;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (words.isNotEmpty) ...[
              SectionTitle(g == AgeGroup.monDe ? 'Thuật ngữ trong bài' : 'Từ khó trong bài', emoji: '🧩'),
              if (g.showMascot) ...[
                KxGuide(g == AgeGroup.chienCon ? 'Chạm vào chữ khó, mình giải thích cho con nghe!' : 'Chữ nào khó, con chạm vào nhé.'),
                const SizedBox(height: 8),
              ],
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (var i = 0; i < words.length; i++)
                  ActionChip(
                    key: ValueKey('hardword-${words[i].term}'),
                    avatar: Text(words[i].emoji),
                    label: Text(words[i].display),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onPressed: () => showTermSheet(context, words[i]),
                  ).animate(delay: kxDur(context, Duration(milliseconds: 60 * i))).fadeIn().scale(begin: const Offset(.8, .8)),
              ]),
            ],
            if (ref != null) ...[
              const SizedBox(height: 10),
              Text(g == AgeGroup.chienCon ? 'Lời Chúa này ở đâu trong Kinh Thánh?' : 'Tra ký hiệu Kinh Thánh của bài',
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 4),
              BibleRefChip(ref),
            ],
            const SizedBox(height: 8),
          ]);
        },
      );
}

/// Từ điển từ khó: tìm không dấu, giải thích theo tuổi.
class GlossaryScreen extends StatefulWidget {
  const GlossaryScreen({super.key});
  @override
  State<GlossaryScreen> createState() => _GlossaryScreenState();
}

class _GlossaryScreenState extends State<GlossaryScreen> {
  String _q = '';

  List<KxTerm> _filter(List<KxTerm> all) {
    final k = foldVi(_q.trim());
    if (k.isEmpty) return all;
    final g = AppState.i.group;
    final byName = all.where((t) => t.keys.any((x) => x.contains(k))).toList();
    final byText = all.where((t) => !byName.contains(t) && foldVi(t.textFor(g)).contains(k)).toList();
    return [...byName, ...byText];
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final g = AppState.i.group;
        final all = KidsExtras.data.glossary;
        final list = _filter(all);
        final t = Theme.of(context).textTheme;
        return AppPage(
          title: g == AgeGroup.monDe ? 'Thuật ngữ đức tin' : 'Từ điển từ khó',
          children: [
            FeatureBanner(
              emoji: '🧩',
              title: byGroup('Chữ khó, mình hỏi Thiên Thần Nhỏ', 'Từ điển từ khó', 'Thuật ngữ Hán-Việt'),
              subtitle: byGroup('Chạm vào chữ để nghe giải thích.', '${all.length} từ thường gặp khi học giáo lý.',
                  '${all.length} thuật ngữ · giải thích ngắn gọn.'),
              color: const Color(0xFF2BB3A6),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('glossary-search'),
              onChanged: (v) => setState(() => _q = v),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(hintText: 'Tìm từ (gõ không dấu cũng được)', prefixIcon: Icon(Icons.search_rounded)),
            ),
            const SizedBox(height: 12),
            if (all.isEmpty) const ComingSoonHint(),
            if (all.isNotEmpty && list.isEmpty) const EmptyHint(emoji: '🔎', text: 'Chưa có từ này trong từ điển.'),
            ...staggered([
              for (final term in list.take(120))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TapCard(
                    key: ValueKey('term-${term.term}'),
                    emoji: term.emoji,
                    title: term.display,
                    subtitle: g == AgeGroup.chienCon ? null : term.textFor(g),
                    color: const Color(0xFF2BB3A6),
                    compact: true,
                    onTap: () => showTermSheet(context, term),
                  ),
                ),
            ], stepMs: 25),
            const SizedBox(height: 8),
            Center(child: DraftTag(compact: g != AgeGroup.monDe)),
            const SizedBox(height: 4),
            Text('Có ${all.length} từ.', textAlign: TextAlign.center, style: t.labelSmall),
          ],
        );
      });
}

/// Khung "đang soạn" nhỏ gọn.
class ComingSoonHint extends StatelessWidget {
  const ComingSoonHint({super.key});
  @override
  Widget build(BuildContext context) => const EmptyHint(emoji: '✍️', text: 'Nội dung đang được soạn.');
}
