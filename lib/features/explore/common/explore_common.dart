import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';

/// Có nên tắt hoạt cảnh không (cài đặt hệ thống hoặc tuỳ chọn "giảm chuyển động" trong app).
bool motionOff(BuildContext context) => AppState.i.reduceMotion || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);

/// Chọn giá trị theo hồ sơ lứa tuổi đang dùng.
T byGroup<T>(T sheep, T dove, T fire) => switch (AppState.i.group) {
      AgeGroup.chienCon => sheep,
      AgeGroup.chungNhan => dove,
      AgeGroup.monDe => fire,
    };

/// Tập id đã lưu trong `progress.extra[key]` (đã đọc truyện, đã khám phá điểm…).
Set<String> extraIds(String key) => (AppState.i.extraGet<List>(key) ?? const []).map((e) => '$e').toSet();

/// Thêm một id vào tập; trả về true nếu id mới.
bool extraAddId(String key, String id) {
  final s = extraIds(key);
  if (!s.add(id)) return false;
  AppState.i.extraSet(key, s.toList());
  return true;
}

const _viGroups = {
  'a': 'àáạảãâầấậẩẫăằắặẳẵ',
  'e': 'èéẹẻẽêềếệểễ',
  'i': 'ìíịỉĩ',
  'o': 'òóọỏõôồốộổỗơờớợởỡ',
  'u': 'ùúụủũưừứựửữ',
  'y': 'ỳýỵỷỹ',
  'd': 'đ',
};
final Map<String, String> _viMap = {
  for (final e in _viGroups.entries)
    for (final ch in e.value.split('')) ch: e.key,
};

/// Bỏ dấu tiếng Việt + chữ thường + gộp "_", "-" thành khoảng trắng — để so khớp từ khoá.
String foldVi(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final code = ch.codeUnitAt(0);
    if (code >= 0x300 && code <= 0x36F) continue; // dấu tổ hợp (NFD)
    b.write(_viMap[ch] ?? (ch == '_' || ch == '-' ? ' ' : ch));
  }
  return b.toString();
}

/// Ước lượng thời gian đọc to một đoạn (dự phòng khi máy không có TTS).
Duration readingTime(String text, {AgeGroup? group}) {
  final g = group ?? AppState.i.group;
  final perChar = switch (g) { AgeGroup.chienCon => 95, AgeGroup.chungNhan => 80, AgeGroup.monDe => 70 };
  return Duration(milliseconds: 1500 + text.length * perChar);
}

/// Khung "nội dung đang được soạn" — dùng khi file JSON chưa có phần tương ứng.
class ComingSoon extends StatelessWidget {
  final String emoji;
  final String? title;
  final String? detail;
  final bool compact;
  const ComingSoon({super.key, this.emoji = '✍️', this.title, this.detail, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget icon = Text(emoji, style: TextStyle(fontSize: compact ? 34 : 56));
    if (!motionOff(context)) {
      icon = icon
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .moveY(begin: -4, end: 4, duration: 1400.ms, curve: Curves.easeInOut)
          .rotate(begin: -.02, end: .02, duration: 1400.ms);
    }
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 12 : 32, horizontal: 8),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        icon,
        SizedBox(height: compact ? 6 : 14),
        Text(title ?? 'Nội dung đang được soạn', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(
          detail ?? 'Các giáo lý viên đang soạn và duyệt phần này. ${g.youCap} quay lại sau nhé!',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft),
        ),
      ]),
    ).animate().fadeIn(duration: 400.ms);
  }
}

/// Bồng bềnh lên xuống nhẹ (lặp vô hạn), tự tắt khi giảm chuyển động.
class Floaty extends StatelessWidget {
  final Widget child;
  final double amount;
  final int ms;
  const Floaty({super.key, required this.child, this.amount = 6, this.ms = 1700});
  @override
  Widget build(BuildContext context) {
    if (motionOff(context)) return child;
    return child
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveY(begin: -amount / 2, end: amount / 2, duration: ms.ms, curve: Curves.easeInOut);
  }
}

/// Băng đầu trang có nền chuyển màu, emoji lớn bồng bềnh (Hero tuỳ chọn) và tiêu đề.
class FeatureBanner extends StatelessWidget {
  final String emoji;
  final String title;
  final String? subtitle;
  final Color color;
  final Object? heroTag;
  final Widget? trailing;
  const FeatureBanner({
    super.key,
    required this.emoji,
    required this.title,
    this.subtitle,
    required this.color,
    this.heroTag,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget e = Text(emoji, style: const TextStyle(fontSize: 44));
    if (heroTag != null) e = Hero(tag: heroTag!, child: Material(type: MaterialType.transparency, child: e));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [Color.lerp(const Color(0xFF221D30), color, .35)!, Color.lerp(const Color(0xFF221D30), color, .12)!]
              : [Color.lerp(Colors.white, color, .30)!, Color.lerp(Colors.white, color, .08)!],
        ),
      ),
      child: Row(children: [
        Floaty(child: e),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(subtitle!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft)),
            ],
          ]),
        ),
        if (trailing != null) trailing!,
      ]),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: -.08, curve: Curves.easeOutCubic);
  }
}

/// Vẽ dần một đường (dấu thánh giá trên trán, đường nối dòng thời gian…). [t] từ 0 đến 1.
class PathDrawPainter extends CustomPainter {
  final Path Function(Size size) build;
  final double t;
  final Color color;
  final double width;
  final bool glow;
  PathDrawPainter({required this.build, required this.t, required this.color, this.width = 6, this.glow = true});

  @override
  void paint(Canvas canvas, Size size) {
    final path = build(size);
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (a, m) => a + m.length);
    if (total <= 0 || t <= 0) return;
    var remain = total * t.clamp(0.0, 1.0);
    final partial = Path();
    Offset? tip;
    for (final PathMetric m in metrics) {
      if (remain <= 0) break;
      final len = min(remain, m.length);
      partial.addPath(m.extractPath(0, len), Offset.zero);
      tip = m.getTangentForOffset(len)?.position;
      remain -= len;
    }
    if (glow) {
      canvas.drawPath(
        partial,
        Paint()
          ..color = color.withValues(alpha: .45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 2.6
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    canvas.drawPath(
      partial,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (tip != null && t < 1) {
      canvas.drawCircle(tip, width * 1.4, Paint()..color = Colors.white.withValues(alpha: .9));
      canvas.drawCircle(
          tip,
          width * 3,
          Paint()
            ..color = color.withValues(alpha: .35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }
  }

  @override
  bool shouldRepaint(PathDrawPainter old) => old.t != t || old.color != color || old.width != width;
}

/// Chấm tiến độ dạng viên thuốc (trang truyện, bước cầu nguyện…).
class StepDots extends StatelessWidget {
  final int count;
  final int index;
  final Color color;
  const StepDots({super.key, required this.count, required this.index, required this.color});
  @override
  Widget build(BuildContext context) {
    final n = count.clamp(0, 14);
    return Wrap(spacing: 5, runSpacing: 5, alignment: WrapAlignment.center, children: [
      for (var i = 0; i < n; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          width: i == index ? 22 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: i <= index ? color : color.withValues(alpha: .25),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
    ]);
  }
}

/// Màu ổn định từ một chuỗi (thời kỳ, nhóm…).
Color colorFor(String key, {List<Color>? palette}) {
  final p = palette ??
      const [
        Color(0xFF3E8ED0),
        Color(0xFFF2A65A),
        Color(0xFF59B36B),
        Color(0xFF7A5CFA),
        Color(0xFFE76F8A),
        Color(0xFF2BB3A6),
        Color(0xFFE9B949),
        Color(0xFF8E6CC4),
      ];
  var h = 0;
  for (final c in key.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return p[h % p.length];
}

/// Ô vuông lối vào (cùng phong cách SquareTile của lõi) nhưng nội dung tự thu nhỏ khi chữ to
/// (🐑 phóng chữ 1.15, máy 360dp) — không bao giờ tràn ô.
class FitTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String? subtitle;
  final Color color;
  final VoidCallback? onTap;
  final String? badge;
  final Widget? decoration;
  const FitTile({
    super.key,
    required this.emoji,
    required this.title,
    this.subtitle,
    required this.color,
    this.onTap,
    this.badge,
    this.decoration,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: title,
      child: Bouncy(
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: 1.05,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpace.radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? [Color.lerp(const Color(0xFF221D30), color, .3)!, Color.lerp(const Color(0xFF221D30), color, .12)!]
                    : [Color.lerp(Colors.white, color, .28)!, Color.lerp(Colors.white, color, .1)!],
              ),
              boxShadow:
                  dark ? null : [BoxShadow(color: color.withValues(alpha: .18), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Stack(children: [
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, box) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: box.maxWidth, maxWidth: box.maxWidth, minHeight: box.maxHeight),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Floaty(amount: 4, ms: 2200, child: Text(emoji, style: const TextStyle(fontSize: 34))),
                          const SizedBox(height: 6),
                          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            Text(title,
                                style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                            if (subtitle != null && subtitle!.isNotEmpty)
                              Text(subtitle!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (decoration != null) decoration!,
              if (badge != null)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
                    child: Text(badge!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
