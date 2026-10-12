import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Bộ công cụ PDF dùng chung (đề kiểm tra, sổ bộ, chứng nhận, thẻ QR, phiếu liên kết…).
/// Phông UTM God's Word (có dấu tiếng Việt) nạp một lần rồi giữ trong bộ nhớ.
class PdfKit {
  PdfKit._();

  static pw.Font? _regular, _bold, _italic;

  static Future<pw.ThemeData> theme() async {
    _regular ??= pw.Font.ttf(await rootBundle.load('assets/fonts/UTMGodsWordR.ttf'));
    _bold ??= pw.Font.ttf(await rootBundle.load('assets/fonts/UTMGodsWordBold.ttf'));
    _italic ??= pw.Font.ttf(await rootBundle.load('assets/fonts/UTMGodsWordRItalic.ttf'));
    return pw.ThemeData.withFont(base: _regular!, bold: _bold!, italic: _italic!);
  }

  static Future<pw.Font> bold() async {
    await theme();
    return _bold!;
  }

  /// Tạo tài liệu PDF với phông tiếng Việt sẵn.
  static Future<pw.Document> document({String? title}) async =>
      pw.Document(theme: await theme(), title: title, author: 'Học Giáo Lý');

  /// Mở hộp thoại in của hệ điều hành.
  static Future<void> printPdf(Uint8List bytes, {String name = 'tai-lieu.pdf'}) =>
      Printing.layoutPdf(onLayout: (_) async => bytes, name: name);

  /// Chia sẻ PDF (Zalo, Drive, email…).
  static Future<void> sharePdf(Uint8List bytes, {String name = 'tai-lieu.pdf'}) =>
      Printing.sharePdf(bytes: bytes, filename: name);

  /// Chia sẻ tệp bất kỳ (CSV…). Trên web trình duyệt sẽ tải xuống.
  static Future<void> shareFile(Uint8List bytes, String name, String mime) async {
    final file = XFile.fromData(bytes, name: name, mimeType: mime);
    await SharePlus.instance.share(ShareParams(files: [file], fileNameOverrides: [name]));
  }

  static const a4 = PdfPageFormat.a4;
  static PdfPageFormat get a4Landscape => PdfPageFormat.a4.landscape;
}

/// Phông chữ trong PDF không có vài ký tự (·, —, –, …) — đổi sang ký tự tương đương.
String pdfSafe(String s) => s
    .replaceAll('·', '-')
    .replaceAll('—', '-')
    .replaceAll('–', '-')
    .replaceAll('…', '...')
    .replaceAll(' ', ' ');

/// Ghi CSV (UTF-8 có BOM để Excel đọc đúng tiếng Việt).
Uint8List csvBytes(List<List<Object?>> rows) {
  String cell(Object? v) {
    final s = (v ?? '').toString();
    return s.contains(RegExp(r'[",\n\r]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  final text = rows.map((r) => r.map(cell).join(',')).join('\r\n');
  return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(text)]);
}

@visibleForTesting
String csvText(List<List<Object?>> rows) => utf8.decode(csvBytes(rows).sublist(3));
