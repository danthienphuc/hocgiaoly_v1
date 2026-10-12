// #84 Nhật ký với Chúa — thêm "Vẽ" (dùng lại bảng vẽ lib/features/explore/creative) và "Ghi âm".
// Tranh nhật ký nằm trong kho riêng `journalDrawings` (KHÔNG hiện ở thư viện tranh chung), bản ghi âm nằm trong
// thư mục tài liệu của app (nhat_ky/). Cả hai chỉ mở được từ màn Nhật ký — với 🔥 màn này nằm sau TeenPrivateGate.
// Không gửi đi đâu. (Không dùng lại RecorderPanel vì panel đó tự xoá bản ghi sau 30 ngày — không hợp với nhật ký.)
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
import '../../core/profile.dart';
import '../../ui/widgets.dart';
import '../explore/creative/drawing.dart';
import '../explore/creative/drawing_board.dart';
import 'kx_common.dart';

const journalDrawingsKey = 'journalDrawings';
const _mediaKey = 'journalMedia';

Map<String, dynamic> _media() => Map<String, dynamic>.from(AppState.i.extraGet<Map>(_mediaKey) ?? const {});

void _setMedia(String entryId, Map<String, dynamic>? v) {
  final m = _media();
  if (v == null) {
    m.remove(entryId);
  } else {
    m[entryId] = v;
  }
  AppState.i.extraSet(_mediaKey, m);
}

/// Mục nhật ký có kèm tranh / ghi âm?
bool isJournalMedia(JournalEntry e) => e.kind == 'drawing' || e.kind == 'voice';

/// Vẽ một trang nhật ký.
Future<void> addJournalDrawing(BuildContext context) async {
  String? entryId;
  await pushPage(
    context,
    DrawingBoardScreen(
      storeKey: journalDrawingsKey,
      onSaved: (d, isNew) {
        if (entryId != null) return;
        final e = AppState.i.addJournal('drawing', AppState.i.group == AgeGroup.monDe ? 'Bức vẽ' : 'Tranh con vẽ tặng Chúa', emoji: '🎨');
        entryId = e.id;
        _setMedia(e.id, {'t': 'drawing', 'ref': d.id});
      },
    ),
  );
}

/// Ghi âm một lời thưa với Chúa.
Future<void> addJournalVoice(BuildContext context) async {
  if (kIsWeb) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bản web chưa ghi âm được — hãy dùng app trên điện thoại nhé.')));
    return;
  }
  final file = await pushPage<String>(context, const JournalVoiceScreen());
  if (file == null) return;
  final e = AppState.i.addJournal('voice', AppState.i.group == AgeGroup.monDe ? 'Lời thưa (ghi âm)' : 'Con thưa với Chúa (ghi âm)',
      emoji: '🎙️');
  _setMedia(e.id, {'t': 'voice', 'ref': file});
}

/// Mở tranh / bản ghi của một mục nhật ký.
Future<void> openJournalMedia(BuildContext context, JournalEntry e) async {
  final m = _media()[e.id];
  if (m is! Map) return;
  if (m['t'] == 'drawing') {
    final d = loadDrawings(key: journalDrawingsKey).where((x) => x.id == m['ref']).firstOrNull;
    if (d == null) return;
    await pushPage(context, DrawingBoardScreen(existing: d, storeKey: journalDrawingsKey));
  } else if (m['t'] == 'voice') {
    await showAppSheet<void>(context, child: _VoicePlayer(fileName: '${m['ref']}', title: e.text));
  }
}

/// Xoá tranh / tệp ghi âm đi kèm khi xoá mục nhật ký.
Future<void> deleteJournalMedia(String entryId) async {
  final m = _media()[entryId];
  _setMedia(entryId, null);
  if (m is! Map) return;
  if (m['t'] == 'drawing') {
    deleteDrawing('${m['ref']}', key: journalDrawingsKey);
  } else if (m['t'] == 'voice') {
    await _deleteQuiet('${m['ref']}');
  }
}

/// Hình nhỏ của tranh nhật ký (null nếu không phải tranh).
Widget? journalThumb(JournalEntry e) {
  final m = _media()[e.id];
  if (m is! Map || m['t'] != 'drawing') return null;
  final d = loadDrawings(key: journalDrawingsKey).where((x) => x.id == m['ref']).firstOrNull;
  if (d == null) return null;
  return ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SizedBox(width: 48, height: 48, child: CustomPaint(painter: DrawingPainter(d))),
  );
}

Future<void> _deleteQuiet(String fileName) async {
  try {
    final f = File(await _voicePath(fileName));
    if (await f.exists()) await f.delete();
  } catch (_) {}
}

Future<String> _voicePath(String fileName) async {
  final dir = await getApplicationDocumentsDirectory();
  return '${dir.path}/nhat_ky/$fileName';
}

// ───────────────────────────── Ghi âm ─────────────────────────────

class JournalVoiceScreen extends StatefulWidget {
  const JournalVoiceScreen({super.key});
  @override
  State<JournalVoiceScreen> createState() => _JournalVoiceScreenState();
}

class _JournalVoiceScreenState extends State<JournalVoiceScreen> with SingleTickerProviderStateMixin {
  final String _name = 'nk_${DateTime.now().microsecondsSinceEpoch}.m4a';
  AudioRecorder? _rec;
  AudioPlayer? _player;
  bool _recording = false;
  bool _has = false;
  bool _saved = false;
  final Stopwatch _watch = Stopwatch();
  Timer? _ticker;
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void dispose() {
    _ticker?.cancel();
    _pulse.dispose();
    final rec = _rec;
    if (rec != null) unawaited(rec.dispose().catchError((_) {}));
    final p = _player;
    if (p != null) unawaited(p.dispose().catchError((_) {}));
    // Rời màn mà không lưu → xoá bản ghi tạm.
    if (!_saved && _has) {
      unawaited(_deleteQuiet(_name));
    }
    super.dispose();
  }

  void _say(String msg) => ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _toggle() async {
    try {
      if (_recording) {
        await _rec?.stop();
        _watch.stop();
        _ticker?.cancel();
        _pulse.stop();
        HapticFeedback.lightImpact();
        setState(() {
          _recording = false;
          _has = true;
        });
        return;
      }
      final rec = _rec ??= AudioRecorder();
      if (!await rec.hasPermission()) {
        _say(AppState.i.group == AgeGroup.monDe
            ? 'Cần cho phép app dùng micro (trong Cài đặt của máy).'
            : 'Cần cho phép app dùng micro (nhờ bố mẹ giúp nhé).');
        return;
      }
      final path = await _voicePath(_name);
      await Directory(path.substring(0, path.lastIndexOf('/'))).create(recursive: true);
      await rec.start(const RecordConfig(encoder: AudioEncoder.aacLc, numChannels: 1), path: path);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      _watch
        ..reset()
        ..start();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
        if (_watch.elapsed.inMinutes >= 3) _toggle(); // tối đa 3 phút
      });
      if (!motionOff(context)) _pulse.repeat();
      setState(() => _recording = true);
    } catch (_) {
      _say('Chưa ghi âm được, hãy thử lại sau.');
      setState(() => _recording = false);
    }
  }

  Future<void> _play() async {
    try {
      final p = _player ??= AudioPlayer();
      await p.stop();
      await p.play(DeviceFileSource(await _voicePath(_name)));
    } catch (_) {
      _say('Chưa phát lại được.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final s = _watch.elapsed.inSeconds;
    return AppPage(
      title: 'Ghi âm lời thưa',
      bottom: BigButton(
        'Lưu vào nhật ký',
        key: const ValueKey('voice-save'),
        emoji: '💾',
        onPressed: !_has || _recording
            ? null
            : () {
                _saved = true;
                Navigator.of(context).pop(_name);
              },
      ),
      children: [
        KxGuide(g == AgeGroup.monDe ? '' : 'Con nói với Chúa điều con muốn kể. Chỉ lưu trong máy thôi.'),
        if (g == AgeGroup.monDe)
          KxPanel(child: Text('Bản ghi chỉ lưu trong máy, nằm trong nhật ký riêng của bạn.', style: t.bodyLarge)),
        const SizedBox(height: 30),
        Center(
          child: Semantics(
            button: true,
            label: _recording ? 'Dừng ghi âm' : 'Bắt đầu ghi âm',
            child: GestureDetector(
              key: const ValueKey('voice-record'),
              onTap: _toggle,
              child: SizedBox(
                width: 160,
                height: 160,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, __) => CustomPaint(
                    painter: _Rings(_recording ? _pulse.value : -1, scheme.error),
                    child: Center(
                      child: AnimatedContainer(
                        duration: kxDur(context, const Duration(milliseconds: 250)),
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(color: _recording ? scheme.error : scheme.primary, shape: BoxShape.circle),
                        child: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 44),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            _recording ? 'Đang ghi… ${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}' : (_has ? 'Đã ghi xong.' : 'Chạm vào micro để bắt đầu.'),
            style: t.titleMedium,
          ),
        ),
        if (_has && !_recording) ...[
          const SizedBox(height: 12),
          Center(
            child: FilledButton.tonalIcon(onPressed: _play, icon: const Icon(Icons.play_arrow_rounded), label: const Text('Nghe lại')),
          ).animate().fadeIn(duration: kxDur(context, 300.ms)),
        ],
      ],
    );
  }
}

class _Rings extends CustomPainter {
  final double t;
  final Color color;
  _Rings(this.t, this.color);
  @override
  void paint(Canvas canvas, Size s) {
    if (t < 0) return;
    final c = s.center(Offset.zero);
    for (var k = 0; k < 3; k++) {
      final v = (t + k / 3) % 1.0;
      canvas.drawCircle(c, 48 + v * (min(s.width, s.height) / 2 - 48), Paint()
        ..color = color.withValues(alpha: (1 - v) * .4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
  }

  @override
  bool shouldRepaint(_Rings old) => old.t != t;
}

class _VoicePlayer extends StatefulWidget {
  final String fileName;
  final String title;
  const _VoicePlayer({required this.fileName, required this.title});
  @override
  State<_VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<_VoicePlayer> {
  AudioPlayer? _p;
  bool _playing = false;
  StreamSubscription<void>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    final p = _p;
    if (p != null) unawaited(p.dispose().catchError((_) {}));
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      final p = _p ??= AudioPlayer();
      _sub ??= p.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playing = false);
      });
      if (_playing) {
        await p.stop();
        setState(() => _playing = false);
      } else {
        await p.play(DeviceFileSource(await _voicePath(widget.fileName)));
        setState(() => _playing = true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('Không mở được bản ghi.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('🎙️', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 8),
        Text(widget.title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        BigButton(_playing ? 'Dừng' : 'Nghe lại', emoji: _playing ? '⏹️' : '▶️', onPressed: _toggle),
        const SizedBox(height: 12),
      ]);
}
