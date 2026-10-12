// #7 Ký hiệu Kinh Thánh — bảng tra 73 sách, đọc hiểu ký hiệu, và "các chỗ trong app có cùng sách/chương".
// Không mở liên kết ra ngoài: chỉ dẫn tới nội dung có sẵn trong app (offline).
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../core/models.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../../learn/lesson_screen.dart';
import '../kx_common.dart';
import 'bible_ref.dart';

/// Một chỗ trong app có trích Kinh Thánh.
class BiblePlace {
  final String kind;
  final String emoji;
  final String title;
  final String text;
  final String? lessonId;
  final List<BibleRef> refs;
  const BiblePlace(this.kind, this.emoji, this.title, this.text, this.lessonId, this.refs);
}

List<BiblePlace>? _index;
Object? _indexSrc;

/// Chỉ mục mọi chỗ có ký hiệu Kinh Thánh trong nội dung app (dựng một lần, dựng lại khi nội dung đổi).
List<BiblePlace> bibleIndex() {
  final src = Content.i.levels;
  if (_index != null && identical(_indexSrc, src)) return _index!;
  final out = <BiblePlace>[];
  void add(String kind, String emoji, String title, String text, String refText, {String? lessonId, bool scan = false}) {
    final refs = scan ? findBibleRefs(refText) : parseBibleRefs(refText);
    if (refs.isNotEmpty) out.add(BiblePlace(kind, emoji, title, text, lessonId, refs));
  }

  for (final lv in Content.i.levels) {
    // Giáo lý Hôn Nhân không dành cho trẻ — bỏ qua.
    if (lv.program == 'honNhan') continue;
    for (final les in lv.lessons) {
      final v = les.verse;
      if (v != null && v.ref.isNotEmpty) {
        add('Lời Chúa đầu bài', '📖', '${lv.short} · ${les.label}', v.text, v.ref, lessonId: les.id);
      } else if (les.scriptureRef.isNotEmpty) {
        // Bộ Hiệp Thông: chỉ có ký hiệu đoạn Kinh Thánh của buổi học.
        add('Đoạn Kinh Thánh của bài', '📖', '${lv.short} · ${les.label}', '', les.scriptureRef, lessonId: les.id);
      }
      for (final q in les.qa) {
        add('Hỏi–đáp', '💬', q.q, q.a, '${q.q} ${q.a}', lessonId: les.id, scan: true);
      }
    }
  }
  final ex = Content.i.explore;
  for (final s in ex.stories) {
    add('Truyện Kinh Thánh', '📚', s.title, s.question, s.ref);
  }
  for (final t in ex.timeline) {
    add('Dòng thời gian', '🕰️', t.title, t.text, t.ref);
  }
  for (final g in ex.imaginative) {
    add('Cầu nguyện tưởng tượng', '🌿', g.title, '', g.ref);
  }
  for (final sc in ex.scenarios) {
    for (final n in sc.nodes.values) {
      if (n.verseRef.isNotEmpty) add('Con sẽ làm gì?', '🤔', sc.title, n.text, n.verseRef);
    }
  }
  for (final j in Content.i.seasons.jesseTree) {
    add('Cây Giêsê', '🌳', j.figure, j.story, j.ref);
  }
  for (final s in Content.i.saints) {
    add('Hạnh các thánh', s.emoji, s.name, s.short, '${s.story} ${s.deeper}', scan: true);
  }
  _indexSrc = src;
  return _index = out;
}

/// Bảng trượt giải thích một ký hiệu + các chỗ trong app có cùng sách / chương.
Future<void> showBibleRefSheet(BuildContext context, String refText) {
  return showAppSheet<void>(context, child: _BibleRefSheet(refText: refText));
}

class _BibleRefSheet extends StatelessWidget {
  final String refText;
  const _BibleRefSheet({required this.refText});

  @override
  Widget build(BuildContext context) {
    final refs = parseBibleRefs(refText);
    final t = Theme.of(context).textTheme;
    if (refs.isEmpty) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 8),
        const Text('🔎', style: TextStyle(fontSize: 44)),
        const SizedBox(height: 8),
        Text('Chưa hiểu ký hiệu “$refText”.', style: t.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text('Thử viết như: Mc 10,13-16', style: t.bodyMedium),
        const SizedBox(height: 16),
      ]);
    }
    final main = refs.first;
    final places = bibleIndex();
    final sameChapter = <BiblePlace>[];
    final sameBook = <BiblePlace>[];
    for (final p in places) {
      if (p.refs.any((r) => refs.any((q) => q.sameChapter(r)))) {
        sameChapter.add(p);
      } else if (p.refs.any((r) => refs.any((q) => q.book == r.book))) {
        sameBook.add(p);
      }
    }
    final color = main.book.oldTestament ? const Color(0xFF8E6CC4) : const Color(0xFF3E8ED0);
    Widget placeTile(BiblePlace p) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TapCard(
            emoji: p.emoji,
            title: p.title,
            subtitle: '${p.kind} · ${p.refs.map((r) => r.label).join('; ')}',
            color: color,
            compact: true,
            onTap: p.lessonId == null
                ? null
                : () {
                    Navigator.of(context).pop();
                    pushPage(context, LessonScreen(lessonId: p.lessonId!));
                  },
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
          child: Text(main.book.abbr, style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
        ).animate().scale(begin: const Offset(.6, .6), duration: kxDur(context, 450.ms), curve: Curves.elasticOut),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(main.book.longName, style: t.titleLarge),
            Text(main.book.testament, style: t.labelLarge?.copyWith(color: color)),
          ]),
        ),
      ]),
      const SizedBox(height: 14),
      for (final r in refs)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: KxPanel(
            color: color,
            child: KxSpeakText('${r.label}: ${r.describe()}', speak: true, style: t.bodyLarge),
          ),
        ),
      Text(
        AppState.i.group == AgeGroup.monDe
            ? 'Cách đọc: số trước dấu phẩy là chương, sau dấu phẩy là câu; “-” là “đến”; “.” nối các câu rời; “;” sang đoạn khác.'
            : 'Mẹo: số đứng trước dấu phẩy là CHƯƠNG, sau dấu phẩy là CÂU. Gạch ngang “-” đọc là “đến”.',
        style: t.bodyMedium?.copyWith(color: kxInkSoft(context)),
      ),
      if (sameChapter.isNotEmpty) ...[
        SectionTitle('Trong app — cùng chương', emoji: '📍', trailing: Text('${sameChapter.length}', style: t.labelLarge)),
        ...staggered([for (final p in sameChapter.take(20)) placeTile(p)]),
      ],
      if (sameBook.isNotEmpty) ...[
        SectionTitle('Trong app — cùng sách', emoji: '📚', trailing: Text('${sameBook.length}', style: t.labelLarge)),
        ...staggered([for (final p in sameBook.take(20)) placeTile(p)]),
      ],
      if (sameChapter.isEmpty && sameBook.isEmpty) ...[
        const SizedBox(height: 12),
        Text('Trong app chưa có đoạn nào khác trích sách này.', style: t.bodyMedium),
      ],
      const SizedBox(height: 8),
    ]);
  }
}

/// Chip "tra ký hiệu" (vd. đặt dưới câu Lời Chúa đầu bài).
class BibleRefChip extends StatelessWidget {
  final String refText;
  const BibleRefChip(this.refText, {super.key});
  @override
  Widget build(BuildContext context) {
    final refs = parseBibleRefs(refText);
    if (refs.isEmpty) return const SizedBox.shrink();
    return ActionChip(
      key: ValueKey('bibleref-$refText'),
      avatar: const Text('📖'),
      label: Text('$refText · ${refs.first.book.name}', maxLines: 1, overflow: TextOverflow.ellipsis),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onPressed: () => showBibleRefSheet(context, refText),
    );
  }
}

/// Màn tra cứu: bảng 73 sách + ô "thử tra ký hiệu".
class BibleAbbrevScreen extends StatefulWidget {
  const BibleAbbrevScreen({super.key});
  @override
  State<BibleAbbrevScreen> createState() => _BibleAbbrevScreenState();
}

class _BibleAbbrevScreenState extends State<BibleAbbrevScreen> {
  final _ctrl = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _set(String v) {
    _ctrl.text = v;
    setState(() => _q = v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final parsed = parseBibleRefs(_q);
    final books = parsed.isNotEmpty ? const <BibleBook>[] : searchBooks(_q);
    final old = books.where((b) => b.oldTestament).toList();
    final nt = books.where((b) => !b.oldTestament).toList();
    return AppPage(
      title: 'Ký hiệu Kinh Thánh',
      children: [
        FeatureBanner(
          emoji: '📖',
          title: byGroup('Đọc ký hiệu Kinh Thánh', 'Giải mã ký hiệu Kinh Thánh', 'Ký hiệu Kinh Thánh'),
          subtitle: byGroup('“Mc 10,13” nghĩa là gì? Mình cùng tìm nhé!', '73 sách: 46 Cựu Ước, 27 Tân Ước.',
              '73 sách · cách đọc chương, câu.'),
          color: const Color(0xFF3E8ED0),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey('bible-search'),
          controller: _ctrl,
          onChanged: (v) => setState(() => _q = v),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Gõ ký hiệu hoặc tên sách, vd. Mc 10,13-16',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _q.isEmpty
                ? null
                : IconButton(tooltip: 'Xoá', onPressed: () => _set(''), icon: const Icon(Icons.close_rounded)),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final ex in const ['Mc 10,13-16', '1 Cr 13,4-7', 'St 1,6-10; 2,1'])
            ActionChip(
              label: Text(ex),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onPressed: () => _set(ex),
            ),
        ]),
        if (parsed.isNotEmpty) ...[
          const SizedBox(height: 12),
          KxPanel(
            key: const ValueKey('bible-parsed'),
            color: const Color(0xFF3E8ED0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final r in parsed) ...[
                Text(r.label, style: t.titleLarge),
                const SizedBox(height: 2),
                KxSpeakText(r.describe(), speak: true),
                const SizedBox(height: 8),
              ],
              BigButton('Tìm trong app', emoji: '🔎', onPressed: () => showBibleRefSheet(context, _q)),
            ]),
          ).animate().fadeIn(duration: kxDur(context, 300.ms)).slideY(begin: .1),
        ],
        if (old.isNotEmpty) ...[
          SectionTitle('Cựu Ước', emoji: '📜', trailing: Text('${old.length}', style: t.labelLarge)),
          _BookWrap(books: old),
        ],
        if (nt.isNotEmpty) ...[
          SectionTitle('Tân Ước', emoji: '✝️', trailing: Text('${nt.length}', style: t.labelLarge)),
          _BookWrap(books: nt),
        ],
        if (parsed.isEmpty && books.isEmpty) const EmptyHint(emoji: '🔎', text: 'Không thấy sách nào khớp.'),
        const SizedBox(height: 16),
        Text(
          'Nguồn: bảng “Ký hiệu các sách Kinh Thánh” (giáo án cấp I) và mục “Các chữ viết tắt” của thủ bản. '
          'Sách đánh dấu ★ có trong thủ bản.',
          style: t.bodySmall?.copyWith(color: kxInkSoft(context)),
        ),
      ],
    );
  }
}

class _BookWrap extends StatelessWidget {
  final List<BibleBook> books;
  const _BookWrap({required this.books});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (var i = 0; i < books.length; i++)
        Bouncy(
          key: ValueKey('book-${books[i].abbr}'),
          onTap: () => showBibleRefSheet(context, books[i].abbr),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: (books[i].oldTestament ? const Color(0xFF8E6CC4) : const Color(0xFF3E8ED0)).withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(books[i].abbr, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(width: 6),
              Flexible(child: Text(books[i].name, style: t.bodySmall, overflow: TextOverflow.ellipsis)),
              if (books[i].inThuBan) const Text(' ★', style: TextStyle(color: AppColors.gold)),
            ]),
          ),
        ).animate(delay: kxDur(context, Duration(milliseconds: 12 * (i < 30 ? i : 30)))).fadeIn(duration: kxDur(context, 250.ms)),
    ]);
  }
}

/// Câu Lời Chúa đầu bài của một bài học (để tìm ký hiệu từ màn bài học).
String? lessonVerseRef(Lesson les) {
  final r = (les.verse?.ref ?? '').trim().isNotEmpty ? les.verse!.ref : les.scriptureRef;
  return r.trim().isEmpty ? null : r.trim();
}
