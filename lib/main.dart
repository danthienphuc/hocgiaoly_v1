import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/app_state.dart';
import 'core/content.dart';
import 'core/demo.dart';
import 'core/notifications.dart';
import 'core/ota/content_updater.dart';
import 'core/sync/sync_module.dart';
import 'features/admin/register.dart';
import 'features/kids_extras/register.dart';
import 'features/parent_class/register.dart';
import 'features/teacher/register.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));
  await Future.wait([
    Content.i.load(),
    AppState.i.load(),
    initializeDateFormatting('vi'),
  ]);
  // Nội dung cập nhật (OTA, #49) đã tải ở lần trước: nạp trước khung hình đầu để mọi màn dùng cùng một bản.
  try {
    await ContentUpdater.i.applyAtStartup().timeout(const Duration(seconds: 3));
  } catch (e) {
    debugPrint('Không nạp được nội dung cập nhật: $e');
  }
  // Các module tự cắm vào màn hình sẵn có qua lib/core/hooks.dart.
  registerSyncModule();
  registerKidsExtras();
  registerTeacherModule();
  registerAdminModule();
  registerFamilyModule();
  await Demo.applyFromUrl();
  runApp(const HocGiaoLyApp());
  // Lời nhắc chạy nền sau khi giao diện đã lên, không làm chậm lúc mở app.
  ReminderService.i.init().then((_) => ReminderService.i.reschedule());
}
