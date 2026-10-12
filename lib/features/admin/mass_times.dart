import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/sync/sync.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';

const _days = ['CN', 'T7', 'T2', 'T3', 'T4', 'T5', 'T6'];
const _dayOrder = {'CN': 0, 'T2': 1, 'T3': 2, 'T4': 3, 'T5': 4, 'T6': 5, 'T7': 6};

/// #32 — Giờ lễ của xứ (tab LichLe). Khoá dòng: (thứ, giờ).
class MassTimesScreen extends StatefulWidget {
  const MassTimesScreen({super.key});
  @override
  State<MassTimesScreen> createState() => _MassTimesScreenState();
}

class _MassTimesScreenState extends State<MassTimesScreen> with AdminBusy {
  Future<void> _edit([Map<String, dynamic>? initial]) async {
    final row = await showAppSheet<Map<String, dynamic>>(context, child: _MassForm(initial: initial));
    if (row == null || !mounted) return;
    final oldKey = initial == null ? null : [cellOf(initial, 'thu'), cellOf(initial, 'gio')];
    final keyChanged = oldKey != null && (oldKey[0] != row['thu'] || oldKey[1] != row['gio']);
    await attempt(() async {
      await Sync.i.admin.upsert('LichLe', [row]);
      if (keyChanged) await Sync.i.admin.delete('LichLe', [oldKey]);
      await refreshOrgQuietly();
    }, done: 'Đã lưu giờ lễ ${row['gio']}.');
  }

  Future<void> _delete(Map<String, dynamic> r) async {
    final ok = await confirmAdmin(
      context,
      title: 'Xoá giờ lễ ${cellOf(r, 'gio')}?',
      message: '${MassTime.fromJson(r).dayLabel} ${cellOf(r, 'gio')} — ${cellOf(r, 'ten')}',
      ok: 'Xoá',
      danger: true,
    );
    if (!ok || !mounted) return;
    await attempt(() async {
      await Sync.i.admin.delete('LichLe', [
        [cellOf(r, 'thu'), cellOf(r, 'gio')]
      ]);
      await refreshOrgQuietly();
    }, done: 'Đã xoá giờ lễ.');
  }

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'Giờ lễ',
        builder: (context, org) {
          final t = Theme.of(context).textTheme;
          int order(Map<String, dynamic> r) => _dayOrder[cellOf(r, 'thu').toUpperCase()] ?? 10;
          final rows = [...org.lichLe]..sort((a, b) {
              final x = order(a), y = order(b);
              if (x != y) return x.compareTo(y);
              final dx = cellOf(a, 'thu'), dy = cellOf(b, 'thu');
              return dx != dy ? dx.compareTo(dy) : cellOf(a, 'gio').compareTo(cellOf(b, 'gio'));
            });
          final widgets = <Widget>[];
          var last = '';
          for (final r in rows) {
            final m = MassTime.fromJson(r);
            final label = m.date != null ? 'Lễ một lần' : m.dayLabel;
            if (label != last) {
              widgets.add(Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(label, style: t.titleMedium)));
              last = label;
            }
            widgets.add(Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TapCard(
                key: ValueKey('mass-${m.thu}-${m.gio}'),
                emoji: '⛪',
                title: '${m.gio}${m.date != null ? ' · ${dmy(m.thu)}' : ''}${m.ten.isEmpty ? '' : ' — ${m.ten}'}',
                subtitle: [m.doiTuong, m.diaDiem].where((e) => e.isNotEmpty).join(' · '),
                compact: true,
                onTap: busy ? null : () => _edit(r),
                trailing: IconButton(tooltip: 'Xoá', icon: const Icon(Icons.delete_outline_rounded), onPressed: busy ? null : () => _delete(r)),
              ),
            ));
          }
          return AppPage(
            title: 'Giờ lễ',
            bottom: BigButton('Thêm giờ lễ', key: const ValueKey('mass-add'), emoji: '➕', onPressed: busy ? null : _edit),
            children: [
              BusyBar(busy),
              const NoticeCard(
                emoji: '💡',
                text: 'Giờ lễ hiện trong app gia đình và dùng để nhắc giờ lễ. Lễ một lần (vd. lễ trọng) chọn "Ngày cụ thể". '
                    'Sửa nhiều dòng một lúc thì làm trong Google Sheet, tab LichLe.',
              ),
              if (rows.isEmpty) const EmptyHint(emoji: '⛪', text: 'Chưa có giờ lễ nào.'),
              ...staggered(widgets, stepMs: 25),
            ],
          );
        },
      );
}

class _MassForm extends StatefulWidget {
  final Map<String, dynamic>? initial;
  const _MassForm({this.initial});
  @override
  State<_MassForm> createState() => _MassFormState();
}

class _MassFormState extends State<_MassForm> {
  late String _thu = cellOf(widget.initial, 'thu').isEmpty ? 'CN' : cellOf(widget.initial, 'thu').toUpperCase();
  late final _gio = TextEditingController(text: cellOf(widget.initial, 'gio'));
  late final _ten = TextEditingController(text: cellOf(widget.initial, 'ten'));
  late final _doiTuong = TextEditingController(text: cellOf(widget.initial, 'doi_tuong'));
  late final _diaDiem = TextEditingController(text: cellOf(widget.initial, 'dia_diem'));
  String? _error;

  bool get _oneOff => ymdToDate(_thu) != null;

  @override
  void dispose() {
    for (final c in [_gio, _ten, _doiTuong, _diaDiem]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final m = RegExp(r'^(\d{1,2})[:hH.](\d{2})$').firstMatch(_gio.text.trim());
    final h = m == null ? null : int.parse(m[1]!);
    final mm = m == null ? null : int.parse(m[2]!);
    if (h == null || h > 23 || mm! > 59) {
      setState(() => _error = 'Giờ dạng 05:30');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'thu': _thu,
      'gio': '${h.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}',
      'ten': _ten.text.trim(),
      'doi_tuong': _doiTuong.text.trim(),
      'dia_diem': _diaDiem.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(widget.initial == null ? 'Thêm giờ lễ' : 'Sửa giờ lễ', style: t.titleLarge),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final d in _days)
          ChoiceChip(
            key: ValueKey('day-$d'),
            label: Text(MassTime(thu: d, gio: '').dayLabel),
            selected: _thu == d,
            onSelected: (_) => setState(() => _thu = d),
          ),
        ChoiceChip(
          label: Text(_oneOff ? 'Ngày ${dmy(_thu)}' : 'Ngày cụ thể…'),
          selected: _oneOff,
          onSelected: (_) async {
            final today = adminToday();
            final p = await showDatePicker(
                context: context, initialDate: ymdToDate(_thu) ?? today, firstDate: DateTime(today.year - 1), lastDate: DateTime(today.year + 2));
            if (p != null && mounted) setState(() => _thu = ymdOf(p));
          },
        ),
      ]),
      formGap,
      TextField(
        key: const ValueKey('mass-gio'),
        controller: _gio,
        keyboardType: TextInputType.datetime,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9:hH.]')), LengthLimitingTextInputFormatter(5)],
        decoration: InputDecoration(labelText: 'Giờ *', hintText: '05:30', errorText: _error),
      ),
      formGap,
      TextField(
        key: const ValueKey('mass-ten'),
        controller: _ten,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Tên lễ', hintText: 'Lễ thiếu nhi'),
      ),
      formGap,
      TextField(controller: _doiTuong, decoration: const InputDecoration(labelText: 'Dành cho', hintText: 'Thiếu nhi, giới trẻ…')),
      formGap,
      TextField(controller: _diaDiem, decoration: const InputDecoration(labelText: 'Địa điểm', hintText: 'Nhà thờ chính')),
      const SizedBox(height: 16),
      BigButton('Lưu giờ lễ', key: const ValueKey('mass-save'), emoji: '💾', onPressed: _submit),
    ]);
  }
}
