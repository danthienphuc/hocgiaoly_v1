import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/models.dart';
import 'package:hocgiaoly_v1/features/explore/common/explore_common.dart';
import 'package:hocgiaoly_v1/features/family/bedtime_blessing.dart';
import 'package:hocgiaoly_v1/features/family/dinner_cards.dart';
import 'package:hocgiaoly_v1/features/family/family_hub.dart';
import 'package:hocgiaoly_v1/features/family/family_prayer.dart';
import 'package:hocgiaoly_v1/features/family/grandparent_voices.dart';

import 'helpers.dart';

final _today = DateTime(2026, 10, 12);

const _cards = FamilyContent(
  ['Hôm nay điều gì làm con vui nhất?', 'Con muốn cảm ơn Chúa vì điều gì?', 'Hôm nay ai cần mình giúp?'],
  ['Xin Chúa chúc lành cho con đêm nay.', 'Xin Chúa gìn giữ con trong giấc ngủ.'],
  [],
);

/// setUpApp đọc asset thật → chạy ngoài fake-async (runAsync), nếu không test sẽ treo.
Future<void> _setUp(WidgetTester t, AgeGroup g, {FamilyContent family = FamilyContent.empty}) async {
  await t.runAsync(() => setUpApp(group: g, today: _today));
  Content.i.family = family;
}

Future<void> _pump(WidgetTester t, Widget w, {Size size = phoneSize, double scale = 1}) async {
  final dark = AppState.i.group == AgeGroup.monDe;
  final child = scale == 1
      ? w
      : Builder(builder: (c) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: w));
  await t.pumpWidget(const SizedBox());
  await pumpPhone(t, child, size: size, brightness: dark ? Brightness.dark : Brightness.light);
}

Future<void> _settle(WidgetTester t, [int ms = 1200]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  const sizes = {'phone': phoneSize, 'small': smallPhoneSize};
  late FamilyContent real;
  setUpAll(() async {
    await setUpApp(today: _today);
    real = Content.i.family;
  });

  test('chunkPrayer giữ nguyên văn mọi kinh trong prayers.json', () {
    String squash(String s) => s.replaceAll(RegExp(r'\s'), '');
    expect(Content.i.prayers, isNotEmpty);
    for (final p in Content.i.prayers) {
      final chunks = chunkPrayer(p.text);
      expect(squash(chunks.join()), squash(p.text), reason: p.id);
      expect(chunks.every((c) => c.length <= 260), isTrue, reason: p.id);
    }
    expect(chunkPrayer(Content.i.prayer('kinh_lay_cha')!.text).length, greaterThan(1));
  });

  group('FamilyHubScreen', () {
    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: không tràn, có bài của từng hồ sơ', (t) async {
          await _setUp(t, g);
          // AppState.save() (lõi) lặp danh sách hồ sơ qua các await → thêm hồ sơ ở async thật, chờ lưu xong từng lần.
          await t.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 60)); // để lần lưu của setUpApp chạy xong
            for (final (name, grp) in [('Bình', AgeGroup.chienCon), ('Chi', AgeGroup.monDe)]) {
              AppState.i.addProfile(name: name, group: grp);
              await Future<void>.delayed(const Duration(milliseconds: 60));
            }
            AppState.i.switchProfile(AppState.i.profiles.first.id);
            await Future<void>.delayed(const Duration(milliseconds: 60));
          });
          await _pump(t, const FamilyHubScreen(), size: s.value, scale: g.textScale);
          await _settle(t);
          expect(t.takeException(), isNull);
          expect(find.textContaining('Bình'), findsOneWidget);
          expect(find.text('Hỏi khi bạn ấy muốn chia sẻ'), g == AgeGroup.monDe ? findsNWidgets(2) : findsOneWidget);
          for (final k in ['fam-prayer', 'fam-dinner', 'fam-bedtime', 'fam-voices']) {
            await t.scrollUntilVisible(find.byKey(ValueKey(k)), 200, scrollable: find.byType(Scrollable).first);
          }
          await _settle(t, 600);
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('Hỏi bài: mở thẻ, lật xem đáp án nguyên văn', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      await _pump(t, const FamilyHubScreen(), size: smallPhoneSize);
      await _settle(t);
      final p = AppState.i.active!;
      final les = lessonOfProfile(p)!;
      await t.tap(find.byKey(ValueKey('ask-${p.id}')));
      await _settle(t, 800);
      expect(t.takeException(), isNull);
      expect(find.text(les.qa.first.q), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('qa-0')));
      await _settle(t, 800);
      expect(find.text(les.qa.first.a), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('#106 Giờ kinh gia đình', () {
    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: kế hoạch mặc định, chữ nguyên văn, xong → ghi kinh', (t) async {
          await _setUp(t, g);
          await _pump(t, const FamilyPrayerScreen(), size: s.value, scale: g.textScale);
          await _settle(t);
          expect(t.takeException(), isNull);
          expect(find.text('Giờ kinh tối đơn giản'), findsOneWidget);
          await t.tap(find.byKey(const ValueKey('plan-mac_dinh')));
          await _settle(t, 800);
          expect(t.takeException(), isNull);
          await t.tap(find.text('Bắt đầu'));
          await _settle(t, 800);
          expect(find.text('Con xướng'), findsOneWidget);
          expect(find.text(Content.i.prayer('dau_thanh_gia')!.text), findsOneWidget);
          final n = slideCountFor(defaultFamilyPlan);
          for (var i = 0; i < n; i++) {
            await t.tap(find.text('Tiếp'));
            await _settle(t, 600);
            expect(t.takeException(), isNull);
          }
          expect(find.text('Amen · Xong'), findsOneWidget);
          await t.tap(find.text('Amen · Xong'));
          await _settle(t, 800);
          expect(AppState.i.todayLog.prayed, containsAll(['dau_thanh_gia', 'kinh_lay_cha', 'kinh_kinh_mung', 'kinh_sang_danh']));
          expect(extraIds(familyPrayerDaysKey), contains(ymd(_today)));
          expect(familyPrayerNightsThisWeek(), 1);
        });
      }
    }

    testWidgets('xoay ngang chiếu TV: không tràn, phím mũi tên chuyển màn', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      await _pump(t, const FamilyPrayerPresenter(plan: defaultFamilyPlan), size: const Size(844, 390));
      await _settle(t, 600);
      await t.tap(find.byTooltip('Xoay ngang để chiếu TV'));
      await _settle(t, 600);
      await t.tap(find.text('Bắt đầu'));
      await _settle(t, 800);
      expect(t.takeException(), isNull);
      await t.tap(find.text('Tiếp'));
      await _settle(t, 800);
      expect(find.text('Bố mẹ xướng'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.byTooltip('Thoát chế độ TV'));
      await _settle(t, 300);
    });

    testWidgets('kế hoạch từ family.json được dùng thay mặc định', (t) async {
      await _setUp(t, AgeGroup.chienCon,
          family: const FamilyContent([], [], [
            FamilyPrayerPlan('toi', 'Kinh tối Mùa Thường Niên', '🌿', [
              FamilyPrayerItem('Cả nhà', 'kinh_an_nan_toi', null),
              FamilyPrayerItem('Bố mẹ xướng', null, 'Mỗi người nói một ý cầu nguyện.'),
            ]),
          ]));
      await _pump(t, const FamilyPrayerScreen());
      await _settle(t);
      expect(find.text('Kinh tối Mùa Thường Niên'), findsOneWidget);
      expect(find.text('Giờ kinh tối đơn giản'), findsNothing);
    });
  });

  group('#107 Thẻ bữa cơm', () {
    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: thẻ của ngày, lật thẻ, vuốt sang thẻ khác', (t) async {
          await _setUp(t, g, family: _cards);
          final deck = buildTalkDeck();
          expect(deck.first.front, pickForDay(_cards.dinnerCards, _today));
          await _pump(t, const DinnerCardsScreen(), size: s.value, scale: g.textScale);
          await _settle(t);
          expect(t.takeException(), isNull);
          expect(find.text(deck.first.front), findsWidgets);
          // Vuốt thẻ trên cùng bay đi.
          await t.drag(find.byKey(const ValueKey('dinner-top')), const Offset(-300, 20));
          await _settle(t, 800);
          expect(t.takeException(), isNull);
          // Thẻ thứ 2 là câu hỏi theo bài đang học → lật xem đáp án nguyên văn thủ bản.
          final lessonCard = deck[1];
          expect(lessonCard.id, 'lesson-q');
          expect(find.text(lessonCard.front), findsWidgets);
          await t.tap(find.byKey(const ValueKey('dinner-flip')));
          await _settle(t, 900);
          expect(find.text(lessonCard.back!), findsOneWidget);
          await t.tap(find.byKey(const ValueKey('dinner-next')));
          await _settle(t, 900);
          await t.tap(find.byKey(const ValueKey('dinner-prev')));
          await _settle(t, 900);
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('family.json rỗng: vẫn có thẻ theo bài + ghi chú đang soạn', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      await _pump(t, const DinnerCardsScreen(), size: smallPhoneSize);
      await _settle(t);
      expect(t.takeException(), isNull);
      expect(find.textContaining('đang được soạn'), findsOneWidget);
      expect(buildTalkDeck().first.id, 'lesson-q');
    });
  });

  group('#109 Chúc lành trước khi ngủ', () {
    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: đi hết các bước', (t) async {
          await _setUp(t, g);
          expect(bedtimeBlessings().length, greaterThanOrEqualTo(2));
          expect(
              bedtimeBlessings().first,
              startsWith(g == AgeGroup.monDe
                  ? 'Bố mẹ cầu cho con'
                  : g == AgeGroup.chienCon
                      ? 'Con yêu'
                      : 'Xin Chúa'));
          await _pump(t, const BedtimeBlessingScreen(), size: s.value, scale: g.textScale);
          await _settle(t, 800);
          expect(t.takeException(), isNull);
          for (var i = 0; i < 4; i++) {
            await t.tap(find.byKey(const ValueKey('bless-next')));
            await _settle(t, 1500);
            expect(t.takeException(), isNull);
          }
          expect(find.text('Chúc con ngủ ngon'), findsOneWidget);
        });
      }
    }

    test('dùng lời chúc trong family.json khi có', () async {
      Content.i.family = _cards;
      expect(bedtimeBlessings().toSet(), _cards.bedtimeBlessings.toSet());
      Content.i.family = FamilyContent.empty;
    });
  });

  group('Nội dung thật (family.json)', () {
    for (final g in AgeGroup.values) {
      testWidgets('${g.name}: mọi thẻ bữa cơm không tràn (máy nhỏ)', (t) async {
        await _setUp(t, g, family: real);
        for (final c in real.dinnerCards) {
          Content.i.family = FamilyContent([c], real.bedtimeBlessings, real.prayerPlans);
          await _pump(t, const DinnerCardsScreen(), size: smallPhoneSize, scale: g.textScale);
          await _settle(t, 400);
          expect(t.takeException(), isNull, reason: c);
          expect(find.text(c), findsWidgets);
        }
        Content.i.family = real;
        await _pump(t, const DinnerCardsScreen(), size: smallPhoneSize, scale: g.textScale);
        await _settle(t, 600);
        for (var i = 0; i < buildTalkDeck().length; i++) {
          await t.tap(find.byKey(const ValueKey('dinner-flip')));
          await _settle(t, 600);
          await t.tap(find.byKey(const ValueKey('dinner-next')));
          await _settle(t, 600);
          expect(t.takeException(), isNull);
        }
      });

      testWidgets('${g.name}: mọi lời chúc lành (máy nhỏ)', (t) async {
        await _setUp(t, g, family: real);
        await _pump(t, const BedtimeBlessingScreen(), size: smallPhoneSize, scale: g.textScale);
        await _settle(t, 600);
        for (var i = 0; i < 2; i++) {
          await t.tap(find.byKey(const ValueKey('bless-next')));
          await _settle(t, 1200);
        }
        for (var i = 0; i < real.bedtimeBlessings.length; i++) {
          expect(t.takeException(), isNull);
          await t.tap(find.byKey(const ValueKey('bless-other')));
          await _settle(t, 700);
        }
        expect(t.takeException(), isNull);
      });

      for (final size in [smallPhoneSize, const Size(740, 360)]) {
        testWidgets('${g.name} · ${size.width.toInt()}×${size.height.toInt()}: trình chiếu mọi chương trình kinh', (t) async {
          await _setUp(t, g, family: real);
          for (final plan in familyPlans()) {
            await _pump(t, FamilyPrayerPresenter(plan: plan), size: size, scale: g.textScale);
            await _settle(t, 500);
            await t.tap(find.text('Bắt đầu'));
            await _settle(t, 600);
            final n = slideCountFor(plan);
            for (var i = 0; i < n; i++) {
              expect(t.takeException(), isNull, reason: '${plan.id} màn $i');
              await t.tap(find.text('Tiếp'));
              await _settle(t, 500);
            }
            expect(find.text('Amen · Xong'), findsOneWidget, reason: plan.id);
            expect(t.takeException(), isNull);
          }
        });
      }
    }
  });

  group('#110 Giọng ông bà', () {
    for (final s in sizes.entries) {
      testWidgets('danh sách bản ghi + nút ghi âm (${s.key})', (t) async {
        await _setUp(t, AgeGroup.chungNhan);
        AppState.i.extraSet(voicesKey, [
          {'id': 'v1', 'name': 'Bà nội đọc Kinh Kính Mừng', 'file': 'v1.m4a', 'date': '2026-10-01', 'ms': 65000},
        ]);
        await _pump(t, const GrandparentVoicesScreen(), size: s.value, scale: 1.15);
        await _settle(t);
        expect(t.takeException(), isNull);
        await t.scrollUntilVisible(find.text('Bà nội đọc Kinh Kính Mừng'), 200, scrollable: find.byType(Scrollable).first);
        await _settle(t, 500);
        expect(find.text('Bà nội đọc Kinh Kính Mừng'), findsOneWidget);
        expect(find.text('1:05', findRichText: true), findsNothing);
        expect(find.textContaining('1:05'), findsOneWidget);
        expect(find.byKey(const ValueKey('voice-record')), findsOneWidget);
        expect(loadVoices().single.name, 'Bà nội đọc Kinh Kính Mừng');
      });
    }
  });
}
