// #24 Tạo đề kiểm tra: chọn bài, số câu; app trộn đề theo mã đề (101, 102…) — trắc nghiệm sinh từ hỏi–đáp
// (dùng lại mcqFor của learn_common), tự luận có dòng kẻ; PDF đề + đáp án.
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/pdf_kit.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart' show cleanText, foldVi, levelEmoji, mcqFor;
import 'teacher_common.dart';
import 'teacher_store.dart';

const optionLetters = ['A', 'B', 'C', 'D', 'E', 'F'];

class ExamQuestion {
  final String qaId;
  final String prompt;
  final List<String> options;
  final int correct;
  const ExamQuestion({required this.qaId, required this.prompt, required this.options, required this.correct});
  String get correctLetter => optionLetters[correct];
}

class EssayQuestion {
  final String qaId;
  final String prompt;

  /// Đáp án gợi ý (nguyên văn hỏi–đáp) — chỉ in trong tờ đáp án.
  final String answer;
  final int lines;
  const EssayQuestion({required this.qaId, required this.prompt, required this.answer, this.lines = 5});
}

/// Thông số đề: các mã đề cùng thông số có CÙNG bộ câu hỏi, chỉ khác thứ tự câu và thứ tự phương án.
class ExamSpec {
  final String levelId;
  final List<String> lessonIds;
  final int mcqCount;
  final int essayCount;

  /// Hạt giống chọn bộ câu hỏi ("Đổi bộ câu hỏi" = đổi seed).
  final int seed;
  final String title;
  const ExamSpec({required this.levelId, required this.lessonIds, this.mcqCount = 10, this.essayCount = 2, this.seed = 1, this.title = 'Kiểm tra giáo lý'});
}

class Exam {
  final int code;
  final String title;
  final List<ExamQuestion> mcq;
  final List<EssayQuestion> essays;
  const Exam({required this.code, required this.title, required this.mcq, required this.essays});

  /// "1A 2C 3B…" để chấm nhanh.
  String get answerKey => [for (final (i, q) in mcq.indexed) '${i + 1}${q.correctLetter}'].join(' ');
}

/// Hỏi–đáp của các bài đã chọn (theo thứ tự bài), bỏ câu trùng nội dung.
List<QA> examPool(String levelId, Iterable<String> lessonIds) {
  final lv = Content.i.level(levelId);
  if (lv == null) return const [];
  final want = lessonIds.toSet();
  final seen = <String>{};
  return [
    for (final l in lv.lessons)
      if (want.contains(l.id))
        for (final q in l.qa)
          if (cleanText(q.q).isNotEmpty && cleanText(q.a).isNotEmpty && seen.add(foldVi(cleanText(q.q)).replaceAll(RegExp(r'[^a-z0-9]'), ''))) q,
  ];
}

/// Dựng một mã đề (hàm thuần, tất định theo [spec] + [code]).
Exam buildExam(ExamSpec spec, int code) {
  final pool = examPool(spec.levelId, spec.lessonIds);
  final picked = [...pool]..shuffle(Random(spec.seed));
  final mcqQs = picked.take(spec.mcqCount).toList();
  final essayQs = picked.skip(mcqQs.length).take(spec.essayCount).toList();
  final r = Random(spec.seed * 7919 + code * 104729);
  final order = [...mcqQs]..shuffle(r);
  final mcq = <ExamQuestion>[];
  for (final q in order) {
    final m = mcqFor(q, spec.levelId, r, maxLen: 180);
    // Bỏ phương án trùng nội dung (giữ đáp án đúng), rồi tính lại vị trí đáp án.
    final right = m.options[m.correct];
    String norm(String s) => foldVi(s).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
    final seen = {norm(right)};
    final opts = <String>[];
    for (final o in m.options) {
      if (identical(o, right) || o == right) {
        if (!opts.contains(right)) opts.add(right);
      } else if (seen.add(norm(o))) {
        opts.add(o);
      }
    }
    mcq.add(ExamQuestion(qaId: q.id, prompt: m.prompt, options: opts, correct: opts.indexOf(right)));
  }
  final essayOrder = [...essayQs]..shuffle(r);
  final essays = [
    for (final q in essayOrder)
      EssayQuestion(qaId: q.id, prompt: cleanText(q.q), answer: cleanText(q.a), lines: (cleanText(q.a).length / 70).ceil().clamp(3, 8)),
  ];
  return Exam(code: code, title: spec.title, mcq: mcq, essays: essays);
}

/// Mã đề 101, 102, …
List<int> examCodes(int n) => [for (var i = 0; i < n; i++) 101 + i];

// ───────────────────────── PDF ─────────────────────────

pw.Widget _header(Exam e, {String tenXu = '', String lop = '', bool key = false}) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(pdfSafe(tenXu.isEmpty ? 'Ban Giáo lý' : tenXu), style: const pw.TextStyle(fontSize: 10)),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: pw.BoxDecoration(border: pw.Border.all(width: .8)),
          child: pw.Text('Mã đề ${e.code}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        ),
      ]),
      pw.SizedBox(height: 8),
      pw.Center(child: pw.Text(pdfSafe(key ? 'ĐÁP ÁN - ${e.title}' : e.title).toUpperCase(), style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold))),
      if (lop.isNotEmpty) pw.Center(child: pw.Text(pdfSafe('Lớp $lop'), style: const pw.TextStyle(fontSize: 11))),
      pw.SizedBox(height: 8),
      if (!key) ...[
        pw.Text('Tên thánh và họ tên: ......................................................................................................'),
        pw.SizedBox(height: 4),
        pw.Text('Điểm: ............   Lời phê của giáo lý viên: ..................................................................'),
        pw.SizedBox(height: 10),
      ],
    ]);

/// PDF đề thi: mỗi mã đề bắt đầu trang mới.
Future<Uint8List> buildExamPdf(List<Exam> exams, {String tenXu = '', String lop = ''}) async {
  final doc = await PdfKit.document(title: exams.isEmpty ? 'Đề kiểm tra' : exams.first.title);
  for (final e in exams) {
    doc.addPage(pw.MultiPage(
      pageFormat: PdfKit.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 32, 40, 32),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Mã đề ${e.code} - trang ${ctx.pageNumber}', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
      ),
      build: (ctx) => [
        _header(e, tenXu: tenXu, lop: lop),
        if (e.mcq.isNotEmpty) pw.Text('I. TRẮC NGHIỆM - khoanh tròn chữ cái trước câu trả lời đúng', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        for (final (i, q) in e.mcq.indexed)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(pdfSafe('Câu ${i + 1}. ${q.prompt}'), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11.5)),
              for (final (j, o) in q.options.indexed)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 14, top: 2),
                  child: pw.Text(pdfSafe('${optionLetters[j]}. ${o.replaceAll('\n', ' ')}'), style: const pw.TextStyle(fontSize: 11)),
                ),
            ]),
          ),
        if (e.essays.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          pw.Text('${e.mcq.isEmpty ? 'I' : 'II'}. TỰ LUẬN', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          for (final (i, q) in e.essays.indexed)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
                pw.Text(pdfSafe('Câu ${i + 1}. ${q.prompt}'), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11.5)),
                for (var k = 0; k < q.lines; k++)
                  pw.Container(height: 22, decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey500, width: .5)))),
              ]),
            ),
        ],
      ],
    ));
  }
  return doc.save();
}

/// PDF đáp án: bảng đáp án trắc nghiệm từng mã đề + đáp án gợi ý tự luận (nguyên văn hỏi–đáp).
Future<Uint8List> buildAnswerKeyPdf(List<Exam> exams, {String tenXu = '', String lop = ''}) async {
  final doc = await PdfKit.document(title: 'Đáp án');
  for (final e in exams) {
    doc.addPage(pw.MultiPage(
      pageFormat: PdfKit.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 32, 40, 32),
      build: (ctx) => [
        _header(e, tenXu: tenXu, lop: lop, key: true),
        if (e.mcq.isNotEmpty) ...[
          pw.Text('I. Trắc nghiệm', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Table(
            border: pw.TableBorder.all(width: .5, color: PdfColors.grey600),
            children: [
              for (var row = 0; row * 10 < e.mcq.length; row++) ...[
                pw.TableRow(children: [
                  for (var c = 0; c < 10; c++)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(row * 10 + c < e.mcq.length ? '${row * 10 + c + 1}' : '', textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 10)),
                    ),
                ]),
                pw.TableRow(children: [
                  for (var c = 0; c < 10; c++)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(row * 10 + c < e.mcq.length ? e.mcq[row * 10 + c].correctLetter : '',
                          textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                    ),
                ]),
              ],
            ],
          ),
          pw.SizedBox(height: 12),
        ],
        if (e.essays.isNotEmpty) ...[
          pw.Text('${e.mcq.isEmpty ? 'I' : 'II'}. Tự luận - đáp án gợi ý', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          for (final (i, q) in e.essays.indexed) ...[
            pw.Text(pdfSafe('Câu ${i + 1}. ${q.prompt}'), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
            pw.Padding(padding: const pw.EdgeInsets.only(left: 10, bottom: 8, top: 2), child: pw.Text(pdfSafe(q.answer), style: const pw.TextStyle(fontSize: 11))),
          ],
        ],
      ],
    ));
  }
  return doc.save();
}

// ───────────────────────── Màn hình ─────────────────────────

class ExamScreen extends StatefulWidget {
  final String? levelId;
  const ExamScreen({super.key, this.levelId});
  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  late String _level;
  final Set<String> _lessons = {};
  int _mcq = 10;
  int _essay = 2;
  int _codes = 2;
  int _seed = 1;
  bool _busy = false;
  late final TextEditingController _title = TextEditingController(text: 'Kiểm tra giáo lý');

  @override
  void initState() {
    super.initState();
    final lop = TeacherStore.i.currentClass;
    final d = lop == null ? null : TeacherStore.i.data(lop);
    _level = widget.levelId ?? defaultLevelId(d);
    if (!(Content.i.level(_level)?.hasQa ?? false)) {
      final withQa = teacherLevels.where((l) => l.hasQa).toList();
      if (withQa.isNotEmpty) _level = withQa.first.id;
    }
    _seed = Sync.i.now().millisecondsSinceEpoch % 100000;
    _defaultLessons();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _defaultLessons() {
    _lessons.clear();
    final lv = Content.i.level(_level);
    _lessons.addAll((lv?.lessons ?? const <Lesson>[]).where((l) => l.hasQa).take(5).map((l) => l.id));
  }

  ExamSpec get _spec => ExamSpec(
      levelId: _level,
      lessonIds: _lessons.toList(),
      mcqCount: _mcq,
      essayCount: _essay,
      seed: _seed,
      title: _title.text.trim().isEmpty ? 'Kiểm tra giáo lý' : _title.text.trim());

  Future<void> _export({required bool answers}) async {
    setState(() => _busy = true);
    try {
      final exams = [for (final c in examCodes(_codes)) buildExam(_spec, c)];
      final lop = TeacherStore.i.currentClass;
      final d = lop == null ? null : TeacherStore.i.data(lop);
      final tenXu = Sync.i.config?.tenXu ?? '';
      final className = d == null ? '' : (d.lop.ten.isEmpty ? d.lop.ma : d.lop.ten);
      final bytes = answers
          ? await buildAnswerKeyPdf(exams, tenXu: tenXu, lop: className)
          : await buildExamPdf(exams, tenXu: tenXu, lop: className);
      await PdfKit.printPdf(bytes, name: answers ? 'dap-an.pdf' : 'de-kiem-tra.pdf');
    } catch (e) {
      if (mounted) showErr(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lv = Content.i.level(_level);
    final pool = examPool(_level, _lessons);
    final mcqN = min(_mcq, pool.length);
    final essayN = min(_essay, max(0, pool.length - mcqN));
    final preview = pool.isEmpty ? null : buildExam(_spec, 101);
    final t = Theme.of(context).textTheme;
    return AppPage(
      title: 'Đề kiểm tra',
      bottom: Row(children: [
        Expanded(
          child: BigButton(_busy ? 'Đang tạo…' : 'In đề', emoji: '🖨️', onPressed: _busy || pool.isEmpty ? null : () => _export(answers: false)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: BigButton('Đáp án', emoji: '🔑', outlined: true, onPressed: _busy || pool.isEmpty ? null : () => _export(answers: true)),
        ),
      ]),
      children: [
        TextField(controller: _title, decoration: const InputDecoration(labelText: 'Tiêu đề đề kiểm tra'), onChanged: (_) => setState(() {})),
        const SectionTitle('Cấp', emoji: '📚'),
        SizedBox(
          height: 48,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final l in teacherLevels.where((l) => l.hasQa))
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${levelEmoji(l)} ${l.short}'),
                  selected: l.id == _level,
                  onSelected: (_) => setState(() {
                    _level = l.id;
                    _defaultLessons();
                  }),
                ),
              ),
          ]),
        ),
        SectionTitle('Bài (${_lessons.length}) · ${pool.length} câu hỏi', emoji: '📝'),
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .4),
          borderRadius: BorderRadius.circular(AppSpace.radiusSm),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: ListView(shrinkWrap: true, children: [
              for (final l in (lv?.lessons ?? const <Lesson>[]).where((l) => l.hasQa))
                CheckboxListTile(
                  key: ValueKey('exam-lesson-${l.id}'),
                  value: _lessons.contains(l.id),
                  title: Text(l.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${l.qa.length} câu'),
                  onChanged: (v) => setState(() => v == true ? _lessons.add(l.id) : _lessons.remove(l.id)),
                ),
            ]),
          ),
        ),
        const SectionTitle('Số câu trắc nghiệm', emoji: '🔘'),
        _seg([5, 10, 15, 20], _mcq, (v) => setState(() => _mcq = v)),
        const SectionTitle('Số câu tự luận', emoji: '✍️'),
        _seg([0, 1, 2, 3], _essay, (v) => setState(() => _essay = v)),
        const SectionTitle('Số mã đề', emoji: '🔀'),
        _seg([1, 2, 3, 4], _codes, (v) => setState(() => _codes = v)),
        const SizedBox(height: 6),
        Text('Mã đề: ${examCodes(_codes).join(', ')} — cùng bộ câu hỏi, khác thứ tự câu và phương án.', style: t.bodyMedium),
        if (pool.length < _mcq + _essay && pool.isNotEmpty) ...[
          const SizedBox(height: 8),
          InfoBox(emoji: 'ℹ️', text: 'Các bài đã chọn chỉ có ${pool.length} câu: đề sẽ có $mcqN câu trắc nghiệm, $essayN câu tự luận.'),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: pool.isEmpty ? null : () => setState(() => _seed = (_seed * 31 + 17) % 1000003),
            icon: const Icon(Icons.shuffle_rounded),
            label: const Text('Đổi bộ câu hỏi'),
          ),
        ),
        if (preview != null) ...[
          SectionTitle('Xem trước mã đề 101', emoji: '👀'),
          for (final (i, q) in preview.mcq.take(3).indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Câu ${i + 1}. ${q.prompt}', style: t.titleSmall),
                for (final (j, o) in q.options.indexed)
                  Text('${optionLetters[j]}. $o',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodyMedium?.copyWith(fontWeight: j == q.correct ? FontWeight.w800 : null)),
              ]),
            ).animate(delay: (80 * i).ms).fadeIn(duration: 250.ms),
          Text('Đáp án: ${preview.answerKey}', style: t.labelLarge),
        ],
      ],
    );
  }

  Widget _seg(List<int> values, int selected, ValueChanged<int> onChanged) => SegmentedButton<int>(
        segments: [for (final v in values) ButtonSegment(value: v, label: Text('$v'))],
        selected: {selected},
        showSelectedIcon: false,
        onSelectionChanged: (s) => onChanged(s.first),
      );
}
