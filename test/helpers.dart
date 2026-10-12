import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/hooks.dart';
import 'package:hocgiaoly_v1/core/liturgy.dart';
import 'package:hocgiaoly_v1/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kích thước điện thoại phổ biến để kiểm tra giao diện (iPhone 14 / Pixel 7 ~ 390×844).
const phoneSize = Size(390, 844);
const smallPhoneSize = Size(360, 740);

/// Nạp nội dung + tạo một hồ sơ mới cho test.
///
/// LƯU Ý: hàm này đọc file asset thật — gọi trong `setUp`/`setUpAll`, hoặc trong `testWidgets` thì phải bọc
/// `await tester.runAsync(() => setUpApp(...))`, nếu không test sẽ treo (thời gian giả lập của testWidgets).
Future<void> setUpApp({AgeGroup group = AgeGroup.chungNhan, DateTime? today}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  await Content.i.load();
  await initializeDateFormatting('vi');
  final s = AppState.i;
  s.resetForTest();
  Hooks.resetForTest();
  if (today != null) s.clock = () => today;
  await s.load();
  s.addProfile(name: 'Test', group: group, saintName: 'Giuse');
}

/// Bọc màn hình trong MaterialApp có theme thật, ở kích thước điện thoại.
Future<void> pumpPhone(WidgetTester tester, Widget screen, {Size size = phoneSize, Brightness brightness = Brightness.light}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final group = AppState.i.group;
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(group: group, lit: Liturgy.of(AppState.i.today).color, brightness: brightness),
    home: screen,
  ));
  await tester.pump(const Duration(milliseconds: 600));
}
