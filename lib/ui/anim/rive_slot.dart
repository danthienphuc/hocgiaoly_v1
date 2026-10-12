import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart';

/// Chỗ cắm Rive (gói `rive` ^0.13.20). Chạy state machine (mặc định "State Machine 1");
/// file không có state machine đó thì phát hoạt cảnh đầu tiên.
///
/// Trả về null (để [AnimatedAsset] dùng Lottie / vẽ bằng code) khi:
/// - chạy web: rive_common tải WASM từ CDN lúc chạy → PWA mất tính offline;
/// - chạy `flutter test`: rive_common cần thư viện native.
Widget? buildRive(String assetPath, {String? stateMachine, Widget? placeholder}) {
  if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return null;
  return _RiveSlot(assetPath, stateMachine ?? 'State Machine 1', placeholder);
}

class _RiveSlot extends StatefulWidget {
  final String asset;
  final String stateMachine;
  final Widget? placeholder;
  const _RiveSlot(this.asset, this.stateMachine, this.placeholder);

  @override
  State<_RiveSlot> createState() => _RiveSlotState();
}

class _RiveSlotState extends State<_RiveSlot> {
  RiveAnimationController? _controller;

  void _onInit(Artboard artboard) {
    _controller?.dispose();
    RiveAnimationController? c = StateMachineController.fromArtboard(artboard, widget.stateMachine);
    if (c == null && artboard.linearAnimations.isNotEmpty) {
      c = SimpleAnimation(artboard.linearAnimations.first.name);
    }
    if (c != null) artboard.addController(c);
    _controller = c;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  // Có onInit thì RiveAnimation không tự chọn hoạt cảnh → tự gắn controller ở trên.
  // placeHolder hiện trong lúc nạp, và giữ nguyên nếu file hỏng.
  @override
  Widget build(BuildContext context) => RiveAnimation.asset(
        widget.asset,
        key: ValueKey(widget.asset),
        fit: BoxFit.contain,
        onInit: _onInit,
        placeHolder: widget.placeholder,
      );
}
