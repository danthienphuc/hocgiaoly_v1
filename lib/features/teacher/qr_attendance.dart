// #19 Điểm danh bằng QR: quét liên tục (rung + hiện tên, bỏ quét trùng, cảnh báo thẻ lớp khác, nhập tay),
// in thẻ QR A4 3×4 (in một lần, dùng cả năm). #20a dùng cùng màn cho Thánh Lễ (buoi = le).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/content.dart';
import '../../core/pdf_kit.dart';
import '../../core/sync/sync.dart';
import '../../ui/qr_scan.dart';
import '../../ui/qr_view.dart';
import '../../ui/sync_badge.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'teacher_common.dart';
import 'teacher_store.dart';

/// Kết quả xử lý một mã quét được.
enum ScanOutcome { ok, duplicate, otherClass, unknown, invalid }

class ScanResult {
  final ScanOutcome outcome;
  final StudentLite? student;
  final String? lop;
  const ScanResult(this.outcome, {this.student, this.lop});
}

/// Đọc mã thẻ điểm danh (`HGL1|S|<lop>|<ma_qr>`) hoặc chỉ mã QR 5 ký tự (nhập tay).
ScanResult resolveScan(String raw, TeacherClassData d, Set<String> already) {
  final t = raw.trim().toUpperCase();
  String? lop, maQr;
  final p = LinkPayload.parse(raw);
  if (p != null) {
    if (p.kind != LinkKind.studentCard) return const ScanResult(ScanOutcome.invalid);
    lop = p.lop;
    maQr = p.maQr;
  } else if (RegExp(r'^[0-9A-Z]{4,8}$').hasMatch(t)) {
    lop = d.lop.ma;
    maQr = t;
  } else {
    return const ScanResult(ScanOutcome.invalid);
  }
  if (lop != d.lop.ma) return ScanResult(ScanOutcome.otherClass, lop: lop);
  final s = d.byQr(maQr!);
  if (s == null || !s.isActive) return const ScanResult(ScanOutcome.unknown);
  if (already.contains(s.ma)) return ScanResult(ScanOutcome.duplicate, student: s);
  return ScanResult(ScanOutcome.ok, student: s);
}

class QrScanAttendanceScreen extends StatefulWidget {
  final String? lop;
  final String buoi;
  final DateTime? day;

  /// Nguồn quét giả trong test.
  final ScanSource? scanSource;
  const QrScanAttendanceScreen({super.key, this.lop, this.buoi = 'hoc', this.day, this.scanSource});

  @override
  State<QrScanAttendanceScreen> createState() => _QrScanAttendanceScreenState();
}

class _QrScanAttendanceScreenState extends State<QrScanAttendanceScreen> {
  late final String? _lop = widget.lop ?? TeacherStore.i.currentClass;
  late final DateTime _day = widget.day ?? teacherToday();
  final List<String> _scanned = [];
  String? _flash;
  bool _flashOk = true;
  int _flashId = 0;
  bool _saving = false;

  String get _ngay => ymd(_day);

  void _show(String msg, bool ok) => setState(() {
        _flash = msg;
        _flashOk = ok;
        _flashId++;
      });

  void _onCode(String code, TeacherClassData d) {
    final r = resolveScan(code, d, _scanned.toSet());
    switch (r.outcome) {
      case ScanOutcome.ok:
        HapticFeedback.vibrate();
        setState(() => _scanned.insert(0, r.student!.ma));
        _show('✓ ${r.student!.displayName}', true);
      case ScanOutcome.duplicate:
        _show('Đã quét ${r.student!.givenName} rồi', true);
      case ScanOutcome.otherClass:
        HapticFeedback.heavyImpact();
        _show('Thẻ của lớp ${r.lop} — không phải lớp ${d.lop.ma}', false);
      case ScanOutcome.unknown:
        HapticFeedback.heavyImpact();
        _show('Không tìm thấy em có mã này trong lớp', false);
      case ScanOutcome.invalid:
        _show('Mã này không phải thẻ điểm danh', false);
    }
  }

  Future<void> _manual(TeacherClassData d) async {
    final v = await askText(context, title: 'Nhập mã trên thẻ', hint: 'Mã 5 ký tự in dưới mã QR, vd. SCHJ0', action: 'Điểm danh', maxLines: 1);
    if (v != null && mounted) _onCode(v, d);
  }

  Future<void> _save(TeacherClassData d) async {
    if (_scanned.isEmpty) return;
    var markAbsent = false;
    final rest = d.activeStudents.where((s) => !_scanned.contains(s.ma)).toList();
    if (widget.buoi == 'hoc' && rest.isNotEmpty) {
      final r = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Các em chưa quét thẻ'),
          content: Text('Còn ${rest.length} em chưa quét. Đánh "Vắng" cho các em này?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Chỉ lưu em đã quét')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Đánh vắng')),
          ],
        ),
      );
      if (r == null) return;
      markAbsent = r;
    }
    final items = [
      for (final hs in _scanned.reversed) AttItem(hs, 'C', cach: 'qr'),
      if (markAbsent)
        for (final s in rest) AttItem(s.ma, 'V'),
    ];
    setState(() => _saving = true);
    try {
      final op = await Sync.i.teacher.putAttendance(d.lop.ma, _ngay, widget.buoi, items);
      TeacherStore.i.noteSaved(d.lop.ma, _ngay, widget.buoi, op.ts);
      if (!mounted) return;
      showMsg(context, 'Đã lưu ${_scanned.length} em có mặt. App sẽ tự gửi khi có mạng.');
      Navigator.of(context).maybePop();
    } catch (e) {
      if (mounted) showErr(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TeacherListen(builder: (context) {
      final lop = _lop;
      final d = lop == null ? null : TeacherStore.i.data(lop);
      final title = widget.buoi == 'le' ? 'Quét thẻ · Thánh Lễ' : 'Quét thẻ điểm danh';
      if (d == null) {
        return AppPage(title: title, children: [ClassDataGate(lop: _lop, builder: (_, __) => const SizedBox())]);
      }
      final t = Theme.of(context).textTheme;
      final total = d.activeStudents.length;
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: Text('${d.lop.ten.isEmpty ? d.lop.ma : d.lop.ten} · ${dayLabel(_day)}',
                      style: t.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const Flexible(child: SyncBadge()),
              ]),
              const SizedBox(height: 8),
              Expanded(
                flex: 5,
                child: QrScanView(
                  source: widget.scanSource,
                  continuous: true,
                  hint: 'Đưa thẻ điểm danh vào khung',
                  accept: (c) => LinkPayload.parse(c)?.kind == LinkKind.studentCard,
                  onCode: (c) => _onCode(c, d),
                  onManualEntry: () => _manual(d),
                ),
              ),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (w, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(a), child: w)),
                child: _flash == null
                    ? const SizedBox(key: ValueKey('none'), height: 0)
                    : Container(
                        key: ValueKey(_flashId),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: (_flashOk ? AppColors.leaf : AppColors.rose).withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(_flash!, style: t.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                      ),
              ),
              const SizedBox(height: 6),
              Text('Đã quét ${_scanned.length}/$total em', style: t.titleSmall),
              const SizedBox(height: 4),
              Expanded(
                flex: 3,
                child: _scanned.isEmpty
                    ? Center(child: Text('Chưa quét em nào.', style: t.bodyMedium))
                    : ListView(children: [
                        for (final hs in _scanned)
                          ListTile(
                            key: ValueKey('scanned-$hs'),
                            dense: true,
                            minTileHeight: 48,
                            leading: const Icon(Icons.check_circle_rounded, color: AppColors.leaf),
                            title: Text(d.student(hs)?.displayName ?? hs),
                            trailing: IconButton(
                              tooltip: 'Bỏ em này',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => setState(() => _scanned.remove(hs)),
                            ),
                          ).animate().fadeIn(duration: 200.ms).slideX(begin: -.05),
                      ]),
              ),
              const SizedBox(height: 8),
              BigButton(
                _saving ? 'Đang lưu…' : 'Lưu ${_scanned.length} em có mặt',
                emoji: '💾',
                onPressed: _saving || _scanned.isEmpty ? null : () => _save(d),
              ),
            ]),
          ),
        ),
      );
    });
  }
}

// ───────────────────────── In thẻ QR (A4, 3 × 4 thẻ / trang) ─────────────────────────

/// PDF thẻ điểm danh của cả lớp: mỗi thẻ có QR `student.qrPayload(lop)`, tên thánh + họ tên, lớp, mã in dưới QR.
Future<Uint8List> buildQrCardsPdf(TeacherClassData d, {String tenXu = ''}) async {
  final doc = await PdfKit.document(title: 'Thẻ điểm danh ${d.lop.ma}');
  final students = d.activeStudents;
  const cols = 3, rows = 4, perPage = cols * rows;
  const margin = 24.0;
  final cellW = (PdfKit.a4.width - margin * 2) / cols;
  final cellH = (PdfKit.a4.height - margin * 2) / rows;
  final className = d.lop.ten.isEmpty ? d.lop.ma : d.lop.ten;
  pw.Widget card(StudentLite s) => pw.Container(
        width: cellW,
        height: cellH,
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey500, width: .6, style: pw.BorderStyle.dashed)),
        child: pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
          if (tenXu.isNotEmpty) pw.Text(pdfSafe(tenXu), style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          pw.SizedBox(height: 4),
          pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: s.qrPayload(d.lop.ma), width: 104, height: 104, drawText: false),
          pw.SizedBox(height: 4),
          pw.Text(s.maQr, style: const pw.TextStyle(fontSize: 9, letterSpacing: 2)),
          pw.SizedBox(height: 4),
          if (s.tenThanh.isNotEmpty) pw.Text(pdfSafe(s.tenThanh), style: const pw.TextStyle(fontSize: 11)),
          pw.Text(pdfSafe(s.hoTen), textAlign: pw.TextAlign.center, maxLines: 2, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.Text(pdfSafe('Lớp $className'), style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800)),
        ]),
      );
  for (var start = 0; start < students.length || start == 0; start += perPage) {
    final chunk = students.skip(start).take(perPage).toList();
    doc.addPage(pw.Page(
      pageFormat: PdfKit.a4,
      margin: const pw.EdgeInsets.all(margin),
      build: (_) => pw.Column(children: [
        for (var r = 0; r < rows; r++)
          pw.Row(children: [
            for (var c = 0; c < cols; c++)
              r * cols + c < chunk.length ? card(chunk[r * cols + c]) : pw.SizedBox(width: cellW, height: cellH),
          ]),
      ]),
    ));
    if (students.isEmpty) break;
  }
  return doc.save();
}

/// Xem trước thẻ QR trên màn + in / chia sẻ PDF.
class QrCardsScreen extends StatefulWidget {
  final String? lop;
  const QrCardsScreen({super.key, this.lop});
  @override
  State<QrCardsScreen> createState() => _QrCardsScreenState();
}

class _QrCardsScreenState extends State<QrCardsScreen> {
  late String? _lop = widget.lop ?? TeacherStore.i.currentClass;
  bool _busy = false;

  Future<void> _export(TeacherClassData d, {required bool print}) async {
    setState(() => _busy = true);
    try {
      final bytes = await buildQrCardsPdf(d, tenXu: Sync.i.config?.tenXu ?? '');
      final name = 'the-diem-danh-${d.lop.ma}.pdf';
      print ? await PdfKit.printPdf(bytes, name: name) : await PdfKit.sharePdf(bytes, name: name);
    } catch (e) {
      if (mounted) showErr(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TeacherListen(builder: (context) {
      return AppPage(
        title: 'In thẻ QR điểm danh',
        children: [
          ClassChooser(value: _lop, onChanged: (l) => setState(() => _lop = l)),
          ClassDataGate(
            lop: _lop,
            builder: (context, d) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Mỗi trang A4 in 12 thẻ (3 × 4). In một lần, ép plastic, dùng cả năm. Thẻ chỉ chứa mã lớp và mã thẻ — không có dữ liệu riêng của em.',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 12),
              BigButton(_busy ? 'Đang tạo PDF…' : 'In thẻ (${d.activeStudents.length} em)',
                  emoji: '🖨️', onPressed: _busy ? null : () => _export(d, print: true)),
              const SizedBox(height: 8),
              BigButton('Chia sẻ PDF', emoji: '📤', outlined: true, onPressed: _busy ? null : () => _export(d, print: false)),
              const SizedBox(height: 16),
              Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
                for (final s in d.activeStudents.take(6))
                  QrView(data: s.qrPayload(d.lop.ma), size: 110, label: '${s.displayName}\n${s.maQr}', semanticLabel: 'Thẻ QR của ${s.displayName}'),
              ]),
              if (d.activeStudents.length > 6)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('… và ${d.activeStudents.length - 6} thẻ khác trong PDF.', textAlign: TextAlign.center),
                ),
            ]),
          ),
        ],
      );
    });
  }
}
