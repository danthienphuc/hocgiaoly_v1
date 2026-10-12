// Widget "Lời Chúa hôm nay" trên màn hình chính Android (#81) — không dùng gói ngoài.
//
// Dart → Android theo hai đường (đường nào cũng đủ để widget hiện đúng):
// 1. Ghi vào SharedPreferences kiểu cũ (`SharedPreferences.getInstance()`), lưu trong file
//    "FlutterSharedPreferences" với khoá "flutter.widget_verse" / "flutter.widget_ref" / "flutter.widget_title".
// 2. Gọi MethodChannel 'hocgiaoly/widget' → MainActivity lưu vào SharedPreferences riêng của widget
//    và vẽ lại widget ngay (VerseWidgetProvider.kt).
// Web, Linux, test: không làm gì.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeWidgetService {
  HomeWidgetService._();
  static final HomeWidgetService i = HomeWidgetService._();

  static const MethodChannel _channel = MethodChannel('hocgiaoly/widget');
  static const defaultTitle = 'Lời Chúa hôm nay';

  String? _last;

  static bool get _isTest {
    if (kIsWeb) return false;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  bool get supported => !kIsWeb && !_isTest && defaultTargetPlatform == TargetPlatform.android;

  Future<void> update({required String text, required String reference, String? title}) async {
    if (!supported) return;
    final t = (title ?? '').trim().isEmpty ? defaultTitle : title!.trim();
    final sig = '$text|$reference|$t';
    if (sig == _last) return;
    _last = sig;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('widget_verse', text);
      await prefs.setString('widget_ref', reference);
      await prefs.setString('widget_title', t);
    } catch (e) {
      debugPrint('Không lưu được dữ liệu widget: $e');
    }
    try {
      await _channel.invokeMethod<bool>('update', {'verse': text, 'ref': reference, 'title': t});
    } catch (e) {
      // Widget vẫn tự đọc SharedPreferences ở lần cập nhật định kỳ kế tiếp.
      debugPrint('Không cập nhật được widget ngay: $e');
    }
  }
}
