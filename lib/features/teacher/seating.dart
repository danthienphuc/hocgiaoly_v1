// #27 Sơ đồ chỗ ngồi + ghi chú riêng từng em — CHỈ lưu trên máy (teacher_local_v1), không gửi đi.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'teacher_common.dart';
import 'teacher_store.dart';

class SeatingScreen extends StatefulWidget {
  final String? lop;
  const SeatingScreen({super.key, this.lop});
  @override
  State<SeatingScreen> createState() => _SeatingScreenState();
}

class _SeatingScreenState extends State<SeatingScreen> {
  late String? _lop = widget.lop ?? TeacherStore.i.currentClass;
  String? _selected;

  SeatingChart _chart(String lop) => TeacherStore.i.seating(lop);

  void _setChart(String lop, SeatingChart c) {
    TeacherStore.i.setSeating(lop, c);
    setState(() {});
  }

  void _place(String lop, String hs, int r, int c) {
    HapticFeedback.selectionClick();
    _setChart(lop, _chart(lop).place(hs, r, c));
    setState(() => _selected = null);
  }

  void _tapCell(String lop, int r, int c) {
    final sel = _selected;
    final at = _chart(lop).at(r, c);
    if (sel != null && sel != at) {
      _place(lop, sel, r, c);
    } else {
      setState(() => _selected = at == null || at == sel ? null : at);
    }
  }

  Future<void> _memo(String lop, StudentLite s) async {
    final ctrl = TextEditingController(text: TeacherStore.i.studentMemo(lop, s.ma));
    final v = await showAppSheet<String>(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Ghi chú riêng · ${s.displayName}', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Chỉ lưu trên máy này, không gửi đi.', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('memo-field'),
          controller: ctrl,
          autofocus: true,
          minLines: 2,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Vd. cần ngồi gần bảng, hay quên vở…'),
        ),
        const SizedBox(height: 14),
        Builder(builder: (ctx) => BigButton('Lưu ghi chú', emoji: '💾', onPressed: () => Navigator.pop(ctx, ctrl.text))),
      ]),
    );
    if (v != null) TeacherStore.i.setStudentMemo(lop, s.ma, v);
    if (mounted) setState(() {});
  }

  Future<void> _clear(String lop) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá sơ đồ?'),
        content: const Text('Mọi em sẽ về khay "Chưa xếp chỗ". Ghi chú riêng vẫn giữ.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Thôi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá sơ đồ')),
        ],
      ),
    );
    if (ok == true) {
      final c = _chart(lop);
      _setChart(lop, SeatingChart(rows: c.rows, cols: c.cols));
    }
  }

  @override
  Widget build(BuildContext context) {
    return TeacherListen(builder: (context) {
      final lop = _lop;
      final d = lop == null ? null : TeacherStore.i.data(lop);
      final sel = d == null || _selected == null ? null : d.student(_selected!);
      return AppPage(
        title: 'Sơ đồ chỗ ngồi',
        bottom: sel == null || lop == null
            ? null
            : Row(children: [
                Expanded(
                  child: Text(sel.displayName, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                ),
                TextButton.icon(onPressed: () => _memo(lop, sel), icon: const Icon(Icons.edit_note_rounded), label: const Text('Ghi chú')),
                IconButton(
                  tooltip: 'Bỏ khỏi sơ đồ',
                  onPressed: () {
                    _setChart(lop, _chart(lop).remove(sel.ma));
                    setState(() => _selected = null);
                  },
                  icon: const Icon(Icons.event_seat_outlined),
                ),
              ]).animate().fadeIn(duration: 200.ms).slideY(begin: .3),
        children: [
          ClassChooser(
              value: _lop,
              onChanged: (l) => setState(() {
                    _lop = l;
                    _selected = null;
                  })),
          ClassDataGate(lop: lop, builder: (context, d) => _body(context, d)),
        ],
      );
    });
  }

  Widget _body(BuildContext context, TeacherClassData d) {
    final lop = d.lop.ma;
    final chart = _chart(lop);
    final students = d.activeStudents;
    final ids = {for (final s in students) s.ma};
    final unseated = students.where((s) => chart.seatOf(s.ma) == null).toList();
    final t = Theme.of(context).textTheme;
    Widget stepper(String label, int v, ValueChanged<int> on) => Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: t.labelLarge),
          IconButton(tooltip: 'Bớt $label', onPressed: v > 1 ? () => on(v - 1) : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
          Text('$v', style: t.titleMedium),
          IconButton(tooltip: 'Thêm $label', onPressed: v < 12 ? () => on(v + 1) : null, icon: const Icon(Icons.add_circle_outline_rounded)),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const InfoBox(emoji: '🔒', text: 'Sơ đồ và ghi chú chỉ lưu trên máy này, không gửi lên máy chủ. Nhấn giữ rồi kéo tên để đổi chỗ, hoặc chạm tên rồi chạm ô.'),
      const SizedBox(height: 8),
      Wrap(spacing: 4, runSpacing: 0, alignment: WrapAlignment.spaceBetween, children: [
        stepper('Hàng', chart.rows, (v) => _setChart(lop, chart.resize(v, chart.cols))),
        stepper('Cột', chart.cols, (v) => _setChart(lop, chart.resize(chart.rows, v))),
      ]),
      Container(
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.inkSoft.withValues(alpha: .15), borderRadius: BorderRadius.circular(10)),
        child: Text('Bảng · bàn giáo lý viên', style: t.labelMedium),
      ),
      const SizedBox(height: 8),
      LayoutBuilder(builder: (context, c) {
        const gap = 6.0;
        final w = ((c.maxWidth - gap * (chart.cols - 1)) / chart.cols).clamp(76.0, 140.0);
        final gridW = w * chart.cols + gap * (chart.cols - 1);
        final grid = SizedBox(
          width: gridW,
          child: Column(children: [
            for (var r = 0; r < chart.rows; r++)
              Padding(
                padding: const EdgeInsets.only(bottom: gap),
                child: Row(children: [
                  for (var col = 0; col < chart.cols; col++) ...[
                    if (col > 0) const SizedBox(width: gap),
                    SizedBox(width: w, height: 60, child: _cell(context, d, chart, ids, r, col)),
                  ],
                ]),
              ),
          ]),
        );
        return gridW > c.maxWidth ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: grid) : Center(child: grid);
      }),
      const SizedBox(height: 8),
      DragTarget<String>(
        onAcceptWithDetails: (det) {
          _setChart(lop, chart.remove(det.data));
          setState(() => _selected = null);
        },
        builder: (context, cand, _) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpace.radiusSm),
            border: Border.all(color: cand.isEmpty ? Theme.of(context).colorScheme.outlineVariant : Theme.of(context).colorScheme.primary, width: cand.isEmpty ? 1 : 2),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Chưa xếp chỗ (${unseated.length})', style: t.titleSmall),
            const SizedBox(height: 6),
            if (unseated.isEmpty)
              Text('Mọi em đã có chỗ.', style: t.bodyMedium)
            else
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final s in unseated) SizedBox(width: 104, height: 52, child: _chip(context, lop, s, inTray: true)),
              ]),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: BigButton('Xếp tự động', emoji: '🪑', outlined: true, onPressed: () => _setChart(lop, chart.autoFill(students.map((s) => s.ma).toList()))),
        ),
        const SizedBox(width: 8),
        Expanded(child: BigButton('Xoá sơ đồ', emoji: '🧹', outlined: true, onPressed: () => _clear(lop))),
      ]),
    ]);
  }

  Widget _cell(BuildContext context, TeacherClassData d, SeatingChart chart, Set<String> ids, int r, int c) {
    final lop = d.lop.ma;
    final hs = chart.at(r, c);
    final s = hs == null || !ids.contains(hs) ? null : d.student(hs);
    return DragTarget<String>(
      key: ValueKey('seat-$r-$c'),
      onAcceptWithDetails: (det) => _place(lop, det.data, r, c),
      builder: (context, cand, _) {
        final scheme = Theme.of(context).colorScheme;
        if (s != null) return _chip(context, lop, s, highlight: cand.isNotEmpty, onTap: () => _tapCell(lop, r, c));
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _tapCell(lop, r, c),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: cand.isNotEmpty ? scheme.primaryContainer : scheme.surfaceContainerHighest.withValues(alpha: .35),
              border: Border.all(color: _selected != null ? scheme.primary.withValues(alpha: .5) : scheme.outlineVariant),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.event_seat_outlined, size: 18, color: scheme.outline),
          ),
        );
      },
    );
  }

  Widget _chip(BuildContext context, String lop, StudentLite s, {bool inTray = false, bool highlight = false, VoidCallback? onTap}) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _selected == s.ma;
    final memo = TeacherStore.i.studentMemo(lop, s.ma).isNotEmpty;
    Widget box({double elevation = 0}) => Material(
          elevation: elevation,
          color: selected ? scheme.primary : (highlight ? scheme.primaryContainer : scheme.secondaryContainer),
          borderRadius: BorderRadius.circular(12),
          child: SizedBox.expand(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(
                    child: Text(s.givenName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w800, color: selected ? scheme.onPrimary : scheme.onSecondaryContainer)),
                  ),
                  if (memo) Icon(Icons.sticky_note_2_outlined, size: 13, color: selected ? scheme.onPrimary : scheme.onSecondaryContainer),
                ]),
                Text(s.tenThanh,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: selected ? scheme.onPrimary : scheme.onSecondaryContainer)),
              ]),
            ),
          ),
        );
    return LongPressDraggable<String>(
      key: ValueKey('chip-${s.ma}'),
      data: s.ma,
      feedback: SizedBox(width: 96, height: 52, child: Opacity(opacity: .9, child: box(elevation: 6))),
      childWhenDragging: Opacity(opacity: .3, child: box()),
      onDragStarted: () => HapticFeedback.mediumImpact(),
      child: GestureDetector(
        onTap: onTap ?? () => setState(() => _selected = selected ? null : s.ma),
        child: box(),
      ),
    );
  }
}
