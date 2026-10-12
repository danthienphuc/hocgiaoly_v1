import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/models.dart';
import '../common/explore_common.dart';

/// Toạ độ (0..1, tỉ lệ khung 3:4) của từng đồ vật trong hình nhà thờ vẽ bằng code.
/// Điểm nóng trong explore.json được "neo" vào đây theo id/tên; không khớp thì dùng x,y của nội dung.
const churchAnchors = <String, Offset>{
  'crucifix': Offset(.5, .12),
  'bell': Offset(.9, .06),
  'window': Offset(.1, .2),
  'lamp': Offset(.64, .21),
  'mary': Offset(.31, .29),
  'tabernacle': Offset(.5, .31),
  'joseph': Offset(.82, .32),
  'paschal': Offset(.17, .38),
  'stations': Offset(.055, .43),
  'ambo': Offset(.3, .43),
  'chair': Offset(.705, .42),
  'altar': Offset(.5, .455),
  'sanctuary': Offset(.62, .515),
  'choir': Offset(.1, .56),
  'confessional': Offset(.89, .57),
  'pews': Offset(.27, .65),
  'aisle': Offset(.5, .74),
  'font': Offset(.15, .87),
  'holywater': Offset(.85, .9),
  'door': Offset(.5, .94),
};

/// Từ khoá (đã bỏ dấu) → điểm neo. Thứ tự quan trọng: cụm dài/đặc thù trước.
const _anchorKeywords = <(String, List<String>)>[
  ('lamp', ['den chau', 'den tham', 'sanctuary lamp', 'lamp']),
  ('tabernacle', ['nha tam', 'tabernacle', 'nha chau']),
  ('stations', ['dang thanh gia', 'station', '14 chang']),
  ('paschal', ['nen phuc sinh', 'paschal']),
  ('holywater', ['nuoc thanh', 'holy water', 'holywater', 'binh nuoc']),
  ('font', ['rua toi', 'gieng', 'baptis', 'font']),
  ('confessional', ['giai toi', 'hoa giai', 'confess']),
  ('chair', ['ao le', 'vestment', 'chu te', 'ghe linh muc', 'ghe chu']),
  ('joseph', ['giuse', 'giu se', 'joseph']),
  ('crucifix', ['thanh gia', 'crucifix', 'cross']),
  ('altar', ['ban tho', 'altar']),
  ('ambo', ['giang dai', 'ambo', 'lectern', 'sach loi chua', 'bon doc']),
  ('mary', ['duc me', 'mary', 'maria', 'tuong']),
  ('sanctuary', ['cung thanh', 'sanctuary', 'bac thang']),
  ('choir', ['ca doan', 'choir', 'organ', 'dan organ']),
  ('bell', ['thap chuong', 'chuong', 'bell']),
  ('door', ['cua chinh', 'cua vao', 'loi vao', 'door']),
  ('pews', ['hang ghe', 'ghe ngoi', 'ghe quy', 'pew', 'ghe']),
  ('aisle', ['loi di', 'aisle', 'loi chinh']),
  ('window', ['cua so', 'kinh mau', 'window']),
];

String? churchAnchorKey(ChurchSpot s) {
  final hay = ' ${foldVi(s.id)} ${foldVi(s.name)} ';
  for (final (key, words) in _anchorKeywords) {
    for (final w in words) {
      if (hay.contains(' $w')) return key; // khớp từ đầu một chữ (tránh "nghe" ≈ "ghe")
    }
  }
  return null;
}

/// Vị trí hiển thị cuối cùng của các điểm nóng (tránh trùng nhau).
Map<String, Offset> layoutChurchSpots(List<ChurchSpot> spots) {
  final out = <String, Offset>{};
  final used = <Offset>[];
  for (final s in spots) {
    final key = churchAnchorKey(s);
    var p = key != null ? churchAnchors[key]! : Offset(s.x.clamp(.05, .95), s.y.clamp(.05, .95));
    var tries = 0;
    while (used.any((u) => (u - p).distance < .07) && tries < 6) {
      p = Offset((p.dx + .07).clamp(.05, .95), (p.dy + (tries.isEven ? .04 : -.04)).clamp(.05, .95));
      tries++;
    }
    used.add(p);
    out[s.id] = p;
  }
  return out;
}

/// Nội thất nhà thờ phối cảnh một điểm tụ: tường cung thánh, thánh giá, nhà tạm, đèn chầu,
/// bàn thờ (khăn theo màu áo lễ), giảng đài, ghế chủ tế, tượng Đức Mẹ, hàng ghế, lối đi,
/// tòa giải tội, giếng rửa tội, bình nước thánh, cửa kính màu. [t] (0..1) cho ánh nến lung linh.
class ChurchPainter extends CustomPainter {
  final double t;
  final Color litColor;
  final bool dark;
  ChurchPainter({required this.t, required this.litColor, this.dark = false});

  late double _w, _h;
  Offset _p(double x, double y) => Offset(x * _w, y * _h);
  Rect _r(double l, double t, double r, double b) => Rect.fromLTRB(l * _w, t * _h, r * _w, b * _h);
  Path _poly(List<List<double>> pts) {
    final p = Path()..moveTo(pts[0][0] * _w, pts[0][1] * _h);
    for (final q in pts.skip(1)) {
      p.lineTo(q[0] * _w, q[1] * _h);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    _w = size.width;
    _h = size.height;
    final flick = (sin(t * 2 * pi * 5) + sin(t * 2 * pi * 13) * .5) * .5;

    // Trần + tường hậu.
    final wallTop = dark ? const Color(0xFF3A3352) : const Color(0xFFF3E6D3);
    final wallBot = dark ? const Color(0xFF2B2640) : const Color(0xFFE8D5BC);
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [wallTop, wallBot])
              .createShader(Offset.zero & size));

    // Tường hai bên (phối cảnh).
    final side = dark ? const Color(0xFF2F2945) : const Color(0xFFDCC6A8);
    canvas.drawPath(
        _poly([
          [0, 0],
          [.26, .04],
          [.26, .42],
          [0, .7]
        ]),
        Paint()..color = side);
    canvas.drawPath(
        _poly([
          [1, 0],
          [.74, .04],
          [.74, .42],
          [1, .7]
        ]),
        Paint()..color = side);
    // Vòm trần.
    final vault = Path()
      ..moveTo(0, 0)
      ..lineTo(_w, 0)
      ..lineTo(.74 * _w, .04 * _h)
      ..quadraticBezierTo(.5 * _w, -.02 * _h, .26 * _w, .04 * _h)
      ..close();
    canvas.drawPath(vault, Paint()..color = dark ? const Color(0xFF241F36) : const Color(0xFFCDB592));

    // Sàn.
    final floor = _poly([
      [.26, .42],
      [.74, .42],
      [1, .7],
      [1, 1],
      [0, 1],
      [0, .7]
    ]);
    canvas.drawPath(
        floor,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors:
                dark ? [const Color(0xFF4A3F5C), const Color(0xFF2E2840)] : [const Color(0xFFD9B98F), const Color(0xFFC49A6C)],
          ).createShader(_r(0, .42, 1, 1)));
    // Đường gạch hội tụ.
    final tile = Paint()
      ..color = Colors.black.withValues(alpha: .06)
      ..strokeWidth = 1;
    for (var i = 0; i <= 10; i++) {
      final bx = i / 10;
      final tx = .26 + (.48 * i / 10);
      canvas.drawLine(_p(tx, .42), _p(bx, 1), tile);
    }
    for (final y in [.5, .6, .72, .86]) {
      canvas.drawLine(_p(0, y), _p(1, y), tile);
    }

    // Cửa sổ kính màu (tường trái & phải), có tia sáng.
    _window(
        canvas,
        [
          [.06, .1],
          [.16, .12],
          [.16, .3],
          [.06, .33]
        ],
        0);
    _window(
        canvas,
        [
          [.95, .1],
          [.86, .12],
          [.86, .24],
          [.95, .26]
        ],
        1);
    final beamA = .08 + .05 * (sin(t * 2 * pi) + 1) / 2;
    canvas.drawPath(
        _poly([
          [.16, .14],
          [.16, .29],
          [.42, .66],
          [.34, .7]
        ]),
        Paint()
          ..shader = LinearGradient(colors: [const Color(0xFFFFE9A8).withValues(alpha: beamA), const Color(0x00FFE9A8)])
              .createShader(_r(.16, .14, .42, .7)));

    // Các chặng Đàng Thánh Giá trên tường trái.
    for (var i = 0; i < 3; i++) {
      final x = .03 + i * .065;
      final y = .38 + i * .02;
      final r = _r(x, y, x + .04, y + .045);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(2)), Paint()..color = const Color(0xFF8A6A4A));
      canvas.drawLine(
          Offset(r.center.dx, r.top + r.height * .2),
          Offset(r.center.dx, r.bottom - r.height * .15),
          Paint()
            ..color = const Color(0xFFF6E7C8)
            ..strokeWidth = 1.4);
      canvas.drawLine(
          Offset(r.left + r.width * .3, r.top + r.height * .38),
          Offset(r.right - r.width * .3, r.top + r.height * .38),
          Paint()
            ..color = const Color(0xFFF6E7C8)
            ..strokeWidth = 1.4);
    }

    // Hốc cung thánh (vòm sáng) trên tường hậu.
    final apse = Path()
      ..moveTo(.38 * _w, .4 * _h)
      ..lineTo(.38 * _w, .14 * _h)
      ..arcToPoint(_p(.62, .14), radius: Radius.circular(.12 * _w))
      ..lineTo(.62 * _w, .4 * _h)
      ..close();
    canvas.drawPath(
        apse,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, -.4),
            radius: .9,
            colors: [const Color(0xFFFFF4CF), dark ? const Color(0xFF6B5A3A) : const Color(0xFFF0D59B)],
          ).createShader(_r(.38, .02, .62, .4)));
    // Hào quang sau thánh giá.
    final halo = _p(.5, .12);
    canvas.drawCircle(
        halo,
        .1 * _w * (1 + flick * .03),
        Paint()
          ..shader = RadialGradient(colors: [const Color(0xFFFFE27A).withValues(alpha: .65), const Color(0x00FFE27A)])
              .createShader(Rect.fromCircle(center: halo, radius: .1 * _w)));
    // Thánh giá.
    final wood = Paint()..color = const Color(0xFF7A4E2D);
    canvas.drawRRect(RRect.fromRectAndRadius(_r(.49, .045, .51, .2), const Radius.circular(2)), wood);
    canvas.drawRRect(RRect.fromRectAndRadius(_r(.45, .085, .55, .1), const Radius.circular(2)), wood);
    canvas.drawCircle(_p(.5, .102), .008 * _w, Paint()..color = const Color(0xFFF2D7B5));

    // Đèn treo trần.
    for (final x in [.3, .72]) {
      canvas.drawLine(
          _p(x, 0),
          _p(x, .07),
          Paint()
            ..color = const Color(0xFF8A6A4A)
            ..strokeWidth = 1);
      final c = _p(x, .08);
      canvas.drawCircle(
          c,
          .035 * _w,
          Paint()
            ..shader = RadialGradient(colors: [const Color(0xFFFFF1B8).withValues(alpha: .8), const Color(0x00FFF1B8)])
                .createShader(Rect.fromCircle(center: c, radius: .035 * _w)));
      canvas.drawCircle(c, .01 * _w, Paint()..color = const Color(0xFFFFE9A0));
    }

    // Tượng Đức Mẹ (bên trái hốc cung thánh).
    _statue(canvas, _p(.31, .335), const Color(0xFF5B8FD6), Colors.white); // Đức Mẹ
    _statue(canvas, _p(.82, .36), const Color(0xFF8A6A4A), const Color(0xFFE9DCC4)); // Thánh Giu-se
    _bell(canvas);
    _organ(canvas);

    // Cung thánh (bục cao + bậc thang).
    canvas.drawPath(
        _poly([
          [.24, .4],
          [.76, .4],
          [.82, .5],
          [.18, .5]
        ]),
        Paint()..color = dark ? const Color(0xFF5B4E70) : const Color(0xFFEAD9BE));
    final step = Paint()
      ..color = Colors.black.withValues(alpha: .1)
      ..strokeWidth = 1.5;
    canvas.drawLine(_p(.205, .465), _p(.795, .465), step);
    canvas.drawLine(_p(.18, .5), _p(.82, .5), step);

    // Nhà tạm (vàng) + đèn chầu (đỏ, lung linh).
    final tab = _r(.465, .285, .535, .345);
    canvas.drawRect(_r(.44, .345, .56, .36), Paint()..color = const Color(0xFFBFA27A));
    canvas.drawRRect(RRect.fromRectAndRadius(tab, const Radius.circular(3)),
        Paint()..shader = const LinearGradient(colors: [Color(0xFFF6D365), Color(0xFFD9A62E)]).createShader(tab));
    canvas.drawArc(Rect.fromCenter(center: _p(.5, .287), width: .07 * _w, height: .04 * _h), pi, pi, true,
        Paint()..color = const Color(0xFFE9B949));
    canvas.drawLine(
        _p(.5, .3),
        _p(.5, .335),
        Paint()
          ..color = const Color(0xFF9C6F12)
          ..strokeWidth = 1.2);
    canvas.drawLine(
        _p(.5, .253),
        _p(.5, .272),
        Paint()
          ..color = const Color(0xFFD9A62E)
          ..strokeWidth = 1.6);
    canvas.drawLine(
        _p(.49, .26),
        _p(.51, .26),
        Paint()
          ..color = const Color(0xFFD9A62E)
          ..strokeWidth = 1.6);
    // Đèn chầu treo.
    canvas.drawLine(
        _p(.64, .04),
        _p(.64, .195),
        Paint()
          ..color = const Color(0xFF8A6A4A)
          ..strokeWidth = 1);
    final lamp = _p(.64, .21);
    canvas.drawCircle(
        lamp,
        .045 * _w * (1 + flick * .12),
        Paint()
          ..shader = RadialGradient(colors: [const Color(0xFFFF5A4E).withValues(alpha: .55), const Color(0x00FF5A4E)])
              .createShader(Rect.fromCircle(center: lamp, radius: .045 * _w)));
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: lamp, width: .025 * _w, height: .03 * _h), const Radius.circular(3)),
        Paint()..color = const Color(0xFFD64545));
    canvas.drawCircle(lamp - Offset(0, .006 * _h), .005 * _w * (1 + flick * .3), Paint()..color = const Color(0xFFFFE27A));

    // Nến Phục Sinh.
    final pc = _r(.16, .33, .18, .43);
    canvas.drawRect(pc, Paint()..color = const Color(0xFFFFFBF0));
    canvas.drawLine(
        Offset(pc.center.dx, pc.top + 6),
        Offset(pc.center.dx, pc.top + 16),
        Paint()
          ..color = const Color(0xFFD64545)
          ..strokeWidth = 1.2);
    _flame(canvas, Offset(pc.center.dx, pc.top), .012 * _w, flick);

    // Giảng đài.
    canvas.drawPath(
        _poly([
          [.27, .4],
          [.33, .4],
          [.32, .47],
          [.28, .47]
        ]),
        Paint()..color = const Color(0xFF9A6B44));
    canvas.drawPath(
        _poly([
          [.255, .385],
          [.345, .385],
          [.335, .405],
          [.265, .405]
        ]),
        Paint()..color = const Color(0xFF7A4E2D));
    canvas.drawRect(_r(.275, .375, .325, .39), Paint()..color = const Color(0xFFD64545));

    // Ghế chủ tế + áo lễ màu theo ngày.
    canvas.drawRRect(
        RRect.fromRectAndRadius(_r(.68, .36, .73, .45), const Radius.circular(4)), Paint()..color = const Color(0xFF8A5A36));
    final vest = Path()
      ..moveTo(.705 * _w, .375 * _h)
      ..quadraticBezierTo(.735 * _w, .4 * _h, .728 * _w, .44 * _h)
      ..lineTo(.682 * _w, .44 * _h)
      ..quadraticBezierTo(.675 * _w, .4 * _h, .705 * _w, .375 * _h)
      ..close();
    canvas.drawPath(vest, Paint()..color = litColor);
    canvas.drawLine(
        _p(.705, .385),
        _p(.705, .44),
        Paint()
          ..color = const Color(0xFFE9B949)
          ..strokeWidth = 1.6);

    // Bàn thờ: mặt khăn trắng + diềm trước theo màu áo lễ + 2 cây nến.
    canvas.drawRect(_r(.37, .395, .63, .415), Paint()..color = Colors.white);
    final front = _r(.39, .415, .61, .49);
    canvas.drawRect(front, Paint()..color = dark ? const Color(0xFFCFC3B0) : const Color(0xFFF6EFE3));
    canvas.drawRect(_r(.43, .415, .57, .49), Paint()..color = litColor.withValues(alpha: .9));
    canvas.drawLine(
        _p(.5, .43),
        _p(.5, .475),
        Paint()
          ..color = const Color(0xFFFFE9A0)
          ..strokeWidth = 2);
    canvas.drawLine(
        _p(.485, .445),
        _p(.515, .445),
        Paint()
          ..color = const Color(0xFFFFE9A0)
          ..strokeWidth = 2);
    for (final x in [.4, .6]) {
      canvas.drawRect(_r(x - .007, .36, x + .007, .395), Paint()..color = const Color(0xFFFFFBF0));
      _flame(canvas, _p(x, .36), .01 * _w, flick + x);
    }

    // Lối đi giữa (thảm đỏ).
    canvas.drawPath(
        _poly([
          [.46, .5],
          [.54, .5],
          [.62, 1],
          [.38, 1]
        ]),
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFB8474B), Color(0xFF9E2F3A)]).createShader(_r(.38, .5, .62, 1)));

    // Hàng ghế hai bên, gần thì to hơn.
    for (final y in [.54, .61, .69, .78]) {
      final k = (y - .5) / .5; // 0..1 theo độ gần
      final aisleL = .46 - k * .08 - .02;
      final aisleR = .54 + k * .08 + .02;
      final wallL = y < .7 ? .26 - (y - .42) / .28 * .26 + .05 : .05;
      final wallR = 1 - wallL;
      final seatH = .018 + k * .02;
      final backH = .025 + k * .03;
      for (final (l, r) in [(wallL, aisleL), (aisleR, wallR)]) {
        canvas.drawRRect(RRect.fromRectAndRadius(_r(l, y - backH, r, y - backH + seatH * .7), const Radius.circular(3)),
            Paint()..color = const Color(0xFF7A4E2D));
        canvas.drawRRect(RRect.fromRectAndRadius(_r(l, y - seatH * .3, r, y + seatH * .6), const Radius.circular(3)),
            Paint()..color = const Color(0xFF9A6B44));
      }
    }

    // Tòa giải tội (tường phải).
    final conf = _poly([
      [.82, .45],
      [.96, .4],
      [.96, .7],
      [.82, .68]
    ]);
    canvas.drawPath(conf, Paint()..color = const Color(0xFF8A5A36));
    canvas.drawPath(
        _poly([
          [.84, .5],
          [.885, .485],
          [.885, .67],
          [.84, .675]
        ]),
        Paint()..color = const Color(0xFF7B5EA7));
    canvas.drawPath(
        _poly([
          [.9, .48],
          [.945, .465],
          [.945, .68],
          [.9, .675]
        ]),
        Paint()..color = const Color(0xFF6A4B2E));
    canvas.drawLine(
        _p(.89, .41),
        _p(.89, .45),
        Paint()
          ..color = const Color(0xFFE9B949)
          ..strokeWidth = 2);
    canvas.drawLine(
        _p(.875, .425),
        _p(.905, .422),
        Paint()
          ..color = const Color(0xFFE9B949)
          ..strokeWidth = 2);

    // Giếng rửa tội (góc trái gần cửa) — mặt nước gợn sóng.
    final fc = _p(.15, .87);
    canvas.drawRect(Rect.fromCenter(center: fc + Offset(0, .045 * _h), width: .05 * _w, height: .07 * _h),
        Paint()..color = const Color(0xFFBFB2A0));
    canvas.drawOval(Rect.fromCenter(center: fc + Offset(0, .08 * _h), width: .12 * _w, height: .025 * _h),
        Paint()..color = const Color(0xFFA89A86));
    final bowl = Rect.fromCenter(center: fc, width: .2 * _w, height: .06 * _h);
    canvas.drawOval(bowl.inflate(4), Paint()..color = const Color(0xFFD8CCBA));
    canvas.drawOval(bowl, Paint()..color = const Color(0xFF5AA9E6));
    final ripple = (t * 2) % 1;
    canvas.drawOval(
        Rect.fromCenter(center: fc, width: bowl.width * ripple, height: bowl.height * ripple),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withValues(alpha: (1 - ripple) * .8));

    // Bình nước thánh (góc phải gần cửa).
    final hw = _p(.85, .91);
    canvas.drawRect(Rect.fromCenter(center: hw + Offset(0, .04 * _h), width: .03 * _w, height: .07 * _h),
        Paint()..color = const Color(0xFFBFB2A0));
    canvas.drawArc(
        Rect.fromCenter(center: hw, width: .11 * _w, height: .06 * _h), 0, pi, true, Paint()..color = const Color(0xFFD8CCBA));
    canvas.drawOval(Rect.fromCenter(center: hw, width: .1 * _w, height: .022 * _h), Paint()..color = const Color(0xFF8FD3FF));
  }

  /// Chuông (gợi tháp chuông) đung đưa trên cao.
  void _bell(Canvas canvas) {
    final top = _p(.9, 0);
    final c = _p(.9, .06);
    canvas.drawLine(
        top,
        c - Offset(0, .02 * _h),
        Paint()
          ..color = const Color(0xFF8A6A4A)
          ..strokeWidth = 1.2);
    canvas.save();
    canvas.translate(c.dx, c.dy - .02 * _h);
    canvas.rotate(sin(t * 2 * pi * 2) * .18);
    final r = .03 * _w;
    final bell = Path()
      ..moveTo(-r * .55, 0)
      ..quadraticBezierTo(-r * .7, r * 1.2, -r, r * 1.5)
      ..lineTo(r, r * 1.5)
      ..quadraticBezierTo(r * .7, r * 1.2, r * .55, 0)
      ..quadraticBezierTo(0, -r * .35, -r * .55, 0)
      ..close();
    canvas.drawPath(bell, Paint()..color = const Color(0xFFE9B949));
    canvas.drawCircle(Offset(0, r * 1.6), r * .22, Paint()..color = const Color(0xFFB8862B));
    canvas.restore();
  }

  /// Đàn của ca đoàn (bên trái, gần tường).
  void _organ(Canvas canvas) {
    final box = _r(.04, .53, .16, .6);
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(3)), Paint()..color = const Color(0xFF6A4B2E));
    final pipe = Paint()..color = const Color(0xFFD9C08A);
    for (var i = 0; i < 5; i++) {
      final x = .05 + i * .022;
      final hgt = .04 + (i == 2 ? .025 : (i.isOdd ? .015 : 0));
      canvas.drawRRect(RRect.fromRectAndRadius(_r(x, .53 - hgt, x + .014, .53), const Radius.circular(2)), pipe);
    }
    canvas.drawRect(_r(.06, .56, .14, .575), Paint()..color = Colors.white.withValues(alpha: .85));
  }

  void _window(Canvas canvas, List<List<double>> pts, int seed) {
    final path = _poly(pts);
    canvas.drawPath(path, Paint()..color = const Color(0xFF5C4B3B));
    final b = path.getBounds().deflate(3);
    final colors = [
      const Color(0xFF5AA9E6),
      const Color(0xFFE76F8A),
      const Color(0xFFE9B949),
      const Color(0xFF59B36B),
      const Color(0xFF8E6CC4)
    ];
    canvas.save();
    canvas.clipPath(path);
    final cell = b.width / 2;
    var k = seed;
    for (var y = b.top; y < b.bottom; y += cell) {
      for (var x = b.left; x < b.right; x += cell) {
        final glow = .65 + .35 * sin(t * 2 * pi + k);
        canvas.drawRect(
            Rect.fromLTWH(x + 1, y + 1, cell - 2, cell - 2), Paint()..color = colors[k % colors.length].withValues(alpha: glow));
        k++;
      }
    }
    canvas.restore();
  }

  void _statue(Canvas canvas, Offset base, Color mantleColor, Color tunic) {
    final s = _w * .055;
    canvas.drawRect(Rect.fromCenter(center: base + Offset(0, s * .25), width: s * 1.1, height: s * .5),
        Paint()..color = const Color(0xFFCDB592));
    final mantle = Path()
      ..moveTo(base.dx, base.dy - s * 1.9)
      ..quadraticBezierTo(base.dx + s * .9, base.dy - s * .8, base.dx + s * .55, base.dy)
      ..lineTo(base.dx - s * .55, base.dy)
      ..quadraticBezierTo(base.dx - s * .9, base.dy - s * .8, base.dx, base.dy - s * 1.9)
      ..close();
    canvas.drawPath(mantle, Paint()..color = mantleColor);
    canvas.drawPath(
        Path()
          ..moveTo(base.dx, base.dy - s * 1.45)
          ..lineTo(base.dx + s * .25, base.dy)
          ..lineTo(base.dx - s * .25, base.dy)
          ..close(),
        Paint()..color = tunic);
    canvas.drawCircle(base - Offset(0, s * 1.75), s * .22, Paint()..color = const Color(0xFFF2D7B5));
    canvas.drawCircle(
        base - Offset(0, s * 1.8),
        s * .38,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFFE9B949));
  }

  void _flame(Canvas canvas, Offset base, double r, double flick) {
    final h = r * (2.6 + sin(flick * 7) * .3);
    final path = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(base.dx - r, base.dy - h * .45, base.dx, base.dy - h)
      ..quadraticBezierTo(base.dx + r, base.dy - h * .45, base.dx, base.dy)
      ..close();
    canvas.drawCircle(
        base - Offset(0, h * .5),
        r * 3,
        Paint()
          ..shader = RadialGradient(colors: [const Color(0xFFFFE08A).withValues(alpha: .5), const Color(0x00FFE08A)])
              .createShader(Rect.fromCircle(center: base - Offset(0, h * .5), radius: r * 3)));
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFA62B));
  }

  @override
  bool shouldRepaint(ChurchPainter old) => old.t != t || old.litColor != litColor || old.dark != dark;
}

/// Áo lễ (casula) nhỏ vẽ bằng code, đung đưa nhẹ — dùng cho chip "Màu áo lễ hôm nay".
class VestmentPainter extends CustomPainter {
  final Color color;
  final double sway;
  VestmentPainter(this.color, this.sway);
  @override
  void paint(Canvas canvas, Size s) {
    canvas.translate(s.width / 2, s.height * .1);
    canvas.rotate(sway * .08);
    final w = s.width, h = s.height;
    final path = Path()
      ..moveTo(-w * .12, 0)
      ..quadraticBezierTo(-w * .5, h * .1, -w * .46, h * .85)
      ..quadraticBezierTo(0, h * .95, w * .46, h * .85)
      ..quadraticBezierTo(w * .5, h * .1, w * .12, 0)
      ..quadraticBezierTo(0, h * .1, -w * .12, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.black.withValues(alpha: .15));
    final gold = Paint()
      ..color = const Color(0xFFFFE08A)
      ..strokeWidth = w * .07
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, h * .1), Offset(0, h * .82), gold);
    canvas.drawLine(Offset(-w * .17, h * .32), Offset(w * .17, h * .32), gold);
  }

  @override
  bool shouldRepaint(VestmentPainter old) => old.color != color || old.sway != sway;
}
