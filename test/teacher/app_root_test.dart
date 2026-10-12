import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/app.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/hooks.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/onboarding/onboarding.dart';
import 'package:hocgiaoly_v1/features/teacher/register.dart';
import 'package:hocgiaoly_v1/ui/widgets.dart';

import '../helpers.dart';
import 'teacher_env.dart';

/// Máy chỉ dùng cho GLV (không có hồ sơ trẻ): màn chào → "Tôi là giáo lý viên" → đăng nhập → gốc app thành khu GLV;
/// đăng xuất → về màn chào.
void main() {
  testWidgets('gốc app: chưa có hồ sơ trẻ + đăng nhập GLV → vào thẳng khu GLV; đăng xuất → màn chào', (tester) async {
    final env = await prepareTeacher(tester, signedIn: false);
    await tester.runAsync(() async {
      await AppState.i.deleteProfile(AppState.i.active!.id);
    });
    expect(AppState.i.active, isNull);
    registerTeacherModule();
    Hooks.rootListenables.add(env.sync.revision);
    tester.view.physicalSize = phoneSize * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const HocGiaoLyApp());
    await settle(tester, 10);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await scrollTo(tester, find.text('Tôi là giáo lý viên'),
        scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
    await tester.tap(find.text('Tôi là giáo lý viên'));
    await settle(tester);
    expect(find.text('Đăng nhập giáo lý viên'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('glv-code')), 'GLV01');
    await settle(tester, 3);
    await tester.tap(find.text('Nhập mã PIN'));
    await settle(tester);
    for (final d in '246810'.split('')) {
      await tester.tap(find.descendant(of: find.byType(PinPad), matching: find.text(d)).last);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await realWait(tester);
    await settle(tester, 12);
    expect(env.auth.state, TeacherAuthState.unlocked);
    expect(find.text('Xin chào, Maria Ngọc'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing, reason: 'khu GLV là gốc app, không có nút quay lại');
    expect(find.byType(OnboardingScreen), findsNothing);

    // Khoá (vd. sau 10 phút ở nền) → gốc hiện màn mở khoá.
    env.auth.lock();
    await settle(tester, 8);
    expect(find.text('Mở khoá khu giáo lý viên'), findsOneWidget);
    for (final d in '246810'.split('')) {
      await tester.tap(find.descendant(of: find.byType(PinPad), matching: find.text(d)).last);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await settle(tester, 8);
    expect(find.text('Xin chào, Maria Ngọc'), findsOneWidget);

    await env.sync.auth.logout();
    await settle(tester, 8);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
