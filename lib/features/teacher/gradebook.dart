// #21 Sổ điểm: chọn cột (loại + đợt), danh sách em với ô điểm, bàn phím số + "Tiếp", hạnh kiểm bằng chip T/K/TB/Y.
// Lưu = 1 op score.put (chỉ các ô đã đổi); hoạt động ngoại tuyến qua hàng đợi.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/content.dart';
import '../../core/sync/sync.dart';
import '../../ui/sync_badge.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'teacher_common.dart';
import 'teacher_store.dart';

const scoreKinds = ['mieng', '15p', '1t', 'hk', 'hanh_kiem'];
const conductGrades = ['T', 'K', 'TB', 'Y'];

String scoreKindLabel(String loai) => switch (loai) {
      'mieng' => 'Miệng',
      '15p' => '15 phút',
      '1t' => '1 tiết',
      'hk' => 'Học kỳ',
      'hanh_kiem' => 'Hạnh kiểm',
      _ => loai,
    };

String conductLabel(String g) => switch (g) {
      'T' => 'Tốt',
      'K' => 'Khá',
      'TB' => 'Trung bình',
      'Y' => 'Yếu',
      _ => g,
    };

/// Một cột điểm (loại + đợt).
class ScoreColumn {
  final String loai;
  final String dot;
  const ScoreColumn(this.loai, this.dot);
  bool get isConduct => loai == 'hanh_kiem';
  String get label => '${scoreKindLabel(loai)} · ${RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dot) ? shortDay(dot) : dot}';
  @override
  bool operator ==(Object other) => other is ScoreColumn && other.loai == loai && other.dot == dot;
  @override
  int get hashCode => Object.hash(loai, dot);
}

/// Các cột đã có trong sổ (mới nhất trước).
List<ScoreColumn> scoreColumns(TeacherClassData d) {
  final set = <ScoreColumn>{for (final r in d.diem) ScoreColumn(r.loai, r.dot)};
  return set.toList()
    ..sort((a, b) {
      final c = b.dot.compareTo(a.dot);
      return c != 0 ? c : scoreKinds.indexOf(a.loai).compareTo(scoreKinds.indexOf(b.loai));
    });
}

/// Chuẩn hoá điểm nhập: "8,5" → "8.5"; null nếu không hợp lệ (ngoài 0–10). Chuỗi rỗng = xoá ô.
String? normalizeScore(String raw) {
  final s = raw.trim().replaceAll(',', '.');
  if (s.isEmpty) return '';
  if (!RegExp(r'^\d{1,2}(\.\d{0,2})?$').hasMatch(s)) return null;
  final v = double.tryParse(s);
  if (v == null || v < 0 || v > 10) return null;
  final t = s.endsWith('.') ? s.substring(0, s.length - 1) : s;
  return t;
}

class GradebookScreen extends StatefulWidget {
  final String? lop;
  const GradebookScreen({super.key, this.lop});
  @override
  State<GradebookScreen> createState() => _GradebookScreenState();
}

class _GradebookScreenState extends State<GradebookScreen> {
  late String? _lop = widget.lop ?? TeacherStore.i.currentClass;
  ScoreColumn? _col;

  /// "hs|loai|dot" → giá trị mới (chưa lưu).
  final Map<String, String> _edits = {};
  int _sel = 0;
  bool _replace = true;
  bool _saving = false;

  /// Mặc định: cột điểm miệng hôm nay (các cột cũ chọn ở hàng chip).
  ScoreColumn _defaultColumn(TeacherClassData d) => ScoreColumn('mieng', ymd(teacherToday()));

  String _key(String hs, ScoreColumn c) => '$hs|${c.loai}|${c.dot}';

  String _stored(TeacherClassData d, String hs, ScoreColumn c) {
    for (final r in d.diem) {
      if (r.hs == hs && r.loai == c.loai && r.dot == c.dot) return r.diem;
    }
    return '';
  }

  String _value(TeacherClassData d, String hs, ScoreColumn c) => _edits[_key(hs, c)] ?? _stored(d, hs, c);

  void _edit(TeacherClassData d, String hs, ScoreColumn c, String v) {
    setState(() {
      if (v == _stored(d, hs, c)) {
        _edits.remove(_key(hs, c));
      } else {
        _edits[_key(hs, c)] = v;
      }
    });
  }

  void _key0(TeacherClassData d, String k) {
    final students = d.activeStudents;
    if (students.isEmpty || _col == null) return;
    final s = students[_sel.clamp(0, students.length - 1)];
    final cur = _value(d, s.ma, _col!);
    String next;
    switch (k) {
      case '⌫':
        next = _replace ? '' : (cur.isEmpty ? '' : cur.substring(0, cur.length - 1));
      case 'C':
        next = '';
      case '10':
        next = '10';
      case '.':
        next = _replace || cur.isEmpty ? '0.' : (cur.contains('.') ? cur : '$cur.');
      default:
        next = _replace ? k : '$cur$k';
    }
    final norm = next.endsWith('.') ? (normalizeScore(next) == null ? null : next) : normalizeScore(next);
    if (norm == null) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.selectionClick();
    _replace = false;
    _edit(d, s.ma, _col!, norm);
  }

  void _next(TeacherClassData d) {
    final n = d.activeStudents.length;
    if (n == 0) return;
    final s = d.activeStudents[_sel.clamp(0, n - 1)];
    final v = _value(d, s.ma, _col!);
    if (v.endsWith('.')) _edit(d, s.ma, _col!, v.substring(0, v.length - 1));
    setState(() {
      if (_sel < n - 1) {
        _sel++;
      } else {
        showMsg(context, 'Đã đến em cuối danh sách.');
      }
      _replace = true;
    });
  }

  Future<void> _newColumn() async {
    final c = await showAppSheet<ScoreColumn>(context, child: _NewColumnSheet(today: teacherToday()));
    if (c != null) {
      setState(() {
        _col = c;
        _sel = 0;
        _replace = true;
      });
    }
  }

  Future<void> _save(TeacherClassData d) async {
    if (_edits.isEmpty) return;
    final items = <ScoreItem>[];
    for (final e in _edits.entries) {
      final p = e.key.split('|');
      var v = e.value;
      if (v.endsWith('.')) v = v.substring(0, v.length - 1);
      items.add(ScoreItem(hs: p[0], loai: p[1], dot: p.sublist(2).join('|'), diem: v));
    }
    setState(() => _saving = true);
    try {
      await Sync.i.teacher.putScores(d.lop.ma, items);
      if (!mounted) return;
      setState(_edits.clear);
      showMsg(context, 'Đã lưu ${items.length} ô điểm. App sẽ tự gửi khi có mạng.');
    } catch (e) {
      if (mounted) showErr(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmLeave() async {
    if (_edits.isEmpty) return true;
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bỏ điểm chưa lưu?'),
        content: Text('Có ${_edits.length} ô điểm chưa lưu.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ở lại')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Bỏ')),
        ],
      ),
    );
    return r == true;
  }

  @override
  Widget build(BuildContext context) {
    return TeacherListen(builder: (context) {
      final lop = _lop;
      final d = lop == null ? null : TeacherStore.i.data(lop);
      if (d == null) {
        return AppPage(title: 'Sổ điểm', children: [ClassDataGate(lop: lop, builder: (_, __) => const SizedBox())]);
      }
      final col = _col ??= _defaultColumn(d);
      final students = d.activeStudents;
      if (_sel >= students.length) _sel = 0;
      return PopScope(
        canPop: _edits.isEmpty,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final nav = Navigator.of(context);
          if (await _confirmLeave()) {
            setState(_edits.clear);
            nav.pop();
          }
        },
        child: Scaffold(
          appBar: AppBar(title: const Text('Sổ điểm'), actions: const [Padding(padding: EdgeInsets.only(right: 8), child: SyncBadge())]),
          body: SafeArea(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  ClassChooser(
                      value: _lop,
                      onChanged: (l) => setState(() {
                            _lop = l;
                            _col = null;
                            _sel = 0;
                          })),
                  SizedBox(
                    height: 48,
                    child: ListView(scrollDirection: Axis.horizontal, children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(avatar: const Icon(Icons.add_rounded, size: 18), label: const Text('Cột mới'), onPressed: _newColumn),
                      ),
                      for (final c in {col, ...scoreColumns(d)})
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c.label),
                            selected: c == col,
                            onSelected: (_) => setState(() {
                              _col = c;
                              _sel = 0;
                              _replace = true;
                            }),
                          ),
                        ),
                    ]),
                  ),
                  Text(
                    col.isConduct
                        ? 'Chọn T (Tốt) · K (Khá) · TB (Trung bình) · Y (Yếu) cho từng em.'
                        : 'Chạm tên em rồi nhập điểm (0–10); bấm "Tiếp" sang em sau.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                  ),
                ]),
              ),
              Expanded(
                child: students.isEmpty
                    ? const Center(child: Text('Lớp chưa có học sinh.'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
                        itemCount: students.length,
                        itemBuilder: (context, i) => _row(context, d, students[i], i, col),
                      ),
              ),
              if (!col.isConduct && students.isNotEmpty) _keypad(d),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 6, AppSpace.gutter, 10),
                child: BigButton(
                  _saving ? 'Đang lưu…' : (_edits.isEmpty ? 'Chưa có điểm mới' : 'Lưu ${_edits.length} ô điểm'),
                  emoji: '💾',
                  onPressed: _saving || _edits.isEmpty ? null : () => _save(d),
                ),
              ),
            ]),
          ),
        ),
      );
    });
  }

  Widget _row(BuildContext context, TeacherClassData d, StudentLite s, int i, ScoreColumn col) {
    final v = _value(d, s.ma, col);
    final edited = _edits.containsKey(_key(s.ma, col));
    final selected = i == _sel && !col.isConduct;
    final scheme = Theme.of(context).colorScheme;
    final avg = weightedAverageRows(d.scoresOf(s.ma), parseWeights(d.cfg.heSoDiem));
    return Padding(
      key: ValueKey('score-${s.ma}'),
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? scheme.primaryContainer.withValues(alpha: .6) : scheme.surfaceContainerHighest.withValues(alpha: .35),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: col.isConduct
              ? null
              : () => setState(() {
                    _sel = i;
                    _replace = true;
                  }),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(s.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                    if (avg != null)
                      Text('TB ${avg.toStringAsFixed(1)}', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.inkSoft)),
                  ]),
                ),
                if (col.isConduct)
                  Wrap(spacing: 4, children: [
                    for (final g in conductGrades)
                      ChoiceChip(
                        key: ValueKey('hk-${s.ma}-$g'),
                        label: Text(g),
                        tooltip: conductLabel(g),
                        selected: v == g,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (on) => _edit(d, s.ma, col, on ? g : ''),
                      ),
                  ])
                else
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 64,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? scheme.primary : (edited ? const Color(0xFFD99A1E) : scheme.outlineVariant),
                        width: selected || edited ? 2 : 1,
                      ),
                    ),
                    child: Text(v.isEmpty ? '–' : v,
                        key: ValueKey('cell-${s.ma}'), style: Theme.of(context).textTheme.titleMedium),
                  ),
              ]),
            ),
          ),
        ),
      ),
    ).animate(delay: (15 * (i < 20 ? i : 20)).ms).fadeIn(duration: 200.ms);
  }

  Widget _keypad(TeacherClassData d) {
    Widget k(String label, {VoidCallback? onTap, Color? color, int flex = 1}) => Expanded(
          flex: flex,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: SizedBox(
              height: 48,
              child: FilledButton.tonal(
                key: ValueKey('key-$label'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: EdgeInsets.zero,
                  backgroundColor: color,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: onTap ?? () => _key0(d, label),
                child: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpace.gutter - 3, 4, AppSpace.gutter - 3, 0),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [k('7'), k('8'), k('9'), k('⌫')]),
        Row(children: [k('4'), k('5'), k('6'), k('C')]),
        Row(children: [k('1'), k('2'), k('3'), k('.')]),
        Row(children: [
          k('0'),
          k('10'),
          k('Tiếp ›', flex: 2, onTap: () => _next(d), color: Theme.of(context).colorScheme.primaryContainer),
        ]),
      ]),
    );
  }
}

class _NewColumnSheet extends StatefulWidget {
  final DateTime today;
  const _NewColumnSheet({required this.today});
  @override
  State<_NewColumnSheet> createState() => _NewColumnSheetState();
}

class _NewColumnSheetState extends State<_NewColumnSheet> {
  String _loai = 'mieng';
  late DateTime _day = widget.today;
  String _term = 'HK1';

  bool get _byTerm => _loai == 'hk' || _loai == 'hanh_kiem';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Cột điểm mới', style: t.titleLarge),
      const SizedBox(height: 12),
      Text('Loại', style: t.titleSmall),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final k in scoreKinds)
          ChoiceChip(label: Text(scoreKindLabel(k)), selected: k == _loai, onSelected: (_) => setState(() => _loai = k)),
      ]),
      const SizedBox(height: 14),
      Text(_byTerm ? 'Học kỳ' : 'Ngày', style: t.titleSmall),
      const SizedBox(height: 6),
      if (_byTerm)
        Wrap(spacing: 8, children: [
          for (final h in const ['HK1', 'HK2'])
            ChoiceChip(label: Text(h), selected: h == _term, onSelected: (_) => setState(() => _term = h)),
        ])
      else
        OutlinedButton.icon(
          icon: const Icon(Icons.event_rounded),
          label: Text(dayLabel(_day)),
          onPressed: () async {
            final d = await showDatePicker(
                context: context, initialDate: _day, firstDate: DateTime(_day.year - 1), lastDate: DateTime(_day.year + 1, 12, 31));
            if (d != null) setState(() => _day = d);
          },
        ),
      const SizedBox(height: 16),
      BigButton('Dùng cột này', onPressed: () => Navigator.pop(context, ScoreColumn(_loai, _byTerm ? _term : ymd(_day)))),
    ]);
  }
}
