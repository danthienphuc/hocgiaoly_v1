import 'package:flutter/material.dart';

import '../../core/content.dart';
import '../../core/sync/sync.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';

/// Loại mục lịch năm học (LichNamHoc.loai).
const calendarKinds = <Choice<String>>[
  Choice('hoc', 'Học giáo lý', sub: 'Buổi học (có thể gắn bài)'),
  Choice('nghi', 'Nghỉ học'),
  Choice('thi', 'Kiểm tra / thi'),
  Choice('le_trong', 'Lễ trọng'),
  Choice('trai', 'Trại / sinh hoạt'),
  Choice('bi_tich', 'Lãnh bí tích'),
  Choice('han_nop', 'Hạn nộp', sub: 'Giấy tờ, bài làm…'),
  Choice('khac', 'Khác'),
];

String calendarKindEmoji(String loai) => switch (loai) {
      'hoc' => '📖',
      'nghi' => '🏖️',
      'thi' => '📝',
      'le_trong' => '✨',
      'trai' => '⛺',
      'bi_tich' => '🕊️',
      'han_nop' => '⏰',
      _ => '📌',
    };

const _months = ['', 'Tháng 1', 'Tháng 2', 'Tháng 3', 'Tháng 4', 'Tháng 5', 'Tháng 6', 'Tháng 7', 'Tháng 8', 'Tháng 9', 'Tháng 10', 'Tháng 11', 'Tháng 12'];

/// #32 — Lịch năm học (tab LichNamHoc): thêm nhanh từng mục; sửa hàng loạt nên làm trong Sheet.
class SchoolCalendarScreen extends StatefulWidget {
  const SchoolCalendarScreen({super.key});
  @override
  State<SchoolCalendarScreen> createState() => _SchoolCalendarScreenState();
}

class _SchoolCalendarScreenState extends State<SchoolCalendarScreen> with AdminBusy {
  Future<void> _delete(Map<String, dynamic> r) async {
    final ok = await confirmAdmin(
      context,
      title: 'Xoá "${cellOf(r, 'tieu_de')}"?',
      message: 'Mục lịch ngày ${dmy(cellOf(r, 'ngay'))} sẽ ẩn khỏi app của GLV và gia đình.',
      ok: 'Xoá',
      danger: true,
    );
    if (!ok || !mounted) return;
    await attempt(() async {
      await Sync.i.admin.delete('LichNamHoc', [
        [cellOf(r, 'ngay'), cellOf(r, 'loai'), cellOf(r, 'pham_vi').isEmpty ? 'all' : cellOf(r, 'pham_vi')]
      ]);
      await refreshOrgQuietly();
    }, done: 'Đã xoá mục lịch.');
  }

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'Lịch năm học',
        builder: (context, org) {
          final t = Theme.of(context).textTheme;
          final rows = [...org.lichNamHoc]..sort((a, b) => cellOf(a, 'ngay').compareTo(cellOf(b, 'ngay')));
          final today = ymdOf(adminToday());
          final widgets = <Widget>[];
          var lastMonth = '';
          for (final r in rows) {
            final d = ymdToDate(cellOf(r, 'ngay'));
            final m = d == null ? 'Khác' : '${_months[d.month]}/${d.year}';
            if (m != lastMonth) {
              widgets.add(Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(m, style: t.titleMedium)));
              lastMonth = m;
            }
            final past = cellOf(r, 'ngay').compareTo(today) < 0;
            final lesson = Content.i.lesson(cellOf(r, 'bai'));
            widgets.add(Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Opacity(
                opacity: past ? .6 : 1,
                child: TapCard(
                  key: ValueKey('cal-${cellOf(r, 'ngay')}-${cellOf(r, 'loai')}-${cellOf(r, 'pham_vi')}'),
                  emoji: calendarKindEmoji(cellOf(r, 'loai')),
                  title: cellOf(r, 'tieu_de').isEmpty ? CalEvent.fromJson(r).kindLabel : cellOf(r, 'tieu_de'),
                  subtitle: [
                    dmy(cellOf(r, 'ngay')),
                    org.scopeLabel(cellOf(r, 'pham_vi')),
                    if (lesson != null) 'Bài ${lesson.num}: ${lesson.title}' else if (cellOf(r, 'bai').isNotEmpty) cellOf(r, 'bai'),
                    if (cellOf(r, 'ghi_chu').isNotEmpty) cellOf(r, 'ghi_chu'),
                  ].join(' · '),
                  compact: true,
                  onTap: () => pushPage(context, CalendarEntryScreen(initial: r)),
                  trailing: IconButton(
                    tooltip: 'Xoá',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: busy ? null : () => _delete(r),
                  ),
                ),
              ),
            ));
          }
          return AppPage(
            title: 'Lịch năm học',
            bottom: BigButton('Thêm mục lịch', key: const ValueKey('cal-add'), emoji: '➕', onPressed: busy ? null : () => pushPage(context, const CalendarEntryScreen())),
            children: [
              BusyBar(busy),
              Text('Năm học ${org.namHoc}${org.cauHinh['ngay_bat_dau'] == null ? '' : ' · ${dmy(org.cauHinh['ngay_bat_dau']!)} – ${dmy(org.cauHinh['ngay_ket_thuc'] ?? '')}'}',
                  style: t.bodyMedium),
              const SizedBox(height: 8),
              const NoticeCard(
                emoji: '💡',
                text: 'Thêm nhanh từng mục ở đây. Cần nhập cả năm hoặc sửa hàng loạt thì mở Google Sheet, tab LichNamHoc '
                    '(ngày dạng yyyy-mm-dd) — gia đình thấy thay đổi sau ≤ 15 phút hoặc khi bấm "Dựng lại snapshot".',
              ),
              if (rows.isEmpty) const EmptyHint(emoji: '📅', text: 'Chưa có mục lịch nào.'),
              ...staggered(widgets, stepMs: 25),
            ],
          );
        },
      );
}

/// Thêm / sửa một mục lịch năm học. Khoá của dòng là (ngày, loại, phạm vi): đổi khoá = thêm dòng mới + xoá dòng cũ.
class CalendarEntryScreen extends StatefulWidget {
  final Map<String, dynamic>? initial;
  const CalendarEntryScreen({super.key, this.initial});
  @override
  State<CalendarEntryScreen> createState() => _CalendarEntryScreenState();
}

class _CalendarEntryScreenState extends State<CalendarEntryScreen> with AdminBusy {
  final _form = GlobalKey<FormState>();
  late String _ngay = widget.initial == null ? ymdOf(adminToday()) : cellOf(widget.initial, 'ngay');
  late String _loai = widget.initial == null ? 'hoc' : cellOf(widget.initial, 'loai');
  late String _phamVi = cellOf(widget.initial, 'pham_vi').isEmpty ? 'all' : cellOf(widget.initial, 'pham_vi');
  late String _bai = cellOf(widget.initial, 'bai');
  late final _tieuDe = TextEditingController(text: cellOf(widget.initial, 'tieu_de'));
  late final _ghiChu = TextEditingController(text: cellOf(widget.initial, 'ghi_chu'));
  late final _baiText = TextEditingController(text: Content.i.lesson(_bai) == null ? _bai : '');

  @override
  void dispose() {
    _tieuDe.dispose();
    _ghiChu.dispose();
    _baiText.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (ymdToDate(_ngay) == null) {
      showAdminSnack(context, 'Chọn ngày.');
      return;
    }
    final bai = Content.i.lesson(_bai) != null ? _bai : _baiText.text.trim();
    final row = {
      'ngay': _ngay,
      'loai': _loai,
      'pham_vi': _phamVi,
      'tieu_de': _tieuDe.text.trim(),
      'bai': bai,
      'ghi_chu': _ghiChu.text.trim(),
    };
    final old = widget.initial;
    final oldKey = old == null ? null : [cellOf(old, 'ngay'), cellOf(old, 'loai'), cellOf(old, 'pham_vi').isEmpty ? 'all' : cellOf(old, 'pham_vi')];
    final keyChanged = oldKey != null && (oldKey[0] != _ngay || oldKey[1] != _loai || oldKey[2] != _phamVi);
    final ok = await attempt(() async {
      await Sync.i.admin.upsert('LichNamHoc', [row]);
      if (keyChanged) await Sync.i.admin.delete('LichNamHoc', [oldKey]);
      await refreshOrgQuietly();
    });
    if (ok && mounted) {
      showAdminSnack(context, 'Đã lưu mục lịch ${dmy(_ngay)}.');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final org = Sync.i.admin.org;
    final level = org == null ? '' : org.levelOfScope(_phamVi);
    final lessons = Content.i.level(level)?.lessons ?? const [];
    return AppPage(
      title: widget.initial == null ? 'Thêm mục lịch' : 'Sửa mục lịch',
      bottom: BigButton('Lưu', key: const ValueKey('form-save'), emoji: '💾', onPressed: busy ? null : _save),
      children: [
        BusyBar(busy),
        Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DateField(label: 'Ngày *', value: _ngay, onChanged: (v) => setState(() => _ngay = v)),
            formGap,
            Text('Loại', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in calendarKinds)
                ChoiceChip(
                  key: ValueKey('kind-${k.value}'),
                  label: Text('${calendarKindEmoji(k.value)} ${k.label}'),
                  selected: _loai == k.value,
                  onSelected: (_) => setState(() => _loai = k.value),
                ),
            ]),
            formGap,
            TextFormField(
              key: const ValueKey('f-tieu_de'),
              controller: _tieuDe,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Tiêu đề *', hintText: 'Vd. Bài 6 — Chúa Thánh Thần'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Nhập tiêu đề' : null,
            ),
            formGap,
            if (org != null)
              PickerField<String>(
                key: const ValueKey('f-pham_vi'),
                label: 'Áp dụng cho',
                value: _phamVi,
                options: org.scopeChoices,
                onChanged: (v) => setState(() {
                  _phamVi = v;
                  if (Content.i.lesson(_bai)?.levelId != org.levelOfScope(v)) _bai = '';
                }),
              ),
            formGap,
            if (lessons.isNotEmpty)
              PickerField<String>(
                key: const ValueKey('f-bai'),
                label: 'Bài học (tuỳ chọn)',
                value: Content.i.lesson(_bai) == null ? null : _bai,
                hint: 'Không gắn bài',
                helper: 'Phụ huynh thấy "tuần này lớp học bài…" và mở được bài trong app',
                options: [
                  const Choice('', 'Không gắn bài'),
                  for (final l in lessons) Choice(l.id, 'Bài ${l.num}: ${l.title}'),
                ],
                onChanged: (v) => setState(() {
                  _bai = v;
                  final l = Content.i.lesson(v);
                  if (l != null && _tieuDe.text.trim().isEmpty) _tieuDe.text = 'Bài ${l.num} — ${l.title}';
                }),
              )
            else
              TextFormField(
                controller: _baiText,
                decoration: const InputDecoration(
                  labelText: 'Bài / nội dung (tuỳ chọn)',
                  helperText: 'Chọn phạm vi là một khối / lớp để chọn bài từ chương trình',
                ),
              ),
            formGap,
            TextFormField(
              controller: _ghiChu,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Ghi chú', hintText: 'Vd. Thánh Lễ khai giảng 7:30'),
            ),
          ]),
        ),
      ],
    );
  }
}
