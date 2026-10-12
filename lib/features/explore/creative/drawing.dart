import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/app_state.dart';
import '../../../core/content.dart';

/// Giới hạn để dữ liệu tranh (lưu trong SharedPreferences qua AppState.extra) không quá nặng.
const drawingsKey = 'drawings';
const maxDrawItems = 300;
const maxDrawPoints = 4000;
const maxDrawings = 16;

int _q(double v) => (v.clamp(0.0, 1.0) * 1000).round();
double _dq(dynamic v) => ((v as num?) ?? 0).toDouble() / 1000;

sealed class DrawItem {
  const DrawItem();
  Map<String, dynamic> toJson();
  static DrawItem? fromJson(Map m) {
    switch (m['k']) {
      case 's':
        final raw = (m['p'] as List? ?? const []).map((e) => (e as num).toDouble() / 1000).toList();
        final pts = <Offset>[for (var i = 0; i + 1 < raw.length; i += 2) Offset(raw[i], raw[i + 1])];
        return StrokeItem((m['c'] as num? ?? 0xFF000000).toInt(), _dq(m['w']), pts, eraser: m['e'] == true);
      case 't':
        return StampItem('${m['e'] ?? '⭐'}', Offset(_dq(m['x']), _dq(m['y'])), _dq(m['z']));
      case 'f':
        return FillItem((m['r'] as num? ?? 0).toInt(), (m['c'] as num? ?? 0xFFFFFFFF).toInt());
    }
    return null;
  }
}

/// Nét cọ (toạ độ chuẩn hoá 0..1 theo cạnh khung vẽ).
class StrokeItem extends DrawItem {
  final int color;
  final double width;
  final List<Offset> pts;
  final bool eraser;
  StrokeItem(this.color, this.width, this.pts, {this.eraser = false});
  @override
  Map<String, dynamic> toJson() => {
        'k': 's',
        'c': color,
        'w': _q(width),
        if (eraser) 'e': true,
        'p': [
          for (final p in pts) ...[_q(p.dx), _q(p.dy)]
        ],
      };
}

/// Con dấu emoji (✝️ ⭐ 🌸 🕊️…).
class StampItem extends DrawItem {
  final String emoji;
  final Offset at;
  final double size;
  const StampItem(this.emoji, this.at, this.size);
  @override
  Map<String, dynamic> toJson() => {'k': 't', 'e': emoji, 'x': _q(at.dx), 'y': _q(at.dy), 'z': _q(size)};
}

/// Tô một vùng của tranh mẫu.
class FillItem extends DrawItem {
  final int region;
  final int color;
  const FillItem(this.region, this.color);
  @override
  Map<String, dynamic> toJson() => {'k': 'f', 'r': region, 'c': color};
}

class Drawing {
  final String id;
  String date;
  String template;
  final List<DrawItem> items;
  Drawing({required this.id, required this.date, required this.template, List<DrawItem>? items}) : items = items ?? [];

  factory Drawing.blank(String template) => Drawing(
        id: 'd${DateTime.now().microsecondsSinceEpoch}',
        date: ymd(AppState.i.today),
        template: template,
      );

  int get pointCount => items.fold(0, (a, i) => a + (i is StrokeItem ? i.pts.length : 1));

  /// Màu cuối cùng của từng vùng (lần tô sau đè lần trước).
  Map<int, Color> regionColors() {
    final m = <int, Color>{};
    for (final i in items) {
      if (i is FillItem) m[i.region] = Color(i.color);
    }
    return m;
  }

  Map<String, dynamic> toJson() => {'id': id, 'd': date, 'tpl': template, 'it': items.map((i) => i.toJson()).toList()};

  static Drawing? fromJson(dynamic j) {
    if (j is! Map) return null;
    try {
      return Drawing(
        id: '${j['id']}',
        date: '${j['d'] ?? ''}',
        template: '${j['tpl'] ?? 'blank'}',
        items: (j['it'] as List? ?? const []).whereType<Map>().map(DrawItem.fromJson).nonNulls.toList(),
      );
    } catch (_) {
      return null;
    }
  }
}

/// [key]: kho tranh — mặc định thư viện tranh của con; nhật ký (#84) dùng kho riêng `journalDrawings` (nằm sau khoá 🔥).
List<Drawing> loadDrawings({String key = drawingsKey}) =>
    (AppState.i.extraGet<List>(key) ?? const []).map(Drawing.fromJson).nonNulls.toList();

/// Lưu (thêm mới hoặc cập nhật). Trả về true nếu là tranh mới.
bool saveDrawing(Drawing d, {String key = drawingsKey}) {
  final list = loadDrawings(key: key);
  final idx = list.indexWhere((x) => x.id == d.id);
  d.date = ymd(AppState.i.today);
  if (idx >= 0) {
    list[idx] = d;
  } else {
    list.insert(0, d);
  }
  if (list.length > maxDrawings) list.removeRange(maxDrawings, list.length);
  AppState.i.extraSet(key, list.map((x) => x.toJson()).toList());
  return idx < 0;
}

void deleteDrawing(String id, {String key = drawingsKey}) {
  final list = loadDrawings(key: key)..removeWhere((x) => x.id == id);
  AppState.i.extraSet(key, list.map((x) => x.toJson()).toList());
}

// ───────────────────────────── Tranh mẫu vẽ bằng code ─────────────────────────────

class ColoringTemplate {
  final String id;
  final String name;
  final String emoji;

  /// Các vùng tô được, theo thứ tự từ sau ra trước.
  final List<Path> Function(Size s) regions;

  /// Nét trang trí thêm (không tô được).
  final void Function(Canvas c, Size s, Paint p)? decor;
  const ColoringTemplate(this.id, this.name, this.emoji, this.regions, {this.decor});
}

Path _rect(Size s, double l, double t, double r, double b) => Path()
  ..addRRect(RRect.fromRectAndRadius(
      Rect.fromLTRB(l * s.width, t * s.height, r * s.width, b * s.height), Radius.circular(s.width * .012)));
Path _circle(Size s, double cx, double cy, double r) =>
    Path()..addOval(Rect.fromCircle(center: Offset(cx * s.width, cy * s.height), radius: r * s.width));
Path _poly(Size s, List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx * s.width, pts.first.dy * s.height);
  for (final q in pts.skip(1)) {
    p.lineTo(q.dx * s.width, q.dy * s.height);
  }
  return p..close();
}

Path _heart(Size s, double cx, double cy, double size) {
  final w = size * s.width, h = size * s.height;
  final x = cx * s.width, y = cy * s.height;
  return Path()
    ..moveTo(x, y + h * .38)
    ..cubicTo(x - w * .62, y - h * .02, x - w * .4, y - h * .62, x, y - h * .24)
    ..cubicTo(x + w * .4, y - h * .62, x + w * .62, y - h * .02, x, y + h * .38)
    ..close();
}

List<Path> _crossRegions(Size s) => [
      _circle(s, .5, .34, .3),
      Path()
        ..moveTo(0, .86 * s.height)
        ..quadraticBezierTo(.5 * s.width, .72 * s.height, s.width, .86 * s.height)
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close(),
      _rect(s, .43, .1, .57, .27),
      _rect(s, .2, .27, .43, .41),
      _rect(s, .43, .27, .57, .41),
      _rect(s, .57, .27, .8, .41),
      _rect(s, .43, .41, .57, .82),
    ];

List<Path> _starRegions(Size s) {
  Offset at(double r, double deg) => Offset(.5 + r * cos(deg * pi / 180), .53 + r * sin(deg * pi / 180));
  final outer = [for (var i = 0; i < 5; i++) at(.42, -90 + 72.0 * i)];
  final inner = [for (var i = 0; i < 5; i++) at(.17, -90 + 36 + 72.0 * i)];
  return [
    _circle(s, .5, .53, .47),
    _circle(s, .12, .12, .055),
    _circle(s, .88, .14, .045),
    _circle(s, .88, .9, .05),
    for (var i = 0; i < 5; i++) _poly(s, [inner[(i + 4) % 5], outer[i], inner[i]]),
    _poly(s, inner),
  ];
}

List<Path> _heartRegions(Size s) => [
      _circle(s, .5, .56, .45),
      Path()
        ..moveTo(.5 * s.width, .3 * s.height)
        ..quadraticBezierTo(.38 * s.width, .2 * s.height, .5 * s.width, .06 * s.height)
        ..quadraticBezierTo(.62 * s.width, .2 * s.height, .5 * s.width, .3 * s.height)
        ..close(),
      _heart(s, .5, .6, .74),
      _heart(s, .5, .58, .34),
    ];

List<Path> _chaliceRegions(Size s) => [
      _circle(s, .5, .2, .19),
      _circle(s, .5, .2, .105),
      Path()
        ..moveTo(.24 * s.width, .37 * s.height)
        ..lineTo(.76 * s.width, .37 * s.height)
        ..quadraticBezierTo(.74 * s.width, .63 * s.height, .5 * s.width, .65 * s.height)
        ..quadraticBezierTo(.26 * s.width, .63 * s.height, .24 * s.width, .37 * s.height)
        ..close(),
      _rect(s, .46, .64, .54, .84),
      Path()
        ..addOval(Rect.fromCenter(center: Offset(.5 * s.width, .72 * s.height), width: .16 * s.width, height: .07 * s.height)),
      _poly(s, const [Offset(.38, .83), Offset(.62, .83), Offset(.73, .93), Offset(.27, .93)]),
    ];

void _chaliceDecor(Canvas c, Size s, Paint p) {
  c.drawLine(Offset(.5 * s.width, .14 * s.height), Offset(.5 * s.width, .26 * s.height), p);
  c.drawLine(Offset(.44 * s.width, .19 * s.height), Offset(.56 * s.width, .19 * s.height), p);
  c.drawLine(Offset(.3 * s.width, .43 * s.height), Offset(.7 * s.width, .43 * s.height), p);
}

void _crossDecor(Canvas c, Size s, Paint p) {
  for (var i = 0; i < 8; i++) {
    final a = i * pi / 4;
    final o = Offset(.5 * s.width, .34 * s.height);
    c.drawLine(o + Offset(cos(a), sin(a)) * s.width * .33, o + Offset(cos(a), sin(a)) * s.width * .4, p);
  }
}

const blankTemplate = ColoringTemplate('blank', 'Vẽ tự do', '🎨', _noRegions);
List<Path> _noRegions(Size s) => const [];

const coloringTemplates = <ColoringTemplate>[
  ColoringTemplate('cross', 'Thánh giá', '✝️', _crossRegions, decor: _crossDecor),
  ColoringTemplate('star', 'Ngôi sao', '⭐', _starRegions),
  ColoringTemplate('heart', 'Trái tim', '❤️', _heartRegions),
  ColoringTemplate('chalice', 'Chén thánh', '🍞', _chaliceRegions, decor: _chaliceDecor),
];

ColoringTemplate templateById(String id) => coloringTemplates.firstWhere((t) => t.id == id, orElse: () => blankTemplate);

/// Vùng bị chạm (vùng trên cùng trước).
int? hitRegion(ColoringTemplate t, Size s, Offset p) {
  final rs = t.regions(s);
  for (var i = rs.length - 1; i >= 0; i--) {
    if (rs[i].contains(p)) return i;
  }
  return null;
}

// ───────────────────────────── Vẽ ─────────────────────────────

void paintStroke(Canvas canvas, Size size, StrokeItem s, {Color paper = Colors.white}) {
  if (s.pts.isEmpty) return;
  final paint = Paint()
    ..color = s.eraser ? paper : Color(s.color)
    ..strokeWidth = max(1.0, s.width * size.width)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Offset px(Offset o) => Offset(o.dx * size.width, o.dy * size.height);
  if (s.pts.length == 1) {
    canvas.drawCircle(px(s.pts.first), paint.strokeWidth / 2, Paint()..color = paint.color);
    return;
  }
  final path = Path()..moveTo(px(s.pts.first).dx, px(s.pts.first).dy);
  for (var i = 1; i < s.pts.length - 1; i++) {
    final a = px(s.pts[i]);
    final b = px(s.pts[i + 1]);
    path.quadraticBezierTo(a.dx, a.dy, (a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
  }
  final last = px(s.pts.last);
  path.lineTo(last.dx, last.dy);
  canvas.drawPath(path, paint);
}

void paintStamp(Canvas canvas, Size size, StampItem s) {
  final tp = TextPainter(
    text: TextSpan(text: s.emoji, style: TextStyle(fontSize: s.size * size.width)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset(s.at.dx * size.width - tp.width / 2, s.at.dy * size.height - tp.height / 2));
}

void paintOutline(Canvas canvas, Size size, ColoringTemplate t) {
  final p = Paint()
    ..color = const Color(0xFF3A3350)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(2.0, size.width * .009)
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  for (final r in t.regions(size)) {
    canvas.drawPath(r, p);
  }
  t.decor?.call(canvas, size, p);
}

/// Toàn bộ bức tranh (giấy + vùng tô + nét + dấu + nét viền mẫu).
class DrawingPainter extends CustomPainter {
  final Drawing drawing;
  final int version;
  final bool outline;
  DrawingPainter(this.drawing, {this.version = 0, this.outline = true});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final t = templateById(drawing.template);
    final fills = drawing.regionColors();
    final regions = t.regions(size);
    for (var i = 0; i < regions.length; i++) {
      final c = fills[i];
      if (c != null) canvas.drawPath(regions[i], Paint()..color = c);
    }
    for (final item in drawing.items) {
      switch (item) {
        case StrokeItem s:
          paintStroke(canvas, size, s);
        case StampItem s:
          paintStamp(canvas, size, s);
        case FillItem _:
          break;
      }
    }
    if (outline) paintOutline(canvas, size, t);
  }

  @override
  bool shouldRepaint(DrawingPainter old) => old.version != version || old.drawing != drawing || old.outline != outline;
}

class LiveStrokePainter extends CustomPainter {
  final StrokeItem? stroke;
  final int tick;
  LiveStrokePainter(this.stroke, this.tick);
  @override
  void paint(Canvas canvas, Size size) {
    final s = stroke;
    if (s != null) {
      canvas.clipRect(Offset.zero & size);
      paintStroke(canvas, size, s);
    }
  }

  @override
  bool shouldRepaint(LiveStrokePainter old) => old.tick != tick || old.stroke != stroke;
}

class OutlinePainter extends CustomPainter {
  final ColoringTemplate template;
  OutlinePainter(this.template);
  @override
  void paint(Canvas canvas, Size size) => paintOutline(canvas, size, template);
  @override
  bool shouldRepaint(OutlinePainter old) => old.template.id != template.id;
}
