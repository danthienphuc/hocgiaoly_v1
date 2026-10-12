import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/models.dart';
import 'package:hocgiaoly_v1/core/profile.dart';
import 'package:hocgiaoly_v1/features/rewards/badges_screen.dart';
import 'package:hocgiaoly_v1/features/rewards/certificates.dart';
import 'package:hocgiaoly_v1/features/rewards/flower_basket.dart';
import 'package:hocgiaoly_v1/features/rewards/garden_hub.dart';
import 'package:hocgiaoly_v1/features/rewards/pilgrim_map.dart';
import 'package:hocgiaoly_v1/features/rewards/saint_of_day_card.dart';
import 'package:hocgiaoly_v1/features/rewards/saints_album.dart';

import 'helpers.dart';

final _today = DateTime(2026, 10, 12);

/// Thánh mẫu chỉ dùng trong test (không phải nội dung thật).
const _testSaints = [
  Saint(
    id: 't_vn',
    name: 'Thánh Thử Nghiệm Việt Nam',
    feast: '11-24',
    title: 'Tử đạo',
    vietnamese: true,
    emoji: '🇻🇳',
    short: 'Truyện thử ngắn.',
    story: 'Truyện thử dài hơn một chút cho hồ sơ Chứng Nhân Nhỏ.',
    deeper: 'Truyện thử sâu hơn cho hồ sơ Môn Đệ.',
    virtue: 'Can đảm',
    invocation: 'Lời cầu thử.',
  ),
  Saint(
    id: 't_today',
    name: 'Thánh Thử Hôm Nay',
    feast: '10-12',
    title: 'Thử',
    vietnamese: false,
    emoji: '😇',
    short: 'Truyện thử ngắn.',
    story: 'Truyện thử.',
    deeper: 'Truyện thử.',
    virtue: '',
    invocation: '',
  ),
  Saint(
    id: 't_later',
    name: 'Thánh Thử Sắp Tới',
    feast: '10-20',
    title: 'Thử',
    vietnamese: false,
    emoji: '⛪',
    short: 'Truyện thử ngắn.',
    story: '',
    deeper: '',
    virtue: '',
    invocation: '',
  ),
];

Future<void> _boot(WidgetTester t, AgeGroup g, {DateTime? day}) => t.runAsync(() => setUpApp(group: g, today: day ?? _today));

Future<void> _settle(WidgetTester t, [int ms = 1600]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Dữ liệu mẫu: vài ngày cầu nguyện, việc lành, hoa, bài đã học, kinh đã thuộc.
void _seed() {
  final s = AppState.i;
  for (final d in [5, 6, 7, 8, 9, 10, 12]) {
    s.clock = () => DateTime(2026, 10, d);
    s.completeEncounter(morning: true);
  }
  s.clock = () => _today;
  s.completeMission('m1', text: 'Giúp mẹ rửa bát');
  s.addFlower(FlowerKind.sacrifice, note: 'Nhịn kẹo');
  s.logMass();
  final lv = s.level!;
  final firstPart = lv.parts.firstWhere((p) => lv.lessonsInPart(p.num).isNotEmpty);
  for (final l in lv.lessonsInPart(firstPart.num)) {
    s.completeLesson(l.id);
  }
  s.markMemorized('kinh_lay_cha');
}

final _vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);

Future<void> _scrollThrough(WidgetTester t) async {
  for (var i = 0; i < 14; i++) {
    if (_vertical.evaluate().isEmpty) return;
    await t.drag(_vertical.first, const Offset(0, -400));
    await t.pump(const Duration(milliseconds: 150));
    expect(t.takeException(), isNull);
  }
}

void main() {
  late List<Saint> originalSaints;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });
  setUp(() => originalSaints = Content.i.saints);
  tearDown(() => Content.i.saints = originalSaints);

  for (final size in [phoneSize, smallPhoneSize]) {
    for (final g in AgeGroup.values) {
      testWidgets('Vườn/Hành trình ${g.name} ${size.width.toInt()}dp không tràn', (t) async {
        await _boot(t, g);
        Content.i.saints = _testSaints;
        _seed();
        await pumpPhone(t, const GardenHubScreen(),
            size: size, brightness: g == AgeGroup.monDe ? Brightness.dark : Brightness.light);
        await _settle(t);
        expect(t.takeException(), isNull);
        expect(find.text(g.gardenTabLabel), findsWidgets);
        await _scrollThrough(t);
        await _settle(t);
      });

      testWidgets('Album, Huy hiệu, Bản đồ, Chứng nhận, Giỏ hoa ${g.name} ${size.width.toInt()}dp', (t) async {
        await _boot(t, g);
        Content.i.saints = _testSaints;
        _seed();
        for (final screen in const <Widget>[
          SaintsAlbumScreen(),
          BadgesScreen(),
          PilgrimMapScreen(),
          CertificatesScreen(),
          FlowerBasketScreen(),
        ]) {
          await pumpPhone(t, screen, size: size, brightness: g == AgeGroup.monDe ? Brightness.dark : Brightness.light);
          await _settle(t, 2400);
          expect(t.takeException(), isNull, reason: '$screen');
          await _scrollThrough(t);
        }
        await pumpPhone(t, const Scaffold(body: SafeArea(child: Padding(padding: EdgeInsets.all(16), child: SaintOfDayCard()))), size: size);
        await _settle(t);
        expect(find.text('Thánh Thử Hôm Nay'), findsOneWidget);
        expect(t.takeException(), isNull);
        await pumpPhone(t, const SizedBox());
        await _settle(t);
      });
    }
  }

  testWidgets('Vị thánh hôm nay: khi trống hiện "đang được soạn", khi không có lễ hiện vị sắp tới', (t) async {
    await _boot(t, AgeGroup.chungNhan);
    Content.i.saints = const [];
    await pumpPhone(t, const Scaffold(body: SaintOfDayCard()));
    expect(find.textContaining('đang được soạn'), findsOneWidget);
    Content.i.saints = [_testSaints[0], _testSaints[2]];
    await pumpPhone(t, const Scaffold(body: SaintOfDayCard()));
    await _settle(t);
    expect(find.text('Thánh Thử Sắp Tới'), findsOneWidget);
    expect(find.textContaining('còn 8 ngày'), findsOneWidget);
    await pumpPhone(t, const SaintsAlbumScreen());
    await _settle(t);
    await pumpPhone(t, const SizedBox());
    await _settle(t);
  });

  testWidgets('Album: đọc hạnh thánh → mở thẻ (không ngẫu nhiên)', (t) async {
    await _boot(t, AgeGroup.chungNhan);
    Content.i.saints = _testSaints;
    await pumpPhone(t, const SaintsAlbumScreen());
    await _settle(t);
    await t.tap(find.byKey(const Key('saint-filter-vietnam')));
    await _settle(t, 800);
    expect(find.byKey(const Key('saint-tile-t_today')), findsNothing);
    await t.tap(find.byKey(const Key('saint-tile-t_vn')));
    await _settle(t);
    expect(AppState.i.progress.saints.contains('t_vn'), isFalse);
    await t.tap(find.byKey(const Key('saint-read')));
    await _settle(t, 2800);
    expect(AppState.i.progress.saints.contains('t_vn'), isTrue);
    expect(find.byKey(const Key('saint-done')), findsOneWidget);
    expect(t.takeException(), isNull);
    await pumpPhone(t, const SizedBox());
    await _settle(t, 3000);
  });

  testWidgets('Giỏ hoa: thêm hoa rồi dâng giỏ vào dịp Tháng Hoa', (t) async {
    await _boot(t, AgeGroup.chienCon);
    _seed();
    await pumpPhone(t, const FlowerBasketScreen());
    await _settle(t, 2000);
    final before = AppState.i.flowersInBasket;
    expect(before, greaterThan(0));
    await t.ensureVisible(find.byKey(const Key('add-flower-deed')));
    await _settle(t, 400);
    await t.tap(find.byKey(const Key('add-flower-deed')));
    await _settle(t, 800);
    await t.tap(find.byKey(const Key('confirm-add-flower')));
    await _settle(t, 2000);
    expect(AppState.i.flowersInBasket, before + 1);
    await t.tap(find.byKey(const Key('offer-basket')));
    await _settle(t, 800);
    await t.tap(find.byKey(const Key('occasion-Tháng Hoa dâng Mẹ')));
    await _settle(t, 600);
    expect(AppState.i.flowersInBasket, 0);
    expect(AppState.i.progress.offerings.single.occasion, 'Tháng Hoa dâng Mẹ');
    await _settle(t, 2600);
    expect(t.takeException(), isNull);
    expect(find.text('Tháng Hoa dâng Mẹ'), findsWidgets);
  });

  testWidgets('Bản đồ hành hương: đánh dấu "đã học ở lớp" → nhân vật đi tiếp', (t) async {
    await _boot(t, AgeGroup.chungNhan);
    await pumpPhone(t, const PilgrimMapScreen());
    await _settle(t, 2400);
    expect(find.text(AgeGroup.chungNhan.emoji), findsWidgets);
    await t.tap(find.byKey(const Key('map-point-1')), warnIfMissed: false);
    await _settle(t, 800);
    await t.tap(find.byKey(const Key('map-mark-done')));
    await _settle(t, 2400);
    expect(AppState.i.progress.lessonsDone.length, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('Chứng nhận: học xong một phần → xem trước', (t) async {
    await _boot(t, AgeGroup.chienCon);
    _seed();
    await pumpPhone(t, const CertificatesScreen());
    await _settle(t);
    final lv = AppState.i.level!;
    final part = lv.parts.firstWhere((p) => lv.lessonsInPart(p.num).isNotEmpty);
    await t.tap(find.byKey(Key('cert-part-${part.num}')));
    await _settle(t, 3000);
    expect(find.byType(CertificateView), findsOneWidget);
    expect(find.text('Test'), findsNothing);
    expect(find.textContaining('Giuse Test'), findsOneWidget);
    expect(t.takeException(), isNull);
    await pumpPhone(t, const SizedBox());
    await _settle(t, 3000);
  });

  test('PDF chứng nhận có phông tiếng Việt', () async {
    await setUpApp(group: AgeGroup.chungNhan, today: _today);
    final lv = AppState.i.level!;
    final data = certificateForPart(lv, lv.parts.firstWhere((p) => lv.lessonsInPart(p.num).isNotEmpty));
    final bytes = await buildCertificatePdf(data);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    expect(bytes.length, greaterThan(10000));
  });

  testWidgets('Giảm chuyển động: các màn vẫn chạy, thao tác chính vẫn được', (t) async {
    await _boot(t, AgeGroup.chienCon);
    Content.i.saints = _testSaints;
    _seed();
    AppState.i.setReduceMotion(true);
    addTearDown(() => AppState.i.setReduceMotion(false));
    for (final screen in const <Widget>[GardenHubScreen(), FlowerBasketScreen(), PilgrimMapScreen(), SaintsAlbumScreen()]) {
      await pumpPhone(t, screen, size: smallPhoneSize);
      await _settle(t, 1200);
      expect(t.takeException(), isNull, reason: '$screen');
      await _scrollThrough(t);
    }
    await pumpPhone(t, const FlowerBasketScreen(), size: smallPhoneSize);
    await _settle(t, 600);
    await t.tap(find.byKey(const Key('offer-basket')));
    await _settle(t, 800);
    await t.ensureVisible(find.byKey(const Key('occasion-Sinh nhật mẹ')));
    await _settle(t, 300);
    await t.tap(find.byKey(const Key('occasion-Sinh nhật mẹ')));
    await _settle(t, 800);
    expect(AppState.i.flowersInBasket, 0);
    expect(t.takeException(), isNull);
    await pumpPhone(t, const SizedBox());
    await _settle(t, 3000);
  });

  test('Lời trong Vườn/Mùa không gây mặc cảm', () {
    // "không bao giờ héo" là lời khích lệ đúng tinh thần — chỉ cấm các câu trách móc / doạ mất.
    const banned = ['Chúa buồn', 'phạt', 'tiếc quá', 'đứt chuỗi', 'mất chuỗi', 'thất bại', 'đã vắng'];
    final files = [
      ...Directory('lib/features/rewards').listSync(),
      ...Directory('lib/features/seasons').listSync(),
    ].whereType<File>().where((f) => f.path.endsWith('.dart'));
    for (final f in files) {
      for (final line in f.readAsLinesSync()) {
        final code = line.trimLeft();
        if (code.startsWith('//')) continue;
        for (final w in banned) {
          expect(code.contains(w), isFalse, reason: '${f.path}: "$w" trong: $code');
        }
      }
    }
  });

  for (final g in AgeGroup.values) {
    testWidgets('Chữ to (×1.3) · ${g.name} · 360dp không tràn', (t) async {
      await _boot(t, g);
      Content.i.saints = _testSaints;
      _seed();
      for (final screen in const <Widget>[
        GardenHubScreen(),
        SaintsAlbumScreen(),
        BadgesScreen(),
        PilgrimMapScreen(),
        CertificatesScreen(),
        FlowerBasketScreen(),
      ]) {
        await pumpPhone(
          t,
          Builder(
            builder: (c) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)), child: screen),
          ),
          size: smallPhoneSize,
        );
        await _settle(t, 2000);
        expect(t.takeException(), isNull, reason: '$screen');
        await _scrollThrough(t);
      }
      await pumpPhone(t, const SizedBox());
      await _settle(t, 3000);
    });
  }
}
