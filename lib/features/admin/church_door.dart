import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf_kit.dart';
import '../../core/sync/sync.dart';
import '../../ui/qr_view.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';

/// Tên hàm có sẵn trong mã Apps Script của giáo xứ (backend/apps_script/src/80_setup.js) — in mã cửa nhà thờ
/// của tháng này và tháng sau ra Nhật ký thực thi. App KHÔNG tự tính mã (bí mật SECRET chỉ nằm trên máy chủ).
const doorCodeFunction = 'inMaQrCuaNhaTho';

/// Đọc mã người dùng dán: cả dòng "HGL1|M|202610|abc123" hoặc chỉ 6 ký tự (kèm [month]).
LinkPayload? parseDoorInput(String raw, String month) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final full = LinkPayload.parse(s);
  if (full != null) return full.kind == LinkKind.churchDoor ? full : null;
  if (!RegExp(r'^[A-Za-z0-9_-]{6}$').hasMatch(s) || !RegExp(r'^\d{6}$').hasMatch(month)) return null;
  return LinkPayload.churchDoor(month, s);
}

/// Tờ QR khổ A4 dán ở cửa nhà thờ cho một tháng.
Future<Uint8List> buildChurchDoorPdf(LinkPayload p, {String tenXu = ''}) async {
  final doc = await PdfKit.document(title: 'QR cửa nhà thờ ${p.month}');
  final bold = await PdfKit.bold();
  const ink = PdfColor.fromInt(0xFF2B2440);
  const soft = PdfColor.fromInt(0xFF6B6480);
  final m = p.month ?? '';
  final label = m.length == 6 ? 'Tháng ${int.parse(m.substring(4))}/${m.substring(0, 4)}' : m;
  doc.addPage(pw.Page(
    pageFormat: PdfKit.a4,
    margin: const pw.EdgeInsets.all(40),
    build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
      if (tenXu.isNotEmpty) pw.Text(pdfSafe(tenXu.toUpperCase()), style: pw.TextStyle(font: bold, fontSize: 14, color: soft)),
      pw.SizedBox(height: 10),
      pw.Text('ĐIỂM DANH THÁNH LỄ', style: pw.TextStyle(font: bold, fontSize: 30, color: ink)),
      pw.Text(label, style: pw.TextStyle(font: bold, fontSize: 20, color: ink)),
      pw.SizedBox(height: 30),
      pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: p.encode(), width: 300, height: 300, drawText: false),
      pw.SizedBox(height: 30),
      pw.Text('Phụ huynh: mở app Học Giáo Lý > Lớp của con > quét mã này khi dự lễ cùng con.',
          textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 14, color: ink)),
      pw.SizedBox(height: 8),
      pw.Text(pdfSafe('Mã chỉ dùng trong ${label.toLowerCase()}. Ban Giáo lý thay tờ mới đầu mỗi tháng.'),
          textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 11, color: soft)),
    ]),
  ));
  return doc.save();
}

/// #20b — QR điểm danh lễ ở cửa nhà thờ (tuỳ chọn, khi CauHinh.qr_cua_nha_tho = TRUE).
/// Mã theo tháng được máy chủ tính bằng bí mật riêng → admin chạy hàm trong Apps Script rồi dán kết quả vào đây.
class ChurchDoorQrScreen extends StatefulWidget {
  const ChurchDoorQrScreen({super.key});
  @override
  State<ChurchDoorQrScreen> createState() => _ChurchDoorQrScreenState();
}

class _ChurchDoorQrScreenState extends State<ChurchDoorQrScreen> with AdminBusy {
  final _code = TextEditingController();
  late final String _month = () {
    final d = adminToday();
    return '${d.year}${d.month.toString().padLeft(2, '0')}';
  }();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _export(OrgData org, LinkPayload p, {required bool print}) async {
    final ok = await confirmAdmin(
      context,
      title: 'Xuất mã QR tháng ${p.month}?',
      message: 'Ai có ảnh mã này đều điểm danh lễ được trong cả tháng. Chỉ in để dán ở cửa nhà thờ, không gửi lên nhóm chung.',
      ok: 'Tiếp tục',
    );
    if (!ok || !mounted) return;
    await exportPdf(build: () => buildChurchDoorPdf(p, tenXu: org.tenXu), name: 'qr-cua-nha-tho-${p.month}.pdf', print: print);
  }

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'QR cửa nhà thờ',
        builder: (context, org) {
          final t = Theme.of(context).textTheme;
          final p = parseDoorInput(_code.text, _month);
          final w = MediaQuery.sizeOf(context).width;
          return AppPage(
            title: 'QR cửa nhà thờ',
            bottom: p == null
                ? null
                : ExportBar(
                    onPrint: busy ? null : () => _export(org, p, print: true),
                    onShare: busy ? null : () => _export(org, p, print: false),
                  ),
            children: [
              BusyBar(busy),
              if (!org.churchDoorEnabled)
                const NoticeCard(
                  emoji: 'ℹ️',
                  text: 'Giáo xứ chưa bật điểm danh lễ bằng QR ở cửa nhà thờ (CauHinh.qr_cua_nha_tho = FALSE). '
                      'Bật trong Google Sheet nếu ban giáo lý muốn dùng.',
                ),
              const NoticeCard(
                emoji: '🔐',
                title: 'Lấy mã của tháng',
                text: 'Mã QR được máy chủ tính bằng bí mật riêng của xứ, nên app không tự tạo. Mỗi đầu tháng: mở Google Sheet → '
                    'Tiện ích mở rộng → Apps Script, chọn hàm $doorCodeFunction (đã có sẵn) rồi bấm Chạy; '
                    'chép dòng "HGL1|M|…" (mã tháng này và tháng sau) trong Nhật ký thực thi và dán vào ô bên dưới.',
              ),
              formGap,
              TextField(
                key: const ValueKey('door-code'),
                controller: _code,
                decoration: InputDecoration(
                  labelText: 'Dán mã của tháng',
                  hintText: 'HGL1|M|$_month|……',
                  errorText: _code.text.trim().isNotEmpty && p == null ? 'Chưa đúng dạng HGL1|M|yyyymm|mã' : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (p != null) ...[
                if (p.month != _month)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('Lưu ý: mã này của tháng ${p.month}, không phải tháng hiện tại.', style: t.bodySmall?.copyWith(color: AppColors.rose)),
                  ),
                const SizedBox(height: 16),
                Center(child: fadeIn(QrView(data: p.encode(), size: min(240, w - 96), label: 'Tháng ${p.month}'))),
              ],
            ],
          );
        },
      );
}
