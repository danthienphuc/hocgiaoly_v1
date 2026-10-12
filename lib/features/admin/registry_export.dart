import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf_kit.dart';
import '../../core/sync/sync.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';
import 'eligibility.dart';

/// Tuỳ chọn xuất sổ bộ.
class RegistryOptions {
  /// Lớp được xuất (rỗng = mọi lớp).
  final Set<String> classes;

  /// Kèm điện thoại phụ huynh (mặc định không — tối thiểu dữ liệu).
  final bool phone;

  /// Chỉ các em đang học.
  final bool activeOnly;
  const RegistryOptions({this.classes = const {}, this.phone = false, this.activeOnly = false});
}

/// Bảng sổ bộ (hàng đầu là tiêu đề). KHÔNG BAO GIỜ có mã cá nhân / mã QR.
List<List<Object?>> registryTable(OrgData org, RegistryOptions o) {
  final header = <Object?>[
    'STT', 'Mã HS', 'Mã lớp', 'Tên lớp', 'Khối', 'Tên thánh', 'Họ tên', 'Năm sinh', 'Ngày sinh', 'Tên cha', 'Tên mẹ', //
    'Ngày rửa tội', 'Nơi rửa tội', 'Phụ huynh', if (o.phone) 'Điện thoại phụ huynh', 'Trạng thái', 'Ngày vào', //
    'Số buổi đã ghi', 'Chuyên cần (%)', 'Điểm TB', 'Số lần dự lễ', 'Hạnh kiểm', 'Xét bí tích',
  ];
  final out = <List<Object?>>[header];
  var stt = 0;
  final classes = o.classes.isEmpty ? [for (final l in org.lopSorted) cellOf(l, 'ma_lop')] : (o.classes.toList()..sort());
  final cfg = org.config;
  for (final lop in classes) {
    final l = org.lopRow(lop);
    final khoi = org.khoiRow(cellOf(l, 'ma_khoi'));
    final verdicts = {for (final r in evaluateClass(org, lop).rows) cellOf(r.student, 'ma_hs'): r.verdict};
    for (final s in org.studentsIn(lop, activeOnly: o.activeOnly)) {
      final ma = cellOf(s, 'ma_hs');
      final tk = org.tk[ma.toUpperCase()] ?? const StudentSummary();
      final rate = attendanceRate(tk.a, excusedWeight: cfg.trongSoPhep);
      final avg = weightedAverage(tk.s, parseWeights(cfg.heSoDiem));
      out.add([
        ++stt,
        ma,
        lop,
        cellOf(l, 'ten_lop'),
        cellOf(khoi, 'ten_khoi'),
        cellOf(s, 'ten_thanh'),
        cellOf(s, 'ho_ten'),
        cellOf(s, 'nam_sinh'),
        dmy(cellOf(s, 'ngay_sinh')),
        cellOf(s, 'ten_cha'),
        cellOf(s, 'ten_me'),
        dmy(cellOf(s, 'ngay_rua_toi')),
        cellOf(s, 'noi_rua_toi'),
        cellOf(s, 'ph_ten'),
        if (o.phone) cellOf(s, 'ph_dt'),
        studentStatusLabel(cellOf(s, 'trang_thai')),
        dmy(cellOf(s, 'ngay_vao')),
        attendanceStats(tk.a).recorded,
        rate == null ? '' : (rate * 100).round(),
        avg == null ? '' : avg.toStringAsFixed(1),
        tk.m.length,
        conductLabel(tk.hk),
        verdicts[ma] ?? '',
      ]);
    }
  }
  return out;
}

/// CSV sổ bộ (UTF-8 có BOM để Excel đọc đúng tiếng Việt).
Uint8List registryCsv(OrgData org, RegistryOptions o) => csvBytes(registryTable(org, o));

/// PDF sổ bộ (A4 ngang, mỗi lớp một bảng).
Future<Uint8List> buildRegistryPdf(OrgData org, RegistryOptions o, {DateTime? today}) async {
  final doc = await PdfKit.document(title: 'Sổ bộ giáo lý ${org.namHoc}');
  final bold = await PdfKit.bold();
  final t = today ?? adminToday();
  const ink = PdfColor.fromInt(0xFF2B2440);
  const soft = PdfColor.fromInt(0xFF6B6480);
  final cfg = org.config;
  final classes = o.classes.isEmpty ? [for (final l in org.lopSorted) cellOf(l, 'ma_lop')] : (o.classes.toList()..sort());
  final content = <pw.Widget>[
    pw.Text(pdfSafe(org.tenXu.toUpperCase()), style: pw.TextStyle(font: bold, fontSize: 11, color: soft)),
    pw.Text(pdfSafe('SỔ BỘ GIÁO LÝ - NĂM HỌC ${org.namHoc}'), style: pw.TextStyle(font: bold, fontSize: 16, color: ink)),
    pw.Text('Xuất ngày ${t.day}/${t.month}/${t.year}', style: const pw.TextStyle(fontSize: 9, color: soft)),
  ];
  for (final lop in classes) {
    final students = org.studentsIn(lop, activeOnly: o.activeOnly);
    final verdicts = {for (final r in evaluateClass(org, lop).rows) cellOf(r.student, 'ma_hs'): r.label};
    final teachers = org.teachersOf(lop).map(personName).join(', ');
    content
      ..add(pw.SizedBox(height: 14))
      ..add(pw.Text(pdfSafe('Lớp ${org.classLabel(lop)}${teachers.isEmpty ? '' : ' - GLV: $teachers'} - ${students.length} em'),
          style: pw.TextStyle(font: bold, fontSize: 11, color: ink)))
      ..add(pw.SizedBox(height: 4));
    if (students.isEmpty) {
      content.add(pw.Text('Chưa có học sinh.', style: const pw.TextStyle(fontSize: 9, color: soft)));
      continue;
    }
    content.add(pw.TableHelper.fromTextArray(
      headers: ['STT', 'Tên thánh', 'Họ tên', 'Năm sinh', 'Phụ huynh', if (o.phone) 'Điện thoại', 'Trạng thái', 'Chuyên cần', 'Điểm TB', 'Dự lễ', 'Hạnh kiểm', 'Xét bí tích'],
      data: [
        for (var i = 0; i < students.length; i++)
          () {
            final s = students[i];
            final tk = org.tk[cellOf(s, 'ma_hs').toUpperCase()] ?? const StudentSummary();
            final rate = attendanceRate(tk.a, excusedWeight: cfg.trongSoPhep);
            final avg = weightedAverage(tk.s, parseWeights(cfg.heSoDiem));
            return [
              '${i + 1}',
              pdfSafe(cellOf(s, 'ten_thanh')),
              pdfSafe(cellOf(s, 'ho_ten')),
              cellOf(s, 'nam_sinh'),
              pdfSafe(cellOf(s, 'ph_ten')),
              if (o.phone) cellOf(s, 'ph_dt'),
              pdfSafe(studentStatusLabel(cellOf(s, 'trang_thai'))),
              rate == null ? '-' : '${(rate * 100).round()}%',
              avg == null ? '-' : avg.toStringAsFixed(1),
              '${tk.m.length}',
              pdfSafe(conductLabel(tk.hk)),
              pdfSafe(verdicts[cellOf(s, 'ma_hs')] ?? '-'),
            ];
          }(),
      ],
      headerStyle: pw.TextStyle(font: bold, fontSize: 8.5, color: ink),
      cellStyle: const pw.TextStyle(fontSize: 8.5, color: ink),
      headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF1ECF8)),
      border: pw.TableBorder.all(color: soft, width: .4),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      columnWidths: {0: const pw.FixedColumnWidth(26), 2: const pw.FlexColumnWidth(2.2), 4: const pw.FlexColumnWidth(2.2)},
      defaultColumnWidth: const pw.FlexColumnWidth(1),
    ));
  }
  content
    ..add(pw.SizedBox(height: 14))
    ..add(pw.Text('Tài liệu có dữ liệu cá nhân của trẻ em - chỉ dùng trong văn phòng giáo xứ.',
        style: pw.TextStyle(fontSize: 8, color: soft, fontStyle: pw.FontStyle.italic)));
  doc.addPage(pw.MultiPage(
    pageFormat: PdfKit.a4Landscape,
    margin: const pw.EdgeInsets.all(28),
    footer: (ctx) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(pdfSafe('${org.tenXu} - Sổ bộ ${org.namHoc}'), style: const pw.TextStyle(fontSize: 7.5, color: soft)),
      pw.Text('Trang ${ctx.pageNumber}/${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 7.5, color: soft)),
    ]),
    build: (ctx) => content,
  ));
  return doc.save();
}

/// #34 — Xuất sổ bộ / báo cáo cho văn phòng giáo xứ: CSV (Excel) + PDF, có xác nhận trước khi chia sẻ.
class RegistryExportScreen extends StatefulWidget {
  const RegistryExportScreen({super.key});
  @override
  State<RegistryExportScreen> createState() => _RegistryExportScreenState();
}

class _RegistryExportScreenState extends State<RegistryExportScreen> with AdminBusy {
  final Set<String> _classes = {};
  bool _phone = false;
  bool _activeOnly = false;

  RegistryOptions get _opts => RegistryOptions(classes: _classes, phone: _phone, activeOnly: _activeOnly);

  String _stamp() => ymdOf(adminToday()).replaceAll('-', '');

  Future<void> _csv(OrgData org) async {
    final ok = await confirmChildDataExport(context, what: 'Sổ bộ (CSV)');
    if (!ok || !mounted) return;
    await attempt(() async {
      final bytes = registryCsv(org, _opts);
      await AdminIO.shareFile(bytes, 'so-bo-${org.namHoc.isEmpty ? _stamp() : org.namHoc}.csv', 'text/csv');
    });
  }

  Future<void> _pdf(OrgData org) => exportPdf(
        build: () => buildRegistryPdf(org, _opts),
        name: 'so-bo-${org.namHoc.isEmpty ? _stamp() : org.namHoc}.pdf',
        print: false,
        childDataWhat: 'Sổ bộ (PDF)',
      );

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'Xuất sổ bộ',
        builder: (context, org) {
          final t = Theme.of(context).textTheme;
          final count = registryTable(org, _opts).length - 1;
          return AppPage(
            title: 'Xuất sổ bộ',
            bottom: Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('registry-pdf'),
                  onPressed: busy || count == 0 ? null : () => _pdf(org),
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('PDF'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('registry-csv'),
                  onPressed: busy || count == 0 ? null : () => _csv(org),
                  icon: const Icon(Icons.table_view_rounded),
                  label: const Text('CSV (Excel)'),
                ),
              ),
            ]),
            children: [
              BusyBar(busy),
              const NoticeCard(
                emoji: '📒',
                text: 'Sổ bộ gồm thông tin học sinh, chuyên cần, điểm trung bình, số lần dự lễ, hạnh kiểm và kết quả xét bí tích. '
                    'Tệp KHÔNG có mã cá nhân. CSV mở bằng Excel / Google Sheets; PDF để in lưu.',
              ),
              const SectionTitle('Lớp', emoji: '📚'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ChoiceChip(
                  key: const ValueKey('registry-all'),
                  label: const Text('Tất cả lớp'),
                  selected: _classes.isEmpty,
                  onSelected: (_) => setState(_classes.clear),
                ),
                for (final l in org.lopSorted)
                  FilterChip(
                    key: ValueKey('registry-${cellOf(l, 'ma_lop')}'),
                    label: Text(cellOf(l, 'ma_lop')),
                    tooltip: cellOf(l, 'ten_lop'),
                    selected: _classes.contains(cellOf(l, 'ma_lop')),
                    onSelected: (v) => setState(() => v ? _classes.add(cellOf(l, 'ma_lop')) : _classes.remove(cellOf(l, 'ma_lop'))),
                  ),
              ]),
              const SectionTitle('Tuỳ chọn', emoji: '⚙️'),
              SwitchListTile(
                key: const ValueKey('registry-active'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                title: const Text('Chỉ các em đang học'),
                subtitle: const Text('Tắt để gồm cả em đã chuyển / nghỉ (sổ lưu cuối năm)'),
                value: _activeOnly,
                onChanged: (v) => setState(() => _activeOnly = v),
              ),
              SwitchListTile(
                key: const ValueKey('registry-phone'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                title: const Text('Kèm điện thoại phụ huynh'),
                subtitle: const Text('Chỉ bật khi văn phòng cần liên lạc'),
                value: _phone,
                onChanged: (v) => setState(() => _phone = v),
              ),
              const SizedBox(height: 8),
              Text('Sẽ xuất $count em.', key: const ValueKey('registry-count'), style: t.titleMedium),
              const SizedBox(height: 8),
              const NoticeCard(
                emoji: '💡',
                text: 'Cột ngày sinh, tên cha mẹ, ngày & nơi rửa tội lấy từ tab HocSinh (cột tuỳ chọn) — '
                    'bổ sung trực tiếp trong Google Sheet nếu văn phòng cần.',
              ),
            ],
          );
        },
      );
}
