import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../ui/anim/confetti.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'reward_common.dart';

/// Dữ liệu một chứng nhận nhỏ (#105). Không ghi điểm, không xếp loại.
class CertificateData {
  final String name;
  final String levelTitle;
  final String achievement;
  final Verse? verse;
  final DateTime date;
  final AgeGroup group;
  const CertificateData({
    required this.name,
    required this.levelTitle,
    required this.achievement,
    required this.verse,
    required this.date,
    required this.group,
  });

  bool get isLetter => group == AgeGroup.monDe;
  String get heading => isLetter ? 'THƯ CHÚC MỪNG' : 'CHỨNG NHẬN NHỎ';
  String get greeting => isLetter ? 'Thân mừng bạn' : 'Mừng con';
  String get dateText => 'Ngày ${date.day} tháng ${date.month} năm ${date.year}';
  String get fileName => 'chung-nhan-${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}.pdf';
  static const footnote = 'Chứng nhận nhỏ ở nhà để mừng — không thay giấy chứng nhận của giáo xứ.';
}

/// Tiến độ từng phần của cấp: (phần, số bài đã học, tổng số bài).
List<(LessonPart, int, int)> partProgress(Level lv) {
  final done = AppState.i.progress.lessonsDone;
  return [
    for (final p in lv.parts)
      if (lv.lessonsInPart(p.num).isNotEmpty)
        (p, lv.lessonsInPart(p.num).where((l) => done.contains(l.id)).length, lv.lessonsInPart(p.num).length),
  ];
}

Verse? _firstVerse(Iterable<Lesson> lessons) {
  for (final l in lessons) {
    if (l.verse != null && l.verse!.text.isNotEmpty) return l.verse;
  }
  return null;
}

CertificateData certificateForPart(Level lv, LessonPart part) {
  final s = AppState.i;
  return CertificateData(
    name: s.active?.displayName ?? '',
    levelTitle: '${lv.short} · ${lv.title}',
    achievement: part.num == 0 ? part.title : 'Phần ${part.num}: ${part.title}',
    verse: _firstVerse(lv.lessonsInPart(part.num)),
    date: s.today,
    group: s.group,
  );
}

CertificateData certificateForLevel(Level lv) {
  final s = AppState.i;
  return CertificateData(
    name: s.active?.displayName ?? '',
    levelTitle: '${lv.short} · ${lv.title}',
    achievement: 'Toàn bộ chương trình ${lv.short}',
    verse: _firstVerse(lv.lessons.reversed),
    date: s.today,
    group: s.group,
  );
}

/// Dựng PDF trên máy (gói `pdf`) với phông UTM God's Word có dấu tiếng Việt.
/// Phông chữ trong PDF không có vài ký tự (·, —, –, …) — đổi sang ký tự tương đương.
String pdfSafe(String s) => s
    .replaceAll('·', '-')
    .replaceAll('—', '-')
    .replaceAll('–', '-')
    .replaceAll('…', '...')
    .replaceAll('\u00A0', ' ');

Future<Uint8List> buildCertificatePdf(CertificateData d, [PdfPageFormat format = PdfPageFormat.a4]) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/UTMGodsWordR.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/UTMGodsWordBold.ttf'));
  final italic = pw.Font.ttf(await rootBundle.load('assets/fonts/UTMGodsWordRItalic.ttf'));
  const gold = PdfColor.fromInt(0xFFB8860B);
  const ink = PdfColor.fromInt(0xFF2B2440);
  const grape = PdfColor.fromInt(0xFF5B3E96);
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold, italic: italic),
    title: d.heading,
    author: 'Học Giáo Lý',
  );
  pw.Widget signature(String label) => pw.Column(children: [
        pw.SizedBox(height: 46),
        pw.Container(width: 150, height: .8, color: ink),
        pw.SizedBox(height: 4),
        pw.Text(pdfSafe(label), style: const pw.TextStyle(fontSize: 12, color: ink)),
      ]);
  doc.addPage(pw.Page(
    pageFormat: format,
    margin: const pw.EdgeInsets.all(28),
    build: (ctx) => pw.Container(
      decoration: pw.BoxDecoration(border: pw.Border.all(color: gold, width: 4), borderRadius: pw.BorderRadius.circular(12)),
      padding: const pw.EdgeInsets.all(6),
      child: pw.Container(
        decoration: pw.BoxDecoration(border: pw.Border.all(color: gold, width: 1), borderRadius: pw.BorderRadius.circular(8)),
        padding: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 28),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
          pw.Stack(alignment: pw.Alignment.center, children: [
            pw.Container(width: 6, height: 40, color: gold),
            pw.Positioned(top: 10, child: pw.Container(width: 26, height: 6, color: gold)),
          ]),
          pw.SizedBox(height: 14),
          pw.Text(pdfSafe(d.heading), style: pw.TextStyle(font: bold, fontSize: 30, color: gold, letterSpacing: 2)),
          pw.Text('Học Giáo Lý', style: const pw.TextStyle(fontSize: 13, color: grape)),
          pw.Spacer(),
          pw.Text(pdfSafe(d.greeting), style: const pw.TextStyle(fontSize: 18, color: ink)),
          pw.SizedBox(height: 6),
          pw.Text(d.name.isEmpty ? '......................................' : pdfSafe(d.name),
              textAlign: pw.TextAlign.center, style: pw.TextStyle(font: bold, fontSize: 30, color: grape)),
          pw.SizedBox(height: 10),
          pw.Text('đã học xong', style: const pw.TextStyle(fontSize: 16, color: ink)),
          pw.SizedBox(height: 6),
          pw.Text(pdfSafe(d.achievement), textAlign: pw.TextAlign.center, style: pw.TextStyle(font: bold, fontSize: 22, color: ink)),
          pw.Text(pdfSafe(d.levelTitle), textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 13, color: ink)),
          pw.Spacer(),
          if (d.verse != null) ...[
            pw.Text('“${pdfSafe(d.verse!.text)}”',
                textAlign: pw.TextAlign.center, style: pw.TextStyle(font: italic, fontSize: 16, color: ink, lineSpacing: 3)),
            pw.SizedBox(height: 4),
            pw.Text(pdfSafe(d.verse!.ref), style: pw.TextStyle(font: bold, fontSize: 13, color: gold)),
          ],
          pw.Spacer(),
          pw.Text(pdfSafe(d.dateText), style: const pw.TextStyle(fontSize: 13, color: ink)),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceAround, children: [
            signature('Giáo lý viên'),
            signature('Bố mẹ'),
          ]),
          pw.SizedBox(height: 16),
          pw.Text(pdfSafe(CertificateData.footnote), style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        ]),
      ),
    ),
  ));
  return doc.save();
}

/// Danh sách chứng nhận nhỏ theo từng phần của cấp.
class CertificatesScreen extends StatelessWidget {
  const CertificatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final lv = s.level;
        final title = g == AgeGroup.monDe ? 'Thư chúc mừng' : 'Chứng nhận nhỏ';
        if (lv == null || lv.lessons.isEmpty) {
          return AppPage(title: title, children: const [SizedBox(height: 16), ContentPending('Bài học của cấp này', emoji: '📜')]);
        }
        final parts = partProgress(lv);
        final allDone = lv.lessons.every((l) => s.progress.lessonsDone.contains(l.id));
        final intro = g == AgeGroup.monDe
            ? 'Hoàn thành một phần của chương trình, bạn nhận một thư chúc mừng trang nhã — in hoặc lưu PDF.'
            : 'Học xong một phần, ${g.you} nhận một chứng nhận nhỏ để mừng. In ra rồi nhờ giáo lý viên hoặc bố mẹ ký tên nhé!';
        return AppPage(title: title, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(intro, style: Theme.of(context).textTheme.bodyLarge)),
            if (g.readAloudEverywhere) ...[const SizedBox(width: 8), SpeakButton(intro)],
          ]),
          const SizedBox(height: 12),
          ...staggered([
            for (final (part, done, total) in parts)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PartCard(
                  key: Key('cert-part-${part.num}'),
                  title: part.num == 0 ? part.title : 'Phần ${part.num}: ${part.title}',
                  done: done,
                  total: total,
                  onOpen: () => pushPage(context, CertificatePreviewScreen(data: certificateForPart(lv, part))),
                ),
              ),
            _PartCard(
              key: const Key('cert-level'),
              title: 'Hoàn thành ${lv.short}',
              done: lv.lessons.where((l) => s.progress.lessonsDone.contains(l.id)).length,
              total: lv.lessons.length,
              special: true,
              onOpen: allDone ? () => pushPage(context, CertificatePreviewScreen(data: certificateForLevel(lv))) : null,
            ),
          ]),
        ]);
      },
    );
  }
}

class _PartCard extends StatelessWidget {
  final String title;
  final int done;
  final int total;
  final bool special;
  final VoidCallback? onOpen;
  const _PartCard({super.key, required this.title, required this.done, required this.total, this.special = false, this.onOpen});
  @override
  Widget build(BuildContext context) {
    final complete = total > 0 && done >= total;
    final c = special ? AppColors.grape : AppColors.gold;
    return TapCard(
      emoji: complete ? (special ? '🎓' : '📜') : '🔒',
      title: title,
      subtitle: complete ? 'Đã hoàn thành — chạm để xem chứng nhận' : 'Đã học $done/$total bài · còn ${total - done} bài nữa',
      color: c,
      onTap: complete ? onOpen : null,
      trailing: complete
          ? null
          : ProgressRing(value: total == 0 ? 0 : done / total, size: 44, stroke: 5, color: c),
    );
  }
}

/// Xem trước chứng nhận trong app + In / Chia sẻ PDF (chia sẻ qua cổng phụ huynh #108).
class CertificatePreviewScreen extends StatefulWidget {
  final CertificateData data;
  const CertificatePreviewScreen({super.key, required this.data});
  @override
  State<CertificatePreviewScreen> createState() => _CertificatePreviewScreenState();
}

class _CertificatePreviewScreenState extends State<CertificatePreviewScreen> {
  bool _busy = false;

  Future<void> _print() async {
    setState(() => _busy = true);
    try {
      await Printing.layoutPdf(onLayout: (f) => buildCertificatePdf(widget.data, f), name: widget.data.fileName);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Máy chưa in được. Hãy thử "Chia sẻ PDF".')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    if (!await askParentPin(context, reason: 'Chia sẻ chứng nhận')) return;
    setState(() => _busy = true);
    try {
      final bytes = await buildCertificatePdf(widget.data);
      await Printing.sharePdf(bytes: bytes, filename: widget.data.fileName);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chưa chia sẻ được, mình thử lại sau nhé.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final off = motionOff(context);
    return AppPage(
      title: 'Xem trước',
      bottom: Column(mainAxisSize: MainAxisSize.min, children: [
        BigButton('In chứng nhận', key: const Key('cert-print'), emoji: '🖨️', onPressed: _busy ? null : _print),
        const SizedBox(height: 8),
        BigButton('Chia sẻ PDF', key: const Key('cert-share'), emoji: '📤', outlined: true, onPressed: _busy ? null : _share),
      ]),
      children: [
        Stack(clipBehavior: Clip.none, children: [
          CertificateView(data: d)
              .animate()
              .fadeIn(duration: off ? 1.ms : 400.ms)
              .scaleXY(begin: off ? 1 : .85, curve: Curves.easeOutBack, duration: 600.ms),
          if (!off) ...[
            const Positioned(left: -4, top: -6, child: Twinkle(size: 22)),
            const Positioned(right: -4, top: 40, child: Twinkle(size: 18)),
            const Positioned(left: 20, bottom: -8, child: Twinkle(size: 16)),
            const Positioned.fill(child: ConfettiBurst(count: 40, emojis: ['✨', '🌟'])),
          ],
        ]),
        const SizedBox(height: 12),
        Text('In ra rồi nhờ giáo lý viên hoặc bố mẹ ký tên vào chỗ trống.', style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

/// Bản xem trước bằng widget — giống bố cục PDF (A4 dọc). Vẽ trên "tờ giấy" cỡ cố định rồi co giãn
/// theo bề ngang màn hình, nên không bao giờ tràn.
class CertificateView extends StatelessWidget {
  final CertificateData data;
  const CertificateView({super.key, required this.data});
  @override
  Widget build(BuildContext context) {
    const ink = AppColors.ink;
    const goldDark = Color(0xFFB8860B);
    const pageW = 320.0, pageH = 452.0;
    return AspectRatio(
      aspectRatio: pageW / pageH,
      child: FittedBox(
        fit: BoxFit.contain,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
          child: Container(
            width: pageW,
            height: pageH,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFCF3),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .15), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: CustomPaint(
              painter: _FramePainter(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 18),
                child: Column(children: [
                  const Text('✝', style: TextStyle(fontSize: 24, color: goldDark)),
                  Text(data.heading,
                      maxLines: 1,
                      style: const TextStyle(
                          fontFamily: scriptureFont, fontSize: 21, fontWeight: FontWeight.w700, color: goldDark, letterSpacing: 1.2)),
                  const Text('Học Giáo Lý', style: TextStyle(fontSize: 11, color: AppColors.grape)),
                  const Spacer(),
                  Text(data.greeting, style: const TextStyle(fontSize: 13, color: ink)),
                  Text(data.name.isEmpty ? '……………………' : data.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: scriptureFont, fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.grape)),
                  const SizedBox(height: 4),
                  const Text('đã học xong', style: TextStyle(fontSize: 12, color: ink)),
                  Text(data.achievement,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ink)),
                  Text(data.levelTitle,
                      textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: ink)),
                  const Spacer(),
                  if (data.verse != null) ...[
                    Flexible(
                      flex: 3,
                      child: Text('“${data.verse!.text}”',
                          textAlign: TextAlign.center,
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: scriptureFont, fontStyle: FontStyle.italic, fontSize: 12.5, color: ink)),
                    ),
                    Text(data.verse!.ref, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: goldDark)),
                  ],
                  const Spacer(),
                  Text(data.dateText, style: const TextStyle(fontSize: 10.5, color: ink)),
                  const SizedBox(height: 18),
                  const Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _SignLine('Giáo lý viên'),
                    _SignLine('Bố mẹ'),
                  ]),
                  const SizedBox(height: 8),
                  const Text(CertificateData.footnote,
                      textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 7.5, color: Colors.black54)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignLine extends StatelessWidget {
  final String label;
  const _SignLine(this.label);
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 90, height: 1, color: AppColors.ink),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.ink)),
      ]);
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    const gold = Color(0xFFD9A43A);
    final outer = RRect.fromRectAndRadius((Offset.zero & s).deflate(8), const Radius.circular(10));
    canvas.drawRRect(outer, Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    canvas.drawRRect(outer.deflate(5), Paint()
      ..color = gold.withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
    // Hoa văn ở bốn góc.
    final p = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final corner in [
      Offset(18, 18),
      Offset(s.width - 18, 18),
      Offset(18, s.height - 18),
      Offset(s.width - 18, s.height - 18),
    ]) {
      final dx = corner.dx < s.width / 2 ? 1.0 : -1.0, dy = corner.dy < s.height / 2 ? 1.0 : -1.0;
      final path = Path()
        ..moveTo(corner.dx, corner.dy + dy * 26)
        ..quadraticBezierTo(corner.dx, corner.dy, corner.dx + dx * 26, corner.dy)
        ..moveTo(corner.dx + dx * 6, corner.dy + dy * 16)
        ..quadraticBezierTo(corner.dx + dx * 6, corner.dy + dy * 6, corner.dx + dx * 16, corner.dy + dy * 6);
      canvas.drawPath(path, p);
      canvas.drawCircle(corner + Offset(dx * 10, dy * 10), 2.2, Paint()..color = gold);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => false;
}
