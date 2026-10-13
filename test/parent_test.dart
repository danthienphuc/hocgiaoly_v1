import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/profile.dart';
import 'package:hocgiaoly_v1/features/parent/backup.dart';
import 'package:hocgiaoly_v1/features/parent/child_detail.dart';
import 'package:hocgiaoly_v1/features/parent/parent_area.dart';
import 'package:hocgiaoly_v1/features/parent/privacy.dart';
import 'package:hocgiaoly_v1/features/parent/profile_form.dart';
import 'package:hocgiaoly_v1/features/settings/reminder_settings.dart';
import 'package:hocgiaoly_v1/features/settings/teen_privacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

const teenSecret = 'Điều bí mật của Minh';
const teenIntention = 'Ý nguyện riêng của Minh';
const kidJournal = 'Con cảm ơn Chúa vì mẹ';

/// Thêm hồ sơ 🔥 "Minh" có nhật ký + ý nguyện + 2 ngày cầu nguyện, rồi trả lại hồ sơ đang dùng ban đầu.
ChildProfile addTeen({bool share = false}) {
  final s = AppState.i;
  final prev = s.active!.id;
  final teen = s.addProfile(name: 'Minh', group: AgeGroup.monDe, saintName: 'Phêrô');
  s.completeEncounter(morning: false);
  s.addJournal('journal', teenSecret);
  s.addIntention(teenIntention);
  s.dayLog(s.today.subtract(const Duration(days: 1))).evening = true;
  teen.shareActivityWithParent = share;
  s.updateProfile(teen);
  s.switchProfile(prev);
  return teen;
}

/// Đọc asset thật phải chạy ngoài fake-async của testWidgets.
Future<void> prepare(WidgetTester tester, {AgeGroup group = AgeGroup.chungNhan}) async {
  await tester.runAsync(() async {
    await setUpApp(group: group);
    // Chờ lần lưu nền của setUpApp xong trước khi test thêm/xoá hồ sơ.
    await Future<void>.delayed(const Duration(milliseconds: 30));
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await tester.pump();
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
}

Future<void> scrollToEnd(WidgetTester tester) async {
  final list = find.byType(Scrollable).first;
  for (var i = 0; i < 30; i++) {
    await tester.drag(list, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 100));
  }
  await settle(tester);
}

void main() {
  for (final (label, size) in [('điện thoại', phoneSize), ('điện thoại nhỏ', smallPhoneSize)]) {
    group('Màn hình trên $label', () {
      testWidgets('Khu phụ huynh hiển thị đủ mục, không tràn', (tester) async {
        await prepare(tester);
        addTeen();
        await pumpPhone(tester, const ParentAreaScreen(), size: size);
        await settle(tester);
        expect(find.text('Khu phụ huynh'), findsOneWidget);
        expect(find.text('Giuse Test'), findsOneWidget);
        expect(find.text('Phêrô Minh'), findsOneWidget);
        expect(find.textContaining('bí mật'), findsNothing);
        await scrollToEnd(tester);
        expect(find.text('Về Hoa Thiêng'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Lời nhắc: hiển thị, bật chuông Truyền Tin, không tràn', (tester) async {
        await prepare(tester, group: AgeGroup.chienCon);
        await pumpPhone(tester, const ReminderSettingsScreen(), size: size);
        await settle(tester);
        expect(find.text('Lời nhắc thánh thiện'), findsOneWidget);
        expect(find.textContaining('gửi tới máy của bố mẹ'), findsOneWidget);
        expect(find.textContaining('Đến giờ cả nhà cùng bé Test'), findsWidgets);
        await tapText(tester, 'Kinh Truyền Tin');
        await settle(tester);
        expect(AppState.i.active!.reminders.angelus, isTrue);
        await scrollToEnd(tester);
        expect(find.text('Lịch 7 ngày tới'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 1));
      });

      testWidgets('Form hồ sơ: cuộn hết không tràn, thêm hồ sơ không đổi hồ sơ đang dùng', (tester) async {
        await prepare(tester);
        final before = AppState.i.active!.id;
        await pumpPhone(tester, const ProfileFormScreen(), size: size);
        await settle(tester);
        await tester.enterText(find.byType(TextField).first, 'Bình');
        await scrollToEnd(tester);
        expect(find.text('Lạy Cha chúng con ở trên trời…'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Thêm hồ sơ').last);
        await settle(tester);
        expect(AppState.i.profiles.map((p) => p.name), contains('Bình'));
        expect(AppState.i.active!.id, before);
      });
    });
  }

  testWidgets('Giao diện tối (hồ sơ 🔥 đang dùng): khu phụ huynh và lời nhắc không tràn', (tester) async {
    await prepare(tester, group: AgeGroup.monDe);
    await pumpPhone(tester, const ParentAreaScreen(), size: smallPhoneSize, brightness: Brightness.dark);
    await settle(tester);
    await scrollToEnd(tester);
    await pumpPhone(tester, const ReminderSettingsScreen(), size: smallPhoneSize, brightness: Brightness.dark);
    await settle(tester);
    expect(find.text('Quyền riêng tư của bạn'), findsNothing, reason: 'nằm cuối trang');
    await scrollToEnd(tester);
    expect(find.text('Quyền riêng tư của bạn'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Quyền riêng tư 🔥', () {
    testWidgets('Chưa đồng ý chia sẻ: chỉ một dòng trung tính, không có nội dung', (tester) async {
      await prepare(tester);
      final teen = addTeen(share: false);
      expect(parentAccessFor(teen), ParentAccess.none);
      await pumpPhone(tester, ChildDetailScreen(profileId: teen.id), size: smallPhoneSize);
      await settle(tester);
      expect(find.text('Bạn ấy chưa chọn chia sẻ'), findsOneWidget);
      await scrollToEnd(tester);
      expect(find.textContaining('bí mật'), findsNothing);
      expect(find.textContaining(teenIntention), findsNothing);
      expect(find.text('Nhật ký với Chúa'), findsNothing);
      expect(find.textContaining('ngày cầu nguyện'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Đã đồng ý: chỉ "có làm hay không" (số ngày), vẫn không bao giờ thấy nhật ký', (tester) async {
      await prepare(tester);
      final teen = addTeen(share: true);
      expect(parentAccessFor(teen), ParentAccess.activityOnly);
      await pumpPhone(tester, ChildDetailScreen(profileId: teen.id), size: smallPhoneSize);
      await settle(tester);
      expect(find.textContaining('ngày cầu nguyện'), findsWidgets);
      expect(find.text('2'), findsOneWidget, reason: 'tổng số ngày cầu nguyện');
      await scrollToEnd(tester);
      expect(find.textContaining('bí mật'), findsNothing);
      expect(find.textContaining(teenIntention), findsNothing);
      expect(find.text('Nhật ký với Chúa'), findsNothing);
      expect(find.textContaining('Huy hiệu'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Bạn trẻ tự bật/tắt chia sẻ trong màn hình riêng của mình', (tester) async {
      await prepare(tester);
      final teen = addTeen(share: false);
      await pumpPhone(tester, TeenPrivacyScreen(profileId: teen.id), size: smallPhoneSize);
      await settle(tester);
      await tester.tap(find.text('Cho bố mẹ thấy mình có cầu nguyện hay không'));
      await settle(tester);
      expect(teen.shareActivityWithParent, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('🕊️: phụ huynh xem được nhật ký (sau khi chạm mở)', (tester) async {
      await prepare(tester);
      AppState.i.addJournal('gratitude', kidJournal);
      final kid = AppState.i.active!;
      expect(parentAccessFor(kid), ParentAccess.full);
      await pumpPhone(tester, ChildDetailScreen(profileId: kid.id));
      await settle(tester);
      await tapText(tester, 'Nhật ký với Chúa');
      await settle(tester);
      expect(find.text(kidJournal), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('Sao lưu không chứa nhật ký/ý nguyện 🔥 và mã PIN; khôi phục giữ nguyên phần riêng tư trên máy', () async {
      await setUpApp();
      AppState.i.addJournal('gratitude', kidJournal);
      final teen = addTeen(share: false);
      AppState.i.setParentPin('2468');
      await AppState.i.save();
      final prefs = await SharedPreferences.getInstance();

      final raw = Backup.export(prefs);
      expect(raw, isNot(contains('bí mật')));
      expect(raw, isNot(contains(teenIntention)));
      // So theo giá trị JSON: mã hồ sơ sinh từ thời gian có thể tình cờ chứa dãy "2468".
      expect(raw, isNot(contains('"2468"')));
      expect((jsonDecode(raw)['data']['app'] as Map).containsKey('pin'), isFalse);
      expect(raw, contains(kidJournal), reason: 'hồ sơ 🕊️ được sao lưu đầy đủ');
      expect(raw, contains('Minh'));

      final data = Backup.parse(raw);
      expect(data.profileNames, containsAll(['Test', 'Minh']));
      expect(data.privateOmitted, {teen.id});

      // Đổi dữ liệu rồi khôi phục.
      AppState.i.addProfile(name: 'Tạm', group: AgeGroup.chienCon);
      await AppState.i.save();
      await Backup.restore(prefs, data);
      expect(AppState.i.profiles.map((p) => p.name), unorderedEquals(['Test', 'Minh']));
      expect(AppState.i.parentPin, '2468');
      final teenProgress = AppState.i.progressOf(teen.id);
      expect(teenProgress.journal.map((e) => e.text), contains(teenSecret));
      expect(teenProgress.intentions.map((e) => e.text), contains(teenIntention));
      expect(AppState.i.prayerDaysTotal(teenProgress), 2);
      final stored = jsonDecode(prefs.getString('app')!) as Map;
      expect((stored['profiles'] as List).length, 2);
    });

    test('Bản sao lưu sai định dạng báo lỗi tiếng Việt', () {
      expect(() => Backup.parse('xin chào'), throwsA(isA<FormatException>()));
      expect(() => Backup.parse('{"a":1}'), throwsA(isA<FormatException>()));
    });
  });
}
