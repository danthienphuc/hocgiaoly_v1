import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/liturgy.dart';
import 'package:hocgiaoly_v1/core/models.dart';
import 'package:hocgiaoly_v1/features/seasons/calendar_screen.dart';
import 'package:hocgiaoly_v1/features/seasons/season_home_card.dart';
import 'package:hocgiaoly_v1/features/seasons/season_mode.dart';
import 'package:hocgiaoly_v1/features/seasons/season_screen.dart';

import 'helpers.dart';

/// Nội dung mùa mẫu chỉ dùng trong test (không phải nội dung thật).
final _testSeasons = SeasonsContent(
  jesseTree: [for (var d = 1; d <= 24; d++) JesseDay(d, 'Nhân vật $d', '⭐', 'St $d,1', 'Truyện thử ngày $d.')],
  lentSacrifices: {for (final g in AgeGroup.values) g: ['Ý hy sinh thử 1', 'Ý hy sinh thử 2', 'Ý hy sinh thử 3']},
  adventWeekThemes: const ['Chủ đề 1', 'Chủ đề 2', 'Chủ đề 3', 'Chủ đề 4'],
  stations: const [],
  months: const [],
  feasts: const [],
  tetDays: const [],
);

final _dates = <String, DateTime>{
  'Mùa Vọng': DateTime(2026, 12, 3),
  'Mùa Chay': DateTime(2026, 3, 4),
  'Tết': DateTime(2026, 2, 17),
  'Tháng 10': DateTime(2026, 10, 12),
  'Tháng 11': DateTime(2026, 11, 5),
};

final _moreDates = <String, DateTime>{
  'Giáng Sinh': DateTime(2026, 12, 27),
  'Phục Sinh': DateTime(2026, 4, 20),
  'Tháng Hoa': DateTime(2026, 5, 10),
  'Thánh Tâm': DateTime(2026, 6, 15),
  'Thứ Sáu Tuần Thánh': DateTime(2026, 4, 3),
  'Thường Niên': DateTime(2026, 7, 15),
  'Mùng Hai Tết': DateTime(2026, 2, 18),
};

Future<void> _boot(WidgetTester t, AgeGroup g, DateTime day) => t.runAsync(() => setUpApp(group: g, today: day));

Future<void> _settle(WidgetTester t, [int ms = 1600]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

final _vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);

Future<void> _scrollThrough(WidgetTester t) async {
  for (var i = 0; i < 16; i++) {
    if (_vertical.evaluate().isEmpty) return;
    await t.drag(_vertical.first, const Offset(0, -420));
    await t.pump(const Duration(milliseconds: 150));
    expect(t.takeException(), isNull);
  }
}

Future<void> _tapVisible(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 250, scrollable: _vertical.first, maxScrolls: 80);
  await _settle(t, 400);
  await t.tap(f);
}

final _horizontal = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.right);

/// Chọn một trải nghiệm trên thanh chọn (cuộn lên đầu trang, cuộn ngang tới chip).
Future<void> _selectMode(WidgetTester t, SeasonMode m) async {
  await t.drag(_vertical.first, const Offset(0, 6000));
  await _settle(t, 400);
  final chip = find.byKey(Key('mode-${m.name}'));
  for (final dx in [-160.0, 160.0]) {
    for (var i = 0; i < 12 && chip.evaluate().isEmpty; i++) {
      await t.drag(_horizontal.first, Offset(dx, 0));
      await t.pump(const Duration(milliseconds: 100));
    }
  }
  await t.ensureVisible(chip);
  await _settle(t, 300);
  await t.tap(chip);
}

Finder _title(String text) => find.descendant(of: find.byType(AppBar), matching: find.text(text));

Future<void> _done(WidgetTester t) async {
  await pumpPhone(t, const SizedBox());
  await _settle(t, 3000);
}

void main() {
  late SeasonsContent original;
  setUp(() => original = Content.i.seasons);
  tearDown(() => Content.i.seasons = original);

  test('Chọn trải nghiệm theo ngày', () {
    expect(primaryMode(DateTime(2026, 12, 3)), SeasonMode.advent);
    expect(primaryMode(DateTime(2026, 3, 4)), SeasonMode.lent);
    expect(primaryMode(DateTime(2026, 2, 17)), SeasonMode.tet);
    expect(primaryMode(DateTime(2026, 10, 12)), SeasonMode.rosary);
    expect(primaryMode(DateTime(2026, 11, 5)), SeasonMode.souls);
    expect(primaryMode(DateTime(2026, 12, 27)), SeasonMode.christmas);
    expect(primaryMode(DateTime(2026, 5, 10)), SeasonMode.may);
    expect(activeModes(DateTime(2026, 5, 10)), contains(SeasonMode.easter));
    expect(primaryMode(DateTime(2026, 7, 15)), SeasonMode.ordinary);
    expect(lentDays(2026).length, 40);
    expect(lentDays(2026).first, DateTime(2026, 2, 18));
  });

  for (final size in [phoneSize, smallPhoneSize]) {
    for (final g in AgeGroup.values) {
      for (final e in _dates.entries) {
        testWidgets('Mùa ${e.key} · ${g.name} · ${size.width.toInt()}dp không tràn', (t) async {
          await _boot(t, g, e.value);
          Content.i.seasons = _testSeasons;
          await pumpPhone(t, const SeasonScreen(), size: size);
          await _settle(t);
          expect(t.takeException(), isNull);
          await _scrollThrough(t);
          await pumpPhone(t, const Scaffold(body: Padding(padding: EdgeInsets.all(16), child: SeasonHomeCard())), size: size);
          await _settle(t, 800);
          expect(find.byKey(const Key('season-home-card')), findsOneWidget);
          expect(t.takeException(), isNull);
          await _done(t);
        });
      }
    }
  }

  for (final g in AgeGroup.values) {
    for (final e in _moreDates.entries) {
      testWidgets('Mùa ${e.key} · ${g.name} · 360dp', (t) async {
        await _boot(t, g, e.value);
        Content.i.seasons = _testSeasons;
        AppState.i.addLentBean();
        await pumpPhone(t, const SeasonScreen(), size: smallPhoneSize);
        await _settle(t, 2800);
        expect(t.takeException(), isNull);
        await _scrollThrough(t);
        await pumpPhone(t, const Scaffold(body: Padding(padding: EdgeInsets.all(16), child: SeasonHomeCard())), size: smallPhoneSize);
        await _settle(t, 800);
        expect(t.takeException(), isNull);
        await _done(t);
      });
    }
  }

  testWidgets('Khi nội dung mùa còn trống: hiện "đang được soạn", không lỗi', (t) async {
    await _boot(t, AgeGroup.chungNhan, DateTime(2026, 12, 3));
    Content.i.seasons = SeasonsContent.empty;
    await pumpPhone(t, const SeasonScreen(), size: smallPhoneSize);
    await _settle(t);
    expect(find.textContaining('đang được soạn'), findsWidgets);
    await _scrollThrough(t);
    await _selectMode(t, SeasonMode.lent);
    await _settle(t);
    await _scrollThrough(t);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('Mùa Vọng: thắp nến tuần I, treo biểu tượng Cây Giêsê', (t) async {
    await _boot(t, AgeGroup.chungNhan, DateTime(2026, 12, 3));
    Content.i.seasons = _testSeasons;
    await pumpPhone(t, const SeasonScreen());
    await _settle(t);
    expect(_title('🕯️ Mùa Vọng'), findsOneWidget);
    await t.tap(find.byKey(const Key('advent-candle-3')));
    await _settle(t, 600);
    expect(AppState.i.extraGet<num>('adventCandles'), isNull);
    await t.tap(find.byKey(const Key('advent-candle-1')));
    await _settle(t, 1000);
    expect(AppState.i.extraGet<num>('adventCandles'), 1);
    await _tapVisible(t, find.byKey(const Key('jesse-day-3')));
    await _settle(t, 1000);
    expect(find.text('Truyện thử ngày 3.'), findsOneWidget);
    await t.tap(find.byKey(const Key('jesse-hang')));
    await _settle(t, 2000);
    expect(AppState.i.progress.jesseOpened, contains('3'));
    await _tapVisible(t, find.byKey(const Key('add-straw')));
    await _settle(t, 1500);
    expect(AppState.i.progress.straws, 1);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('Mùa Chay: bỏ hạt vào lọ (hạt rơi có vật lý), đổi ý hy sinh', (t) async {
    await _boot(t, AgeGroup.chienCon, DateTime(2026, 3, 4));
    Content.i.seasons = _testSeasons;
    await pumpPhone(t, const SeasonScreen());
    await _settle(t);
    expect(_title('🌵 Mùa Chay'), findsOneWidget);
    await _tapVisible(t, find.byKey(const Key('lent-add-bean')));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.byKey(const Key('lent-add-bean')));
    await _settle(t, 2500);
    expect(AppState.i.lentBeanTotal, 2);
    expect(find.byKey(const Key('open-stations')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('Tết: chạm cây → lì xì rơi → một câu Lời Chúa; mỗi ngày một lộc', (t) async {
    await _boot(t, AgeGroup.chungNhan, DateTime(2026, 2, 17));
    Content.i.seasons = _testSeasons;
    await pumpPhone(t, const SeasonScreen());
    await _settle(t);
    expect(_title('🧧 Tết'), findsOneWidget);
    await t.tap(find.byKey(const Key('tet-tree')));
    await _settle(t, 2200);
    final loc = AppState.i.extraGet<Map>('tetLoc')!;
    expect(loc.keys, ['2026-02-17']);
    final text = (loc['2026-02-17'] as Map)['t'] as String;
    expect(Content.i.allVerses.any((v) => v.$1.text == text), isTrue);
    expect(find.textContaining('không phải quẻ bói'), findsOneWidget);
    await t.tap(find.byKey(const Key('tet-tree')));
    await _settle(t, 2200);
    expect(AppState.i.extraGet<Map>('tetLoc')!.length, 1);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('Tháng 11: thêm tên ông bà, mỗi người một ngọn nến', (t) async {
    await _boot(t, AgeGroup.chungNhan, DateTime(2026, 11, 5));
    await pumpPhone(t, const SeasonScreen());
    await _settle(t);
    await _tapVisible(t, find.byKey(const Key('deceased-add')));
    await _settle(t, 800);
    await t.enterText(find.byType(TextField), 'Giuse Nguyễn Văn A — ông nội');
    await t.tap(find.text('Thêm'));
    await _settle(t, 1200);
    expect(AppState.i.progress.deceased, ['Giuse Nguyễn Văn A — ông nội']);
    expect(find.text('Giuse Nguyễn Văn A — ông nội'), findsWidgets);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('Thanh chọn mùa: xem trước trải nghiệm khác; Tháng Hoa dâng hoa', (t) async {
    await _boot(t, AgeGroup.chienCon, DateTime(2026, 5, 10));
    await pumpPhone(t, const SeasonScreen());
    await _settle(t);
    expect(_title('🌸 Tháng Hoa'), findsOneWidget);
    await _tapVisible(t, find.byKey(const Key('may-offer')));
    await _settle(t, 1800);
    expect(AppState.i.extraGet<List>('mayFlowers'), ['2026-05-10']);
    await _selectMode(t, SeasonMode.tet);
    await _settle(t);
    expect(_title('🧧 Tết'), findsOneWidget);
    expect(find.textContaining('Đang xem trước'), findsOneWidget);
    await t.tap(find.byKey(const Key('tet-tree')));
    await _settle(t, 800);
    expect(AppState.i.extraGet<Map>('tetLoc'), isNull);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('Phục Sinh: ghi một niềm vui Alleluia', (t) async {
    await _boot(t, AgeGroup.chungNhan, DateTime(2026, 4, 20));
    await pumpPhone(t, const SeasonScreen());
    await _settle(t, 2800);
    expect(find.textContaining('Ngày thứ 16'), findsOneWidget);
    await _tapVisible(t, find.byKey(const Key('alleluia-add')));
    await _settle(t, 800);
    await t.enterText(find.byType(TextField), 'Cả nhà đi lễ');
    await t.tap(find.text('Alleluia!').last);
    await _settle(t, 1200);
    expect(AppState.i.extraGet<Map>('alleluiaJoys'), {'2026-04-20': 'Cả nhà đi lễ'});
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('Màu áo lễ: đoán màu ngày mai', (t) async {
    await _boot(t, AgeGroup.chienCon, DateTime(2026, 10, 12));
    await pumpPhone(t, const SeasonScreen());
    await _settle(t);
    await _tapVisible(t, find.byKey(const Key('color-quiz')));
    await _settle(t, 800);
    final answer = Liturgy.of(DateTime(2026, 10, 13)).color;
    await t.tap(find.byKey(Key('quiz-${answer.name}')));
    await _settle(t, 800);
    expect(find.textContaining('Đúng rồi'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  for (final size in [phoneSize, smallPhoneSize]) {
    for (final g in AgeGroup.values) {
      testWidgets('Lịch phụng vụ · ${g.name} · ${size.width.toInt()}dp', (t) async {
        await _boot(t, g, DateTime(2026, 10, 12));
        final p = AppState.i.active!;
        p.birthday = '2016-10-20';
        p.patronFeast = '03-19';
        AppState.i.updateProfile(p);
        await pumpPhone(t, const LiturgicalCalendarScreen(), size: size);
        await _settle(t);
        expect(find.text('Tháng Mười, 2026'), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.tap(find.byKey(const Key('cal-day-2026-10-20')));
        await _settle(t, 800);
        expect(find.textContaining('Sinh nhật'), findsWidgets);
        expect(find.text('Năm Chúa Nhật A'), findsOneWidget);
        await t.tap(find.text('Đóng'));
        await _settle(t, 600);
        for (var k = 0; k < 2; k++) {
          await t.tap(find.byKey(const Key('cal-next')));
          await _settle(t, 500);
        }
        expect(find.text('Tháng Mười Hai, 2026'), findsOneWidget);
        await t.tap(find.byKey(const Key('cal-day-2026-12-25')));
        await _settle(t, 800);
        expect(find.text('Chúa Giáng Sinh'), findsWidgets);
        expect(find.text('Năm Chúa Nhật B'), findsOneWidget);
        await t.tap(find.text('Đóng'));
        await _settle(t, 600);
        await _scrollThrough(t);
        expect(t.takeException(), isNull);
        await _done(t);
      });
    }
  }

  testWidgets('Giảm chuyển động: các mùa vẫn chạy, không hoạt cảnh lặp', (t) async {
    await _boot(t, AgeGroup.chungNhan, DateTime(2026, 12, 3));
    Content.i.seasons = _testSeasons;
    AppState.i.setReduceMotion(true);
    addTearDown(() => AppState.i.setReduceMotion(false));
    for (final day in [DateTime(2026, 12, 3), DateTime(2026, 3, 4), DateTime(2026, 2, 17), DateTime(2026, 4, 20), DateTime(2026, 5, 10)]) {
      AppState.i.clock = () => day;
      await pumpPhone(t, SeasonScreen(key: ValueKey(day)), size: smallPhoneSize);
      await _settle(t, 800);
      expect(t.takeException(), isNull, reason: '$day');
      await _scrollThrough(t);
    }
    AppState.i.clock = () => DateTime(2026, 3, 4);
    await pumpPhone(t, const SeasonScreen(key: ValueKey('lent')), size: smallPhoneSize);
    expect(_title('🌵 Mùa Chay'), findsOneWidget);
    await _settle(t, 600);
    await _tapVisible(t, find.byKey(const Key('lent-add-bean')));
    await _settle(t, 600);
    expect(AppState.i.lentBeanTotal, 1);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  for (final g in AgeGroup.values) {
    testWidgets('Chữ to (×1.3) · ${g.name} · 360dp: các mùa và lịch không tràn', (t) async {
      await _boot(t, g, DateTime(2026, 12, 3));
      Content.i.saints = const [];
      Content.i.seasons = _testSeasons;
      Widget big(Widget w) => Builder(
            builder: (c) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)), child: w),
          );
      for (final day in [..._dates.values, ..._moreDates.values]) {
        AppState.i.clock = () => day;
        await pumpPhone(t, big(SeasonScreen(key: ValueKey(day))), size: smallPhoneSize);
        await _settle(t, 1200);
        expect(t.takeException(), isNull, reason: '$day');
        await _scrollThrough(t);
        await pumpPhone(t, big(const Scaffold(body: Padding(padding: EdgeInsets.all(16), child: SeasonHomeCard()))), size: smallPhoneSize);
        await _settle(t, 600);
        expect(t.takeException(), isNull, reason: 'home card $day');
      }
      await pumpPhone(t, big(const LiturgicalCalendarScreen()), size: smallPhoneSize);
      await _settle(t, 800);
      expect(t.takeException(), isNull);
      await _scrollThrough(t);
      await _done(t);
    });
  }
}
