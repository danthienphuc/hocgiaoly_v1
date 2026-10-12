// 🔥 Ngân hàng hỏi–đáp Tuyên hứa (cấp `tuyenhua` trong lessons.json — nguyên văn). Trọng tâm: hiểu và xác tín.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../core/models.dart';
import '../../../ui/widgets.dart';
import '../../learn/review_cards.dart';
import '../kx_common.dart';
import '../qa_picture.dart';

List<QA> tuyenHuaQa() => [
      for (final les in Content.i.level('tuyenhua')?.lessons ?? const <Lesson>[]) ...les.qa,
    ];

class TuyenHuaBankScreen extends StatefulWidget {
  const TuyenHuaBankScreen({super.key});
  @override
  State<TuyenHuaBankScreen> createState() => _TuyenHuaBankScreenState();
}

class _TuyenHuaBankScreenState extends State<TuyenHuaBankScreen> {
  String _q = '';
  final Set<String> _open = {};

  @override
  Widget build(BuildContext context) {
    final all = tuyenHuaQa();
    final k = foldVi(_q.trim());
    final list = k.isEmpty ? all : all.where((q) => foldVi('${q.q} ${q.a}').contains(k)).toList();
    final mem = all.where((q) => AppState.i.progress.memorized.contains(q.id)).length;
    final t = Theme.of(context).textTheme;
    return AppPage(
      title: 'Hỏi–đáp Tuyên hứa',
      bottom: all.isEmpty
          ? null
          : BigButton('Ôn 10 thẻ', key: const ValueKey('th-review'), emoji: '🃏', onPressed: () async {
              await pushPage(context, ReviewCardsScreen(cardIds: [for (final q in all) q.id], limit: 10, title: 'Tuyên hứa'));
              if (mounted) setState(() {});
            }),
      children: [
        FeatureBanner(
          emoji: '🔥',
          title: '${all.length} câu hỏi–đáp',
          subtitle: 'Đã thuộc $mem/${all.length}. Đọc chậm, diễn đạt lại bằng lời của bạn.',
          color: const Color(0xFF7A5CFA),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('th-search'),
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(hintText: 'Tìm trong hỏi–đáp', prefixIcon: Icon(Icons.search_rounded)),
        ),
        const SizedBox(height: 12),
        if (all.isEmpty) const EmptyHint(emoji: '✍️', text: 'Ngân hàng hỏi–đáp đang được soạn.'),
        for (var i = 0; i < list.length && i < 80; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _QaTile(
              qa: list[i],
              open: _open.contains(list[i].id),
              memorized: AppState.i.progress.memorized.contains(list[i].id),
              onTap: () => setState(() {
                if (!_open.remove(list[i].id)) _open.add(list[i].id);
              }),
            ),
          ).animate(delay: kxDur(context, Duration(milliseconds: 20 * (i < 15 ? i : 15)))).fadeIn(duration: kxDur(context, 250.ms)),
        if (list.isEmpty && all.isNotEmpty) Text('Không thấy câu nào.', style: t.bodyMedium),
      ],
    );
  }
}

class _QaTile extends StatelessWidget {
  final QA qa;
  final bool open;
  final bool memorized;
  final VoidCallback onTap;
  const _QaTile({required this.qa, required this.open, required this.memorized, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: .45),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: ValueKey('th-${qa.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(qaPicture(qa), style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(child: Text(qa.q, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
              if (memorized) const Text('🌻'),
              AnimatedRotation(
                turns: open ? .5 : 0,
                duration: kxDur(context, const Duration(milliseconds: 250)),
                child: const Icon(Icons.expand_more_rounded),
              ),
            ]),
            AnimatedSize(
              duration: kxDur(context, const Duration(milliseconds: 280)),
              child: open
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8, left: 32),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Text(qa.a, style: t.bodyMedium?.copyWith(height: 1.45))),
                        SpeakButton('${qa.q} ${qa.a}', size: 44),
                      ]),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ]),
        ),
      ),
    );
  }
}
