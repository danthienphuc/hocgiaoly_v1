import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/age_group.dart';
import 'core/app_state.dart';
import 'core/liturgy.dart';
import 'features/onboarding/onboarding.dart';
import 'features/shell/main_shell.dart';
import 'ui/anim/celebration_layer.dart';
import 'ui/theme.dart';

class HocGiaoLyApp extends StatelessWidget {
  const HocGiaoLyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final state = AppState.i;
        final profile = state.active;
        final group = profile?.ageGroup ?? AgeGroup.chungNhan;
        final lit = Liturgy.of(state.today).color;
        return MaterialApp(
          title: 'Học Giáo Lý',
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
              child: CelebrationLayer(child: child ?? const SizedBox()),
            );
          },
          home: profile == null ? const OnboardingScreen() : MainShell(key: ValueKey(profile.id)),
        );
      },
    );
  }
}
