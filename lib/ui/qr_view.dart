import 'package:barcode/barcode.dart';
import 'package:flutter/material.dart';

/// Vẽ mã QR bằng gói `barcode` (không cần mạng, không cần ảnh). Có vùng trắng quanh mã để máy quét dễ đọc.
class QrView extends StatelessWidget {
  final String data;

  /// Cạnh của phần mã (chưa tính viền trắng).
  final double size;
  final String? label;
  final Color foreground;
  final Color background;
  final BarcodeQRCorrectionLevel level;

  /// Nhãn cho trình đọc màn hình (mặc định "Mã QR").
  final String? semanticLabel;
  const QrView({
    super.key,
    required this.data,
    this.size = 200,
    this.label,
    this.foreground = Colors.black,
    this.background = Colors.white,
    this.level = BarcodeQRCorrectionLevel.medium,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    List<BarcodeElement>? elements;
    try {
      elements = Barcode.qrCode(errorCorrectLevel: level).make(data, width: size, height: size).toList();
    } catch (_) {
      elements = null;
    }
    final pad = size * 0.08;
    final code = Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
      child: SizedBox.square(
        dimension: size,
        child: elements == null
            ? Center(child: Text('Mã quá dài để tạo QR', textAlign: TextAlign.center, style: TextStyle(color: foreground)))
            : CustomPaint(painter: _QrPainter(elements, foreground)),
      ),
    );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Semantics(
        label: semanticLabel ?? 'Mã QR',
        image: true,
        excludeSemantics: true,
        child: code,
      ),
      if (label != null) ...[
        const SizedBox(height: 8),
        SizedBox(
          width: size + pad * 2,
          child: Text(label!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleSmall),
        ),
      ],
    ]);
  }
}

class _QrPainter extends CustomPainter {
  final List<BarcodeElement> elements;
  final Color color;
  _QrPainter(this.elements, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    final path = Path();
    for (final e in elements) {
      if (e is BarcodeBar && e.black) path.addRect(Rect.fromLTWH(e.left, e.top, e.width, e.height));
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.elements.length != elements.length || old.color != color || !identical(old.elements, elements);
}
