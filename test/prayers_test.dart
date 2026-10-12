import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/models.dart';
import 'package:hocgiaoly_v1/core/profile.dart';
import 'package:hocgiaoly_v1/features/learn/learn_common.dart';
import 'package:hocgiaoly_v1/features/prayers/five_finger_screen.dart';
import 'package:hocgiaoly_v1/features/prayers/prayer_detail.dart';
import 'package:hocgiaoly_v1/features/prayers/prayers_screen.dart';
import 'package:hocgiaoly_v1/features/prayers/rosary_screen.dart';
import 'package:hocgiaoly_v1/features/prayers/stations_screen.dart';

import 'helpers.dart';

final _today = DateTime(2026, 10, 12, 9); // Thứ Hai
const _sizes = {'phone': phoneSize, 'small': smallPhoneSize};

Future<void> _pump(WidgetTester tester, Widget screen, Size size) async {
  final scale = AppState.i.group.textScale;
  await pumpPhone(
    tester,
    Builder(
      builder: (ctx) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale)),
        child: screen,
      ),
    ),
    size: size,
  );
}

Future<void> _run(WidgetTester tester, [int ms = 900]) async {
  for (var t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _noErrors(WidgetTester tester) => expect(tester.takeException(), isNull);

void main() {
  group('Dữ liệu kinh', () {
    setUp(() => setUpApp(group: AgeGroup.chungNhan, today: _today));

    test('Nhóm kinh: nền tảng, Phần Bổn, sáng/tối, Đức Mẹ', () {
      final groups = groupedPrayers();
      expect(groups[PrayerGroup.foundational]!.map((p) => p.id),
          Prayer.foundational.where((id) => Content.i.prayer(id) != null));
      expect(groups[PrayerGroup.catechism]!.map((p) => p.id), contains('kinh_muoi_dieu_ran'));
      expect(groups[PrayerGroup.mary]!.map((p) => p.id), contains('kinh_lay_nu_vuong'));
      final total = groups.values.fold<int>(0, (a, l) => a + l.length);
      expect(total, Content.i.prayers.length);
    });

    test('Gợi ý bộ mầu nhiệm Mân Côi theo thứ', () {
      expect(rosaryKeyForWeekday(DateTime.monday), 'vui');
      expect(rosaryKeyForWeekday(DateTime.saturday), 'vui');
      expect(rosaryKeyForWeekday(DateTime.tuesday), 'thuong');
      expect(rosaryKeyForWeekday(DateTime.friday), 'thuong');
      expect(rosaryKeyForWeekday(DateTime.wednesday), 'mung');
      expect(rosaryKeyForWeekday(DateTime.sunday), 'mung');
      expect(rosaryKeyForWeekday(DateTime.thursday), 'sang');
      expect(foldVi(Content.i.rosary[suggestedRosaryIndex(_today)].name), contains('vui'));
    });

    test('Kinh 5 ngón tay mặc định theo thứ tự ĐTC Phanxicô', () {
      final f = defaultFingers(AgeGroup.chienCon);
      expect(f.length, 5);
      expect(f.first.finger, 'Ngón cái');
      expect(f.last.who, contains('Chính con'));
      expect(defaultFingers(AgeGroup.monDe).last.who, contains('Chính bạn'));
    });
  });

  for (final g in AgeGroup.values) {
    for (final entry in _sizes.entries) {
      group('${g.label} · ${entry.key}', () {
        final size = entry.value;
        setUp(() => setUpApp(group: g, today: _today));

        testWidgets('Danh sách kinh (#8)', (tester) async {
          await _pump(tester, const PrayersScreen(), size);
          await _run(tester);
          _noErrors(tester);
          await tester.scrollUntilVisible(find.text('Kinh Lạy Cha'), 200, scrollable: find.byType(Scrollable).first);
          expect(find.text('Kinh Lạy Cha'), findsOneWidget);
          final more = find.text('Xem thêm kinh');
          if (g.isKid) {
            expect(find.text('Kinh Mười Điều Răn'), findsNothing);
            await tester.scrollUntilVisible(more, 300, scrollable: find.byType(Scrollable).first);
            await tester.tap(more);
            await _run(tester);
            await tester.scrollUntilVisible(find.text('Kinh Mười Điều Răn'), 300,
                scrollable: find.byType(Scrollable).first);
            expect(find.text('Kinh Mười Điều Răn'), findsOneWidget);
          } else {
            expect(more, findsNothing);
            await tester.enterText(find.byType(TextField), 'muoi dieu');
            await _run(tester, 500);
            expect(find.text('Kinh Mười Điều Răn'), findsOneWidget);
            expect(find.text('Kinh Lạy Cha'), findsNothing);
          }
          _noErrors(tester);
        });

        testWidgets('Chi tiết kinh: đọc xong → nhật ký cầu nguyện', (tester) async {
          await _pump(tester, const PrayerDetailScreen(prayerId: 'kinh_truyen_tin'), size);
          await _run(tester);
          _noErrors(tester);
          expect(find.text('Xướng'), findsWidgets);
          await tester.tap(find.textContaining('đã đọc kinh này'));
          await _run(tester, 1800);
          expect(AppState.i.todayLog.prayed, contains('kinh_truyen_tin'));
          expect(find.textContaining('hôm nay'), findsWidgets);
          _noErrors(tester);
        });

        testWidgets('Lần hạt Mân Côi: một chục → hoa thiêng (#95)', (tester) async {
          await _pump(tester, const RosaryScreen(), size);
          await _run(tester);
          _noErrors(tester);
          final before = AppState.i.progress.flowers.where((f) => f.kind == FlowerKind.rosary).length;
          await tester.tap(find.text('Bắt đầu: Kinh Lạy Cha'));
          await _run(tester, 400);
          expect(find.text('Kinh Lạy Cha'), findsWidgets);
          // Chạm vào chính chuỗi hạt cũng lần được hạt.
          await tester.tap(find.byType(CustomPaint).at(0), warnIfMissed: false);
          await _run(tester, 300);
          for (var k = 0; k < 14 && find.text('Chục tiếp theo').evaluate().isEmpty; k++) {
            await tester.tap(find.text('Hạt tiếp theo'));
            await _run(tester, 200);
          }
          await _run(tester, 700);
          expect(find.text('Chục tiếp theo'), findsOneWidget);
          expect(AppState.i.progress.flowers.where((f) => f.kind == FlowerKind.rosary).length, before + 1);
          _noErrors(tester);
        });

        testWidgets('Đàng Thánh Giá 14 chặng', (tester) async {
          await _pump(tester, const StationsScreen(), size);
          await _run(tester);
          _noErrors(tester);
          final stations = Content.i.seasons.stations;
          if (stations.isEmpty) {
            expect(find.textContaining('đang được soạn'), findsOneWidget);
            return;
          }
          for (var k = 0; k < stations.length + 2 && find.text('Xong Đàng Thánh Giá').evaluate().isEmpty; k++) {
            await tester.tap(find.textContaining('Chặng ').last);
            await _run(tester, 800);
          }
          await tester.tap(find.text('Xong Đàng Thánh Giá'));
          await _run(tester, 1200);
          expect(AppState.i.extraGet<bool>('stationsDone'), isTrue);
          _noErrors(tester);
        });

        testWidgets('Kinh 5 ngón tay (#73)', (tester) async {
          await _pump(tester, const FiveFingerScreen(), size);
          await _run(tester);
          _noErrors(tester);
          final flowers = AppState.i.progress.flowers.length;
          await tester.tap(find.text('Chạm vào ngón cái để bắt đầu'));
          await _run(tester, 800);
          for (var k = 0; k < 4; k++) {
            await tester.tap(find.text('Ngón tiếp theo'));
            await _run(tester, 800);
          }
          expect(find.text('5/5'), findsOneWidget);
          await tester.tap(find.text('Amen'));
          await _run(tester, 900);
          expect(AppState.i.progress.flowers.length, flowers + 1);
          _noErrors(tester);
        });
      });
    }
  }
}
