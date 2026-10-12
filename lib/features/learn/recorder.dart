// #72 Tự ghi âm & nghe lại: trẻ đọc thuộc rồi nghe lại giọng mình.
// File ghi âm chỉ lưu trong thư mục tài liệu của app trên máy, không gửi đi đâu.
// Cần quyền micro: Android khai báo <uses-permission android:name="android.permission.RECORD_AUDIO"/>,
// iOS cần NSMicrophoneUsageDescription trong Info.plist.
import 'dart:async';
import 'dart:io' show Directory, File;
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../ui/theme.dart';
import 'learn_common.dart';

class RecorderPanel extends StatefulWidget {
  /// Id của kinh / câu hỏi–đáp / câu Lời Chúa (dùng làm tên file).
  final String id;
  const RecorderPanel({super.key, required this.id});

  @override
  State<RecorderPanel> createState() => _RecorderPanelState();
}

class _RecorderPanelState extends State<RecorderPanel> with SingleTickerProviderStateMixin {
  AudioRecorder? _rec;
  AudioPlayer? _player;
  StreamSubscription<void>? _doneSub;
  String? _path;
  bool _recording = false;
  bool _playing = false;
  bool _hasFile = false;
  final Stopwatch _watch = Stopwatch();
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) _resolvePath();
  }

  Future<void> _resolvePath() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final safe = widget.id.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final path = '${dir.path}/ghi_am/$safe.m4a';
      final f = File(path);
      var exists = await f.exists();
      // Tự xoá bản ghi cũ hơn 30 ngày (riêng tư, gọn máy).
      if (exists && DateTime.now().difference(await f.lastModified()).inDays > 30) {
        await f.delete();
        exists = false;
      }
      if (!mounted) return;
      setState(() {
        _path = path;
        _hasFile = exists;
      });
    } catch (_) {
      // Máy không có thư mục tài liệu (hoặc đang chạy test) — ẩn nút nghe lại.
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _doneSub?.cancel();
    final rec = _rec;
    if (rec != null) {
      unawaited(rec.dispose().catchError((_) {}));
    }
    final p = _player;
    if (p != null) {
      unawaited(p.dispose().catchError((_) {}));
    }
    super.dispose();
  }

  void _say(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _toggleRecord() async {
    final path = _path;
    if (path == null) {
      _say('Máy này chưa ghi âm được.');
      return;
    }
    try {
      if (_recording) {
        await _rec?.stop();
        _watch.stop();
        _pulse.stop();
        HapticFeedback.lightImpact();
        setState(() {
          _recording = false;
          _hasFile = true;
        });
        return;
      }
      await _player?.stop();
      final rec = _rec ??= AudioRecorder();
      if (!await rec.hasPermission()) {
        _say(AppState.i.group.isTeen
            ? 'Cần cho phép app dùng micro để ghi âm (trong Cài đặt của máy).'
            : 'Cần cho phép app dùng micro để ghi âm (nhờ bố mẹ giúp nhé).');
        return;
      }
      await Directory(path.substring(0, path.lastIndexOf('/'))).create(recursive: true);
      await rec.start(const RecordConfig(encoder: AudioEncoder.aacLc, numChannels: 1), path: path);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      _watch
        ..reset()
        ..start();
      if (!reduceMotionOf(context)) _pulse.repeat();
      setState(() {
        _recording = true;
        _playing = false;
      });
    } catch (e) {
      _say('Chưa ghi âm được: hãy thử lại sau.');
      setState(() => _recording = false);
    }
  }

  Future<void> _togglePlay() async {
    final path = _path;
    if (path == null || !_hasFile) return;
    try {
      final p = _player ??= AudioPlayer();
      _doneSub ??= p.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playing = false);
      });
      if (_playing) {
        await p.stop();
        setState(() => _playing = false);
      } else {
        await p.play(DeviceFileSource(path));
        setState(() => _playing = true);
      }
    } catch (_) {
      _say('Chưa phát lại được bản ghi.');
    }
  }

  Future<void> _delete() async {
    final path = _path;
    if (path == null) return;
    try {
      await _player?.stop();
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    if (mounted) setState(() => _hasFile = _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    if (kIsWeb) {
      return _shell(context, [
        Text(
            'Trên bản web, app chưa ghi âm được vì trình duyệt giới hạn micro và nơi lưu file. '
            'Hãy dùng app trên điện thoại để tự ghi âm và nghe lại giọng ${g.you} nhé.',
            style: text.bodyMedium),
      ]);
    }
    return _shell(context, [
      Text(
        g.isKid
            ? 'Con đọc thuộc, bố mẹ cùng nghe lại với con.'
            : g.isTeen
                ? 'Đọc thuộc không nhìn chữ, rồi nghe lại để tự kiểm tra. Bản ghi chỉ lưu trong máy.'
                : 'Đọc thuộc không nhìn chữ, rồi nghe lại giọng mình. Bản ghi chỉ lưu trong máy.',
        style: text.bodyMedium,
      ),
      const SizedBox(height: 14),
      Row(children: [
        Semantics(
          button: true,
          label: _recording ? 'Dừng ghi âm' : 'Bắt đầu ghi âm',
          child: GestureDetector(
            onTap: _toggleRecord,
            child: SizedBox(
              width: 76,
              height: 76,
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) => CustomPaint(
                  painter: _PulsePainter(_recording ? _pulse.value : -1, scheme.error),
                  child: Center(
                    child: AnimatedContainer(
                      duration: motion(context, const Duration(milliseconds: 250)),
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: _recording ? scheme.error : scheme.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: (_recording ? scheme.error : scheme.primary).withValues(alpha: .35),
                              blurRadius: 12)
                        ],
                      ),
                      child: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 30),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _recording
              ? AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) {
                    final s = _watch.elapsed.inSeconds;
                    return Text('Đang ghi… ${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}',
                        style: text.titleMedium?.copyWith(color: scheme.error));
                  },
                )
              : AnimatedSwitcher(
                  duration: motion(context, const Duration(milliseconds: 300)),
                  child: _hasFile
                      ? Wrap(key: const ValueKey('has'), spacing: 8, runSpacing: 8, children: [
                          FilledButton.tonalIcon(
                            onPressed: _togglePlay,
                            icon: Icon(_playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
                            label: Text(_playing ? 'Dừng' : 'Nghe lại'),
                          ),
                          IconButton(
                            tooltip: 'Xoá bản ghi',
                            onPressed: _delete,
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ])
                      : Text(key: const ValueKey('none'), 'Chạm vào micro để bắt đầu.', style: text.bodyMedium),
                ),
        ),
      ]),
    ]);
  }

  Widget _shell(BuildContext context, List<Widget> children) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(AppSpace.radius),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🎙️', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(child: Text('Tự ghi âm & nghe lại', style: Theme.of(context).textTheme.titleMedium)),
        ]),
        const SizedBox(height: 8),
        ...children,
      ]),
    ).animate().fadeIn(duration: motion(context, 300.ms));
  }
}

/// Các vòng sóng lan ra quanh nút micro khi đang ghi.
class _PulsePainter extends CustomPainter {
  final double t;
  final Color color;
  _PulsePainter(this.t, this.color);
  @override
  void paint(Canvas canvas, Size s) {
    if (t < 0) return;
    final c = s.center(Offset.zero);
    for (var k = 0; k < 2; k++) {
      final v = (t + k * .5) % 1.0;
      canvas.drawCircle(
        c,
        28 + v * (min(s.width, s.height) / 2 - 28),
        Paint()
          ..color = color.withValues(alpha: (1 - v) * .45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.t != t;
}
