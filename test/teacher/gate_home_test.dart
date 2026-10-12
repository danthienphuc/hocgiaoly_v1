import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/hooks.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/onboarding/onboarding.dart';
import 'package:hocgiaoly_v1/features/teacher/register.dart';
import 'package:hocgiaoly_v1/features/teacher/teacher_home.dart';
import 'package:hocgiaoly_v1/features/teacher/teacher_store.dart';
import 'package:hocgiaoly_v1/ui/widgets.dart';

import 'teacher_env.dart';

Future<void> enterPin(WidgetTester tester, String pin) async {
  for (final d in pin.split('')) {
    await tester.tap(find.descendant(of: find.byType(PinPad), matching: find.text(d)).last);
    await tester.pump(const Duration(milliseconds: 50));
  }
  await settle(tester);
}

void main() {
  for (final e in sizes.entries) {
    group('ở ${e.key}', () {
      testWidgets('đăng nhập: mã GLV + PinPad 6 số; sai PIN → thông báo tiếng Việt; đúng → trang chủ GLV', (tester) async {
        final env = await prepareTeacher(tester, signedIn: false);
        await pumpScreen(tester, const TeacherGate(), size: e.value);
        expect(find.text('Đăng nhập giáo lý viên'), findsOneWidget);
        expect(find.text('Giáo xứ Thử'), findsOneWidget);
        await tester.tap(find.text('Nhập mã PIN'));
        await settle(tester);
        expect(find.text('Hãy nhập mã giáo lý viên (vd. GLV01).'), findsOneWidget);
        await tester.enterText(find.byKey(const ValueKey('glv-code')), 'glv01');
        await tester.tap(find.text('Nhập mã PIN'));
        await settle(tester);
        expect(find.byType(PinPad), findsOneWidget);
        await enterPin(tester, '111111');
        expect(find.text('Mã giáo lý viên hoặc PIN chưa đúng.'), findsOneWidget);
        expect(env.auth.log, ['login GLV01']);
        await tester.tap(find.text('Nhập mã PIN'));
        await settle(tester);
        await enterPin(tester, '246810');
        await realWait(tester);
        await settle(tester, 8);
        expect(env.auth.state, TeacherAuthState.unlocked);
        expect(find.text('Xin chào, Maria Ngọc'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('máy khoá → PinPad tự mở; sai PIN vẫn khoá; đúng PIN → trang chủ', (tester) async {
        final env = await prepareTeacher(tester, state: TeacherAuthState.locked);
        await pumpScreen(tester, const TeacherGate(), size: e.value);
        await settle(tester);
        expect(find.text('Mở khoá khu giáo lý viên'), findsOneWidget);
        await enterPin(tester, '000000');
        expect(env.auth.state, TeacherAuthState.locked);
        expect(find.byType(PinPad), findsOneWidget);
        await enterPin(tester, '246810');
        await settle(tester, 8);
        expect(env.auth.state, TeacherAuthState.unlocked);
        expect(find.byType(PinPad), findsNothing);
        expect(find.text('Xin chào, Maria Ngọc'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('TeacherHome: lớp, đồng bộ, lưới chức năng, ô admin cắm qua Hooks, không tràn', (tester) async {
        await prepareTeacher(tester);
        Hooks.teacherHomeTiles.add((context) => [
              SquareTile(key: const ValueKey('admin-tile'), emoji: '🗂️', title: 'Quản trị xứ đoàn', color: Colors.teal, onTap: () {}),
            ]);
        await pumpScreen(tester, const TeacherHomeScreen(), size: e.value);
        await settle(tester);
        expect(find.text('Xin chào, Maria Ngọc'), findsOneWidget);
        expect(find.text('Thêm Sức 2A · TS2A'), findsOneWidget);
        expect(find.textContaining('9 em'), findsOneWidget);
        expect(find.text('✓ Đã đồng bộ'), findsOneWidget);
        for (final t in ['Điểm danh', 'Quét thẻ QR', 'Điểm danh lễ', 'Sổ điểm', 'Chuyên cần']) {
          expect(find.text(t), findsOneWidget, reason: t);
        }
        expect(find.text('1 em cần quan tâm'), findsOneWidget);
        await scrollThrough(tester);
        expect(find.byKey(const ValueKey('admin-tile')), findsOneWidget);
        expect(find.text('Đăng xuất'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('TeacherHome: chưa có dữ liệu + mất mạng → lỗi tiếng Việt; có mạng → tự tải lớp', (tester) async {
    final env = await prepareTeacher(tester, pulled: false);
    env.api.offline = true;
    await pumpScreen(tester, const TeacherHomeScreen());
    await realWait(tester);
    await settle(tester);
    expect(find.textContaining('Không kết nối được máy chủ giáo xứ'), findsOneWidget);
    await tester.tap(find.text('Điểm danh').first);
    await settle(tester);
    expect(find.textContaining('Chưa có dữ liệu lớp'), findsWidgets);
    env.api.offline = false;
    await tester.tap(find.byTooltip('Làm mới dữ liệu lớp'));
    await realWait(tester);
    await settle(tester);
    expect(find.text('Thêm Sức 2A · TS2A'), findsOneWidget);
    expect(env.api.callsOf('teacher.pull').last.p['fresh'], isTrue);
  });

  testWidgets('đăng xuất: cảnh báo còn thay đổi chưa gửi, xoá dữ liệu riêng của lớp trên máy', (tester) async {
    final env = await prepareTeacher(tester);
    await tester.runAsync(() => env.sync.teacher.putAttendance('TS2A', '2026-10-18', 'hoc', [const AttItem('HS0001', 'C')]));
    TeacherStore.i.setStudentMemo('TS2A', 'HS0001', 'Ngồi bàn đầu');
    TeacherStore.i.putPlanJson({'id': 'ga1', 'levelId': 'cap2', 'bai': 'cap2_b06', 'tieuDe': 'GA', 'buoc': []});
    await pumpScreen(tester, const TeacherHomeScreen());
    await settle(tester);
    await tapVisible(tester, find.text('Đăng xuất'));
    await settle(tester);
    expect(find.textContaining('Còn 1 thay đổi chưa gửi'), findsOneWidget);
    expect(find.text('Gửi trước'), findsOneWidget);
    await tester.tap(find.text('Vẫn đăng xuất'));
    await realWait(tester);
    await settle(tester);
    expect(env.auth.log, contains('logout'));
    env.auth.me = const TeacherMe(ma: 'GLV01', ten: 'Maria Ngọc', vaiTro: 'glv', lop: ['TS2A']);
    expect(TeacherStore.i.studentMemo('TS2A', 'HS0001'), isEmpty);
    expect(TeacherStore.i.planJsons, hasLength(1), reason: 'giáo án vẫn giữ');
  });

  testWidgets('đổi PIN: PIN cũ → PIN mới → nhập lại', (tester) async {
    final env = await prepareTeacher(tester);
    await pumpScreen(tester, const TeacherHomeScreen());
    await settle(tester);
    await tapVisible(tester, find.text('Đổi PIN'));
    await settle(tester);
    await enterPin(tester, '246810');
    await enterPin(tester, '135790');
    await enterPin(tester, '135790');
    await realWait(tester);
    await settle(tester);
    expect(env.auth.pin, '135790');
    expect(find.text('Đã đổi PIN.'), findsOneWidget);
  });

  testWidgets('đăng ký hook: bảng hồ sơ, màn chào, máy chỉ dùng cho GLV', (tester) async {
    final env = await prepareTeacher(tester, signedIn: false);
    registerTeacherModule();
    expect(Hooks.menuEntries, hasLength(1));
    expect(Hooks.onboardingExtras, hasLength(1));
    await pumpScreen(tester, Builder(builder: (context) => Scaffold(body: ListView(children: [...Hooks.build(Hooks.menuEntries, context), ...Hooks.build(Hooks.onboardingExtras, context)]))));
    expect(find.text('Khu giáo lý viên'), findsOneWidget);
    expect(find.text('Tôi là giáo lý viên'), findsOneWidget);
    await pumpScreen(tester, Builder(builder: (context) => Hooks.noProfileHome!(context)));
    expect(find.byType(OnboardingScreen), findsOneWidget, reason: 'chưa đăng nhập GLV → màn chào như cũ');
    env.auth.me = const TeacherMe(ma: 'GLV01', ten: 'Maria Ngọc', vaiTro: 'glv', lop: ['TS2A']);
    env.auth.state = TeacherAuthState.unlocked;
    env.auth.lock(); // phát thông báo như phiên thật → gốc tự chuyển sang khu GLV
    await settle(tester);
    expect(find.byType(TeacherGate), findsOneWidget);
    expect(find.text('Mở khoá khu giáo lý viên'), findsOneWidget);
  });

  testWidgets('"Tôi là giáo lý viên" khi máy chưa kết nối → màn kết nối máy chủ', (tester) async {
    await prepareTeacher(tester, signedIn: false, configured: false);
    registerTeacherModule();
    await pumpScreen(tester, Builder(builder: (context) => Scaffold(body: ListView(children: Hooks.build(Hooks.onboardingExtras, context)))));
    await tester.tap(find.text('Tôi là giáo lý viên'));
    await settle(tester);
    expect(find.text('Kết nối máy chủ giáo xứ'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
