import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/hooks.dart';
import 'package:hocgiaoly_v1/core/notifications.dart';
import 'package:hocgiaoly_v1/core/ota/content_updater.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/parent_class/bulletin.dart';
import 'package:hocgiaoly_v1/features/parent_class/register.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../support/scripted_sync_api.dart';
import '../support/sync_env.dart';

/// Mã cá nhân trong fixture snap_TS2A.json (backend/apps_script/dev/seed.json).
const codeAn = 'TABP5FP9V37E'; // Maria Nguyễn Thị An — "CCCCC", điểm 8 / 9
const codeBao = 'EQA9BP5GD8H1'; // Phêrô Trần Minh Bảo — "CCVCC", điểm 9.5 / 8
const classCode = ClassCode('TS2A', 'K7M2QX');

/// Thứ Ba 13/10/2026, 9 giờ sáng.
final tuesday = DateTime(2026, 10, 13, 9);

const sizes = {'390×844': phoneSize, '360×740': smallPhoneSize};

LinkPayload slip(String personal) => LinkPayload.link(server: testServer, classCode: classCode, personalCode: personal);

Map<String, dynamic> snapFixture() => Map<String, dynamic>.from(contractJson('snap_TS2A.json')['d'] as Map);
Map<String, dynamic> pubFixture() => Map<String, dynamic>.from(contractJson('pub.json')['d'] as Map);

class FamilyEnv {
  final Sync sync;
  final ScriptedSyncApi api;
  final List<Uri> launched;
  FamilyEnv(this.sync, this.api, this.launched);
}

/// Dựng app + lõi đồng bộ giả + (tuỳ chọn) liên kết hồ sơ đang dùng với lớp TS2A. Gọi trong `tester.runAsync`
/// (testWidgets) hoặc trực tiếp trong test thường.
Future<FamilyEnv> setUpFamily({
  AgeGroup group = AgeGroup.chungNhan,
  DateTime? now,
  String? link = codeAn,
  Map<String, dynamic>? snap,
  Map<String, dynamic>? pub,
  bool register = true,
}) async {
  final at = now ?? tuesday;
  await setUpApp(group: group, today: at);
  final snapJson = snap ?? snapFixture();
  final pubJson = pub ?? pubFixture();
  final api = ScriptedSyncApi({
    'pub': (c) => pubJson,
    'snap': (c) {
      if (c.query['c'] != classCode.toString()) throw const SyncError(ErrCode.notFound, 'Mã lớp không đúng.');
      return snapJson;
    },
    'basket.add': (_) => {'seq': 1},
    'mass.checkin': (_) => {'seq': 2},
  });
  final s = await setUpSync(api: api, configured: false, prefs: await SharedPreferences.getInstance(), clock: () => at);
  ContentUpdater.instance =
      ContentUpdater(storage: MemoryOtaStorage(), prefs: await SharedPreferences.getInstance(), clock: () => at);
  ReminderService.i.pendingOpen.value = null;
  final launched = <Uri>[];
  FamilyLauncher.open = (u) async {
    launched.add(u);
    return true;
  };
  if (register) {
    Hooks.resetForTest();
    registerFamilyModule();
  }
  if (link != null) await s.links.link(AppState.i.active!, slip(link));
  return FamilyEnv(s, api, launched);
}

Future<void> settle(WidgetTester tester, [int ms = 800]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Cuộn hết trang để mọi phần tử được dựng (phát hiện tràn ở cuối trang).
Future<void> scrollAll(WidgetTester tester) async {
  final s = find.byType(Scrollable);
  if (s.evaluate().isEmpty) return;
  for (var k = 0; k < 6; k++) {
    await tester.drag(s.first, const Offset(0, -700), warnIfMissed: false);
    await settle(tester, 300);
  }
}

/// Cuộn tới rồi chạm.
Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(ValueKey(key));
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first, maxScrolls: 40);
  }
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
}

/// Pump trong MaterialApp có textScale theo hồ sơ (🐑 chữ to hơn).
Future<void> pumpFamily(WidgetTester tester, Widget w, {Size size = phoneSize}) async {
  final g = AppState.i.group;
  await tester.pumpWidget(const SizedBox());
  await pumpPhone(
    tester,
    Builder(
        builder: (c) =>
            MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(g.textScale)), child: w)),
    size: size,
    brightness: g == AgeGroup.monDe ? Brightness.dark : Brightness.light,
  );
}
