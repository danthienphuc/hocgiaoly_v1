import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/features/onboarding/onboarding.dart';

import 'helpers.dart';

Future<void> settle(WidgetTester tester, [int ms = 1000]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => setUpApp());

  testWidgets('Màn chào mừng hiển thị và đi hết các bước', (tester) async {
    AppState.i.resetForTest();
    await pumpPhone(tester, const OnboardingScreen());
    await settle(tester, 2000);
    expect(tester.takeException(), isNull);
    expect(find.text('Học Giáo Lý'), findsOneWidget);
    await tester.tap(find.text('Bắt đầu'));
    await settle(tester);
    await tester.tap(find.text('Chiên Con'));
    await settle(tester, 500);
    await tester.tap(find.text('Tiếp tục'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'Bin');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Tiếp tục'));
    await settle(tester);
    expect(find.textContaining('Đến Bàn Tiệc Thánh'), findsWidgets);
    await tester.tap(find.text('Vào app thôi!'));
    await settle(tester);
    expect(AppState.i.active?.name, 'Bin');
    expect(tester.takeException(), isNull);
  });
}
