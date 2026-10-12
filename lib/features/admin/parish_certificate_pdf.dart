// #35 — Giấy chứng nhận hoàn thành cấp giáo lý theo mẫu giáo xứ (A4 ngang, mỗi em một trang).
// Tách riêng với "chứng nhận nhỏ ở nhà" (#105, lib/features/rewards/certificates.dart) — không dùng chung mẫu.
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf_kit.dart';

/// Thông tin chung in trên mọi giấy chứng nhận (từ CauHinh + lựa chọn của admin).
class ParishCertInfo {
  final String tenXu;
  final String namHoc;

  /// Tên cha xứ (CauHinh.cha_xu).
  final String chaXu;

  /// Trưởng ban giáo lý (CauHinh.truong_ban).
  final String truongBan;
  final String title;

  /// Vd. "Đã hoàn thành chương trình Giáo lý Thêm Sức".
  final String achievement;

  /// Nơi cấp trên dòng ngày tháng (mặc định tên xứ).
  final String place;
  final DateTime date;
  const ParishCertInfo({
    required this.tenXu,
    required this.namHoc,
    this.chaXu = '',
    this.truongBan = '',
    this.title = 'GIẤY CHỨNG NHẬN',
    required this.achievement,
    this.place = '',
    required this.date,
  });
}

/// Một em nhận chứng nhận.
class ParishCertStudent {
  final String saintName;
  final String fullName;
  final String birthYear;
  final String className;
  const ParishCertStudent({this.saintName = '', required this.fullName, this.birthYear = '', this.className = ''});
}

/// Dựng PDF nhiều trang (A4 ngang), mỗi em một trang, có chỗ ký của Trưởng ban giáo lý và Cha xứ (đóng dấu).
Future<Uint8List> buildParishCertificatesPdf(ParishCertInfo info, List<ParishCertStudent> students) async {
  final doc = await PdfKit.document(title: info.title);
  final bold = await PdfKit.bold();
  const red = PdfColor.fromInt(0xFF8B1E2D);
  const gold = PdfColor.fromInt(0xFFB8860B);
  const ink = PdfColor.fromInt(0xFF2B2440);
  const soft = PdfColor.fromInt(0xFF6B6480);
  final place = pdfSafe(info.place.isEmpty ? info.tenXu : info.place);
  final dateLine = '$place, ngày ${info.date.day} tháng ${info.date.month} năm ${info.date.year}';

  pw.Widget cross() => pw.SizedBox(
        width: 26,
        height: 36,
        child: pw.Stack(alignment: pw.Alignment.center, children: [
          pw.Container(width: 5, height: 36, color: gold),
          pw.Positioned(top: 9, child: pw.Container(width: 22, height: 5, color: gold)),
        ]),
      );

  pw.Widget signature(String role, String name, {String note = '(Ký tên)'}) => pw.SizedBox(
        width: 230,
        child: pw.Column(children: [
          pw.Text(pdfSafe(role.toUpperCase()), style: pw.TextStyle(font: bold, fontSize: 12, color: ink)),
          pw.Text(note, style: pw.TextStyle(fontSize: 9, color: soft, fontStyle: pw.FontStyle.italic)),
          pw.SizedBox(height: 58),
          pw.Text(name.isEmpty ? '...........................................' : pdfSafe(name),
              textAlign: pw.TextAlign.center, style: pw.TextStyle(font: bold, fontSize: 12, color: ink)),
        ]),
      );

  for (final s in students) {
    final fullName = pdfSafe('${s.saintName} ${s.fullName}'.trim());
    final details = [
      if (s.birthYear.isNotEmpty) 'Sinh năm ${s.birthYear}',
      if (s.className.isNotEmpty) 'Lớp ${s.className}',
    ].join(' - ');
    doc.addPage(pw.Page(
      pageFormat: PdfKit.a4Landscape,
      margin: const pw.EdgeInsets.all(22),
      build: (ctx) => pw.Container(
        decoration: pw.BoxDecoration(border: pw.Border.all(color: red, width: 3.5)),
        padding: const pw.EdgeInsets.all(5),
        child: pw.Container(
          decoration: pw.BoxDecoration(border: pw.Border.all(color: gold, width: 1.2)),
          padding: const pw.EdgeInsets.fromLTRB(40, 18, 40, 16),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
            pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Expanded(
                child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text(pdfSafe(info.tenXu.toUpperCase()), style: pw.TextStyle(font: bold, fontSize: 11, color: ink)),
                  pw.Text('BAN GIÁO LÝ', style: pw.TextStyle(font: bold, fontSize: 10, color: soft)),
                ]),
              ),
              cross(),
              pw.Expanded(
                child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                  if (info.namHoc.isNotEmpty) pw.Text(pdfSafe('Năm học ${info.namHoc}'), style: const pw.TextStyle(fontSize: 10, color: soft)),
                ]),
              ),
            ]),
            pw.SizedBox(height: 8),
            pw.Text(pdfSafe(info.title.toUpperCase()), style: pw.TextStyle(font: bold, fontSize: 34, color: red, letterSpacing: 2)),
            pw.SizedBox(height: 4),
            pw.Container(width: 160, height: 1, color: gold),
            pw.Spacer(),
            pw.Text('Ban Giáo lý chứng nhận em', style: const pw.TextStyle(fontSize: 15, color: ink)),
            pw.SizedBox(height: 6),
            pw.Text(fullName.isEmpty ? '..........................................................' : fullName,
                textAlign: pw.TextAlign.center, style: pw.TextStyle(font: bold, fontSize: 30, color: ink)),
            if (details.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Text(pdfSafe(details), style: const pw.TextStyle(fontSize: 13, color: ink)),
            ],
            pw.SizedBox(height: 10),
            pw.Text(pdfSafe(info.achievement), textAlign: pw.TextAlign.center, style: pw.TextStyle(font: bold, fontSize: 18, color: red)),
            pw.Spacer(),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(dateLine, style: pw.TextStyle(fontSize: 11, color: ink, fontStyle: pw.FontStyle.italic)),
            ),
            pw.SizedBox(height: 4),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              signature('Trưởng ban giáo lý', info.truongBan),
              signature('Cha xứ', info.chaXu.isEmpty ? '' : info.chaXu, note: '(Ký tên, đóng dấu)'),
            ]),
          ]),
        ),
      ),
    ));
  }
  if (students.isEmpty) {
    doc.addPage(pw.Page(pageFormat: PdfKit.a4Landscape, build: (ctx) => pw.Center(child: pw.Text('Chưa chọn em nào.'))));
  }
  return doc.save();
}
