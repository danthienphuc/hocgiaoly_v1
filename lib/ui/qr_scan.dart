import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'theme.dart';
import 'widgets.dart';

/// Lý do không quét được.
enum ScanFailure { permissionDenied, noCamera, unsupported, other }

/// Nguồn ảnh quét — tách ra để kiểm thử (FakeScanSource trong test/support).
abstract class ScanSource {
  /// Dựng khung xem trước; gọi [onCode] mỗi khi đọc được một mã, [onFailure] khi không dùng được máy ảnh.
  Widget buildPreview(BuildContext context, {required ValueChanged<String> onCode, required ValueChanged<ScanFailure> onFailure});
  bool get hasTorch;
  Future<void> toggleTorch();
  Future<void> dispose();
}

/// Quét bằng gói mobile_scanner (Android, iOS, macOS, web). Tự xin quyền máy ảnh khi bắt đầu.
class MobileScannerSource implements ScanSource {
  MobileScannerSource();
  final MobileScannerController controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);

  static ScanFailure map(MobileScannerErrorCode c) => switch (c) {
        MobileScannerErrorCode.permissionDenied => ScanFailure.permissionDenied,
        MobileScannerErrorCode.unsupported => ScanFailure.noCamera,
        _ => ScanFailure.other,
      };

  @override
  Widget buildPreview(BuildContext context, {required ValueChanged<String> onCode, required ValueChanged<ScanFailure> onFailure}) {
    return MobileScanner(
      controller: controller,
      onDetect: (capture) {
        for (final b in capture.barcodes) {
          final v = b.rawValue;
          if (v != null && v.isNotEmpty) onCode(v);
        }
      },
      errorBuilder: (context, error) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onFailure(map(error.errorCode)));
        return const ColoredBox(color: Colors.black);
      },
    );
  }

  @override
  bool get hasTorch => !kIsWeb;

  @override
  Future<void> toggleTorch() => controller.toggleTorch();

  @override
  Future<void> dispose() => controller.dispose();
}

/// Khung quét QR dùng chung (điểm danh liên tục #19, phiếu liên kết #48, cài máy GLV, cửa nhà thờ #20).
///
/// - [continuous] = true: quét liên tục, bỏ qua cùng một mã lặp lại trong [repeatGap].
/// - [accept] trả false → báo "Mã không đúng" và bỏ qua.
/// - Không có quyền máy ảnh / máy không có máy ảnh / nền tảng không hỗ trợ → hướng dẫn + nút "Nhập mã bằng tay".
class QrScanView extends StatefulWidget {
  final ValueChanged<String> onCode;
  final bool continuous;
  final Duration repeatGap;
  final ScanSource? source;
  final String? hint;
  final VoidCallback? onManualEntry;
  final bool Function(String code)? accept;
  const QrScanView({
    super.key,
    required this.onCode,
    this.continuous = false,
    this.repeatGap = const Duration(seconds: 2),
    this.source,
    this.hint,
    this.onManualEntry,
    this.accept,
  });

  /// Nền tảng có máy quét (mobile_scanner): Android, iOS, macOS, web.
  static bool get platformSupported =>
      kIsWeb || const {TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS}.contains(defaultTargetPlatform);

  @override
  State<QrScanView> createState() => _QrScanViewState();
}

class _QrScanViewState extends State<QrScanView> {
  ScanSource? _source;
  ScanFailure? _failure;
  String? _last;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _done = false;
  String? _flash;
  bool _flashOk = true;
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _source = widget.source;
    if (_source == null) {
      if (QrScanView.platformSupported) {
        _source = MobileScannerSource();
      } else {
        _failure = ScanFailure.unsupported;
      }
    }
  }

  @override
  void dispose() {
    if (widget.source == null) _source?.dispose();
    super.dispose();
  }

  void _onCode(String code) {
    if (_done || !mounted) return;
    final now = DateTime.now();
    if (code == _last && now.difference(_lastAt) < widget.repeatGap) return;
    _last = code;
    _lastAt = now;
    if (widget.accept != null && !widget.accept!(code)) {
      setState(() {
        _flash = 'Mã này không phải mã của app Học Giáo Lý';
        _flashOk = false;
      });
      return;
    }
    if (!widget.continuous) _done = true;
    setState(() {
      _flash = widget.continuous ? '✓ Đã quét' : null;
      _flashOk = true;
    });
    widget.onCode(code);
  }

  void _onFailure(ScanFailure f) {
    if (mounted && _failure != f) setState(() => _failure = f);
  }

  @override
  Widget build(BuildContext context) {
    final f = _failure;
    if (f != null) {
      return _FailureView(
        failure: f,
        onRetry: f == ScanFailure.unsupported
            ? null
            : () => setState(() {
                  _failure = null;
                  _attempt++;
                }),
        onManual: widget.onManualEntry,
      );
    }
    final src = _source!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpace.radius),
      child: Stack(fit: StackFit.expand, children: [
        KeyedSubtree(key: ValueKey(_attempt), child: src.buildPreview(context, onCode: _onCode, onFailure: _onFailure)),
        IgnorePointer(
          child: Center(
            child: FractionallySizedBox(
              widthFactor: .7,
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 3),
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (_flash != null)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                    color: (_flashOk ? AppColors.leaf : AppColors.rose).withValues(alpha: .92), borderRadius: BorderRadius.circular(20)),
                child: Text(_flash!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            if (widget.hint != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(16)),
                child: Text(widget.hint!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
              ),
            if (widget.onManualEntry != null) ...[
              const SizedBox(height: 8),
              FilledButton.tonal(onPressed: widget.onManualEntry, child: const Text('Nhập mã bằng tay')),
            ],
          ]),
        ),
        if (src.hasTorch)
          Positioned(
            top: 8,
            right: 8,
            child: IconButton.filledTonal(
              tooltip: 'Bật/tắt đèn',
              onPressed: () => src.toggleTorch(),
              icon: const Icon(Icons.flashlight_on_rounded),
            ),
          ),
      ]),
    );
  }
}

class _FailureView extends StatelessWidget {
  final ScanFailure failure;
  final VoidCallback? onRetry;
  final VoidCallback? onManual;
  const _FailureView({required this.failure, this.onRetry, this.onManual});

  @override
  Widget build(BuildContext context) {
    final (emoji, title, body) = switch (failure) {
      ScanFailure.permissionDenied => (
          '📷',
          'Cần quyền dùng máy ảnh',
          'Để quét mã, hãy cho phép app dùng máy ảnh: vào Cài đặt → Ứng dụng → Học Giáo Lý → Quyền → Máy ảnh, rồi bấm "Thử lại".'
        ),
      ScanFailure.noCamera => ('🚫', 'Không tìm thấy máy ảnh', 'Máy này không có máy ảnh dùng được để quét mã. Bạn có thể nhập mã bằng tay.'),
      ScanFailure.unsupported => ('💻', 'Thiết bị chưa hỗ trợ quét mã', 'Hãy dùng điện thoại để quét, hoặc nhập mã bằng tay.'),
      ScanFailure.other => ('⚠️', 'Chưa mở được máy ảnh', 'Máy ảnh đang bận hoặc gặp lỗi. Hãy thử lại, hoặc nhập mã bằng tay.'),
    };
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppSpace.radius),
      ),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 44)),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          if (onRetry != null) BigButton('Thử lại', emoji: '🔄', onPressed: onRetry),
          if (onManual != null) ...[
            const SizedBox(height: 10),
            BigButton('Nhập mã bằng tay', emoji: '⌨️', outlined: true, onPressed: onManual),
          ],
        ]),
      ),
    );
  }
}

/// Trang quét toàn màn hình; trả về chuỗi mã đầu tiên (hoặc null nếu người dùng quay lại / chọn nhập tay).
class QrScanPage extends StatelessWidget {
  final String title;
  final String? hint;
  final ScanSource? source;
  final bool Function(String code)? accept;
  const QrScanPage({super.key, this.title = 'Quét mã QR', this.hint, this.source, this.accept});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.gutter),
          child: QrScanView(
            source: source,
            hint: hint,
            accept: accept,
            onCode: (c) => Navigator.of(context).pop(c),
            onManualEntry: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }
}
