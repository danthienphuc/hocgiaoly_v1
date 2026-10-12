// 🔥 Tìm hiểu ơn gọi: gia đình · linh mục · tu sĩ · giáo dân dấn thân — văn bản cân bằng, ngắn (bản nháp),
// kèm hỏi–đáp nguyên văn (GLCG.277, 279, 281, 270, 276, 261, 280, 220) và câu hỏi phân định.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../kx_common.dart';
import '../kx_data.dart';

class VocationScreen extends StatefulWidget {
  const VocationScreen({super.key});
  @override
  State<VocationScreen> createState() => _VocationScreenState();
}

class _VocationScreenState extends State<VocationScreen> {
  String? _open;

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final d = KidsExtras.data;
        final v = d.vocation;
        final g = AppState.i.group;
        final t = Theme.of(context).textTheme;
        final verseLesson = Content.i.lesson('${v['verseLessonId'] ?? ''}');
        return AppPage(
          title: 'Tìm hiểu ơn gọi',
          children: [
            FeatureBanner(
              emoji: '🌾',
              title: g == AgeGroup.monDe ? 'Chúa gọi bạn thế nào?' : 'Chúa gọi con thế nào?',
              subtitle: '${v['intro'] ?? ''}',
              color: const Color(0xFF7A5CFA),
            ),
            if (verseLesson?.verse != null) ...[
              const SizedBox(height: 12),
              ScriptureCard.verse(verseLesson!.verse!, label: 'Lời Chúa · ${verseLesson.title}'),
            ],
            SectionTitle('Bốn nẻo đường', emoji: '🧭'),
            for (final p in d.vocationPaths)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PathCard(
                  path: p,
                  open: _open == p.id,
                  onTap: () => setState(() => _open = _open == p.id ? null : p.id),
                ),
              ),
            SectionTitle('Giáo lý nói gì', emoji: '📗'),
            for (final id in (v['qaIds'] as List? ?? const []))
              if (kxQa('$id') != null)
                Padding(padding: const EdgeInsets.only(bottom: 10), child: KxQaCard(kxQa('$id')!, color: const Color(0xFF7A5CFA))),
            SectionTitle('Câu hỏi phân định', emoji: '💭'),
            ...staggered([
              for (final q in d.vocationQuestions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: KxPanel(
                    color: const Color(0xFF7A5CFA),
                    child: Row(children: [
                      const Text('•', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(q, style: t.bodyLarge)),
                    ]),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            if ('${v['practice'] ?? ''}'.isNotEmpty) KxQuote('${v['practice']}', source: '${v['source'] ?? ''}'),
            const SizedBox(height: 10),
            BigButton(
              '${v['homework'] ?? 'Viết một lời cầu nguyện'}',
              key: const ValueKey('vocation-write'),
              emoji: '✍️',
              outlined: true,
              onPressed: () async {
                final txt = await askText(context,
                    title: 'Lời cầu nguyện cho ơn gọi', hint: 'Lạy Chúa, …', maxLines: 8, action: 'Lưu vào nhật ký riêng');
                if (txt != null) {
                  AppState.i.addJournal('journal', txt, emoji: '🌾');
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu vào Nhật ký với Chúa 🔒')));
                  }
                }
              },
            ),
            const SizedBox(height: 12),
            const Center(child: DraftTag()),
          ],
        );
      });
}

class _PathCard extends StatelessWidget {
  final KxVocationPath path;
  final bool open;
  final VoidCallback onTap;
  const _PathCard({required this.path, required this.open, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Bouncy(
      key: ValueKey('vocation-${path.id}'),
      onTap: onTap,
      scale: .98,
      child: AnimatedContainer(
        duration: kxDur(context, const Duration(milliseconds: 300)),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          color: dark ? Color.lerp(const Color(0xFF221D30), path.color, open ? .3 : .14) : Color.lerp(Colors.white, path.color, open ? .18 : .08),
          border: Border.all(color: path.color.withValues(alpha: open ? .6 : .2), width: open ? 2 : 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(path.emoji, style: const TextStyle(fontSize: 30)),
            const SizedBox(width: 12),
            Expanded(child: Text(path.title, style: t.titleMedium)),
            AnimatedRotation(
              turns: open ? .5 : 0,
              duration: kxDur(context, const Duration(milliseconds: 300)),
              child: Icon(Icons.expand_more_rounded, color: path.color),
            ),
          ]),
          AnimatedSize(
            duration: kxDur(context, const Duration(milliseconds: 300)),
            curve: Curves.easeOutCubic,
            child: open
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 10),
                    KxSpeakText(path.text, speak: true),
                    for (final id in path.qaIds)
                      if (kxQa(id) != null) ...[const SizedBox(height: 10), KxQaCard(kxQa(id)!, color: path.color)],
                  ]).animate().fadeIn(duration: kxDur(context, 300.ms))
                : const SizedBox(width: double.infinity),
          ),
        ]),
      ),
    );
  }
}
