import 'dart:convert';
import 'dart:io';

import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'scripted_sync_api.dart';

/// URL Web App giả (đúng dạng script.google.com/…/exec).
const testServer = 'https://script.google.com/macros/s/TEST_DEPLOYMENT_ID_0123456789/exec';

/// Đọc fixture hợp đồng dùng chung với Node: `backend/apps_script/contract/<name>`.
Map<String, dynamic> contractJson(String name) =>
    Map<String, dynamic>.from(jsonDecode(File('backend/apps_script/contract/$name').readAsStringSync()) as Map);

/// Dữ liệu mẫu của máy chủ mô phỏng (mã cá nhân, PIN…).
Map<String, dynamic> seedJson() => Map<String, dynamic>.from(jsonDecode(File('backend/apps_script/dev/seed.json').readAsStringSync()) as Map);

/// Dựng Sync.i sạch với API giả. [configured] = true thì lưu sẵn máy chủ [testServer].
/// Gọi trong test() thường, hoặc trong `tester.runAsync` ở testWidgets.
Future<Sync> setUpSync({
  ScriptedSyncApi? api,
  bool configured = true,
  DateTime Function()? clock,
  SharedPreferences? prefs,
  bool resetPrefs = true,
}) async {
  if (prefs == null && resetPrefs) SharedPreferences.setMockInitialValues({});
  final s = Sync.resetForTest();
  final a = api ?? ScriptedSyncApi({'ping': (_) => ScriptedSyncApi.pingOk()});
  s.apiFactory = (_) => a;
  if (clock != null) s.clock = clock;
  await s.init(prefs: prefs ?? await SharedPreferences.getInstance());
  if (configured) {
    await s.configure(testServer, const PingInfo(tenXu: 'Giáo xứ Thử', namHoc: '2026-2027', schema: 1, appToiThieu: '2.0.0'));
  }
  return s;
}
