// #30 Tài liệu huấn luyện giáo lý viên (17 bài, NGUYÊN VĂN — trích bằng tool/extract_training.py):
// mục lục theo phần, tìm không dấu, đánh dấu đã đọc (lưu trên máy).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter_animate/flutter_animate.dart';

import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart' show foldVi;
import 'teacher_common.dart';
import 'teacher_store.dart';

class TrainingBlock {
  /// h tiêu đề mục · p đoạn văn · li gạch đầu dòng · fn chú thích
  final String k;
  final String t;
  const TrainingBlock(this.k, this.t);
}

class TrainingLesson {
  final String id;
  final int num;
  final String part;
  final String title;
  final List<TrainingBlock> blocks;
  const TrainingLesson({required this.id, required this.num, required this.part, required this.title, required this.blocks});

  factory TrainingLesson.fromJson(Map<String, dynamic> j) => TrainingLesson(
        id: '${j['id']}',
        num: int.tryParse('${j['num']}') ?? 0,
        part: '${j['part'] ?? ''}',
        title: '${j['title'] ?? ''}',
        blocks: (j['blocks'] is List ? j['blocks'] as List : const [])
            .whereType<Map>()
            .map((b) => TrainingBlock('${b['k'] ?? 'p'}', '${b['t'] ?? ''}'))
            .toList(),
      );

  String get label => 'Bài $num · $title';
}

class TrainingDoc {
  final String source;
  final List<(String, String)> parts;
  final List<TrainingLesson> lessons;
  const TrainingDoc({this.source = '', this.parts = const [], this.lessons = const []});

  factory TrainingDoc.fromJson(Map<String, dynamic> j) => TrainingDoc(
        source: '${j['source'] ?? ''}',
        parts: (j['parts'] is List ? j['parts'] as List : const []).whereType<Map>().map((p) => ('${p['id']}', '${p['title']}')).toList(),
        lessons: (j['lessons'] is List ? j['lessons'] as List : const [])
            .whereType<Map>()
            .map((e) => TrainingLesson.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );

  String partTitle(String id) => parts.firstWhere((p) => p.$1 == id, orElse: () => (id, id)).$2;
}

TrainingDoc? _doc;

/// Đọc assets/content/glv_training.json (một lần).
Future<TrainingDoc> loadTraining({AssetBundle? bundle}) async {
  final d = _doc;
  if (d != null && bundle == null) return d;
  try {
    final raw = await (bundle ?? rootBundle).loadString('assets/content/glv_training.json');
    return _doc = TrainingDoc.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  } catch (e) {
    debugPrint('Không đọc được glv_training.json: $e');
    return const TrainingDoc();
  }
}

/// Một kết quả tìm: bài + đoạn khớp đầu tiên.
class TrainingHit {
  final TrainingLesson lesson;
  final String snippet;
  final int score;
  const TrainingHit(this.lesson, this.snippet, this.score);
}

/// Tìm không dấu: mọi từ phải có trong bài (tiêu đề hoặc nội dung).
List<TrainingHit> searchTraining(TrainingDoc doc, String query) {
  final terms = foldVi(query).trim().split(RegExp(r'\s+')).where((t) => t.length >= 2).toList();
  if (terms.isEmpty) return const [];
  final out = <TrainingHit>[];
  for (final l in doc.lessons) {
    final title = foldVi(l.title);
    final body = l.blocks.map((b) => foldVi(b.t)).toList();
    final all = '$title\n${body.join('\n')}';
    if (!terms.every(all.contains)) continue;
    // Tiêu đề khớp quan trọng hơn số lần xuất hiện trong bài (giới hạn để bài dài không lấn át).
    var score = title.contains(terms.join(' ')) ? 100 : 0;
    for (final t in terms) {
      if (title.contains(t)) score += 30;
      score += body.where((b) => b.contains(t)).length.clamp(0, 8);
    }
    var snippet = '';
    for (var i = 0; i < body.length; i++) {
      if (terms.any(body[i].contains)) {
        snippet = l.blocks[i].t;
        break;
      }
    }
    out.add(TrainingHit(l, snippet, score));
  }
  out.sort((a, b) => b.score.compareTo(a.score));
  return out;
}

class TrainingScreen extends StatefulWidget {
  const TrainingScreen({super.key});
  @override
  State<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends State<TrainingScreen> {
  TrainingDoc? _doc;
  String _query = '';

  @override
  void initState() {
    super.initState();
    loadTraining().then((d) {
      if (mounted) setState(() => _doc = d);
    });
  }

  @override
  Widget build(BuildContext context) {
    final doc = _doc;
    return TeacherListen(builder: (context) {
      final read = TeacherStore.i.trainingRead;
      final t = Theme.of(context).textTheme;
      if (doc == null) {
        return const AppPage(title: 'Huấn luyện GLV', children: [Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))]);
      }
      final done = doc.lessons.where((l) => read.contains(l.id)).length;
      final hits = searchTraining(doc, _query);
      return AppPage(
        title: 'Huấn luyện GLV',
        children: [
          Row(children: [
            ProgressRing(
              value: doc.lessons.isEmpty ? 0 : done / doc.lessons.length,
              size: 56,
              color: AppColors.leaf,
              center: Text('$done', style: t.titleMedium),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Đã đọc $done/${doc.lessons.length} bài · nguyên văn "Tài liệu huấn luyện giáo lý viên"', style: t.bodyMedium),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('training-search'),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Tìm trong tài liệu (không cần dấu)'),
            onChanged: (v) => setState(() => _query = v),
          ),
          if (_query.trim().length >= 2) ...[
            const SizedBox(height: 10),
            Text('${hits.length} bài có "${_query.trim()}"', style: t.labelLarge),
            const SizedBox(height: 6),
            for (final h in hits)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TapCard(
                  emoji: read.contains(h.lesson.id) ? '✅' : '📘',
                  compact: true,
                  title: h.lesson.label,
                  subtitle: h.snippet,
                  onTap: () => pushPage(context, TrainingLessonScreen(doc: doc, lessonId: h.lesson.id, highlight: _query)),
                ),
              ),
          ] else
            for (final (pid, ptitle) in doc.parts) ...[
              if (doc.lessons.any((l) => l.part == pid)) SectionTitle(ptitle, emoji: _partEmoji(pid)),
              ...staggered([
                for (final l in doc.lessons.where((l) => l.part == pid))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TapCard(
                      key: ValueKey('training-${l.id}'),
                      emoji: read.contains(l.id) ? '✅' : '📘',
                      compact: true,
                      color: read.contains(l.id) ? AppColors.leaf : null,
                      title: 'Bài ${l.num}',
                      subtitle: l.title,
                      onTap: () => pushPage(context, TrainingLessonScreen(doc: doc, lessonId: l.id)),
                    ),
                  ),
              ], stepMs: 30),
            ],
        ],
      );
    });
  }

  static String _partEmoji(String id) => switch (id) {
        'linh_dao' => '🕊️',
        'nhan_ban' => '🤝',
        'than_hoc' => '📜',
        'su_pham' => '🧑‍🏫',
        _ => '🌱',
      };
}

class TrainingLessonScreen extends StatelessWidget {
  final TrainingDoc doc;
  final String lessonId;
  final String highlight;
  const TrainingLessonScreen({super.key, required this.doc, required this.lessonId, this.highlight = ''});

  @override
  Widget build(BuildContext context) {
    final i = doc.lessons.indexWhere((l) => l.id == lessonId);
    if (i < 0) return const AppPage(title: 'Huấn luyện GLV', children: [InfoBox(emoji: '⚠️', text: 'Không tìm thấy bài.')]);
    final l = doc.lessons[i];
    final next = i + 1 < doc.lessons.length ? doc.lessons[i + 1] : null;
    return TeacherListen(builder: (context) {
      final read = TeacherStore.i.trainingRead.contains(l.id);
      final t = Theme.of(context).textTheme;
      final terms = foldVi(highlight).trim().split(RegExp(r'\s+')).where((x) => x.length >= 2).toList();
      return AppPage(
        title: 'Bài ${l.num}',
        bottom: Row(children: [
          Expanded(
            child: BigButton(
              read ? 'Đã đọc ✓' : 'Đánh dấu đã đọc',
              emoji: read ? null : '📗',
              outlined: read,
              onPressed: () => TeacherStore.i.setTrainingRead(l.id, !read),
            ),
          ),
          if (next != null) ...[
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Bài tiếp theo',
              onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => TrainingLessonScreen(doc: doc, lessonId: next.id))),
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
          ],
        ]),
        children: [
          Text(doc.partTitle(l.part), style: t.labelLarge?.copyWith(color: AppColors.inkSoft)),
          const SizedBox(height: 4),
          Text(l.title, style: t.headlineSmall).animate().fadeIn(duration: 300.ms).slideY(begin: .1),
          const SizedBox(height: 12),
          for (final b in l.blocks) _block(context, b, terms),
          const SizedBox(height: 8),
          Text('Nguồn: ${doc.source}', style: t.labelSmall?.copyWith(color: AppColors.inkSoft)),
        ],
      );
    });
  }

  Widget _block(BuildContext context, TrainingBlock b, List<String> terms) {
    final t = Theme.of(context).textTheme;
    final hit = terms.isNotEmpty && terms.any(foldVi(b.t).contains);
    final style = switch (b.k) {
      'h' => t.titleMedium,
      'fn' => t.bodySmall?.copyWith(color: AppColors.inkSoft),
      _ => t.bodyLarge,
    };
    final child = Padding(
      padding: EdgeInsets.only(top: b.k == 'h' ? 14 : 4, bottom: 4, left: b.k == 'li' ? 12 : 0),
      child: SelectableText(b.t, style: style),
    );
    if (!hit) return child;
    return Container(
      decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: .18), borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: child,
    );
  }
}
