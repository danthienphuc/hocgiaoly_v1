import 'package:flutter/material.dart';
import 'package:hocgiaoly_v1/ui/qr_scan.dart';

/// Nguồn quét giả: không cần máy ảnh. Gọi [emit] để "quét" một mã, [fail] để giả lập lỗi máy ảnh.
class FakeScanSource implements ScanSource {
  ValueChanged<String>? _onCode;
  ValueChanged<ScanFailure>? _onFailure;
  int builds = 0;
  bool torch = false;
  bool disposed = false;

  @override
  Widget buildPreview(BuildContext context, {required ValueChanged<String> onCode, required ValueChanged<ScanFailure> onFailure}) {
    builds++;
    _onCode = onCode;
    _onFailure = onFailure;
    return const ColoredBox(key: ValueKey('fake-scan-preview'), color: Colors.black);
  }

  void emit(String code) => _onCode?.call(code);
  void fail(ScanFailure f) => _onFailure?.call(f);

  @override
  bool get hasTorch => true;

  @override
  Future<void> toggleTorch() async => torch = !torch;

  @override
  Future<void> dispose() async => disposed = true;
}
