import 'package:flutter/material.dart';

import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';
import 'eligibility.dart';
import 'parish_certificate_pdf.dart';

/// #35 — In giấy chứng nhận hoàn thành cấp giáo lý hàng loạt theo mẫu giáo xứ (A4 ngang).
class BatchCertificatesScreen extends StatefulWidget {
  final String? lop;
  const BatchCertificatesScreen({super.key, this.lop});
  @override
  State<BatchCertificatesScreen> createState() => _BatchCertificatesScreenState();
}

class _BatchCertificatesScreenState extends State<BatchCertificatesScreen> with AdminBusy {
  String? _lop;
  final Set<String> _picked = {};
  final _achievement = TextEditingController();
  final _title = TextEditingController(text: 'Giấy chứng nhận');
  late String _date = ymdOf(adminToday());

  @override
  void initState() {
    super.initState();
    final org = Sync.i.admin.org;
    final l = widget.lop ?? (org == null || org.lop.isEmpty ? null : cellOf(org.lopSorted.first, 'ma_lop'));
    if (org != null && l != null) _selectClass(org, l, init: true);
  }

  @override
  void dispose() {
    _achievement.dispose();
    _title.dispose();
    super.dispose();
  }

  void _selectClass(OrgData org, String lop, {bool init = false}) {
    void apply() {
      _lop = lop;
      _picked
        ..clear()
        ..addAll(org.studentsIn(lop, activeOnly: true).map((s) => cellOf(s, 'ma_hs')));
      final khoi = org.khoiRow(cellOf(org.lopRow(lop), 'ma_khoi'));
      final ten = cellOf(khoi, 'ten_khoi').isEmpty ? cellOf(org.lopRow(lop), 'ten_lop') : cellOf(khoi, 'ten_khoi');
      _achievement.text = 'Đã hoàn thành chương trình Giáo lý $ten';
    }

    init ? apply() : setState(apply);
  }

  void _pickEligible(OrgData org) {
    final lop = _lop;
    if (lop == null) return;
    final rep = evaluateClass(org, lop);
    setState(() {
      _picked
        ..clear()
        ..addAll(rep.rows.where((r) => r.ok).map((r) => cellOf(r.student, 'ma_hs')));
    });
  }

  ParishCertInfo _info(OrgData org) => ParishCertInfo(
        tenXu: org.tenXu,
        namHoc: org.namHoc,
        chaXu: org.chaXu,
        truongBan: org.truongBan,
        title: _title.text.trim().isEmpty ? 'Giấy chứng nhận' : _title.text.trim(),
        achievement: _achievement.text.trim(),
        date: ymdToDate(_date) ?? adminToday(),
      );

  List<ParishCertStudent> _students(OrgData org) => [
        for (final s in org.studentsIn(_lop ?? '', activeOnly: true))
          if (_picked.contains(cellOf(s, 'ma_hs')))
            ParishCertStudent(
              saintName: cellOf(s, 'ten_thanh'),
              fullName: cellOf(s, 'ho_ten'),
              birthYear: cellOf(s, 'nam_sinh'),
              className: cellOf(org.lopRow(_lop!), 'ten_lop'),
            ),
      ];

  Future<void> _export(OrgData org, {required bool print}) => exportPdf(
        build: () => buildParishCertificatesPdf(_info(org), _students(org)),
        name: 'chung-nhan-${_lop ?? ''}.pdf',
        print: print,
        childDataWhat: 'Giấy chứng nhận',
      );

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'Chứng nhận hàng loạt',
        builder: (context, org) {
          final t = Theme.of(context).textTheme;
          final lop = _lop;
          final students = lop == null ? const <Map<String, dynamic>>[] : org.studentsIn(lop, activeOnly: true);
          final n = _picked.length;
          return AppPage(
            title: 'Chứng nhận hàng loạt',
            bottom: ExportBar(
              onPrint: busy || n == 0 ? null : () => _export(org, print: true),
              onShare: busy || n == 0 ? null : () => _export(org, print: false),
              printLabel: 'In $n tờ',
            ),
            children: [
              BusyBar(busy),
              PickerField<String>(
                key: const ValueKey('cert-class'),
                label: 'Lớp',
                value: lop,
                options: org.classChoices,
                onChanged: (v) => _selectClass(org, v),
              ),
              formGap,
              TextField(
                key: const ValueKey('cert-title'),
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Tiêu đề'),
              ),
              formGap,
              TextField(
                key: const ValueKey('cert-achievement'),
                controller: _achievement,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nội dung chứng nhận'),
              ),
              formGap,
              DateField(label: 'Ngày cấp', value: _date, onChanged: (v) => setState(() => _date = v)),
              formGap,
              AdminCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Chữ ký trên giấy', style: t.titleSmall),
                  const SizedBox(height: 4),
                  Text('Trưởng ban giáo lý: ${org.truongBan.isEmpty ? '(để trống)' : org.truongBan}', style: t.bodyMedium),
                  Text('Cha xứ: ${org.chaXu.isEmpty ? '(để trống)' : org.chaXu} — có chỗ đóng dấu', style: t.bodyMedium),
                  const SizedBox(height: 4),
                  Text('Sửa tên trong tab CauHinh (cha_xu, truong_ban).', style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
                ]),
              ),
              SectionTitle('Chọn em ($n/${students.length})', emoji: '🧒'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ActionChip(
                  key: const ValueKey('cert-all'),
                  label: const Text('Chọn tất cả'),
                  onPressed: () => setState(() => _picked
                    ..clear()
                    ..addAll(students.map((s) => cellOf(s, 'ma_hs')))),
                ),
                ActionChip(key: const ValueKey('cert-eligible'), label: const Text('Chỉ em "Đủ" điều kiện'), onPressed: () => _pickEligible(org)),
                ActionChip(label: const Text('Bỏ chọn'), onPressed: () => setState(_picked.clear)),
              ]),
              const SizedBox(height: 8),
              if (students.isEmpty) const Text('Lớp chưa có em nào đang học.'),
              for (final s in students)
                CheckboxListTile(
                  key: ValueKey('cert-${cellOf(s, 'ma_hs')}'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _picked.contains(cellOf(s, 'ma_hs')),
                  title: Text(personName(s)),
                  subtitle: cellOf(s, 'nam_sinh').isEmpty ? null : Text('Sinh ${cellOf(s, 'nam_sinh')}'),
                  onChanged: (v) => setState(() => v == true ? _picked.add(cellOf(s, 'ma_hs')) : _picked.remove(cellOf(s, 'ma_hs'))),
                ),
              const SizedBox(height: 8),
              const NoticeCard(
                emoji: '🖨️',
                text: 'Mỗi em một trang A4 ngang. In thử 1 tờ trên giấy thường để canh lề trước khi in giấy đẹp.',
              ),
            ],
          );
        },
      );
}
