import 'package:flutter/widgets.dart';

/// Chỗ cắm Rive. Khi gói `rive` chưa được cài, trả về null để [AnimatedAsset] dùng Lottie/vẽ bằng code.
/// Sau khi `flutter pub add rive` thành công, file này được thay bằng bản dùng `RiveAnimation.asset`.
Widget? buildRive(String assetPath, {String? stateMachine}) => null;
