import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/models.dart';
import 'package:hocgiaoly_v1/features/explore/church/church_painter.dart';
import 'package:hocgiaoly_v1/features/explore/church/church_screen.dart';
import 'package:hocgiaoly_v1/features/explore/common/explore_common.dart';
import 'package:hocgiaoly_v1/features/explore/common/explore_extras.dart';
import 'package:hocgiaoly_v1/features/explore/creative/creative_hub.dart';
import 'package:hocgiaoly_v1/features/explore/creative/drawing.dart';
import 'package:hocgiaoly_v1/features/explore/creative/drawing_board.dart';
import 'package:hocgiaoly_v1/features/explore/creative/letter_screen.dart';
import 'package:hocgiaoly_v1/features/explore/explore_hub.dart';
import 'package:hocgiaoly_v1/features/explore/imaginative_prayer.dart';
import 'package:hocgiaoly_v1/features/explore/sacrament_wheel.dart';
import 'package:hocgiaoly_v1/features/explore/scenario_screen.dart';
import 'package:hocgiaoly_v1/features/explore/stories_screen.dart';
import 'package:hocgiaoly_v1/features/explore/timeline_screen.dart';
import 'package:hocgiaoly_v1/features/explore/why_box.dart';

import 'helpers.dart';

final _today = DateTime(2026, 10, 12);

/// Nội dung mẫu cho test (không phụ thuộc explore.json đang được soạn song song).
ExploreContent fixture() => const ExploreContent(
      stories: [
        BibleStory(
            's1',
            'Người cha nhân hậu',
            'Lc 15,11-32',
            '👨‍👦',
            [
              StoryPage('Một người cha có hai con trai. Ông thương hai con lắm.', '👨‍👦‍👦'),
              StoryPage('Cậu út đòi chia gia tài rồi bỏ nhà đi thật xa.', '🎒'),
              StoryPage('Người cha chạy ra ôm con.', '🤗'),
            ],
            'Người cha có đánh mắng cậu út không?'),
      ],
      churchSpots: [
        ChurchSpot('ban_tho', 'Bàn thờ', '🕯️', .5, .45, 'Nơi cử hành Thánh Lễ.', 'Bàn thờ là trung tâm của nhà thờ.'),
        ChurchSpot('nha_tam', 'Nhà Tạm', '✨', .5, .3, 'Nơi giữ Mình Thánh Chúa.', 'Đèn chầu đỏ cho biết Chúa đang ở đây.'),
        ChurchSpot('gieng_rua_toi', 'Giếng rửa tội', '💧', .15, .88, 'Nơi rửa tội.', ''),
        ChurchSpot('toa_giai_toi', 'Tòa giải tội', '🤲', .9, .55, 'Nơi lãnh Bí tích Hòa Giải.', 'Cha giải tội giữ kín mọi điều.'),
      ],
      timeline: [
        TimelineEvent('t1', 'Cựu Ước', 'Tạo dựng', 'St 1', '🌍', 'Thiên Chúa dựng nên trời đất muôn vật.'),
        TimelineEvent('t2', 'Cựu Ước', 'Ápraham', 'St 12', '⭐', 'Ông Ápraham tin vào Thiên Chúa.'),
        TimelineEvent('t3', 'Tân Ước', 'Chúa Giê-su giáng sinh', 'Lc 2', '👶', 'Con Thiên Chúa làm người.'),
        TimelineEvent('t4', 'Hội Thánh', 'Lễ Hiện Xuống', 'Cv 2', '🔥', 'Chúa Thánh Thần hiện xuống.'),
      ],
      scenarios: [
        Scenario(
            'sc1',
            'Chiếc ví ở sân nhà thờ',
            'Điều răn thứ bảy',
            {AgeGroup.chienCon, AgeGroup.chungNhan, AgeGroup.monDe},
            'start',
            {
              'start': ScenarioNode(
                  'start',
                  'Con thấy một chiếc ví rơi ở sân nhà thờ.',
                  [
                    ScenarioChoice('Mang trả cho cha xứ', 'good'),
                    ScenarioChoice('Giữ lấy cho mình', 'bad'),
                    ScenarioChoice('Lờ đi', 'bad2'),
                  ],
                  null,
                  ''),
              'good': ScenarioNode('good', 'Người mất ví rất vui và cảm ơn con.', [], true, 'Ga 15,5'),
              // Kết "chưa tốt" có sẵn lựa chọn trong nội dung.
              'bad': ScenarioNode(
                  'bad', 'Con thấy trong lòng không vui.', [ScenarioChoice('Con muốn sửa lại', 'start')], false, 'Mt 5,8'),
              // Kết "chưa tốt" không có lựa chọn → app tự thêm nút sửa lại.
              'bad2': ScenarioNode('bad2', 'Chiếc ví vẫn nằm đó.', [], false, ''),
            }),
      ],
      whyQuestions: [
        WhyQuestion('Tại sao phải đi lễ Chúa Nhật?', 'Vì Thánh Lễ là nơi ta gặp Chúa cùng cộng đoàn.', 'GLCG.231'),
        WhyQuestion('Chúa có nghe mình không?', 'Có. Chúa luôn lắng nghe.', 'GLCG.442'),
      ],
      imaginative: [
        GuidedPrayer('g1', 'Bữa sáng bên bờ hồ', 'Ga 21', ['Bạn hãy ngồi cho thoải mái.', 'Hít vào chậm, thở ra chậm.']),
      ],
      sacraments: [],
      memoryPalace: [],
    );

/// Nội dung thật trong assets/content/explore.json (nạp ở setUpAll).
late ExploreContent _real;

/// setUpApp đọc asset thật → phải chạy ngoài fake-async (runAsync), nếu không test sẽ treo.
Future<void> _setUp(WidgetTester t, AgeGroup g, {bool empty = false, bool real = false}) async {
  await t.runAsync(() => setUpApp(group: g, today: _today));
  Content.i.explore = empty ? ExploreContent.empty : (real ? _real : fixture());
}

Future<void> _pump(WidgetTester t, Widget w, {Size size = phoneSize, double scale = 1}) async {
  final dark = AppState.i.group == AgeGroup.monDe;
  final child = scale == 1
      ? w
      : Builder(builder: (c) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: w));
  // Xoá cây cũ (kể cả các route đã đẩy) trước khi bơm màn mới.
  await t.pumpWidget(const SizedBox());
  await pumpPhone(t, child, size: size, brightness: dark ? Brightness.dark : Brightness.light);
}

/// Đẩy thời gian qua các hoạt cảnh có trễ (flutter_animate) + hẹn giờ lưu của AppState.
Future<void> _settle(WidgetTester t, [int ms = 1200]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  const sizes = {'phone': phoneSize, 'small': smallPhoneSize};
  setUpAll(() async {
    await setUpApp(today: _today);
    _real = Content.i.explore;
    await ExploreExtras.load();
  });

  group('Hub Khám phá', () {
    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: không tràn, đúng lối vào', (t) async {
          await _setUp(t, g);
          await _pump(t, const ExploreHubScreen(), size: s.value, scale: g.textScale);
          await _settle(t);
          expect(t.takeException(), isNull);
          expect(find.byKey(const ValueKey('hub-stories')), g == AgeGroup.monDe ? findsNothing : findsOneWidget);
          expect(find.byKey(const ValueKey('hub-why')), g == AgeGroup.monDe ? findsOneWidget : findsNothing);
          expect(find.byKey(const ValueKey('hub-scenarios')), g == AgeGroup.chienCon ? findsNothing : findsOneWidget);
          await t.scrollUntilVisible(find.byKey(const ValueKey('hub-family')), 200, scrollable: find.byType(Scrollable).first);
          await _settle(t, 600);
          expect(find.byKey(const ValueKey('hub-family')), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }

      testWidgets('${g.name}: mở được mọi lối vào (máy nhỏ)', (t) async {
        await _setUp(t, g);
        await _pump(t, const ExploreHubScreen(), size: smallPhoneSize);
        await _settle(t);
        final ids = ['stories', 'church', 'creative', 'family', 'timeline', 'sacraments', 'scenarios', 'imaginative', 'why'];
        for (final id in ids) {
          final f = find.byKey(ValueKey('hub-$id'));
          // Về đầu danh sách rồi mới cuộn xuống tìm (lượt trước có thể đã cuộn qua mục này).
          await t.drag(find.byType(Scrollable).first, const Offset(0, 3000));
          await _settle(t, 400);
          try {
            await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first, maxScrolls: 15);
          } catch (_) {
            continue; // mục không có trong hồ sơ này
          }
          await t.ensureVisible(f); // có thể đang nằm phía trên (đã cuộn xuống ở lượt trước)
          await t.pump(const Duration(milliseconds: 50));
          await t.tap(f);
          await _settle(t, 900);
          expect(t.takeException(), isNull, reason: 'Mở $id');
          await t.pageBack();
          await _settle(t, 600);
        }
      });
    }
  });

  group('Nội dung rỗng → "đang được soạn"', () {
    for (final s in sizes.entries) {
      testWidgets('các màn không lỗi khi explore.json rỗng · ${s.key}', (t) async {
        await _setUp(t, AgeGroup.chungNhan, empty: true);
        for (final w in <Widget>[
          const StoriesScreen(),
          const TimelineScreen(),
          const ScenarioListScreen(),
          const ImaginativeListScreen(),
          const WhyBoxScreen(),
        ]) {
          await _pump(t, w, size: s.value);
          await _settle(t, 800);
          expect(t.takeException(), isNull);
          expect(find.text('Nội dung đang được soạn'), findsOneWidget, reason: '${w.runtimeType}');
        }
        await _pump(t, const ChurchScreen(), size: s.value);
        await _settle(t, 800);
        expect(t.takeException(), isNull);
        expect(find.text('Các điểm khám phá đang được soạn'), findsOneWidget);
        await _pump(t, const SacramentWheelScreen(), size: s.value);
        await _settle(t, 1600);
        expect(t.takeException(), isNull);
        expect(find.textContaining('đang được soạn'), findsWidgets);
      });
    }
  });

  group('#61 Khám phá nhà thờ', () {
    test('điểm nóng được neo vào đồ vật vẽ sẵn theo id/tên', () {
      final spots = fixture().churchSpots;
      expect(churchAnchorKey(spots[0]), 'altar');
      expect(churchAnchorKey(spots[1]), 'tabernacle');
      expect(churchAnchorKey(spots[2]), 'font');
      expect(churchAnchorKey(spots[3]), 'confessional');
      expect(churchAnchorKey(const ChurchSpot('x', 'Nơi nghe giảng', '👂', .3, .3, '', '')), isNot('pews'));
      final pos = layoutChurchSpots(spots);
      expect(pos['ban_tho'], churchAnchors['altar']);
    });

    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: chạm điểm → bảng giải thích', (t) async {
          await _setUp(t, g);
          await _pump(t, const ChurchScreen(), size: s.value);
          await _settle(t, 800);
          expect(t.takeException(), isNull);
          expect(find.textContaining('Màu áo lễ hôm nay'), findsOneWidget);
          await t.tap(find.byKey(const ValueKey('spot-ban_tho')));
          await _settle(t, 800);
          expect(t.takeException(), isNull);
          expect(find.text('Nơi cử hành Thánh Lễ.'), findsOneWidget);
          // 🐑 chỉ thấy bản ngắn; 🕊️🔥 thấy thêm phần "more".
          expect(find.text('Bàn thờ là trung tâm của nhà thờ.'), g == AgeGroup.chienCon ? findsNothing : findsOneWidget);
          expect(extraIds(churchSeenKey), contains('ban_tho'));
          await t.tap(find.byKey(const ValueKey('spot-nha_tam')));
          await _settle(t, 800);
          expect(find.text('Nơi giữ Mình Thánh Chúa.'), findsOneWidget);
          expect(find.text('2'), findsWidgets);
          expect(t.takeException(), isNull);
        });
      }
    }
  });

  group('#62 Con sẽ làm gì?', () {
    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: chọn nhánh, sửa lại, kết thúc tốt', (t) async {
          await _setUp(t, g);
          final sc = fixture().scenarios.first;
          await _pump(t, ScenarioPlayScreen(scenario: sc), size: s.value);
          await _settle(t, 1000);
          expect(t.takeException(), isNull);
          expect(find.text('Con thấy một chiếc ví rơi ở sân nhà thờ.'), findsOneWidget);
          // Nhánh chưa tốt → lời khích lệ dịu dàng + nút sửa lại.
          await t.tap(find.byKey(const ValueKey('choice-1')));
          await _settle(t, 1200);
          expect(t.takeException(), isNull);
          expect(find.text('Con thấy trong lòng không vui.'), findsOneWidget);
          // Lựa chọn của nội dung ở nút kết.
          final fix = find.byKey(const ValueKey('choice-0'));
          await t.ensureVisible(fix);
          await t.pump();
          expect(find.text('Con muốn sửa lại'), findsOneWidget);
          await t.tap(fix);
          await _settle(t, 1200);
          expect(find.text('Con thấy một chiếc ví rơi ở sân nhà thờ.'), findsOneWidget);
          // Kết không có lựa chọn → nút sửa lại của app quay về chỗ rẽ gần nhất.
          await t.tap(find.byKey(const ValueKey('choice-2')));
          await _settle(t, 1200);
          expect(find.text('Chiếc ví vẫn nằm đó.'), findsOneWidget);
          final retry = find.byKey(const ValueKey('retry'));
          await t.ensureVisible(retry);
          await t.pump();
          await t.tap(retry);
          await _settle(t, 1200);
          expect(find.text('Con thấy một chiếc ví rơi ở sân nhà thờ.'), findsOneWidget);
          await t.tap(find.byKey(const ValueKey('choice-0')));
          await _settle(t, 1200);
          expect(find.text('Người mất ví rất vui và cảm ơn con.'), findsOneWidget);
          expect(extraIds(scenariosReadKey), contains('sc1'));
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('lọc tình huống theo hồ sơ', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      Content.i.explore = ExploreContent(
        stories: const [],
        churchSpots: const [],
        timeline: const [],
        scenarios: [
          ...fixture().scenarios,
          const Scenario('teen', 'Tấm ảnh chế', 'Điều răn 8', {AgeGroup.monDe}, 'start', {}),
        ],
        whyQuestions: const [],
        imaginative: const [],
        sacraments: const [],
        memoryPalace: const [],
      );
      await _pump(t, const ScenarioListScreen());
      await _settle(t);
      expect(find.byKey(const ValueKey('scenario-sc1')), findsOneWidget);
      expect(find.byKey(const ValueKey('scenario-teen')), findsNothing);
    });
  });

  group('#65 Sáng tạo', () {
    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: vẽ một nét, tô ô, đóng dấu, hoàn tác, lưu', (t) async {
          await _setUp(t, g);
          await _pump(t, const DrawingBoardScreen(template: 'cross'), size: s.value);
          await _settle(t, 600);
          expect(t.takeException(), isNull);
          final canvas = find.byKey(const ValueKey('draw-canvas'));
          final r = t.getRect(canvas);
          // Vẽ một nét bằng cọ.
          await t.tap(find.byKey(const ValueKey('tool-brush')));
          await t.pump();
          await t.dragFrom(r.topLeft + Offset(r.width * .1, r.height * .6), Offset(r.width * .3, r.height * .2));
          await t.pump();
          // Tô vùng thanh dọc của thánh giá.
          await t.tap(find.byKey(const ValueKey('tool-fill')));
          await t.pump();
          await t.tapAt(r.topLeft + Offset(r.width * .5, r.height * .6));
          await t.pump();
          // Đóng dấu.
          await t.tap(find.byKey(const ValueKey('tool-stamp')));
          await t.pump(const Duration(milliseconds: 300));
          await t.tapAt(r.topLeft + Offset(r.width * .2, r.height * .15));
          await t.pump();
          await t.tap(find.byKey(const ValueKey('draw-save')));
          await _settle(t, 800);
          final saved = loadDrawings();
          expect(saved, hasLength(1));
          expect(saved.first.items.whereType<StrokeItem>(), isNotEmpty);
          expect(saved.first.items.whereType<FillItem>(), hasLength(1));
          expect(saved.first.items.whereType<StampItem>(), hasLength(1));
          // Hoàn tác bỏ con dấu.
          await t.tap(find.byTooltip('Hoàn tác'));
          await t.pump();
          await t.tap(find.byKey(const ValueKey('draw-save')));
          await _settle(t, 2800);
          expect(loadDrawings().first.items.whereType<StampItem>(), isEmpty);
          expect(t.takeException(), isNull);
        });
      }
    }

    test('bức vẽ lưu/nạp lại qua JSON (lượng tử hoá)', () {
      final d = Drawing(id: 'x', date: '2026-10-12', template: 'star', items: [
        StrokeItem(0xFFD64545, .024, const [Offset(.1, .2), Offset(.3, .4)]),
        const StampItem('🕊️', Offset(.5, .5), .12),
        const FillItem(3, 0xFF3BA776),
      ]);
      final back = Drawing.fromJson(d.toJson())!;
      expect(back.items, hasLength(3));
      expect((back.items[0] as StrokeItem).pts[1], const Offset(.3, .4));
      expect(back.regionColors()[3], const Color(0xFF3BA776));
    });

    for (final s in sizes.entries) {
      testWidgets('hub sáng tạo + thư viện + viết thư (${s.key})', (t) async {
        await _setUp(t, AgeGroup.chienCon);
        await _pump(t, const CreativeHubScreen(), size: s.value, scale: 1.15);
        await _settle(t);
        expect(t.takeException(), isNull);
        await _pump(t, const MyCreationsScreen(), size: s.value);
        await _settle(t);
        expect(t.takeException(), isNull);
        await _pump(t, const LetterScreen(), size: s.value);
        await _settle(t);
        expect(t.takeException(), isNull);
        await t.enterText(find.byKey(const ValueKey('letter-0')), 'bố mẹ');
        await t.pump();
        await t.tap(find.text('Gửi thư'));
        await _settle(t, 3000);
        expect(AppState.i.progress.journal.where((e) => e.kind == 'letter'), hasLength(1));
        expect(t.takeException(), isNull);
      });
    }
  });

  group('#57 #60 #63 #67', () {
    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: đọc truyện tới cuối', (t) async {
          await _setUp(t, g);
          final story = fixture().stories.first;
          await _pump(t, StoryReaderScreen(story: story), size: s.value);
          await _settle(t, 600);
          expect(t.takeException(), isNull);
          await t.tap(find.text('Bắt đầu'));
          await _settle(t, 800);
          expect(find.text(story.pages.first.text), findsOneWidget);
          // Trang 1 → 3 truyện, rồi sang trang câu hỏi.
          for (var i = 0; i < 3; i++) {
            await t.tap(find.text('Trang sau'));
            await _settle(t, 700);
            expect(t.takeException(), isNull);
          }
          expect(find.text('Người cha có đánh mắng cậu út không?'), findsWidgets);
          await t.tap(find.text('Trang sau'));
          await _settle(t, 800);
          await t.tap(find.textContaining(g == AgeGroup.chienCon ? 'Xong rồi' : 'Hoàn thành'));
          await _settle(t, 600);
          expect(extraIds(storiesReadKey), contains('s1'));
        });

        testWidgets('${g.name} · ${s.key}: dòng thời gian + bánh xe bí tích', (t) async {
          await _setUp(t, g);
          await _pump(t, const TimelineScreen(), size: s.value);
          await _settle(t, 2600);
          expect(t.takeException(), isNull);
          await t.tap(find.byKey(const ValueKey('tl-t1')));
          await _settle(t, 900);
          expect(find.text('Thiên Chúa dựng nên trời đất muôn vật.'), findsOneWidget);
          expect(extraIds(timelineSeenKey), contains('t1'));
          expect(t.takeException(), isNull);

          await _pump(t, const SacramentWheelScreen(), size: s.value);
          await _settle(t, 1800);
          expect(t.takeException(), isNull);
          final wheel = find.byKey(const ValueKey('sacrament-wheel'));
          final c = t.getCenter(wheel);
          final r = t.getSize(wheel).shortestSide / 2;
          // Kéo xoay bánh xe rồi chạm một múi.
          await t.dragFrom(c + Offset(r * .7, 0), Offset(-r * .4, r * .6));
          await _settle(t, 1500);
          await t.tapAt(c + Offset(0, r * .6));
          await _settle(t, 900);
          expect(t.takeException(), isNull);
          expect(find.textContaining('Nhóm '), findsOneWidget);
        });

        testWidgets('${g.name} · ${s.key}: cầu nguyện tưởng tượng + hộp Tại sao', (t) async {
          await _setUp(t, g);
          final p = fixture().imaginative.first;
          await _pump(t, GuidedPrayerScreen(prayer: p), size: s.value);
          await _settle(t, 600);
          expect(t.takeException(), isNull);
          await t.tap(find.text('Bỏ qua phần thở'));
          await _settle(t, 1500);
          expect(find.text(p.steps.first), findsOneWidget);
          await t.tap(find.byKey(const ValueKey('gp-pause')));
          await t.pump();
          await t.tap(find.byKey(const ValueKey('gp-next')));
          await _settle(t, 1500);
          expect(find.text(p.steps[1]), findsOneWidget);
          await t.tap(find.byKey(const ValueKey('gp-next')));
          await _settle(t, 1500);
          expect(find.text('Amen · Xong'), findsOneWidget);
          expect(t.takeException(), isNull);

          await _pump(t, const WhyBoxScreen(), size: s.value);
          await _settle(t);
          await t.tap(find.text('Tại sao phải đi lễ Chúa Nhật?'));
          await _settle(t, 800);
          expect(find.text('Vì Thánh Lễ là nơi ta gặp Chúa cùng cộng đoàn.'), findsOneWidget);
          expect(find.textContaining('GLCG.231'), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }
    }
  });

  group('Nội dung thật (explore.json)', () {
    test('explore.json đã nạp; mọi điểm nhà thờ có vị trí, không chồng nhau', () {
      if (_real.churchSpots.isEmpty) return; // nội dung chưa có thì bỏ qua
      final pos = layoutChurchSpots(_real.churchSpots);
      final list = pos.values.toList();
      // Ở khung nhỏ nhất (~228×304) các tâm cách nhau ≥ 26px để chạm đúng điểm.
      for (var i = 0; i < list.length; i++) {
        for (var j = i + 1; j < list.length; j++) {
          final d = Offset((list[i].dx - list[j].dx) * 228, (list[i].dy - list[j].dy) * 304).distance;
          expect(d, greaterThan(26), reason: '${pos.keys.elementAt(i)} ↔ ${pos.keys.elementAt(j)}');
        }
      }
      expect(ExploreExtras.imaginativeFor(AgeGroup.monDe).length, greaterThanOrEqualTo(1));
    });

    for (final g in AgeGroup.values) {
      for (final s in sizes.entries) {
        testWidgets('${g.name} · ${s.key}: chạm từng điểm nhà thờ', (t) async {
          await _setUp(t, g, real: true);
          await _pump(t, const ChurchScreen(), size: s.value, scale: g.textScale);
          await _settle(t, 800);
          for (final spot in _real.churchSpots) {
            await t.tap(find.byKey(ValueKey('spot-${spot.id}')), warnIfMissed: false);
            await _settle(t, 500);
            expect(t.takeException(), isNull, reason: spot.id);
            expect(find.text(spot.name), findsWidgets, reason: 'Chạm ${spot.id} phải mở đúng bảng');
            await t.tap(find.byTooltip('Đóng'));
            await _settle(t, 400);
          }
          expect(extraIds(churchSeenKey).length, _real.churchSpots.length);
        });
      }

      testWidgets('${g.name}: đọc hết mọi truyện, mọi trang (máy nhỏ)', (t) async {
        await _setUp(t, g, real: true);
        for (final story in _real.stories) {
          await _pump(t, StoryReaderScreen(story: story), size: smallPhoneSize, scale: g.textScale);
          await _settle(t, 500);
          await t.tap(find.text('Bắt đầu'));
          await _settle(t, 700);
          for (var i = 0; i < story.pages.length + (story.question.isEmpty ? 0 : 1); i++) {
            expect(t.takeException(), isNull, reason: '${story.id} trang $i');
            await t.tap(find.text('Trang sau'));
            await _settle(t, 700);
          }
          expect(t.takeException(), isNull, reason: story.id);
        }
      });

      testWidgets('${g.name}: dòng thời gian + mọi bí tích + hộp Tại sao (máy nhỏ)', (t) async {
        await _setUp(t, g, real: true);
        await _pump(t, const TimelineScreen(), size: smallPhoneSize, scale: g.textScale);
        await _settle(t, 3000);
        expect(t.takeException(), isNull);
        if (_real.timeline.isNotEmpty) {
          await t.tap(find.byKey(ValueKey('tl-${_real.timeline.first.id}')));
          await _settle(t, 900);
          for (var i = 1; i < _real.timeline.length; i++) {
            await t.tap(find.byIcon(Icons.arrow_forward_rounded));
            await _settle(t, 600);
            expect(t.takeException(), isNull, reason: _real.timeline[i].id);
          }
        }

        await _pump(t, const SacramentWheelScreen(), size: smallPhoneSize, scale: g.textScale);
        await _settle(t, 1800);
        final wheel = find.byKey(const ValueKey('sacrament-wheel'));
        final c = t.getCenter(wheel);
        final r = t.getSize(wheel).shortestSide / 2 - 12;
        final n = _real.sacraments.isEmpty ? 7 : _real.sacraments.length;
        final seen = <String>{};
        for (var i = 0; i < n; i++) {
          // Chạm múi ngay bên phải kim chỉ → bánh xe xoay múi đó lên đỉnh.
          final a = -pi / 2 + 2 * pi / n;
          await t.tapAt(c + Offset(cos(a), sin(a)) * r * .7 + const Offset(0, 6));
          await _settle(t, 900);
          expect(t.takeException(), isNull);
          for (final sac in _real.sacraments) {
            if (find.text(sac.name).evaluate().isNotEmpty) seen.add(sac.id);
          }
        }
        expect(seen.length, greaterThanOrEqualTo(n - 1));

        await _pump(t, const WhyBoxScreen(), size: smallPhoneSize, scale: g.textScale);
        await _settle(t);
        for (final w in _real.whyQuestions) {
          final f = find.text(w.q);
          await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
          await t.tap(f);
          await _settle(t, 600);
          expect(t.takeException(), isNull, reason: w.q);
          await t.tap(f);
          await _settle(t, 500);
        }
      });

      testWidgets('${g.name}: mọi tình huống + cầu nguyện tưởng tượng (máy nhỏ)', (t) async {
        await _setUp(t, g, real: true);
        for (final sc in scenariosForGroup(g)) {
          for (final pick in [0, -1]) {
            await _pump(t, ScenarioPlayScreen(scenario: sc), size: smallPhoneSize, scale: g.textScale);
            await _settle(t, 1000);
            for (var step = 0; step < 8; step++) {
              final choices = find
                  .byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('choice-'));
              if (choices.evaluate().isEmpty || find.text('Xong').evaluate().isNotEmpty) break;
              final target = pick == 0 ? choices.first : choices.last;
              await t.ensureVisible(target);
              await t.pump();
              await t.tap(target);
              await _settle(t, 1100);
              expect(t.takeException(), isNull, reason: '${sc.id} bước $step');
            }
          }
          expect(extraIds(scenariosReadKey), contains(sc.id));
        }
        for (final p in ExploreExtras.imaginativeFor(g)) {
          await _pump(t, GuidedPrayerScreen(prayer: p), size: smallPhoneSize, scale: g.textScale);
          await _settle(t, 500);
          await t.tap(find.text('Bỏ qua phần thở'));
          await _settle(t, 1200);
          for (var i = 0; i < p.steps.length; i++) {
            expect(t.takeException(), isNull, reason: '${p.id} bước $i');
            await t.tap(find.byKey(const ValueKey('gp-next')));
            await _settle(t, 1100);
          }
          expect(find.text('Amen · Xong'), findsOneWidget);
        }
      });
    }
  });

  testWidgets('tôn trọng "giảm chuyển động" (disableAnimations)', (t) async {
    await _setUp(t, AgeGroup.chienCon);
    for (final w in <Widget>[
      const ExploreHubScreen(),
      const ChurchScreen(),
      const TimelineScreen(),
      StoryReaderScreen(story: fixture().stories.first),
      const SacramentWheelScreen(),
    ]) {
      await t.pumpWidget(const SizedBox());
      await pumpPhone(
        t,
        Builder(builder: (c) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: true), child: w)),
        size: smallPhoneSize,
      );
      await _settle(t, 800);
      expect(t.takeException(), isNull, reason: '${w.runtimeType}');
    }
    // Không hoạt cảnh: dòng thời gian hiện đủ mốc ngay.
    await t.pumpWidget(const SizedBox());
    await pumpPhone(
        t,
        Builder(
            builder: (c) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: true), child: const TimelineScreen())));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('tl-t4')), findsOneWidget);
    await _settle(t, 800);
  });

  test('foldVi bỏ dấu tiếng Việt', () {
    expect(foldVi('Đèn Chầu_Nhà Tạm'), 'den chau nha tam');
    expect(foldVi('Giếng Rửa Tội'), 'gieng rua toi');
  });
}
