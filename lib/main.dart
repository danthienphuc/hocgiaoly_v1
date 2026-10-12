import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/app_state.dart';
import 'core/content.dart';
import 'core/demo.dart';
import 'core/notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));
  await Future.wait([
    Content.i.load(),
    AppState.i.load(),
    initializeDateFormatting('vi'),
  ]);
  await Demo.applyFromUrl();
  runApp(const HocGiaoLyApp());
  // Lời nhắc chạy nền sau khi giao diện đã lên, không làm chậm lúc mở app.
  ReminderService.i.init().then((_) => ReminderService.i.reschedule());
}
