import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/age_group.dart';
import 'core/app_state.dart';
import 'core/hooks.dart';
import 'core/liturgy.dart';
import 'features/home/grow_up.dart';
import 'features/onboarding/onboarding.dart';
import 'features/shell/main_shell.dart';
import 'features/wellbeing/rest_screen.dart';
import 'features/wellbeing/usage_scope.dart';
import 'ui/anim/celebration_layer.dart';
import 'ui/theme.dart';

/// Navigator gốc — để mở màn "Hôm nay đủ rồi" / "Lễ lớn lên" từ bất cứ đâu.
final rootNavigatorKey = GlobalKey<NavigatorState>();

class HocGiaoLyApp extends StatefulWidget {
  const HocGiaoLyApp({super.key});
  @override
  State<HocGiaoLyApp> createState() => _HocGiaoLyAppState();
}

class _HocGiaoLyAppState extends State<HocGiaoLyApp> {
  bool _restShown = false;
  String? _growUpShownFor;

  /// Sau mỗi lần dựng: mở màn nghỉ khi hết giờ (#108), hoặc lễ lớn lên khi vừa lên cấp.
  void _afterBuild() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = rootNavigatorKey.currentState;
      final s = AppState.i;
      if (nav == null || s.active == null) return;
      if (s.overLimit && !_restShown) {
        _restShown = true;
        nav.push(MaterialPageRoute(builder: (_) => const RestScreen(), fullscreenDialog: true)).then((_) => _restShown = false);
        return;
      }
      final g = s.pendingGrowUp;
      final key = '${s.active!.id}|${g?.$2}';
      if (g != null && _growUpShownFor != key) {
        _growUpShownFor = key;
        nav.push(MaterialPageRoute(builder: (_) => GrowUpScreen(fromLevel: g.$1, toLevel: g.$2)));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppState.i, ...Hooks.rootListenables]),
      builder: (context, _) {
        final state = AppState.i;
        final profile = state.active;
        final group = profile?.ageGroup ?? AgeGroup.chungNhan;
        final lit = Liturgy.of(state.today).color;
        _afterBuild();
        final Widget home = profile != null
            ? MainShell(key: ValueKey(profile.id))
            : (Hooks.noProfileHome?.call(context) ?? const OnboardingScreen());
        return MaterialApp(
          title: 'Học Giáo Lý',
          navigatorKey: rootNavigatorKey,
          debugShowCheckedModeBanner: false,
          locale: const Locale('vi'),
          supportedLocales: const [Locale('vi'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: AppTheme.build(group: group, lit: lit, brightness: Brightness.light),
          darkTheme: AppTheme.build(group: group, lit: lit, brightness: Brightness.dark),
          // 🔥 Môn Đệ: mặc định giao diện tối kiểu app nhật ký/thiền; các hồ sơ khác theo hệ thống.
          themeMode: group == AgeGroup.monDe ? ThemeMode.dark : ThemeMode.system,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final scale = group.textScale * (profile?.textScale ?? 1.0);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear((mq.textScaler.scale(16) / 16 * scale).clamp(0.9, 1.6)),
                disableAnimations: mq.disableAnimations || state.reduceMotion,
              ),
              // Màn không có AppBar (trang chủ GLV, onboarding…): biểu tượng thanh trạng thái theo độ sáng của theme.
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: Theme.of(context).brightness == Brightness.dark
                    ? SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent)
                    : SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
                child: UsageScope(child: CelebrationLayer(child: child ?? const SizedBox())),
              ),
            );
          },
          home: home,
        );
      },
    );
  }
}
