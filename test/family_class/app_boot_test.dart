import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/app.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/notifications.dart';
import 'package:hocgiaoly_v1/features/learn/lesson_screen.dart';

import '../helpers.dart';
import 'family_env.dart';

void main() {
  for (final size in [phoneSize, smallPhoneSize]) {
    testWidgets('app thật + module gia đình: thẻ lớp trên Hôm nay; chạm thông báo học bài mở phần ôn · ${size.width.toInt()}',
        (tester) async {
      await tester.runAsync(() => setUpFamily());
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const HocGiaoLyApp());
      await settle(tester, 1500);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('family-week-lesson')), 200,
          scrollable: find.byType(Scrollable).first, maxScrolls: 40);
      expect(find.text('Lớp của con'), findsOneWidget);
      expect(tester.takeException(), isNull);

      ReminderService.i.handlePayload('review:cap2_b06|reminder:${AppState.i.active!.id}');
      await settle(tester, 1500);
      expect(find.byType(LessonScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
