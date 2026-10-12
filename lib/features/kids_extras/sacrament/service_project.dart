// 🔥 Dự án phục vụ: lập kế hoạch (vấn đề · ai được giúp · các bước · ngày), nhật ký tiến độ, suy niệm cuối.
// Lưu trong máy qua AppState.extraGet/extraSet (khoá 'kx_service'); không đồng bộ đi đâu.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../core/profile.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../kx_common.dart';
import '../kx_data.dart';

const _key = 'kx_service';
const _doneKey = 'kx_service_done';

class ServiceProjectScreen extends StatefulWidget {
  const ServiceProjectScreen({super.key});
  @override
  State<ServiceProjectScreen> createState() => _ServiceProjectScreenState();
}

class _ServiceProjectScreenState extends State<ServiceProjectScreen> {
  final _problem = TextEditingController();
  final _who = TextEditingController();
  final List<String> _steps = [];
  DateTime? _date;

  @override
  void dispose() {
    _problem.dispose();
    _who.dispose();
    super.dispose();
  }

  Map<String, dynamic>? get _project {
    final m = AppState.i.extraGet<Map>(_key);
    return m == null ? null : Map<String, dynamic>.from(m);
  }

  void _save(Map<String, dynamic> p) => AppState.i.extraSet(_key, p);

  String _nice(String? ymdStr) {
    if (ymdStr == null) return '';
    try {
      return DateFormat('d/M/y', 'vi').format(parseYmd(ymdStr));
    } catch (_) {
      return ymdStr;
    }
  }

  Future<void> _pickDate() async {
    final today = AppState.i.today;
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? today.add(const Duration(days: 21)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Ngày hoàn thành dự kiến',
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _addStepDraft() async {
    final s = await askText(context, title: _hint('stepHint', 'Bước tiếp theo'), action: 'Thêm');
    if (s != null) setState(() => _steps.add(s));
  }

  void _create() {
    HapticFeedback.mediumImpact();
    _save({
      'problem': _problem.text.trim(),
      'who': _who.text.trim(),
      'steps': [for (final s in _steps) {'t': s, 'd': false}],
      'date': _date == null ? null : ymd(_date!),
      'log': <Map<String, dynamic>>[],
      'created': ymd(AppState.i.today),
    });
    AppState.i.celebrate('🤲', 'Dự án đã bắt đầu!', 'Mỗi bước nhỏ đều đáng giá.');
    setState(() {});
  }

  String _hint(String k, String fallback) {
    final v = KidsExtras.data.service[k];
    return v is String && v.isNotEmpty ? v : fallback;
  }

  @override
  Widget build(BuildContext context) => KxLoader(
        builder: (context) => ListenableBuilder(
          listenable: AppState.i,
          builder: (context, _) {
            final p = _project;
            return AppPage(
              title: 'Dự án phục vụ',
              bottom: p == null
                  ? BigButton('Lưu kế hoạch',
                      key: const ValueKey('service-create'),
                      emoji: '🚀',
                      onPressed: _problem.text.trim().isEmpty ? null : _create)
                  : null,
              children: p == null ? _planForm(context) : _projectView(context, p),
            );
          },
        ),
      );

  List<Widget> _planForm(BuildContext context) {
    final d = KidsExtras.data;
    final t = Theme.of(context).textTheme;
    return [
      FeatureBanner(
        emoji: '🤲',
        title: 'Lên kế hoạch phục vụ',
        subtitle: '${d.service['intro'] ?? ''}',
        color: AppColors.leaf,
      ),
      const SizedBox(height: 12),
      Text('Gợi ý', style: t.labelLarge),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final idea in d.serviceList('ideas'))
          ActionChip(
            label: Text(idea),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onPressed: () => setState(() => _problem.text = idea),
          ),
      ]),
      const SizedBox(height: 12),
      Text('1. ${_hint('problemHint', 'Vấn đề')}', style: t.titleSmall),
      const SizedBox(height: 6),
      TextField(
        key: const ValueKey('service-problem'),
        controller: _problem,
        onChanged: (_) => setState(() {}),
        minLines: 1,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'vd. Các em lớp nhỏ chưa có sách đọc'),
      ),
      const SizedBox(height: 12),
      Text('2. ${_hint('whoHint', 'Ai được giúp')}', style: t.titleSmall),
      const SizedBox(height: 6),
      TextField(
        key: const ValueKey('service-who'),
        controller: _who,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'vd. 10 em lớp Khai Tâm'),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: Text('3. Các bước (${_steps.length})', style: t.titleSmall)),
        TextButton.icon(onPressed: _addStepDraft, icon: const Icon(Icons.add_rounded), label: const Text('Thêm bước')),
      ]),
      for (var i = 0; i < _steps.length; i++)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(radius: 16, child: Text('${i + 1}')),
          title: Text(_steps[i]),
          trailing: IconButton(
            tooltip: 'Xoá bước',
            onPressed: () => setState(() => _steps.removeAt(i)),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: Text('4. Ngày hoàn thành: ${_date == null ? 'chưa chọn' : _nice(ymd(_date!))}', style: t.titleSmall)),
        TextButton.icon(onPressed: _pickDate, icon: const Icon(Icons.event_rounded), label: const Text('Chọn ngày')),
      ]),
      const SizedBox(height: 10),
      KxPanel(color: AppColors.gold, child: Text('⚠️ ${_hint('safety', '')}', style: t.bodyMedium)),
      const SizedBox(height: 10),
      const Center(child: DraftTag(compact: true)),
    ];
  }

  List<Widget> _projectView(BuildContext context, Map<String, dynamic> p) {
    final t = Theme.of(context).textTheme;
    final steps = [for (final s in (p['steps'] as List? ?? const [])) Map<String, dynamic>.from(s as Map)];
    final log = [for (final s in (p['log'] as List? ?? const [])) Map<String, dynamic>.from(s as Map)];
    final done = steps.where((s) => s['d'] == true).length;
    final reflection = p['reflection'] as String?;
    final verseLesson = Content.i.lesson('${KidsExtras.data.service['verseLessonId'] ?? ''}');
    final daysLeft = p['date'] == null ? null : parseYmd(p['date'] as String).difference(AppState.i.today).inDays;
    return [
      KxPanel(
        key: const ValueKey('service-summary'),
        color: AppColors.leaf,
        child: Row(children: [
          ProgressRing(
            value: steps.isEmpty ? 0 : done / steps.length,
            size: 72,
            color: AppColors.leaf,
            center: Text('$done/${steps.length}', style: t.titleSmall),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p['problem']}', style: t.titleMedium),
              if ('${p['who'] ?? ''}'.isNotEmpty) Text('Giúp: ${p['who']}', style: t.bodyMedium),
              if (daysLeft != null)
                Text(daysLeft >= 0 ? 'Còn $daysLeft ngày · ${_nice(p['date'] as String)}' : 'Hạn: ${_nice(p['date'] as String)}',
                    style: t.labelLarge),
            ]),
          ),
        ]),
      ).animate().fadeIn(duration: kxDur(context, 350.ms)),
      SectionTitle('Các bước', emoji: '🪜',
          trailing: IconButton(
            tooltip: 'Thêm bước',
            onPressed: () async {
              final s = await askText(context, title: _hint('stepHint', 'Bước tiếp theo'), action: 'Thêm');
              if (s == null) return;
              _save({...p, 'steps': [...steps, {'t': s, 'd': false}]});
            },
            icon: const Icon(Icons.add_circle_outline_rounded),
          )),
      if (steps.isEmpty) Text('Chưa có bước nào — thêm bước đầu tiên nhé.', style: t.bodyMedium),
      for (var i = 0; i < steps.length; i++)
        CheckboxListTile(
          key: ValueKey('service-step-$i'),
          contentPadding: EdgeInsets.zero,
          value: steps[i]['d'] == true,
          title: Text('${steps[i]['t']}',
              style: TextStyle(decoration: steps[i]['d'] == true ? TextDecoration.lineThrough : null)),
          onChanged: (v) {
            HapticFeedback.selectionClick();
            final next = [...steps];
            next[i] = {...steps[i], 'd': v == true};
            _save({...p, 'steps': next});
          },
        ),
      SectionTitle('Nhật ký tiến độ', emoji: '📓',
          trailing: IconButton(
            key: const ValueKey('service-log-add'),
            tooltip: 'Ghi tiến độ',
            onPressed: () async {
              final s = await askText(context, title: 'Hôm nay dự án tiến tới đâu?', maxLines: 5);
              if (s == null) return;
              _save({...p, 'log': [{'d': ymd(AppState.i.today), 't': s}, ...log]});
            },
            icon: const Icon(Icons.edit_note_rounded),
          )),
      if (log.isEmpty) Text('Chưa có ghi chép.', style: t.bodyMedium),
      ...staggered([
        for (final l in log.take(30))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TapCard(emoji: '📝', title: '${l['t']}', subtitle: _nice(l['d'] as String?), compact: true, color: AppColors.leaf),
          ),
      ]),
      SectionTitle('Suy niệm cuối', emoji: '💭'),
      if (verseLesson?.verse != null) ...[
        ScriptureCard.verse(verseLesson!.verse!, label: 'Lời Chúa · ${verseLesson.title}'),
        const SizedBox(height: 10),
      ],
      for (final q in KidsExtras.data.serviceList('reflection'))
        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $q', style: t.bodyMedium)),
      const SizedBox(height: 8),
      if (reflection == null)
        BigButton('Viết suy niệm cuối', key: const ValueKey('service-reflect'), emoji: '✍️', onPressed: () async {
          final s = await askText(context, title: 'Suy niệm sau dự án', maxLines: 10);
          if (s == null) return;
          _save({...p, 'reflection': s, 'finished': ymd(AppState.i.today)});
          AppState.i.addFlower(FlowerKind.deed, note: 'Dự án phục vụ: ${p['problem']}', celebrate: true);
        })
      else ...[
        KxPanel(color: AppColors.grape, child: Text(reflection, style: t.bodyLarge)),
        const SizedBox(height: 10),
        BigButton('Bắt đầu dự án mới', key: const ValueKey('service-new'), emoji: '🌱', outlined: true, onPressed: () {
          AppState.i.extraSet(_doneKey, (AppState.i.extraGet<num>(_doneKey) ?? 0).toInt() + 1);
          AppState.i.extraSet(_key, null);
          _problem.clear();
          _who.clear();
          _steps.clear();
          _date = null;
          setState(() {});
        }),
      ],
      const SizedBox(height: 12),
      const Center(child: DraftTag(compact: true)),
    ];
  }
}
