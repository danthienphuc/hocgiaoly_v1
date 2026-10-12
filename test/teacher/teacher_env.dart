import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/pdf_kit.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/teacher/activities.dart';
import 'package:hocgiaoly_v1/features/teacher/teacher_store.dart';
import 'package:hocgiaoly_v1/features/teacher/training.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../support/fake_teacher_auth.dart';
import '../support/scripted_sync_api.dart';
import '../support/sync_env.dart';

const sizes = {'390×844': phoneSize, '360×740': smallPhoneSize};

/// Chúa Nhật 18/10/2026 9:00 (sau các buổi trong teacher_pull_TS2A.json).
final testNow = DateTime(2026, 10, 18, 9, 0);

class TeacherEnv {
  final Sync sync;
  final ScriptedSyncApi api;
  final FakeTeacherAuth auth;
  TeacherEnv(this.sync, this.api, this.auth);
}

/// Kho chung mẫu (`teacher.shared`).
Map<String, dynamic> sharedFixture() => {
      'ver': 'sh1',
      'giaoAn': [
        {
          'id': 'ga001',
          'level_id': 'cap2',
          'bai': 'cap2_b06',
          'tieu_de': 'Cuộc khổ nạn — giáo án mẫu của xứ',
          'buoc': [
            {'ten': 'Lắng nghe Lời Chúa', 'noiDung': 'Đọc Mt 17,22'},
            {'ten': 'Giáo lý (hỏi – đáp)', 'noiDung': 'Ôn 4 câu hỏi'},
          ],
          'tac_gia': 'GLV02',
          'ngay': '2026-10-01',
          'chia_se': true,
          'duyet': true,
          'cua_toi': false,
        },
        {
          'id': 'ga002',
          'level_id': 'cap1',
          'bai': 'cap1_b02',
          'tieu_de': 'Thiên Chúa tạo dựng con người — của tôi',
          'buoc': ['Bước một', 'Bước hai'],
          'tac_gia': 'GLV01',
          'ngay': '2026-10-05',
          'chia_se': true,
          'duyet': false,
          'cua_toi': true,
        },
      ],
      'sinhHoat': [
        {
          'id': 'sh900',
          'loai': 'tro_choi',
          'ten': 'Trò chơi đã duyệt của xứ',
          'lua_tuoi': '9-11',
          'chu_de': 'Ôn bài',
          'mo_ta': 'Chia đội thi ôn bài.',
          'duyet': true,
          'cua_toi': false,
        },
      ],
      'taiNguyen': [],
    };

/// Dựng app + Sync với API giả + GLV01 đã đăng nhập (lớp TS2A), nạp sẵn dữ liệu lớp (contract) và nội dung.
Future<TeacherEnv> prepareTeacher(
  WidgetTester tester, {
  bool signedIn = true,
  bool pulled = true,
  bool configured = true,
  TeacherAuthState? state,
}) async {
  late TeacherEnv env;
  await tester.runAsync(() async {
    await setUpApp(today: testNow);
    final api = ScriptedSyncApi({
      'ping': (_) => ScriptedSyncApi.pingOk(tenXu: 'Giáo xứ Thánh Giuse'),
      'teacher.pull': (c) => contractJson('teacher_pull_TS2A.json')['d'],
      'teacher.shared': (_) => sharedFixture(),
      'batch': ScriptedSyncApi.batchAllOk,
    });
    final s = await setUpSync(api: api, configured: configured, prefs: await SharedPreferences.getInstance(), clock: () => testNow);
    TeacherStore.resetForTest();
    final auth = signedIn
        ? FakeTeacherAuth.signedIn()
        : (FakeTeacherAuth()..loginAs = const TeacherMe(ma: 'GLV01', ten: 'Maria Ngọc', vaiTro: 'glv', lop: ['TS2A']));
    if (state != null) auth.state = state;
    s.overrideAuth(auth);
    if (pulled && signedIn && configured) await s.teacher.pull('TS2A');
    await loadActivities();
    await loadTraining();
    await PdfKit.theme();
    env = TeacherEnv(s, api, auth);
  });
  return env;
}

Future<void> settle(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Cho các Future thật (hàng đợi lưu prefs…) chạy xong.
Future<void> realWait(WidgetTester tester, [int ms = 30]) => tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));

/// Cuộn tới rồi chạm.
Future<void> tapVisible(WidgetTester tester, Finder f, {Finder? scrollable}) async {
  await scrollTo(tester, f, scrollable: scrollable);
  await tester.tap(f);
}

/// Cuộn hết trang (dựng mọi phần tử để phát hiện tràn chữ). Nhảy vị trí thay vì kéo để không bị danh sách lồng bên trong "nuốt" cử chỉ.
Future<void> scrollThrough(WidgetTester tester, {Finder? scrollable}) async {
  final sc = scrollable ?? find.byType(Scrollable).first;
  for (var i = 0; i < 80; i++) {
    final pos = tester.state<ScrollableState>(sc).position;
    if (pos.pixels >= pos.maxScrollExtent - 1) break;
    pos.jumpTo((pos.pixels + 400).clamp(0.0, pos.maxScrollExtent));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
  }
  await tester.pump(const Duration(milliseconds: 400));
  expect(tester.takeException(), isNull);
}

/// Cuộn trang chính (nhảy vị trí) cho tới khi [f] được dựng, rồi đưa vào tầm nhìn.
Future<void> scrollTo(WidgetTester tester, Finder f, {Finder? scrollable}) async {
  final sc = scrollable ?? find.byType(Scrollable).first;
  for (var i = 0; i < 80 && f.evaluate().isEmpty; i++) {
    final pos = tester.state<ScrollableState>(sc).position;
    if (pos.pixels >= pos.maxScrollExtent - 1) break;
    pos.jumpTo((pos.pixels + 300).clamp(0.0, pos.maxScrollExtent));
    await tester.pump(const Duration(milliseconds: 50));
  }
  // Đưa vào giữa khung (tránh thanh nút dưới / SnackBar che).
  Scrollable.ensureVisible(tester.element(f.first), alignment: .5);
  await tester.pump(const Duration(milliseconds: 100));
}

/// Ghi lại các lệnh SystemChannels.platform (Clipboard…).
List<MethodCall> mockPlatform(WidgetTester tester) {
  final calls = <MethodCall>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    calls.add(call);
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return calls;
}

/// Pump màn ở kích thước điện thoại.
Future<void> pumpScreen(WidgetTester tester, Widget w, {Size size = phoneSize}) => pumpPhone(tester, w, size: size);

/// Chạm một chip trong hàng chip cuộn ngang (chip ở xa có thể chưa được dựng — kéo hàng chip cho tới khi thấy).
Future<void> tapChip(WidgetTester tester, String text) async {
  final f = find.text(text);
  if (f.evaluate().isEmpty) {
    final rows = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.right);
    for (var r = 0; r < rows.evaluate().length && f.evaluate().isEmpty; r++) {
      final pos = tester.state<ScrollableState>(rows.at(r)).position;
      final start = pos.pixels;
      for (var x = 0.0; x <= pos.maxScrollExtent && f.evaluate().isEmpty; x += 120) {
        pos.jumpTo(x);
        await tester.pump();
      }
      if (f.evaluate().isEmpty) {
        pos.jumpTo(start);
        await tester.pump();
      }
    }
  }
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await tester.pump();
}

/// Đoạn chữ chọn được (SelectableText).
Finder selectable(String text) => find.byWidgetPredicate((w) => w is SelectableText && w.data == text);
