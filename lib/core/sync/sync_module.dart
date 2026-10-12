import 'dart:async';

import 'package:flutter/widgets.dart';

import '../hooks.dart';
import 'sync.dart';

/// Đăng ký module đồng bộ lớp (Apps Script) vào app (điểm cắm trong lib/core/hooks.dart). Gọi một lần từ main.dart.
///
/// - Nạp cấu hình / phiên GLV / hàng đợi đã lưu (mặc định "chưa cấu hình" → app chạy như cũ, không gọi mạng).
/// - `flutter run --dart-define=HGL_DEV_API=http://10.0.2.2:8787` → tự trỏ tới máy chủ mô phỏng.
/// - Khi app mở lại: gửi hàng đợi, làm mới dữ liệu đã cũ (Hooks.onResume).
/// - Gốc app dựng lại khi cấu hình / trạng thái đăng nhập đổi (Hooks.rootListenables ← Sync.i.revision).
/// - GLV: app ở nền quá 10 phút thì tự khoá.
void registerSyncModule() {
  final s = Sync.i;
  unawaited(s.init().catchError((Object e) => debugPrint('Không khởi động được đồng bộ: $e')));
  Hooks.rootListenables.add(s.revision);
  Hooks.onResume.add(s.onResume);
  WidgetsBinding.instance.addObserver(_SyncLifecycle());
}

class _SyncLifecycle with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) Sync.i.auth.notePaused();
  }
}
