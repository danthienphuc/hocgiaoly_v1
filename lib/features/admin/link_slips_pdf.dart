// #48 — Phiếu liên kết gia đình: mỗi em một phiếu (2 phiếu / trang A4 dọc, có đường cắt).
//
// Phần trên (phụ huynh giữ): QR + mã lớp + mã cá nhân (nhóm 4 ký tự) + hướng dẫn 3 bước.
// Phần dưới (nộp lại GLV): lời đồng ý của cha mẹ (mẫu ngắn, nháp — nhắc Luật BVDLCN 91/2025/QH15) + chỗ ký. Phần này KHÔNG có mã.
//
// Mã cá nhân chỉ đi từ bộ nhớ vào PDF — không ghi xuống máy.
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf_kit.dart';
import '../../core/sync/sync.dart';

/// Lời đồng ý mẫu (nháp) — ban giáo lý / cha xứ duyệt lại câu chữ trước khi phát.
String consentText({required String tenXu, required String namHoc}) =>
    'Tôi là cha/mẹ (người giám hộ) của em có tên trên, đồng ý để Ban Giáo lý ${tenXu.isEmpty ? 'giáo xứ' : tenXu} '
    'lưu họ tên, năm sinh của con, họ tên và số điện thoại của tôi cùng kết quả học giáo lý (điểm danh, điểm, tham dự Thánh Lễ) '
    'trên Google Sheet của giáo xứ để phục vụ việc dạy giáo lý${namHoc.isEmpty ? '' : ' năm học $namHoc'}. '
    'Dữ liệu chỉ dùng trong giáo xứ, không chuyển cho bên ngoài; tôi có thể yêu cầu xem, sửa, xoá hoặc rút lại sự đồng ý '
    'bất cứ lúc nào (theo Luật Bảo vệ dữ liệu cá nhân số 91/2025/QH15).';

const linkSteps = [
  'Cài ứng dụng "Hoa Thiêng" (miễn phí) rồi mở Khu phụ huynh.',
  'Chọn hồ sơ của con > "Liên kết lớp giáo lý" > quét mã QR này (hoặc nhập mã lớp và mã cá nhân).',
  'Xong! Mục "Lớp của con" hiện lịch học, điểm danh và bảng tin của lớp.',
];

/// Dựng PDF phiếu liên kết. [server] = URL máy chủ giáo xứ (`Sync.i.config!.server`).
Future<Uint8List> buildLinkSlipsPdf(LinkSlips slips, String server, {String namHoc = ''}) async {
  final doc = await PdfKit.document(title: 'Phiếu liên kết ${slips.lop}');
  final bold = await PdfKit.bold();
  const ink = PdfColor.fromInt(0xFF2B2440);
  const soft = PdfColor.fromInt(0xFF6B6480);
  const teal = PdfColor.fromInt(0xFF1F7F76);
  final tenXu = pdfSafe(slips.tenXu);
  final tenLop = pdfSafe(slips.tenLop.isEmpty ? slips.lop : slips.tenLop);
  final consent = pdfSafe(consentText(tenXu: slips.tenXu, namHoc: namHoc));

  pw.Widget dashed({String label = ''}) => pw.Row(children: [
        pw.Expanded(child: pw.Divider(borderStyle: pw.BorderStyle.dashed, color: soft, thickness: .7)),
        if (label.isNotEmpty) ...[
          pw.SizedBox(width: 6),
          pw.Text(label, style: const pw.TextStyle(fontSize: 7, color: soft)),
          pw.SizedBox(width: 6),
          pw.Expanded(child: pw.Divider(borderStyle: pw.BorderStyle.dashed, color: soft, thickness: .7)),
        ],
      ]);

  pw.Widget slip(LinkSlip s) {
    final name = pdfSafe(s.ten);
    final payload = slips.payloadFor(s, server);
    final personal = PersonalCode.display(s.maCaNhan);
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: ink, width: .8), borderRadius: pw.BorderRadius.circular(6)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('PHIẾU LIÊN KẾT GIA ĐÌNH', style: pw.TextStyle(font: bold, fontSize: 13, color: teal, letterSpacing: .5)),
              pw.Text('$tenXu - $tenLop', style: const pw.TextStyle(fontSize: 9, color: soft)),
            ]),
          ),
          pw.Text('Phụ huynh giữ', style: const pw.TextStyle(fontSize: 8, color: soft)),
        ]),
        pw.SizedBox(height: 4),
        pw.Text('Em: $name', style: pw.TextStyle(font: bold, fontSize: 12, color: ink)),
        pw.SizedBox(height: 6),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Column(children: [
            pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: payload, width: 112, height: 112, drawText: false),
            pw.SizedBox(height: 3),
            pw.Text('Quét bằng app Hoa Thiêng', style: const pw.TextStyle(fontSize: 7, color: soft)),
          ]),
          pw.SizedBox(width: 14),
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('Mã lớp', style: const pw.TextStyle(fontSize: 8, color: soft)),
              pw.Text(slips.code, style: pw.TextStyle(font: bold, fontSize: 13, color: ink, letterSpacing: 1)),
              pw.SizedBox(height: 3),
              pw.Text('Mã cá nhân (giữ kín)', style: const pw.TextStyle(fontSize: 8, color: soft)),
              pw.Text(personal, style: pw.TextStyle(font: bold, fontSize: 13, color: ink, letterSpacing: 1)),
              pw.SizedBox(height: 6),
              pw.Text('Cách liên kết (3 bước):', style: pw.TextStyle(font: bold, fontSize: 9, color: ink)),
              for (var i = 0; i < linkSteps.length; i++)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 1.5),
                  child: pw.Text('${i + 1}. ${pdfSafe(linkSteps[i])}', style: const pw.TextStyle(fontSize: 8.5, color: ink)),
                ),
              pw.SizedBox(height: 4),
              pw.Text('Ai có hai mã này đều xem được kết quả học của con - xin giữ phiếu cẩn thận.',
                  style: pw.TextStyle(fontSize: 7.5, color: soft, fontStyle: pw.FontStyle.italic)),
            ]),
          ),
        ]),
        pw.SizedBox(height: 8),
        dashed(label: 'cắt và nộp phần dưới cho giáo lý viên'),
        pw.SizedBox(height: 6),
        pw.Text('LỜI ĐỒNG Ý CỦA CHA MẸ (mẫu)', style: pw.TextStyle(font: bold, fontSize: 9, color: ink)),
        pw.Text('Em: $name - Lớp: $tenLop', style: const pw.TextStyle(fontSize: 8.5, color: ink)),
        pw.SizedBox(height: 2),
        pw.Text(consent, style: const pw.TextStyle(fontSize: 7.8, color: ink, lineSpacing: 1)),
        pw.SizedBox(height: 10),
        pw.Row(children: [
          pw.Expanded(child: pw.Text('Họ tên cha/mẹ: ..............................', style: const pw.TextStyle(fontSize: 8.5, color: ink))),
          pw.Expanded(child: pw.Text('Ký tên: ......................', style: const pw.TextStyle(fontSize: 8.5, color: ink))),
          pw.Text('Ngày ..... /..... /..........', style: const pw.TextStyle(fontSize: 8.5, color: ink)),
        ]),
      ]),
    );
  }

  final list = slips.slips;
  for (var i = 0; i < list.length; i += 2) {
    doc.addPage(pw.Page(
      pageFormat: PdfKit.a4,
      margin: const pw.EdgeInsets.fromLTRB(26, 22, 26, 22),
      build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        slip(list[i]),
        pw.SizedBox(height: 10),
        if (i + 1 < list.length) ...[
          dashed(label: 'cắt theo đường này'),
          pw.SizedBox(height: 10),
          slip(list[i + 1]),
        ],
      ]),
    ));
  }
  if (list.isEmpty) {
    doc.addPage(pw.Page(
      pageFormat: PdfKit.a4,
      build: (ctx) => pw.Center(child: pw.Text('Lớp $tenLop chưa có học sinh đang học.')),
    ));
  }
  return doc.save();
}
