import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'common/explore_common.dart';

const _questionPrefix = 'Câu hỏi để hỏi GLV: ';

/// #67 Hộp "Tại sao?" (🔥): các thắc mắc thường gặp, câu trả lời có nguồn, nhắc hỏi thêm GLV/cha xứ.
class WhyBoxScreen extends StatefulWidget {
  const WhyBoxScreen({super.key});
  @override
  State<WhyBoxScreen> createState() => _WhyBoxScreenState();
}

class _WhyBoxScreenState extends State<WhyBoxScreen> {
  String _query = '';

  List<WhyQuestion> get _filtered {
    final all = Content.i.explore.whyQuestions;
    final q = foldVi(_query.trim());
    if (q.isEmpty) return all;
    return all.where((w) => foldVi('${w.q} ${w.a}').contains(q)).toList();
  }

  Future<void> _saveQuestion() async {
    final t = await askText(context,
        title: '${AppState.i.group.youCap} đang thắc mắc điều gì?',
        hint: 'Ghi lại để nhớ hỏi GLV hoặc cha xứ (chỉ lưu trong máy)',
        maxLines: 4);
    if (t == null || !mounted) return;
    AppState.i.addJournal('journal', '$_questionPrefix$t', emoji: '❓');
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã ghi lại. Nhớ hỏi GLV hoặc cha xứ nhé!')));
  }

  @override
  Widget build(BuildContext context) {
    final all = Content.i.explore.whyQuestions;
    final list = _filtered;
    final mine = AppState.i.progress.journal.where((e) => e.emoji == '❓' && e.text.startsWith(_questionPrefix)).toList();
    final g = AppState.i.group;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppPage(
      title: 'Hộp “Tại sao?”',
      children: [
        Text(
          g == AgeGroup.monDe
              ? 'Những thắc mắc thường gặp về đức tin. Câu trả lời dựa trên Sách Giáo lý Hội Thánh Công giáo và thủ bản giáo lý, có người duyệt.'
              : 'Những câu hỏi hay gặp về đức tin, trả lời ngắn gọn.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft),
        ).animate().fadeIn(duration: 400.ms),
        if (all.length > 5) ...[
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Tìm câu hỏi…'),
            onChanged: (v) => setState(() => _query = v),
          ),
        ],
        const SizedBox(height: 8),
        if (all.isEmpty)
          const ComingSoon(emoji: '❓')
        else if (list.isEmpty)
          const EmptyHint(emoji: '🔍', text: 'Không tìm thấy câu hỏi phù hợp.')
        else
          ...staggered([
            for (var i = 0; i < list.length; i++)
              Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _WhyTile(key: ValueKey('why-$i-${list[i].q}'), w: list[i], index: i)),
          ], stepMs: 35),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpace.radius),
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('🙋 Còn thắc mắc?', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              'Câu trả lời ở đây chỉ là bước đầu. Hãy hỏi thêm giáo lý viên hoặc cha xứ — các ngài luôn vui khi ${g.you} hỏi.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            BigButton('Ghi lại câu hỏi của ${g.you}', emoji: '✍️', outlined: true, onPressed: _saveQuestion),
            if (mine.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final e in mine.take(10))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    const Text('❓'),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(e.text.substring(_questionPrefix.length), style: Theme.of(context).textTheme.bodyMedium)),
                    IconButton(
                      tooltip: 'Xoá',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => setState(() => AppState.i.deleteJournal(e.id)),
                    ),
                  ]),
                ),
            ],
          ]),
        ),
      ],
    );
  }
}

class _WhyTile extends StatefulWidget {
  final WhyQuestion w;
  final int index;
  const _WhyTile({super.key, required this.w, required this.index});
  @override
  State<_WhyTile> createState() => _WhyTileState();
}

class _WhyTileState extends State<_WhyTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = colorFor('why${widget.index}');
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: dark ? Color.lerp(const Color(0xFF221D30), c, _open ? .14 : .06) : Color.lerp(Colors.white, c, _open ? .1 : .04),
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(color: c.withValues(alpha: _open ? .5 : .2)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 12, 14),
          shape: const RoundedRectangleBorder(side: BorderSide.none),
          collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
          onExpansionChanged: (v) => setState(() => _open = v),
          leading: AnimatedRotation(
            turns: _open ? .125 : 0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _open ? c : c.withValues(alpha: .18), shape: BoxShape.circle),
              child: Text(_open ? '!' : '?',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: _open ? Colors.white : c)),
            ),
          ),
          title: Text(w.q, style: Theme.of(context).textTheme.titleMedium),
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(w.a, style: Theme.of(context).textTheme.bodyLarge)),
              const SizedBox(width: 6),
              SpeakButton('${w.q} ${w.a}', size: 40),
            ]).animate().fadeIn(duration: 350.ms).slideY(begin: -.1, curve: Curves.easeOutCubic),
            if (w.refs.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: scheme.tertiary.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
                child: Text('📚 Nguồn: ${w.refs}', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 14)),
              ).animate().fadeIn(delay: 120.ms, duration: 350.ms),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('💬 Hỏi thêm giáo lý viên hoặc cha xứ để hiểu sâu hơn.',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft)),
            ).animate().fadeIn(delay: 220.ms, duration: 350.ms),
          ],
        ),
      ),
    );
  }
}
