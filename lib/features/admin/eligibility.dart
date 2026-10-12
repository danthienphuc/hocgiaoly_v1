import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf_kit.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';

/// Cách tính tiêu chí tham dự Thánh Lễ.
enum MassMode {
  /// Theo các buổi lễ lớp đã điểm danh (mặc định — công bằng khi GLV chỉ điểm danh lễ một số tuần).
  recorded,

  /// Theo số Chúa Nhật + lễ buộc đã qua từ ngày khai giảng (khắt khe).
  sundays,

  /// Không xét Thánh Lễ.
  none,
}

const massModeLabels = {
  MassMode.recorded: 'Theo buổi lễ đã điểm danh',
  MassMode.sundays: 'Theo số Chúa Nhật đã qua',
  MassMode.none: 'Không xét Thánh Lễ',
};

/// Số Chúa Nhật + lễ buộc ("MM-DD", không trùng Chúa Nhật) trong [from, to].
int sundaysAndObligations(DateTime from, DateTime to, {List<String> leBuoc = const []}) {
  var n = 0;
  for (var d = DateTime(from.year, from.month, from.day); !d.isAfter(to); d = DateTime(d.year, d.month, d.day + 1)) {
    final md = '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    if (d.weekday == DateTime.sunday || leBuoc.contains(md)) n++;
  }
  return n;
}

/// Kết quả xét của một em — chỉ "Đủ" hoặc "Cần xem xét".
class EligibilityRow {
  final Map<String, dynamic> student;
  final Eligibility result;

  /// Đã có buổi học / điểm nào được ghi chưa.
  final bool hasData;
  final int masses;
  const EligibilityRow({required this.student, required this.result, required this.hasData, required this.masses});

  bool get ok => result.ok && hasData;
  String get label => ok ? 'Đủ' : 'Cần xem xét';
  List<String> get reasons => [...result.reasons, if (!hasData) 'Chưa có dữ liệu điểm danh / điểm'];
  String get name => personName(student);

  /// "Đủ" hoặc "Cần xem xét: lý do; lý do".
  String get verdict => ok ? 'Đủ' : 'Cần xem xét: ${reasons.join('; ')}';
}

class EligibilityReport {
  final String lop;
  final List<EligibilityRow> rows;
  final int? expectedMasses;
  final MassMode mode;
  const EligibilityReport({required this.lop, required this.rows, required this.expectedMasses, required this.mode});
  int get okCount => rows.where((r) => r.ok).length;
  int get reviewCount => rows.length - okCount;
}

/// Xét đủ điều kiện cho các em đang học của một lớp bằng `evaluate(...)` của lõi.
EligibilityReport evaluateClass(OrgData org, String lop, {MassMode mode = MassMode.recorded, DateTime? today}) {
  final cfg = org.config;
  final students = org.studentsIn(lop, activeOnly: true);
  int? expected;
  switch (mode) {
    case MassMode.none:
      expected = null;
    case MassMode.recorded:
      final dates = <String>{for (final s in students) ...?org.tk[cellOf(s, 'ma_hs').toUpperCase()]?.m};
      expected = dates.isEmpty ? null : dates.length;
    case MassMode.sundays:
      final t = today ?? adminToday();
      final from = ymdToDate(cfg.ngayBatDau) ?? ymdToDate(org.buoi[lop]?.firstOrNull ?? '');
      final end = ymdToDate(cfg.ngayKetThuc);
      final to = end != null && end.isBefore(t) ? end : t;
      expected = from == null ? null : sundaysAndObligations(from, to, leBuoc: cfg.leBuoc);
      if (expected == 0) expected = null;
  }
  final rows = [
    for (final s in students)
      () {
        final tk = org.tk[cellOf(s, 'ma_hs').toUpperCase()] ?? const StudentSummary();
        final e = evaluate(a: tk.a, m: tk.m, s: tk.s, cfg: cfg, expectedMasses: expected);
        final hasData = attendanceStats(tk.a).recorded > 0 || tk.s.isNotEmpty;
        return EligibilityRow(student: s, result: e, hasData: hasData, masses: tk.m.length);
      }(),
  ];
  return EligibilityReport(lop: lop, rows: rows, expectedMasses: expected, mode: mode);
}

String _pct(double? v) => v == null ? '—' : '${(v * 100).round()}%';
String _avg(double? v) => v == null ? '—' : v.toStringAsFixed(1);

/// PDF danh sách xét đủ điều kiện (A4 dọc).
Future<Uint8List> buildEligibilityPdf(OrgData org, EligibilityReport rep, {DateTime? today}) async {
  final doc = await PdfKit.document(title: 'Xét đủ điều kiện ${rep.lop}');
  final bold = await PdfKit.bold();
  final cfg = org.config;
  final t = today ?? adminToday();
  const ink = PdfColor.fromInt(0xFF2B2440);
  const soft = PdfColor.fromInt(0xFF6B6480);
  final khoi = org.khoiRow(cellOf(org.lopRow(rep.lop), 'ma_khoi'));
  final biTich = cellOf(khoi, 'bi_tich');
  doc.addPage(pw.MultiPage(
    pageFormat: PdfKit.a4,
    margin: const pw.EdgeInsets.fromLTRB(32, 32, 32, 36),
    header: (ctx) => ctx.pageNumber == 1
        ? pw.SizedBox()
        : pw.Text(pdfSafe('${org.tenXu} - ${org.classLabel(rep.lop)}'), style: const pw.TextStyle(fontSize: 8, color: soft)),
    footer: (ctx) => pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Text('Trang ${ctx.pageNumber}/${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: soft)),
    ),
    build: (ctx) => [
      pw.Text(pdfSafe(org.tenXu.toUpperCase()), style: pw.TextStyle(font: bold, fontSize: 11, color: soft)),
      pw.SizedBox(height: 4),
      pw.Text(pdfSafe('DANH SÁCH XÉT ĐỦ ĐIỀU KIỆN${biTich.isEmpty ? '' : ' LÃNH BÍ TÍCH ${biTich.toUpperCase()}'}'),
          style: pw.TextStyle(font: bold, fontSize: 15, color: ink)),
      pw.Text(pdfSafe('Lớp ${org.classLabel(rep.lop)} - Năm học ${org.namHoc} - Ngày ${t.day}/${t.month}/${t.year}'),
          style: const pw.TextStyle(fontSize: 10, color: ink)),
      pw.SizedBox(height: 4),
      pw.Text(
        pdfSafe('Tiêu chí: chuyên cần >= ${(cfg.nguongChuyenCan * 100).round()}% (vắng có phép tính ${cfg.trongSoPhep}), '
            'điểm trung bình >= ${cfg.nguongDiemTb.toStringAsFixed(1)}'
            '${rep.expectedMasses == null ? '' : ', tham dự Thánh Lễ >= ${(cfg.nguongLe * 100).round()}% (trên ${rep.expectedMasses} lần)'}.'),
        style: const pw.TextStyle(fontSize: 9, color: soft),
      ),
      pw.SizedBox(height: 10),
      pw.TableHelper.fromTextArray(
        headers: ['STT', 'Họ tên', 'Chuyên cần', 'Điểm TB', 'Thánh Lễ', 'Kết quả'],
        data: [
          for (var i = 0; i < rep.rows.length; i++)
            [
              '${i + 1}',
              pdfSafe(rep.rows[i].name),
              pdfSafe(_pct(rep.rows[i].result.attendance)),
              pdfSafe(_avg(rep.rows[i].result.average)),
              rep.expectedMasses == null ? '${rep.rows[i].masses}' : pdfSafe(_pct(rep.rows[i].result.massRate)),
              pdfSafe(rep.rows[i].verdict),
            ],
        ],
        headerStyle: pw.TextStyle(font: bold, fontSize: 9, color: ink),
        cellStyle: const pw.TextStyle(fontSize: 9, color: ink),
        headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF1ECF8)),
        border: pw.TableBorder.all(color: soft, width: .4),
        columnWidths: {
          0: const pw.FixedColumnWidth(26),
          1: const pw.FlexColumnWidth(3),
          2: const pw.FixedColumnWidth(54),
          3: const pw.FixedColumnWidth(44),
          4: const pw.FixedColumnWidth(48),
          5: const pw.FlexColumnWidth(3.4),
        },
        cellAlignments: {0: pw.Alignment.center, 2: pw.Alignment.center, 3: pw.Alignment.center, 4: pw.Alignment.center},
      ),
      pw.SizedBox(height: 10),
      pw.Text('Tổng: ${rep.rows.length} em - Đủ: ${rep.okCount} - Cần xem xét: ${rep.reviewCount}.',
          style: pw.TextStyle(font: bold, fontSize: 10, color: ink)),
      pw.SizedBox(height: 4),
      pw.Text(
        'Danh sách do máy tính theo số liệu điểm danh và điểm; chỉ để Ban Giáo lý tham khảo. '
        'Các em "Cần xem xét" được giáo lý viên gặp gỡ, đồng hành; quyết định cuối cùng thuộc cha xứ và Ban Giáo lý.',
        style: pw.TextStyle(fontSize: 8.5, color: soft, fontStyle: pw.FontStyle.italic),
      ),
      pw.SizedBox(height: 28),
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceAround, children: [
        for (final who in ['Giáo lý viên', 'Trưởng ban giáo lý'])
          pw.Column(children: [
            pw.Text(pdfSafe(who), style: pw.TextStyle(font: bold, fontSize: 10, color: ink)),
            pw.SizedBox(height: 46),
            pw.Container(width: 140, height: .6, color: ink),
          ]),
      ]),
    ],
  ));
  return doc.save();
}

/// #33 — Xét đủ điều kiện lãnh bí tích theo lớp: "Đủ" / "Cần xem xét (lý do)".
class EligibilityScreen extends StatefulWidget {
  final String? lop;
  const EligibilityScreen({super.key, this.lop});
  @override
  State<EligibilityScreen> createState() => _EligibilityScreenState();
}

class _EligibilityScreenState extends State<EligibilityScreen> with AdminBusy {
  String? _lop;
  MassMode _mode = MassMode.recorded;

  String? _defaultClass(OrgData org) {
    if (widget.lop != null) return widget.lop;
    for (final l in org.lopSorted) {
      if (cellOf(l, 'ngay_bi_tich').isNotEmpty) return cellOf(l, 'ma_lop');
    }
    return org.lop.isEmpty ? null : cellOf(org.lopSorted.first, 'ma_lop');
  }

  Future<void> _export(OrgData org, EligibilityReport rep, {required bool print}) => exportPdf(
        build: () => buildEligibilityPdf(org, rep),
        name: 'xet-dieu-kien-${rep.lop}.pdf',
        print: print,
        childDataWhat: 'Danh sách xét điều kiện',
      );

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'Xét đủ điều kiện',
        builder: (context, org) {
          final t = Theme.of(context).textTheme;
          final lop = _lop ?? _defaultClass(org);
          final rep = lop == null ? null : evaluateClass(org, lop, mode: _mode);
          final cfg = org.config;
          return AppPage(
            title: 'Xét đủ điều kiện',
            bottom: rep == null || rep.rows.isEmpty
                ? null
                : ExportBar(
                    onPrint: busy ? null : () => _export(org, rep, print: true),
                    onShare: busy ? null : () => _export(org, rep, print: false),
                    shareLabel: 'Xuất PDF',
                  ),
            children: [
              BusyBar(busy),
              PickerField<String>(
                key: const ValueKey('elig-class'),
                label: 'Lớp',
                value: lop,
                options: org.classChoices,
                onChanged: (v) => setState(() => _lop = v),
              ),
              formGap,
              Text('Tham dự Thánh Lễ', style: t.titleSmall),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in MassMode.values)
                  ChoiceChip(
                    key: ValueKey('mass-mode-${m.name}'),
                    label: Text(massModeLabels[m]!),
                    selected: _mode == m,
                    onSelected: (_) => setState(() => _mode = m),
                  ),
              ]),
              const SizedBox(height: 8),
              Text(
                'Ngưỡng của xứ: chuyên cần ${(cfg.nguongChuyenCan * 100).round()}% · điểm TB ${cfg.nguongDiemTb.toStringAsFixed(1)}'
                '${rep?.expectedMasses == null ? '' : ' · Thánh Lễ ${(cfg.nguongLe * 100).round()}% của ${rep!.expectedMasses} lần'}'
                ' (sửa trong tab CauHinh).',
                style: t.bodySmall,
              ),
              if (rep != null && _mode != MassMode.none && rep.expectedMasses == null) ...[
                const SizedBox(height: 8),
                const NoticeCard(emoji: 'ℹ️', text: 'Lớp chưa có số liệu điểm danh Thánh Lễ — tạm chưa xét tiêu chí này.'),
              ],
              if (rep != null) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  StatPill(emoji: '🕊️', value: '${rep.okCount}', label: 'Đủ', color: AppColors.leaf),
                  StatPill(emoji: '🤝', value: '${rep.reviewCount}', label: 'Cần xem xét', color: const Color(0xFFB7791F)),
                ]),
                const SizedBox(height: 12),
                if (rep.rows.isEmpty) const EmptyHint(emoji: '🧒', text: 'Lớp chưa có em nào đang học.'),
                ...staggered([for (final r in rep.rows) _row(context, r, rep)], stepMs: 30),
                const SizedBox(height: 8),
                const NoticeCard(
                  emoji: '🤍',
                  text: 'Kết quả do máy tính chỉ để tham khảo. Em "Cần xem xét" được giáo lý viên gặp gỡ, đồng hành và cùng gia đình '
                      'tìm cách giúp đỡ — quyết định cuối cùng thuộc cha xứ và Ban Giáo lý.',
                ),
              ],
            ],
          );
        },
      );

  Widget _row(BuildContext context, EligibilityRow r, EligibilityReport rep) {
    final t = Theme.of(context).textTheme;
    final c = r.ok ? AppColors.leaf : const Color(0xFFB7791F);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AdminCard(
        key: ValueKey('elig-${cellOf(r.student, 'ma_hs')}'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(r.name, style: t.titleSmall)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: c.withValues(alpha: .15), borderRadius: BorderRadius.circular(20)),
              child: Text(r.label, style: t.labelMedium?.copyWith(color: Color.lerp(c, Colors.black, .35), fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            [
              'Chuyên cần ${_pct(r.result.attendance)}',
              'Điểm TB ${_avg(r.result.average)}',
              rep.expectedMasses == null ? 'Dự lễ ${r.masses} lần' : 'Thánh Lễ ${_pct(r.result.massRate)}',
            ].join(' · '),
            style: t.bodySmall,
          ),
          if (!r.ok)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(r.reasons.join(' · '), style: t.bodySmall?.copyWith(color: Color.lerp(c, Colors.black, .3))),
            ),
        ]),
      ),
    );
  }
}
