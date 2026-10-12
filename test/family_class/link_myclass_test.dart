import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/home/home_screen.dart';
import 'package:hocgiaoly_v1/features/parent/child_detail.dart';
import 'package:hocgiaoly_v1/features/parent/parent_area.dart';
import 'package:hocgiaoly_v1/features/parent_class/link_class.dart';
import 'package:hocgiaoly_v1/features/parent_class/my_class.dart';
import 'package:hocgiaoly_v1/features/pray/pray_hub.dart';
import 'package:hocgiaoly_v1/features/rewards/flower_basket.dart';

import '../support/fake_scan_source.dart';
import '../support/sync_env.dart';
import 'family_env.dart';

void main() {
  for (final e in sizes.entries) {
    group('ở ${e.key}', () {
      testWidgets('#48 Liên kết bằng QR (quét giả): bật lời nhắc giáo xứ + điền ngày bí tích từ lớp', (tester) async {
        late FamilyEnv env;
        await tester.runAsync(() async => env = await setUpFamily(link: null));
        final p = AppState.i.active!;
        p.reminders
          ..massTimes = false
          ..classPrep = false;
        final scan = FakeScanSource();
        await pumpFamily(tester, LinkClassScreen(profileId: p.id, scanSource: scan), size: e.value);
        expect(tester.takeException(), isNull);
        expect(find.textContaining('không gửi nhật ký'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('link-mode-scan')));
        await settle(tester, 300);
        expect(find.byKey(const ValueKey('fake-scan-preview')), findsOneWidget);

        // Mã cửa nhà thờ không phải phiếu liên kết → báo "không phải mã", không liên kết.
        scan.emit('HGL1|M|202610|ABC123');
        await settle(tester, 300);
        expect(p.classCode, isNull);

        scan.emit(slip(codeAn).encode());
        await settle(tester);
        expect(find.text('Bật lời nhắc của giáo xứ?'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('link-reminders-yes')));
        await settle(tester);
        expect(find.text('Điền ngày lãnh bí tích?'), findsOneWidget);
        await tester.tap(find.text('Điền ngày'));
        await settle(tester);

        final saved = AppState.i.profiles.single;
        expect((saved.classCode, saved.personalCode, saved.classServer), ('TS2A-K7M2QX', codeAn, testServer));
        expect(
            saved.reminders.massTimes &&
                saved.reminders.classPrep &&
                saved.reminders.holyDays &&
                saved.reminders.seasonal,
            isTrue);
        expect(saved.sacramentDate, '2027-05-23');
        expect(env.sync.links.isLinked(saved), isTrue);
        // Đã liên kết: màn chuyển sang thông tin lớp, mã cá nhân bị che.
        expect(find.text('Thêm Sức 2A'), findsOneWidget);
        expect(find.textContaining(codeAn), findsNothing);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('#48 Nhập tay: báo lỗi tiếng Việt khi sai mã; URL lấy từ hồ sơ anh/chị đã liên kết', (tester) async {
        late FamilyEnv env;
        await tester.runAsync(() async => env = await setUpFamily());
        final sibling = AppState.i.addProfile(name: 'Bảo', group: AgeGroup.chungNhan);
        sibling.reminders.massTimes = false;
        await pumpFamily(tester, LinkClassScreen(profileId: sibling.id), size: e.value);
        await tester.tap(find.byKey(const ValueKey('link-mode-manual')));
        await settle(tester, 300);
        // Máy chủ của anh/chị (An) có sẵn, đã chọn → không cần gõ URL.
        expect(find.byKey(const ValueKey('link-server-$testServer')), findsOneWidget);
        expect(find.byKey(const ValueKey('link-url')), findsNothing);

        await tester.enterText(find.byKey(const ValueKey('link-code')), 'ts2a-k7m2qx');
        await tester.enterText(find.byKey(const ValueKey('link-personal')), '7ZXG-8JEE-4CB8');
        await tapKey(tester, 'link-submit');
        await settle(tester);
        expect(find.byKey(const ValueKey('link-error')), findsOneWidget);
        expect(find.textContaining('không khớp'), findsOneWidget);
        expect(sibling.classCode, isNull);

        await tester.enterText(find.byKey(const ValueKey('link-personal')), 'eqa9-bp5g-d8h1');
        await tapKey(tester, 'link-submit');
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('link-reminders-no')));
        await settle(tester);
        await tester.tap(find.text('Không'));
        await settle(tester);
        expect(sibling.personalCode, codeBao);
        expect(env.sync.links.view(sibling)!.record!.name, 'Phêrô Trần Minh Bảo');
        expect(tester.takeException(), isNull);
      });

      testWidgets('#37 Lớp của con: mở đúng blob của từng con; điểm danh màu + ký hiệu; điểm; lễ; làm mới có giới hạn',
          (tester) async {
        late FamilyEnv env;
        await tester.runAsync(() async => env = await setUpFamily(link: codeBao));
        final bao = AppState.i.active!;
        final an = AppState.i.addProfile(name: 'An', group: AgeGroup.chungNhan);
        await tester.runAsync(() => env.sync.links.link(an, slip(codeAn)));

        final semantics = tester.ensureSemantics();
        await pumpFamily(tester, MyClassScreen(profileId: bao.id), size: e.value);
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('👤 Phêrô Trần Minh Bảo'), findsOneWidget);
        expect(find.text('Có mặt 4/5 buổi'), findsOneWidget);
        expect(find.bySemanticsLabel('27/9: Vắng'), findsOneWidget);
        semantics.dispose();
        expect(find.textContaining('Cập nhật lúc 09:00'), findsOneWidget);
        final list = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(find.text('1 lần dự lễ được giáo lý viên ghi nhận'), 150, scrollable: list);
        await tester.scrollUntilVisible(find.text('9,5'), 150, scrollable: list);
        expect(find.text('Kiểm tra miệng'), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);

        // Kéo làm mới ngay sau khi tải → lõi giới hạn 10 phút, báo nhẹ nhàng.
        final calls = env.api.callsOf('snap').length;
        await tester.tap(find.byKey(const ValueKey('myclass-refresh')));
        await settle(tester);
        expect(env.api.callsOf('snap').length, calls);
        expect(find.textContaining('Vừa cập nhật lúc 09:00'), findsOneWidget);

        await pumpFamily(tester, MyClassScreen(profileId: an.id), size: e.value);
        await settle(tester);
        expect(find.text('👤 Maria Nguyễn Thị An'), findsOneWidget);
        expect(find.text('Có mặt 5/5 buổi'), findsOneWidget);
        expect(find.textContaining('Bảo'), findsNothing);
      });

      testWidgets('#37 Giao diện của TRẺ không hiện điểm / buổi vắng (Hôm nay, Cầu nguyện, Giỏ hoa)', (tester) async {
        await tester.runAsync(() => setUpFamily(link: codeBao));
        for (final screen in const [HomeScreen(), PrayHubScreen(), FlowerBasketScreen()]) {
          await pumpFamily(tester, screen, size: e.value);
          await settle(tester);
          await scrollAll(tester);
          expect(tester.takeException(), isNull);
          for (final banned in [
            'Vắng',
            'vắng',
            'Có mặt',
            'Điểm danh',
            'Hạnh kiểm',
            '9,5',
            '9.5',
            'Kiểm tra miệng',
            'Phêrô Trần Minh Bảo'
          ]) {
            expect(find.textContaining(banned), findsNothing, reason: '$banned trên ${screen.runtimeType}');
          }
        }
      });

      testWidgets('Khu phụ huynh: "Lớp giáo lý của các con" + mục lớp trong hồ sơ con (góp hoa, gợi ý ngày bí tích)',
          (tester) async {
        await tester.runAsync(() => setUpFamily());
        final p = AppState.i.active!;
        AppState.i.addProfile(name: 'Bé Út', group: AgeGroup.chienCon);
        await pumpFamily(tester, const ParentAreaScreen(), size: e.value);
        await settle(tester);
        expect(find.text('Lớp giáo lý của các con'), findsOneWidget);
        expect(find.textContaining('Thêm Sức 2A · cập nhật 09:00'), findsOneWidget);
        expect(find.textContaining('Chưa liên kết'), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);

        await pumpFamily(tester, ChildDetailScreen(profileId: p.id), size: e.value);
        await settle(tester);
        await tapKey(tester, 'class-basket-consent');
        await settle(tester);
        expect(AppState.i.profiles.firstWhere((x) => x.id == p.id).classFlowers, isTrue,
            reason: 'trong khu phụ huynh: không hỏi PIN lại');
        await tester.scrollUntilVisible(find.byKey(const ValueKey('sacrament-suggest')), 120,
            scrollable: find.byType(Scrollable).first);
        expect(find.textContaining('23/5/2027'), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('Huỷ liên kết: xoá mã khỏi hồ sơ, tắt góp hoa', (tester) async {
    late FamilyEnv env;
    await tester.runAsync(() async => env = await setUpFamily());
    final p = AppState.i.active!..classFlowers = true;
    await pumpFamily(tester, LinkClassScreen(profileId: p.id));
    await tapKey(tester, 'link-unlink');
    await settle(tester, 300);
    await tester.tap(find.text('Huỷ liên kết'));
    await settle(tester);
    expect((p.classCode, p.personalCode, p.classServer, p.classFlowers), (null, null, null, false));
    expect(env.sync.links.view(p), isNull);
    expect(find.byKey(const ValueKey('link-mode-scan')), findsOneWidget);
  });

  testWidgets('Phiếu từ đường dẫn web (#link=): chỉ cần bấm "Liên kết"', (tester) async {
    await tester.runAsync(() => setUpFamily(link: null));
    final p = AppState.i.active!;
    p.reminders.seasonal = false;
    await pumpFamily(
        tester, LinkClassScreen(initial: LinkPayload.parse(slip(codeAn).toWebLink('https://hgl.example.org'))));
    expect(find.textContaining('Phiếu liên kết lớp TS2A'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('link-initial')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('link-reminders-no')));
    await settle(tester);
    await tester.tap(find.text('Không'));
    await settle(tester);
    expect(p.classCode, 'TS2A-K7M2QX');
  });
}
