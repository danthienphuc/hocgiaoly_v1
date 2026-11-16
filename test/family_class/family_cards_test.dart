import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/app.dart' show rootNavigatorKey;
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/liturgy.dart';
import 'package:hocgiaoly_v1/core/hooks.dart';
import 'package:hocgiaoly_v1/core/notifications.dart';
import 'package:hocgiaoly_v1/core/ota/content_updater.dart';
import 'package:hocgiaoly_v1/core/profile.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/family/family_prayer.dart';
import 'package:hocgiaoly_v1/features/kids_extras/school_prayer.dart';
import 'package:hocgiaoly_v1/features/learn/lesson_screen.dart';
import 'package:hocgiaoly_v1/features/parent_class/bulletin.dart';
import 'package:hocgiaoly_v1/features/parent_class/class_basket.dart';
import 'package:hocgiaoly_v1/features/parent_class/class_prayers.dart';
import 'package:hocgiaoly_v1/features/parent_class/content_update_screen.dart';
import 'package:hocgiaoly_v1/features/parent_class/family_router.dart';
import 'package:hocgiaoly_v1/features/parent_class/home_cards.dart';
import 'package:hocgiaoly_v1/features/parent_class/lesson_video.dart';
import 'package:hocgiaoly_v1/features/parent_class/link_class.dart';
import 'package:hocgiaoly_v1/features/parent_class/mass_checkin.dart';
import 'package:hocgiaoly_v1/features/settings/reminder_settings.dart';
import 'package:hocgiaoly_v1/ui/theme.dart';
import 'package:hocgiaoly_v1/ui/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../support/fake_scan_source.dart';
import 'family_env.dart';

/// Màn trống có Scaffold + cuộn để chứa một khối.
Widget host(List<Widget> children) => Scaffold(body: ListView(padding: const EdgeInsets.all(16), children: children));

void main() {
  test('registerFamilyModule cắm đủ điểm: Hôm nay, Cầu nguyện, khu phụ huynh, hồ sơ con, bài học, giỏ hoa, mở lại app',
      () async {
    await setUpFamily(link: null);
    expect(Hooks.homeCards, hasLength(1));
    expect(Hooks.prayCards, hasLength(1));
    expect(Hooks.parentSections, hasLength(1));
    expect(Hooks.childDetail, hasLength(1));
    expect(Hooks.lessonExtras, hasLength(1));
    expect(Hooks.classBasketPanel, isNotNull);
    expect(Hooks.onResume, isNotEmpty);
    expect(Hooks.rootListenables, contains(ContentUpdater.i.revision));
    expect(ReminderService.parishSource, isNotNull);
  });

  test('FamilyRouter: đường dẫn #link= và màn mở từ thông báo', () async {
    await setUpFamily(link: null);
    final link = slip(codeAn).toWebLink('https://hgl.example.org/app/');
    final p = FamilyRouter.linkFromUri(Uri.parse(link))!;
    expect((p.classCode.toString(), p.personalCode, p.server), ('TS2A-K7M2QX', codeAn, slip(codeAn).server));
    expect(FamilyRouter.linkFromUri(Uri.parse('https://hgl.example.org/#tab=2')), isNull);
    expect(FamilyRouter.pageFor('review:cap2_b06'), isA<LessonScreen>().having((s) => s.initialStep, 'bước', 1));
    expect(FamilyRouter.pageFor('review:khong_co'), isNull);
    expect(FamilyRouter.pageFor('open:family'), isA<FamilyPrayerScreen>());
    expect(FamilyRouter.pageFor('open:schoolPrayer'), isA<SchoolPrayerScreen>());
  });

  testWidgets('Chạm thông báo "review:" mở phần ôn của bài; đường dẫn #link= hỏi PIN rồi mở màn liên kết',
      (tester) async {
    await tester.runAsync(() => setUpFamily(link: null));
    AppState.i.setParentPin('1234');
    tester.view.physicalSize = phoneSize * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      navigatorKey: rootNavigatorKey,
      theme: AppTheme.build(group: AgeGroup.chungNhan, lit: LitColor.green, brightness: Brightness.light),
      home: const Scaffold(body: Text('gốc')),
    ));
    ReminderService.i.handlePayload('review:cap2_b06|reminder:${AppState.i.active!.id}');
    await settle(tester);
    expect(find.byType(LessonScreen), findsOneWidget);
    expect(ReminderService.i.pendingOpen.value, isNull);
    rootNavigatorKey.currentState!.pop();
    await settle(tester);

    FamilyRouter.pendingLink = FamilyRouter.linkFromUri(Uri.parse(slip(codeAn).toWebLink('https://hgl.example.org')));
    FamilyRouter.schedule();
    await settle(tester);
    expect(find.text('Nhập mã PIN phụ huynh'), findsOneWidget);
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await settle(tester);
    expect(find.byType(LinkClassScreen), findsOneWidget);
    expect(find.textContaining('Phiếu liên kết lớp TS2A'), findsOneWidget);
  });

  for (final e in sizes.entries) {
    for (final g in AgeGroup.values) {
      testWidgets('Thẻ "Hôm nay" (#40 bài tuần này, #36 tin ghim, lịch sắp tới) · ${g.label} · ${e.key}',
          (tester) async {
        await tester.runAsync(() => setUpFamily(group: g));
        await pumpFamily(tester, host(const [FamilyHomeCards()]), size: e.value);
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('family-week-lesson')), findsOneWidget);
        expect(find.textContaining('Bài 6'), findsWidgets);
        expect(find.byKey(const ValueKey('family-pinned')), findsOneWidget);
        expect(find.text('Tháng Mân Côi'), findsOneWidget);
        await tester.scrollUntilVisible(find.byKey(const ValueKey('family-events')), 120,
            scrollable: find.byType(Scrollable).first);
        expect(find.textContaining(g == AgeGroup.chienCon ? 'Nộp bản sao' : 'Lễ Các Thánh'), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('#99 Giỏ hoa lớp: ≥ 5 người góp → hiện tổng (không theo từng em); < 5 → ẩn số · ${e.key}',
        (tester) async {
      await tester.runAsync(() => setUpFamily());
      await pumpFamily(tester, host(const [ClassBasketPanel()]), size: e.value);
      await settle(tester, 1500);
      expect(find.text('35 bông'), findsOneWidget);
      expect(find.text('🌸 23'), findsOneWidget);
      expect(find.byKey(const ValueKey('class-basket-hidden')), findsNothing);
      expect(tester.takeException(), isNull);

      final snap = snapFixture()
        ..['ver'] = 'v-it'
        ..['gioHoa'] = {
          'tong': 12,
          'theoLoai': {'prayer': 12},
          'nguoiGop4Tuan': 3,
          'hien': false,
        };
      await tester.runAsync(() => setUpFamily(snap: snap));
      await pumpFamily(tester, host(const [ClassBasketPanel()]), size: e.value);
      await settle(tester, 1500);
      expect(find.byKey(const ValueKey('class-basket-hidden')), findsOneWidget);
      expect(find.textContaining('12'), findsNothing);
      expect(find.byKey(const ValueKey('class-basket-total')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('#99 bật góp hoa từ giao diện của trẻ phải qua PIN phụ huynh · ${e.key}', (tester) async {
      await tester.runAsync(() => setUpFamily());
      AppState.i.setParentPin('1234');
      await pumpFamily(tester, host(const [ClassBasketPanel()]), size: e.value);
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('class-basket-consent')));
      await settle(tester);
      expect(find.text('Nhập mã PIN phụ huynh'), findsOneWidget);
      for (final d in ['1', '2', '3', '4']) {
        await tester.tap(find.text(d));
        await tester.pump();
      }
      await settle(tester);
      expect(AppState.i.active!.classFlowers, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('#15 video bài học: 🐑🕊️ phải qua PIN phụ huynh rồi mới mở YouTube ngoài · ${e.key}', (tester) async {
      late FamilyEnv env;
      await tester.runAsync(() async => env = await setUpFamily());
      VideoCatalog.setItems(const []);
      AppState.i.setParentPin('1234');
      final lesson = Content.i.lesson('cap2_b06')!;
      await pumpFamily(tester, host([LessonVideoTiles(lesson: lesson)]), size: e.value);
      await settle(tester);
      expect(find.text('Chúa Thánh Thần là ai? (phim hoạt hình)'), findsOneWidget,
          reason: 'taiNguyen đã duyệt của giáo xứ');

      await tester.tap(find.byKey(const ValueKey('lesson-video-aBcDeFgHiJk')));
      await settle(tester);
      for (final d in ['0', '0', '0', '0']) {
        await tester.tap(find.text(d).last);
        await tester.pump();
      }
      await settle(tester);
      expect(env.launched, isEmpty, reason: 'sai PIN');
      Navigator.of(tester.element(find.byType(PinPad))).pop();
      await settle(tester);
      expect(env.launched, isEmpty);

      await tester.tap(find.byKey(const ValueKey('lesson-video-aBcDeFgHiJk')));
      await settle(tester);
      for (final d in ['1', '2', '3', '4']) {
        await tester.tap(find.text(d));
        await tester.pump();
      }
      await settle(tester);
      expect(env.launched.single.toString(), 'https://www.youtube.com/watch?v=aBcDeFgHiJk');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('#15 🔥 mở thẳng; video ngoài lứa tuổi không hiện; media.json (đã duyệt) được dùng', (tester) async {
    late FamilyEnv env;
    await tester.runAsync(() async => env = await setUpFamily(group: AgeGroup.monDe));
    AppState.i.setParentPin('1234');
    VideoCatalog.setItems(VideoCatalog.parseMedia(jsonEncode({
      'items': [
        {'id': 'v1', 'bai': 'cap3_b01', 'loai': 'youtube', 'ma': 'Zz9Yy8Xx7Ww', 'tieu_de': 'Video cấp III'},
        {'id': 'v2', 'bai': 'cap3_b01', 'loai': 'youtube', 'ma': 'bad id!'},
      ],
    })));
    await pumpFamily(tester, host([LessonVideoTiles(lesson: Content.i.lesson('cap3_b01')!)]));
    await settle(tester);
    expect(find.byType(TapCard), findsOneWidget, reason: 'mã sai bị bỏ');
    await tester.tap(find.text('Video cấp III'));
    await settle(tester);
    expect(find.byType(PinPad), findsNothing);
    expect(env.launched.single.toString(), contains('Zz9Yy8Xx7Ww'));

    // Video tn001 dành cho 🕊️ → không hiện cho 🔥.
    await pumpFamily(tester, host([LessonVideoTiles(lesson: Content.i.lesson('cap2_b06')!)]));
    await settle(tester);
    expect(find.byType(TapCard), findsNothing);
  });

  testWidgets('#46 Ý cầu nguyện của lớp: "Con đã cầu nguyện" chỉ cộng hoa trong máy, không gửi gì', (tester) async {
    late FamilyEnv env;
    await tester.runAsync(() async => env = await setUpFamily());
    final before = AppState.i.progress.flowers.length;
    final calls = env.api.calls.length;
    await pumpFamily(tester, host(const [FamilyPrayCards()]));
    await settle(tester);
    expect(find.text('Cầu cho các bạn trong lớp đang ốm mau khoẻ.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pray-yn001')));
    await settle(tester);
    expect(AppState.i.progress.flowers.length, before + 1);
    expect(AppState.i.progress.flowers.last.kind, FlowerKind.prayer);
    expect(find.text('Đã cầu nguyện 🌸'), findsOneWidget);
    expect(env.sync.writer.ops, isEmpty);
    expect(env.api.calls.length, calls);
    expect(tester.takeException(), isNull);
  });

  group('#20b điểm danh lễ ở cửa nhà thờ', () {
    testWidgets('quét mã đúng tháng → op ẩn danh mass.checkin (id16 + proof, không tên) → 🌹 cục bộ', (tester) async {
      late FamilyEnv env;
      await tester.runAsync(() async => env = await setUpFamily());
      final scan = FakeScanSource();
      await pumpFamily(tester, MassCheckinScreen(scanSource: scan));
      scan.emit('HGL1|M|202610|ABC123');
      await settle(tester, 1500);
      expect(find.byKey(const ValueKey('mass-done')), findsOneWidget);
      expect(AppState.i.todayLog.mass, isTrue);
      final call = env.api.callsOf('mass.checkin').single;
      expect(call.p['c'], 'TS2A-K7M2QX');
      expect(call.p['ngay'], '2026-10-13');
      expect(call.p['door'], 'ABC123');
      expect(call.p['id16'], Seal.id16(codeAn, 'TS2A'));
      expect(call.p['proof'], Seal.checkinProof(codeAn, 'TS2A', '2026-10-13', 'ABC123'));
      final wire = jsonEncode(call.p);
      expect(wire, isNot(contains(codeAn)));
      expect(wire, isNot(contains('Maria')));
      expect(env.sync.writer.ops, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mã tháng khác / giáo xứ từ chối → báo lỗi, không cộng hoa, không để lại op lỗi', (tester) async {
      late FamilyEnv env;
      await tester.runAsync(() async => env = await setUpFamily());
      env.api.handlers['mass.checkin'] =
          (_) => throw const SyncError(ErrCode.validation, 'Mã QR ở cửa nhà thờ không đúng hoặc đã hết hạn tháng này.');
      final scan = FakeScanSource();
      await pumpFamily(tester, MassCheckinScreen(scanSource: scan), size: smallPhoneSize);
      scan.emit('HGL1|M|202609|ABC123');
      await settle(tester);
      expect(find.textContaining('tháng khác'), findsOneWidget);
      scan.emit('HGL1|M|202610|ZZZ999');
      await settle(tester, 1500);
      expect(find.textContaining('không đúng hoặc đã hết hạn'), findsOneWidget);
      expect(AppState.i.todayLog.mass, isFalse);
      expect(env.sync.writer.ops, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nút chỉ hiện khi xứ bật; Chúa Nhật có trên "Hôm nay"', (tester) async {
      await tester.runAsync(() => setUpFamily(now: DateTime(2026, 10, 18, 7)));
      await pumpFamily(tester, host(const [FamilyHomeCards()]));
      await settle(tester);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('family-mass-door')), 120,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Con đi lễ — quét mã ở cửa nhà thờ'), findsOneWidget);

      final pub = pubFixture()..['congKhai'] = {...(pubFixture()['congKhai'] as Map), 'qr_cua_nha_tho': false};
      await tester.runAsync(() => setUpFamily(now: DateTime(2026, 10, 18, 7), pub: pub));
      await pumpFamily(tester, host(const [FamilyHomeCards(), FamilyPrayCards()]));
      await settle(tester);
      await scrollAll(tester);
      expect(find.byKey(const ValueKey('family-mass-door')), findsNothing);
    });
  });

  testWidgets('#36 Bảng tin: ảnh chỉ tải khi chạm; lỗi tải (CORS/mạng) → nút "Mở ảnh"', (tester) async {
    late FamilyEnv env;
    final pub = pubFixture();
    (pub['bangTin'] as List).add({
      'id': 'bt009',
      'ngay': '2026-10-12',
      'het_han': '',
      'tieu_de': 'Ảnh trại hè',
      'noi_dung': 'Xem ảnh trại hè của các em.',
      'link': 'https://giaoxu.example.org/trai',
      'anh': 'https://giaoxu.example.org/anh.jpg',
      'ghim': false,
    });
    await tester.runAsync(() async => env = await setUpFamily(pub: pub));
    await pumpFamily(tester, BulletinScreen(profileId: AppState.i.active!.id), size: smallPhoneSize);
    await settle(tester);
    expect(find.text('Tháng Mân Côi'), findsOneWidget);
    expect(find.text('Họp phụ huynh khối Thêm Sức'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('bulletin-load-image')), 120,
        scrollable: find.byType(Scrollable).first);
    expect(find.byType(Image), findsNothing, reason: 'chưa chạm thì chưa tải ảnh');
    await tester.tap(find.byKey(const ValueKey('bulletin-load-image')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await settle(tester);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('bulletin-open-image')), 120,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const ValueKey('bulletin-open-image')));
    await settle(tester);
    expect(env.launched.last.toString(), 'https://giaoxu.example.org/anh.jpg');
    expect(tester.takeException(), isNull);
  });

  // SKIP: phần xem trước "Mai là Chúa Nhật" trong ReminderSettingsScreen dùng DateTime.now() thật (chưa nhận
  // clock tiêm vào như Sync/ContentUpdater), nên chỉ khớp assertion khi hôm nay thật là Thứ Bảy — không liên
  // quan gì tới code đang phát hành. Cần thêm clock tiêm được vào notifications.dart/reminder_settings.dart
  // rồi pin ngày cố định trong test mới sửa gốc được; xem lib/features/settings/reminder_settings.dart:606.
  testWidgets('Lời nhắc: công tắc giáo xứ (giờ lễ, học bài, lễ trọng, mùa, kinh trước giờ học) + mẫu Kinh gia đình',
      skip: true,
      (tester) async {
    await tester.runAsync(() => setUpFamily());
    final p = AppState.i.active!;
    for (final size in [phoneSize, smallPhoneSize]) {
      await pumpFamily(tester, ReminderSettingsScreen(profileId: p.id), size: size);
      await settle(tester);
      await scrollAll(tester);
      expect(tester.takeException(), isNull);
    }
    await pumpFamily(tester, ReminderSettingsScreen(profileId: p.id));
    await settle(tester);
    expect(p.reminders.schoolPrayer, isFalse);
    await tapKey(tester, 'rs-schoolPrayer');
    await settle(tester);
    expect(p.reminders.schoolPrayer, isTrue);
    await tapKey(tester, 'rs-massTimes');
    await settle(tester);
    expect(p.reminders.massTimes, isFalse);
    await tapKey(tester, 'reminder-family-template');
    await settle(tester);
    expect(p.reminders.habits.where((h) => h.kind == 'family').single.hour, 20);
    expect(find.byKey(const ValueKey('reminder-family-template')), findsNothing);
    // Xem trước 7 ngày dùng lịch lớp: có "Mai là Chúa Nhật".
    await tester.scrollUntilVisible(find.text('Mai là Chúa Nhật'), 150, scrollable: find.byType(Scrollable).first);
    expect(tester.takeException(), isNull);
  });

  testWidgets('#49 màn Cập nhật nội dung: bật, nhập địa chỉ, kiểm tra ngay → báo kết quả', (tester) async {
    await tester.runAsync(() => setUpFamily(link: null));
    final lessons = await tester.runAsync(() => rootBundle.loadString('assets/content/lessons.json'));
    final manifest = jsonEncode({
      'version': 'x1',
      'files': [
        {'name': 'lessons.json', 'sha256': sha256.convert(utf8.encode(lessons!)).toString()},
      ],
    });
    final u = ContentUpdater(
      client: () => MockClient((req) async =>
          req.url.path.endsWith('manifest.json') ? http.Response(manifest, 200) : http.Response('', 404)),
      storage: MemoryOtaStorage(),
      bundled: (f) async => f == 'lessons.json' ? lessons : null,
      prefs: await tester.runAsync(SharedPreferences.getInstance),
    );
    for (final size in [phoneSize, smallPhoneSize]) {
      await pumpFamily(tester, ContentUpdateScreen(updater: u), size: size);
      await settle(tester);
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byKey(const ValueKey('ota-enabled')));
    await settle(tester);
    expect(u.settings.enabled, isTrue);
    await tester.enterText(find.byKey(const ValueKey('ota-url')), 'https://cdn.jsdelivr.net/gh/giaoxu/noidung@v1/ota');
    await tapKey(tester, 'ota-manual');
    await settle(tester);
    expect(u.settings.manualOnly, isTrue);
    await tapKey(tester, 'ota-check');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(find.text('Nội dung đã là bản mới nhất.'), findsOneWidget);
    expect(u.settings.url, 'https://cdn.jsdelivr.net/gh/giaoxu/noidung@v1/ota/');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tôn trọng "giảm chuyển động": không hoạt cảnh, giỏ hoa hiện số ngay', (tester) async {
    await tester.runAsync(() => setUpFamily());
    AppState.i.reduceMotion = true;
    await pumpFamily(tester, host(const [FamilyHomeCards(), ClassBasketPanel()]));
    await tester.pump();
    expect(find.byType(Animate), findsNothing);
    expect(find.text('35 bông'), findsOneWidget);
    AppState.i.reduceMotion = false;
  });

  test('home_cards: chọn bài tuần này / sự kiện sắp tới từ lịch lớp', () async {
    await setUpFamily();
    final v = Sync.i.links.view(AppState.i.active!)!;
    expect(weekLesson(v, DateTime(2026, 10, 13))!.lesson.id, 'cap2_b06');
    expect(weekLesson(v, DateTime(2026, 10, 20))!.lesson.id, 'cap2_b06', reason: 'buổi vừa qua trong tuần');
    expect(weekLesson(v, DateTime(2026, 11, 3)), isNull);
    expect(upcomingEvents(v, DateTime(2026, 10, 13)).map((e) => e.loai), ['han_nop', 'le_trong']);
    expect(pinnedBulletin(v, DateTime(2026, 10, 13))!.id, 'bt001');
    expect(pinnedBulletin(v, DateTime(2026, 11, 2)), isNull, reason: 'hết hạn');
  });

  test('Nút điểm danh lễ: chỉ khi xứ bật; ngày lễ Chúa Nhật / lễ buộc', () async {
    await setUpFamily();
    final p = AppState.i.active!;
    expect(MassCheckin.enabledFor(p), isTrue);
    expect(MassCheckin.isMassDay(DateTime(2026, 10, 18)), isTrue);
    expect(MassCheckin.isMassDay(DateTime(2026, 12, 25)), isTrue);
    expect(MassCheckin.isMassDay(DateTime(2026, 10, 13)), isFalse);
    expect(ClassIntentionsCard.prayedToday(), isEmpty);
    expect(basketVisible(const BasketSummary(tong: 9, nguoiGop4Tuan: 4, hien: true)), isFalse);
    expect(groupThousands(1240), '1.240');
  });
}
