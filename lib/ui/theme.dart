import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../core/age_group.dart';
import '../core/liturgy.dart';

/// Token màu & kiểu chữ dùng chung. Thiết kế ưu tiên điện thoại:
/// vùng chạm ≥ 48dp (nút chính 56dp), chữ thân ≥ 16sp, bo góc mềm, tương phản đủ.
class AppColors {
  static const ink = Color(0xFF2B2440);
  static const inkSoft = Color(0xFF6B6480);
  static const paper = Color(0xFFFFFBF4);
  static const paperDark = Color(0xFF15121F);
  static const gold = Color(0xFFE9B949);
  static const sky = Color(0xFF8FD3FF);
  static const leaf = Color(0xFF59B36B);
  static const grape = Color(0xFF7A4FB5);
  static const rose = Color(0xFFE76F8A);
  static const cream = Color(0xFFFFF3DC);
}

class AppSpace {
  static const gutter = 16.0;
  static const radius = 22.0;
  static const radiusSm = 14.0;
  static const minTap = 48.0;
  static const button = 56.0;
}

/// Phông chữ Kinh Thánh (UTM God's Word) có sẵn trong assets/fonts.
const scriptureFont = 'GodsWord';

class AppTheme {
  static final Map<String, ThemeData> _cache = {};

  /// Theme được nhớ đệm theo (hồ sơ, màu áo lễ, sáng/tối) để không dựng lại mỗi lần trạng thái đổi.
  static ThemeData build({required AgeGroup group, required LitColor lit, required Brightness brightness}) =>
      _cache.putIfAbsent('${group.name}|${lit.name}|${brightness.name}', () => _build(group, lit, brightness));

  static ThemeData _build(AgeGroup group, LitColor lit, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: group.seed,
      brightness: brightness,
      tertiary: lit.color,
      surface: dark ? AppColors.paperDark : AppColors.paper,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: brightness);
    final text = base.textTheme.apply(
      bodyColor: dark ? Colors.white : AppColors.ink,
      displayColor: dark ? Colors.white : AppColors.ink,
    );
    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpace.radius));
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.15),
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, height: 1.2),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 17, height: 1.45),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 15.5, height: 1.45),
        labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        foregroundColor: dark ? Colors.white : AppColors.ink,
        // Nền AppBar trong suốt → Flutter đoán "tối" và để biểu tượng trắng; chỉ định rõ theo theme.
        systemOverlayStyle: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: dark ? const Color(0xFF221D30) : Colors.white,
        shape: rounded,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, AppSpace.button),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          padding: const EdgeInsets.symmetric(horizontal: 22),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, AppSpace.button),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, AppSpace.minTap),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: const Size(48, 48))),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: dark ? const Color(0xFF1C1828) : Colors.white,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontSize: 12.5,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF221D30) : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      dialogTheme: DialogThemeData(shape: rounded),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: SoftPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: SoftPageTransitionsBuilder(),
        TargetPlatform.macOS: SoftPageTransitionsBuilder(),
        TargetPlatform.windows: SoftPageTransitionsBuilder(),
        TargetPlatform.fuchsia: SoftPageTransitionsBuilder(),
      }),
      splashFactory: InkSparkle.splashFactory,
    );
  }
}

/// Chuyển trang mềm: trang mới mờ dần + trượt nhẹ lên + phóng nhẹ.
class SoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const SoftPageTransitionsBuilder();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final out = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: Tween(begin: 1.0, end: 0.6).animate(out),
      child: ScaleTransition(
        scale: Tween(begin: 1.0, end: 0.96).animate(out),
        child: FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
            child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(curved), child: child),
          ),
        ),
      ),
    );
  }
}
