import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/hooks.dart';

/// Đếm thời gian dùng app (#108) khi app đang mở, và nhắc nghỉ sau một phiên dài (nguyên tắc 2).
/// Không chạy trong `flutter test` để không để lại hẹn giờ.
class UsageScope extends StatefulWidget {
  final Widget child;
  const UsageScope({super.key, required this.child});

  static const tick = Duration(seconds: 30);

  /// Phiên liên tục bao lâu thì gợi ý nghỉ.
  static const longSession = Duration(minutes: 25);

  @override
  State<UsageScope> createState() => _UsageScopeState();
}

bool get _inFlutterTest => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

class _UsageScopeState extends State<UsageScope> with WidgetsBindingObserver {
  Timer? _timer;
  Duration _session = Duration.zero;
  bool _nudged = false;

  @override
  void initState() {
    super.initState();
    if (_inFlutterTest) return;
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(UsageScope.tick, (_) {
      AppState.i.addUsage(UsageScope.tick.inSeconds);
      _session += UsageScope.tick;
      if (!_nudged && _session >= UsageScope.longSession) {
        _nudged = true;
        final g = AppState.i.group;
        AppState.i.celebrate('🌤️', 'Nghỉ mắt một chút nhé',
            '${g.youCap} đã ở với app khá lâu rồi. Ra chơi, giúp bố mẹ, rồi quay lại sau nha!');
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
      for (final f in Hooks.onResume) {
        unawaited(f());
      }
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _timer?.cancel();
      // Không gian riêng 🔥 khoá lại khi app vào nền.
      AppState.i.privateUnlocked.clear();
      // Rời app hơn vài phút thì tính là phiên mới.
      _session = Duration.zero;
      _nudged = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
