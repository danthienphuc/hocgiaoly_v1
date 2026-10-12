// #22 Soạn giáo án theo mẫu 5 bước, điền sẵn từ lessons.json (Lời Chúa nguyên văn, hỏi–đáp, cầu nguyện,
// sinh hoạt chọn từ kho #26, quyết tâm), lưu trên máy, xuất PDF.
// #23 Kho giáo án chung của xứ đoàn (teacher.shared): lọc cấp/bài, "Dùng giáo án này", "Chia sẻ" → plan.put (chờ admin duyệt).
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
import '../learn/learn_common.dart' show cleanText, foldVi;
import 'activities.dart';
import 'teacher_common.dart';
import 'teacher_store.dart';

const planStepNames = ['Lắng nghe Lời Chúa', 'Giáo lý (hỏi – đáp)', 'Cầu nguyện', 'Sinh hoạt', 'Quyết tâm sống'];
const planStepEmojis = ['📖', '💬', '🙏', '🎲', '🌱'];

class PlanStep {
  final String ten;
  final String noiDung;
  const PlanStep(this.ten, this.noiDung);
  Map<String, dynamic> toJson() => {'ten': ten, 'noiDung': noiDung};
}

/// Giáo án của GLV (lưu trên máy trong `teacher_local_v1`).
class LessonPlan {
  final String id;
  final String levelId;
  final String bai;
  final String tieuDe;
  final List<PlanStep> buoc;
  final int updatedAt;

  /// id giáo án gốc trong kho chung (nếu lấy từ kho).
  final String? sharedFrom;
  const LessonPlan({
    required this.id,
    required this.levelId,
    required this.bai,
    required this.tieuDe,
    required this.buoc,
    this.updatedAt = 0,
    this.sharedFrom,
  });

  static String newId() => 'ga${Crockford.random(10).toLowerCase()}';

  LessonPlan copyWith({String? id, String? tieuDe, List<PlanStep>? buoc, int? updatedAt, String? sharedFrom}) => LessonPlan(
        id: id ?? this.id,
        levelId: levelId,
        bai: bai,
        tieuDe: tieuDe ?? this.tieuDe,
        buoc: buoc ?? this.buoc,
        updatedAt: updatedAt ?? this.updatedAt,
        sharedFrom: sharedFrom ?? this.sharedFrom,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'levelId': levelId,
        'bai': bai,
        'tieuDe': tieuDe,
        'buoc': buoc.map((s) => s.toJson()).toList(),
        'updatedAt': updatedAt,
        if (sharedFrom != null) 'sharedFrom': sharedFrom,
      };

  factory LessonPlan.fromJson(Map<String, dynamic> j) => LessonPlan(
        id: '${j['id'] ?? newId()}',
        levelId: '${j['levelId'] ?? ''}',
        bai: '${j['bai'] ?? ''}',
        tieuDe: '${j['tieuDe'] ?? ''}',
        buoc: stepsFromJson(j['buoc']),
        updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
        sharedFrom: j['sharedFrom'] as String?,
      );

  /// Payload `plan.put` (chỉ nội dung giáo án — không có dữ liệu học sinh).
  Map<String, dynamic> toSharePayload() => {
        'id': id,
        'levelId': levelId,
        'bai': bai,
        'tieuDe': tieuDe,
        'buoc': buoc.map((s) => s.toJson()).toList(),
        'chiaSe': true,
      };
}

/// Đọc danh sách bước từ JSON (của máy hoặc `buoc` trong kho chung — có thể là danh sách chuỗi / đối tượng).
List<PlanStep> stepsFromJson(Object? v) {
  if (v is! List) {
    if (v is String && v.trim().isNotEmpty) return [PlanStep('Nội dung', v)];
    return const [];
  }
  return [
    for (final (i, e) in v.indexed)
      if (e is Map)
        PlanStep('${e['ten'] ?? e['title'] ?? (i < planStepNames.length ? planStepNames[i] : 'Bước ${i + 1}')}',
            '${e['noiDung'] ?? e['text'] ?? e['nd'] ?? ''}')
      else if (e != null)
        PlanStep(i < planStepNames.length ? planStepNames[i] : 'Bước ${i + 1}', '$e'),
  ];
}

/// Giáo án 5 bước điền sẵn từ bài học (chép nguyên văn Lời Chúa, hỏi–đáp, lời nguyện, quyết tâm).
LessonPlan defaultPlan(Lesson lesson, {Activity? activity, String? id, int updatedAt = 0}) {
  final v = lesson.verse;
  final word = v != null && v.text.isNotEmpty
      ? '“${v.text}” (${v.ref})'
      : lesson.scriptureRef.isNotEmpty
          ? 'Đọc đoạn Kinh Thánh: ${lesson.scriptureRef}'
          : 'Chọn một đoạn Lời Chúa phù hợp với bài.';
  final qa = lesson.qa.isEmpty
      ? 'Bài này chưa có hỏi–đáp trong app — GLV soạn theo sách giáo lý của chương trình.'
      : [for (final (i, q) in lesson.qa.indexed) '${i + 1}. Hỏi: ${cleanText(q.q)}\nThưa: ${cleanText(q.a)}'].join('\n\n');
  final reflect = lesson.reflect.isEmpty ? '' : '\n\nGợi ý suy nghĩ:\n${lesson.reflect.map((r) => '- $r').join('\n')}';
  final prayer = lesson.prayer ?? 'Mở đầu: Kinh Đức Chúa Thánh Thần.\nKết thúc: Kinh Sáng Danh và lời cảm ơn Chúa theo ý bài.';
  final act = activity?.planText ?? 'Chọn một sinh hoạt phù hợp từ Kho sinh hoạt.';
  final resolve = [
    if ((lesson.practice ?? '').trim().isNotEmpty) 'Quyết tâm: ${lesson.practice!.trim()}',
    if ((lesson.homework ?? '').trim().isNotEmpty) 'Bài tập về nhà: ${lesson.homework!.trim()}',
  ];
  return LessonPlan(
    id: id ?? LessonPlan.newId(),
    levelId: lesson.levelId,
    bai: lesson.id,
    tieuDe: lesson.label,
    updatedAt: updatedAt,
    buoc: [
      PlanStep(planStepNames[0], word),
      PlanStep(planStepNames[1], '$qa$reflect'),
      PlanStep(planStepNames[2], prayer),
      PlanStep(planStepNames[3], act),
      PlanStep(planStepNames[4], resolve.isEmpty ? 'GLV gợi ý một việc làm cụ thể để các em sống bài học trong tuần.' : resolve.join('\n')),
    ],
  );
}

/// Gợi ý sinh hoạt cho bài (đúng lứa tuổi, ưu tiên chủ đề Lời Chúa / Ôn bài).
Activity? suggestActivity(Lesson lesson, List<Activity> items) {
  final lv = Content.i.level(lesson.levelId);
  final band = ageBandForLevel(lv?.ageGroup.name ?? 'chungNhan');
  final fit = items.where((a) => a.fitsAge(band) && a.loai != 'bai_hat').toList();
  for (final topic in const ['Lời Chúa', 'Ôn bài']) {
    final hit = fit.where((a) => a.chuDe.contains(topic)).toList();
    if (hit.isNotEmpty) return hit[(lesson.num) % hit.length];
  }
  return fit.isEmpty ? null : fit.first;
}

String planSubtitle(String levelId, String bai) {
  final lv = Content.i.level(levelId);
  final les = Content.i.lesson(bai);
  return [if (lv != null) lv.short, if (les != null) les.num == 0 ? les.title : 'Bài ${les.num}'].join(' · ');
}

/// PDF giáo án (A4, phông tiếng Việt).
Future<Uint8List> buildPlanPdf(LessonPlan plan, {String glv = '', String tenXu = ''}) async {
  final doc = await PdfKit.document(title: plan.tieuDe);
  doc.addPage(pw.MultiPage(
    pageFormat: PdfKit.a4,
    margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
    header: (ctx) => ctx.pageNumber == 1
        ? pw.SizedBox()
        : pw.Text(pdfSafe(plan.tieuDe), style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
    footer: (ctx) => pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Text('${ctx.pageNumber}/${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
    ),
    build: (ctx) => [
      if (tenXu.isNotEmpty) pw.Text(pdfSafe(tenXu), style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
      pw.Text('GIÁO ÁN', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
      pw.SizedBox(height: 4),
      pw.Text(pdfSafe(plan.tieuDe), style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.Text(pdfSafe([planSubtitle(plan.levelId, plan.bai), if (glv.isNotEmpty) 'GLV $glv'].where((e) => e.isNotEmpty).join(' - ')),
          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey800)),
      pw.SizedBox(height: 14),
      for (final (i, s) in plan.buoc.indexed) ...[
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          color: PdfColors.grey200,
          child: pw.Text(pdfSafe('Bước ${i + 1}. ${s.ten}'), style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        ),
        pw.SizedBox(height: 6),
        for (final para in s.noiDung.split('\n'))
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Text(pdfSafe(para), style: const pw.TextStyle(fontSize: 11.5, lineSpacing: 2)),
          ),
        pw.SizedBox(height: 12),
      ],
    ],
  ));
  return doc.save();
}

// ───────────────────────── Màn hình ─────────────────────────

/// Trung tâm giáo án: soạn mới, giáo án của tôi, kho chung.
class PlansScreen extends StatelessWidget {
  final String? initialLevelId;
  const PlansScreen({super.key, this.initialLevelId});

  Future<void> _new(BuildContext context) async {
    final lop = TeacherStore.i.currentClass;
    final les = await pickLesson(context, levelId: initialLevelId ?? defaultLevelId(lop == null ? null : TeacherStore.i.data(lop)));
    if (les == null || !context.mounted) return;
    final lib = await loadActivities();
    final plan = defaultPlan(les, activity: suggestActivity(les, lib.items), updatedAt: Sync.i.now().millisecondsSinceEpoch);
    if (context.mounted) await pushPage(context, PlanEditorScreen(plan: plan, isNew: true));
  }

  @override
  Widget build(BuildContext context) {
    return TeacherListen(builder: (context) {
      final plans = TeacherStore.i.planJsons.map(LessonPlan.fromJson).toList();
      return AppPage(
        title: 'Giáo án',
        children: [
          Text('Mẫu 5 bước: Lời Chúa → Hỏi–đáp → Cầu nguyện → Sinh hoạt → Quyết tâm. Nội dung điền sẵn nguyên văn từ thủ bản; bạn sửa tuỳ lớp.',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          BigButton('Soạn giáo án mới', emoji: '✍️', onPressed: () => _new(context)),
          const SizedBox(height: 10),
          TapCard(
            emoji: '📚',
            title: 'Kho giáo án chung',
            subtitle: 'Giáo án đã duyệt của xứ đoàn + giáo án bạn đã chia sẻ',
            compact: true,
            onTap: () => pushPage(context, const SharedPlansScreen()),
          ),
          SectionTitle('Giáo án của tôi (${plans.length})', emoji: '🗂️'),
          if (plans.isEmpty)
            const InfoBox(emoji: 'ℹ️', text: 'Chưa có giáo án nào trên máy.')
          else
            ...staggered([
              for (final p in plans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TapCard(
                    key: ValueKey('plan-${p.id}'),
                    emoji: '📝',
                    compact: true,
                    title: p.tieuDe,
                    subtitle: planSubtitle(p.levelId, p.bai),
                    onTap: () => pushPage(context, PlanEditorScreen(plan: p)),
                  ),
                ),
            ]),
        ],
      );
    });
  }
}

class PlanEditorScreen extends StatefulWidget {
  final LessonPlan plan;
  final bool isNew;
  const PlanEditorScreen({super.key, required this.plan, this.isNew = false});
  @override
  State<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

class _PlanEditorScreenState extends State<PlanEditorScreen> {
  late final TextEditingController _title = TextEditingController(text: widget.plan.tieuDe);
  late final List<TextEditingController> _steps = [for (final s in widget.plan.buoc) TextEditingController(text: s.noiDung)];
  late bool _saved = !widget.isNew;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    for (final c in _steps) {
      c.dispose();
    }
    super.dispose();
  }

  LessonPlan get _current => widget.plan.copyWith(
        tieuDe: _title.text.trim().isEmpty ? widget.plan.tieuDe : _title.text.trim(),
        buoc: [for (final (i, s) in widget.plan.buoc.indexed) PlanStep(s.ten, _steps[i].text)],
        updatedAt: Sync.i.now().millisecondsSinceEpoch,
      );

  void _save({bool quiet = false}) {
    TeacherStore.i.putPlanJson(_current.toJson());
    setState(() => _saved = true);
    if (!quiet) showMsg(context, 'Đã lưu giáo án trên máy.');
  }

  Future<void> _pickActivity() async {
    final les = Content.i.lesson(widget.plan.bai);
    final lv = les == null ? null : Content.i.level(les.levelId);
    final a = await Navigator.of(context).push<Activity>(MaterialPageRoute(
      builder: (_) => ActivitiesScreen(pickMode: true, initialAge: lv == null ? null : ageBandForLevel(lv.ageGroup.name)),
    ));
    if (a == null || !mounted) return;
    final i = planStepNames.indexOf('Sinh hoạt');
    if (i >= 0 && i < _steps.length) setState(() => _steps[i].text = a.planText);
    _saved = false;
  }

  Future<void> _pdf({required bool print}) async {
    setState(() => _busy = true);
    try {
      final bytes = await buildPlanPdf(_current, glv: Sync.i.auth.me?.ten ?? '', tenXu: Sync.i.config?.tenXu ?? '');
      final name = 'giao-an-${widget.plan.bai.isEmpty ? widget.plan.id : widget.plan.bai}.pdf';
      print ? await PdfKit.printPdf(bytes, name: name) : await PdfKit.sharePdf(bytes, name: name);
    } catch (e) {
      if (mounted) showErr(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    if (!(Sync.i.configured && Sync.i.auth.state == TeacherAuthState.unlocked)) {
      showMsg(context, 'Cần đăng nhập giáo lý viên để chia sẻ lên kho chung.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chia sẻ giáo án?'),
        content: const Text('Giáo án sẽ được gửi lên kho chung của xứ đoàn. Admin duyệt xong thì GLV khác mới thấy.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Thôi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Chia sẻ')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _save(quiet: true);
    try {
      await Sync.i.teacher.putPlan(_current.toSharePayload());
      if (mounted) showMsg(context, 'Đã gửi giáo án lên kho chung — chờ admin duyệt.');
    } catch (e) {
      if (mounted) showErr(context, e);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá giáo án này?'),
        content: const Text('Chỉ xoá trên máy này (bản đã chia sẻ trong kho chung vẫn giữ).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Thôi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    TeacherStore.i.deletePlan(widget.plan.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AppPage(
      title: 'Soạn giáo án',
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Thêm',
          onSelected: (v) => switch (v) {
            'share_pdf' => _pdf(print: false),
            'delete' => _delete(),
            _ => null,
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'share_pdf', child: Text('Chia sẻ PDF')),
            PopupMenuItem(value: 'delete', child: Text('Xoá giáo án')),
          ],
        ),
      ],
      bottom: Row(children: [
        Expanded(child: BigButton(_saved ? 'Đã lưu' : 'Lưu', emoji: '💾', onPressed: () => _save())),
        const SizedBox(width: 10),
        Expanded(child: BigButton(_busy ? 'Đang tạo…' : 'In PDF', emoji: '🖨️', outlined: true, onPressed: _busy ? null : () => _pdf(print: true))),
      ]),
      children: [
        Text(planSubtitle(widget.plan.levelId, widget.plan.bai), style: t.labelLarge),
        const SizedBox(height: 6),
        TextField(
          key: const ValueKey('plan-title'),
          controller: _title,
          decoration: const InputDecoration(labelText: 'Tên giáo án'),
          onChanged: (_) => setState(() => _saved = false),
        ),
        for (final (i, s) in widget.plan.buoc.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text(i < planStepEmojis.length ? planStepEmojis[i] : '•', style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(child: Text('Bước ${i + 1}. ${s.ten}', style: t.titleMedium)),
                if (s.ten == 'Sinh hoạt') TextButton(onPressed: _pickActivity, child: const Text('Chọn từ kho')),
              ]),
              const SizedBox(height: 6),
              TextField(
                key: ValueKey('plan-step-$i'),
                controller: _steps[i],
                minLines: 2,
                maxLines: 14,
                style: s.ten == planStepNames[0] ? const TextStyle(fontFamily: scriptureFont, fontSize: 18, height: 1.4) : null,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_saved) setState(() => _saved = false);
                },
              ),
            ]),
          ).animate(delay: (60 * i).ms).fadeIn(duration: 250.ms).slideY(begin: .06),
        const SizedBox(height: 16),
        BigButton('Chia sẻ lên kho chung', emoji: '🤝', outlined: true, onPressed: _share),
      ],
    );
  }
}

/// #23 Kho giáo án chung.
class SharedPlansScreen extends StatefulWidget {
  const SharedPlansScreen({super.key});
  @override
  State<SharedPlansScreen> createState() => _SharedPlansScreenState();
}

class _SharedPlansScreenState extends State<SharedPlansScreen> {
  SharedLibrary? _lib;
  String? _error;
  bool _busy = false;
  String? _level;
  bool _mineOnly = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool force = false}) async {
    if (!(Sync.i.configured && Sync.i.auth.state == TeacherAuthState.unlocked)) {
      setState(() => _error = 'Cần đăng nhập giáo lý viên để xem kho giáo án chung.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final lib = await Sync.i.teacher.shared(force: force);
      if (mounted) setState(() => _lib = lib);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _use(SharedPlan p) {
    var steps = stepsFromJson(p.buoc);
    if (steps.isEmpty) steps = [PlanStep('Nội dung', p.link.isEmpty ? '' : 'Tài liệu: ${p.link}')];
    final plan = LessonPlan(
      id: p.cuaToi ? p.id : LessonPlan.newId(),
      levelId: p.levelId,
      bai: p.bai,
      tieuDe: p.tieuDe,
      buoc: steps,
      updatedAt: Sync.i.now().millisecondsSinceEpoch,
      sharedFrom: p.id,
    );
    TeacherStore.i.putPlanJson(plan.toJson());
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlanEditorScreen(plan: plan)));
  }

  Future<void> _detail(SharedPlan p) async {
    final use = await showAppSheet<bool>(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(p.tieuDe, style: Theme.of(context).textTheme.titleLarge),
        Text([planSubtitle(p.levelId, p.bai), if (p.tacGia.isNotEmpty) 'GLV ${p.tacGia}', if (p.ngay.isNotEmpty) p.ngay].join(' · ')),
        const SizedBox(height: 10),
        for (final s in stepsFromJson(p.buoc)) ...[
          Text(s.ten, style: Theme.of(context).textTheme.titleSmall),
          Text(s.noiDung, maxLines: 6, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Builder(builder: (ctx) => BigButton('Dùng giáo án này', emoji: '✅', onPressed: () => Navigator.pop(ctx, true))),
      ]),
    );
    if (use == true && mounted) _use(p);
  }

  @override
  Widget build(BuildContext context) {
    final all = _lib?.giaoAn ?? const <SharedPlan>[];
    final levels = {for (final p in all) p.levelId}.where((l) => l.isNotEmpty).toList()
      ..sort((a, b) => teacherLevels.indexWhere((l) => l.id == a).compareTo(teacherLevels.indexWhere((l) => l.id == b)));
    final q = foldVi(_query.trim());
    final list = all
        .where((p) =>
            (_level == null || p.levelId == _level) &&
            (!_mineOnly || p.cuaToi) &&
            (q.isEmpty || foldVi('${p.tieuDe} ${Content.i.lesson(p.bai)?.title ?? ''}').contains(q)))
        .toList();
    return AppPage(
      title: 'Kho giáo án chung',
      actions: [IconButton(tooltip: 'Làm mới', onPressed: _busy ? null : () => _load(force: true), icon: const Icon(Icons.refresh_rounded))],
      children: [
        if (_error != null) InfoBox(emoji: '⚠️', text: _error!, color: AppColors.rose),
        if (_busy && _lib == null) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        if (_lib != null) ...[
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Tìm theo tên bài'),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: const Text('Mọi cấp'), selected: _level == null, onSelected: (_) => setState(() => _level = null)),
              ),
              for (final l in levels)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(Content.i.level(l)?.short ?? l),
                    selected: _level == l,
                    onSelected: (_) => setState(() => _level = l),
                  ),
                ),
              FilterChip(label: const Text('Của tôi'), selected: _mineOnly, onSelected: (v) => setState(() => _mineOnly = v)),
            ]),
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const InfoBox(emoji: 'ℹ️', text: 'Chưa có giáo án phù hợp. Hãy soạn và chia sẻ giáo án đầu tiên!')
          else
            ...staggered([
              for (final p in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TapCard(
                    key: ValueKey('shared-${p.id}'),
                    emoji: p.duyet ? '📗' : '⏳',
                    compact: true,
                    color: p.duyet ? AppColors.leaf : const Color(0xFFD99A1E),
                    title: p.tieuDe,
                    subtitle: [
                      planSubtitle(p.levelId, p.bai),
                      if (p.tacGia.isNotEmpty) p.cuaToi ? 'của tôi' : 'GLV ${p.tacGia}',
                      p.duyet ? 'Đã duyệt' : 'Chờ admin duyệt',
                    ].where((e) => e.isNotEmpty).join(' · '),
                    onTap: () => _detail(p),
                  ),
                ),
            ]),
        ],
      ],
    );
  }
}
