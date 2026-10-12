import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/features/encounter/encounter_screen.dart';
import 'package:hocgiaoly_v1/features/home/home_screen.dart';
import 'package:hocgiaoly_v1/features/pray/journal_screens.dart';
import 'package:hocgiaoly_v1/features/pray/pray_hub.dart';

import 'helpers.dart';

Future<void> settle(WidgetTester tester, [int ms = 800]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => setUpApp());

  for (final g in AgeGroup.values) {
    for (final size in [phoneSize, smallPhoneSize]) {
      testWidgets('Hôm nay + Cầu nguyện hiển thị gọn trên điện thoại · ${g.label} · ${size.width.toInt()}', (tester) async {
        await tester.runAsync(() => setUpApp(group: g, today: DateTime(2026, 10, 12, 8)));
        await pumpPhone(tester, const HomeScreen(), size: size);
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.textContaining('Phút Gặp Chúa'), findsWidgets);
        await tester.drag(find.byType(ListView).first, const Offset(0, -2500));
        await settle(tester, 1500);
        expect(tester.takeException(), isNull);

        await pumpPhone(tester, const PrayHubScreen(), size: size);
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Buổi sáng'), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -2500));
        await settle(tester, 1500);
        expect(tester.takeException(), isNull);
      });
    }

    for (final morning in [true, false]) {
      testWidgets('Phút Gặp Chúa ${morning ? 'sáng' : 'tối'} đi hết các bước · ${g.label}', (tester) async {
        await tester.runAsync(() => setUpApp(group: g, today: DateTime(2026, 10, 12, morning ? 7 : 20)));
        await pumpPhone(tester, Builder(builder: (context) {
          return Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EncounterScreen(morning: morning))),
                child: const Text('mở'),
              ),
            ),
          );
        }), size: smallPhoneSize);
        await tester.tap(find.text('mở'));
        await settle(tester);
        // Bước 1: thở — bỏ qua.
        await tester.tap(find.text('Bỏ qua'));
        await settle(tester);
        var guard = 0;
        while (find.text('Tiếp tục').evaluate().isNotEmpty && guard++ < 10) {
          expect(tester.takeException(), isNull);
          await tester.tap(find.text('Tiếp tục'));
          await settle(tester);
        }
        expect(find.text('Amen 🙏'), findsOneWidget);
        await settle(tester, 2600); // hoạt cảnh tưới vườn rồi mới ghi nhận
        final log = AppState.i.todayLog;
        expect(morning ? log.morning : log.evening, isTrue);
        await tester.tap(find.text('Amen 🙏'));
        await settle(tester, 3200);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Lọ biết ơn, ý cầu nguyện, nhật ký (🔥 riêng tư)', (tester) async {
    await tester.runAsync(() => setUpApp(group: AgeGroup.monDe));
    AppState.i.addJournal('gratitude', 'Mẹ nấu canh chua');
    AppState.i.addIntention('Bà nội mau khỏi bệnh');
    await pumpPhone(tester, const GratitudeJarScreen(), size: smallPhoneSize);
    await settle(tester);
    expect(find.text('Mẹ nấu canh chua'), findsOneWidget);
    await pumpPhone(tester, const IntentionsScreen(), size: smallPhoneSize);
    await settle(tester);
    await tester.tap(find.byIcon(Icons.mark_email_read_rounded));
    await settle(tester, 3200);
    expect(AppState.i.progress.intentions.first.answered, isNotNull);
    await pumpPhone(tester, const JournalScreen(), size: smallPhoneSize);
    await settle(tester);
    expect(find.textContaining('phụ huynh không đọc được'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
