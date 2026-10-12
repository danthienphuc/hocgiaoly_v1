import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:record/record.dart';

import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../explore/common/explore_common.dart';
import 'voice/voice_io_stub.dart' if (dart.library.io) 'voice/voice_io.dart' as vio;

const voicesKey = 'voices';

class VoiceNote {
  final String id;
  String name;
  final String file;
  final String date;
  final int ms;
  VoiceNote({required this.id, required this.name, required this.file, required this.date, required this.ms});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'file': file, 'date': date, 'ms': ms};
  static VoiceNote? fromJson(dynamic j) {
    if (j is! Map || j['id'] == null || j['file'] == null) return null;
    return VoiceNote(
      id: '${j['id']}',
      name: '${j['name'] ?? 'Bản ghi'}',
      file: '${j['file']}',
      date: '${j['date'] ?? ''}',
      ms: (j['ms'] as num? ?? 0).toInt(),
    );
  }
}

List<VoiceNote> loadVoices() => (AppState.i.extraGet<List>(voicesKey) ?? const []).map(VoiceNote.fromJson).nonNulls.toList();
void _saveVoices(List<VoiceNote> v) => AppState.i.extraSet(voicesKey, v.map((e) => e.toJson()).toList());

bool get voicesAvailable => !kIsWeb && vio.voiceSupported;

String _fmt(int ms) {
  final s = ms ~/ 1000;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

const _nameIdeas = [
  'Bà nội đọc Kinh Kính Mừng',
  'Ông nội đọc Kinh Lạy Cha',
  'Bà ngoại chúc lành cho cháu',
  'Ông ngoại kể chuyện ngày rửa tội',
];

/// Bộ câu hỏi phỏng vấn ông bà — bản nháp idea/08 §7.3 (cần GLV duyệt).
const _interview = [
  'Ông/bà được rửa tội ở đâu, khi nào? Tên thánh của ông/bà là gì?',
  'Hồi nhỏ, nhà ông/bà đọc kinh tối thế nào? Ai xướng kinh?',
  'Ông/bà còn nhớ ngày Rước Lễ Lần Đầu của mình không?',
  'Ngày xưa đi lễ Chúa Nhật có xa không, đi bằng gì?',
  'Ông/bà thích kinh nào nhất? Ông/bà đọc cho cháu nghe được không?',
  'Ông/bà muốn dặn các cháu điều gì về đức tin?',
  'Ông/bà chúc lành cho cháu một câu được không?',
];

/// #110 Giọng ông bà: ghi âm ông bà đọc kinh, kể chuyện đức tin; nghe lại; chỉ lưu trong máy.
class GrandparentVoicesScreen extends StatefulWidget {
  const GrandparentVoicesScreen({super.key});
  @override
  State<GrandparentVoicesScreen> createState() => _GrandparentVoicesScreenState();
}

class _GrandparentVoicesScreenState extends State<GrandparentVoicesScreen> {
  AudioRecorder? _rec;
  AudioPlayer? _player;
  StreamSubscription<Amplitude>? _ampSub;
  StreamSubscription<void>? _doneSub;
  Timer? _ticker;
  bool _recording = false;
  bool _busy = false;
  String? _pendingId;
  String? _pendingPath;
  DateTime? _startedAt;
  int _elapsedMs = 0;
  final List<double> _levels = [];
  String? _playingId;

  @override
  void dispose() {
    _ticker?.cancel();
    _ampSub?.cancel();
    _doneSub?.cancel();
    final rec = _rec;
    if (rec != null) {
      if (_recording) unawaited(rec.cancel().catchError((_) {}));
      unawaited(rec.dispose().catchError((_) {}));
    }
    unawaited(_player?.dispose().catchError((_) {}));
    super.dispose();
  }

  void _snack(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _start() async {
    if (_busy) return;
    _busy = true;
    try {
      await _stopPlaying();
      final rec = _rec ??= AudioRecorder();
      if (!await rec.hasPermission()) {
        if (mounted) _explainPermission();
        return;
      }
      final dir = await vio.voicesDirPath();
      final id = 'v${DateTime.now().millisecondsSinceEpoch}';
      final path = '$dir/$id.m4a';
      await rec.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, sampleRate: 44100, numChannels: 1),
          path: path);
      HapticFeedback.mediumImpact();
      _levels.clear();
      _ampSub = rec.onAmplitudeChanged(const Duration(milliseconds: 110)).listen((a) {
        if (!mounted) return;
        setState(() {
          _levels.add(((a.current + 50) / 50).clamp(0.04, 1.0));
          if (_levels.length > 80) _levels.removeAt(0);
        });
      });
      _startedAt = DateTime.now();
      _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (mounted) setState(() => _elapsedMs = DateTime.now().difference(_startedAt!).inMilliseconds);
      });
      setState(() {
        _recording = true;
        _pendingId = id;
        _pendingPath = path;
        _elapsedMs = 0;
      });
    } catch (e) {
      debugPrint('Ghi âm lỗi: $e');
      _snack('Không ghi âm được trên máy này.');
    } finally {
      _busy = false;
    }
  }

  void _explainPermission() {
    showAppSheet(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Cần quyền dùng micro', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Text(
            'Để ghi giọng ông bà, app cần quyền micro. Bố mẹ mở Cài đặt của máy → Ứng dụng → Học Giáo Lý → Quyền → Micro và cho phép nhé. '
            'Bản ghi chỉ lưu trong máy, không gửi đi đâu.',
            style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 16),
        Builder(builder: (ctx) => BigButton('Đã hiểu', onPressed: () => Navigator.pop(ctx))),
      ]),
    );
  }

  Future<void> _stop({required bool save}) async {
    if (!_recording) return;
    _ticker?.cancel();
    _ampSub?.cancel();
    _ampSub = null;
    String? path;
    try {
      path = await _rec?.stop();
    } catch (_) {}
    path ??= _pendingPath;
    final ms = _startedAt == null ? _elapsedMs : DateTime.now().difference(_startedAt!).inMilliseconds;
    setState(() => _recording = false);
    if (path == null) return;
    if (!save || ms < 800) {
      await vio.deleteVoiceFile(path);
      if (save) _snack('Bản ghi ngắn quá, mình ghi lại nhé.');
      return;
    }
    if (!mounted) return;
    final name = await _askName(_nameIdeas.first);
    final file = path.split(RegExp(r'[\\/]')).last;
    final note = VoiceNote(
      id: _pendingId ?? 'v${DateTime.now().millisecondsSinceEpoch}',
      name: (name ?? '').trim().isEmpty ? 'Bản ghi ngày ${ymd(AppState.i.today)}' : name!.trim(),
      file: file,
      date: ymd(AppState.i.today),
      ms: ms,
    );
    _saveVoices([note, ...loadVoices()]);
    if (mounted) setState(() {});
    AppState.i.celebrate('🎙️', 'Đã giữ lại một giọng thân thương', note.name);
  }

  Future<String?> _askName(String initial) {
    final ctrl = TextEditingController(text: initial);
    return showAppSheet<String>(
      context,
      child: Builder(
        builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Đặt tên bản ghi', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Vd. Bà nội đọc Kinh Kính Mừng'),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final idea in _nameIdeas) ActionChip(label: Text(idea), onPressed: () => ctrl.text = idea),
          ]),
          const SizedBox(height: 16),
          BigButton('Lưu', emoji: '💾', onPressed: () => Navigator.pop(ctx, ctrl.text)),
        ]),
      ),
    );
  }

  Future<void> _stopPlaying() async {
    if (_playingId == null) return;
    try {
      await _player?.stop();
    } catch (_) {}
    if (mounted) setState(() => _playingId = null);
  }

  Future<void> _togglePlay(VoiceNote n) async {
    if (_recording) return;
    if (_playingId == n.id) return _stopPlaying();
    try {
      final p = _player ??= AudioPlayer();
      _doneSub ??= p.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playingId = null);
      });
      final dir = await vio.voicesDirPath();
      final path = '$dir/${n.file}';
      if (!await vio.voiceFileExists(path)) {
        _snack('Không tìm thấy tệp ghi âm trong máy.');
        return;
      }
      await p.stop();
      await p.play(DeviceFileSource(path));
      if (mounted) setState(() => _playingId = n.id);
    } catch (e) {
      debugPrint('Phát lỗi: $e');
      _snack('Không phát được bản ghi này.');
    }
  }

  Future<void> _rename(VoiceNote n) async {
    final name = await _askName(n.name);
    if (name == null || name.trim().isEmpty) return;
    final list = loadVoices();
    for (final v in list) {
      if (v.id == n.id) v.name = name.trim();
    }
    _saveVoices(list);
    if (mounted) setState(() {});
  }

  Future<void> _delete(VoiceNote n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá bản ghi?'),
        content: Text('“${n.name}” sẽ bị xoá khỏi máy và không lấy lại được.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Giữ lại')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (ok != true) return;
    if (_playingId == n.id) await _stopPlaying();
    try {
      final dir = await vio.voicesDirPath();
      await vio.deleteVoiceFile('$dir/${n.file}');
    } catch (_) {}
    _saveVoices(loadVoices()..removeWhere((v) => v.id == n.id));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final voices = loadVoices();
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (!voicesAvailable) {
      return AppPage(title: 'Giọng ông bà', children: [
        const _Banner(),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppSpace.radius),
          ),
          child: Text(
            'Tính năng ghi âm chỉ có trong ứng dụng trên điện thoại (Android/iPhone). '
            'Trên trình duyệt, app không lưu được tệp âm thanh vào máy nên phần này tạm ẩn.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ]);
    }
    return AppPage(
      title: 'Giọng ông bà',
      bottom: _recording
          ? null
          : BigButton('Ghi âm mới',
              key: const ValueKey('voice-record'), emoji: '🎙️', color: const Color(0xFFD64545), onPressed: _start),
      children: [
        const _Banner(),
        const SizedBox(height: 10),
        Text('🤝 Hỏi ý ông bà trước khi ghi. Bản ghi chỉ lưu trong máy này, không tải lên đâu cả.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft)),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          child: _recording ? _recorderPanel(context) : const SizedBox(width: double.infinity),
        ),
        SectionTitle('Bản ghi của nhà mình',
            emoji: '📼', trailing: Text('${voices.length}', style: Theme.of(context).textTheme.labelLarge)),
        if (voices.isEmpty)
          const EmptyHint(emoji: '👵', text: 'Chưa có bản ghi nào.\nMời ông bà đọc một kinh hay kể một chuyện đức tin nhé!')
        else
          ...staggered([
            for (final v in voices)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _VoiceTile(
                  note: v,
                  playing: _playingId == v.id,
                  onPlay: () => _togglePlay(v),
                  onRename: () => _rename(v),
                  onDelete: () => _delete(v),
                ),
              ),
          ]),
        const SizedBox(height: 6),
        Card(
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              leading: const Text('💡', style: TextStyle(fontSize: 22)),
              title: const Text('Gợi ý câu hỏi phỏng vấn ông bà'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              children: [
                for (var i = 0; i < _interview.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('${i + 1}. ${_interview[i]}', style: Theme.of(context).textTheme.bodyLarge),
                  ).animate().fadeIn(delay: (i * 50).ms, duration: 300.ms).slideX(begin: .05),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _recorderPanel(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFD64545).withValues(alpha: .08),
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(color: const Color(0xFFD64545).withValues(alpha: .4)),
      ),
      child: Column(children: [
        Row(children: [
          Container(width: 14, height: 14, decoration: const BoxDecoration(color: Color(0xFFD64545), shape: BoxShape.circle))
              .animate(onPlay: (c) => motionOff(context) ? null : c.repeat(reverse: true))
              .fadeOut(begin: 1, duration: 700.ms),
          const SizedBox(width: 10),
          Text('Đang ghi âm…', style: Theme.of(context).textTheme.titleMedium),
          const Spacer(),
          Text(_fmt(_elapsedMs),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
        const SizedBox(height: 12),
        SizedBox(
            height: 64,
            width: double.infinity,
            child: CustomPaint(painter: _WavePainter(List.of(_levels), const Color(0xFFD64545)))),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: BigButton('Huỷ', outlined: true, onPressed: () => _stop(save: false))),
          const SizedBox(width: 10),
          Expanded(
              child: BigButton('Dừng & lưu', emoji: '⏹️', color: const Color(0xFFD64545), onPressed: () => _stop(save: true))),
        ]),
      ]),
    ).animate().fadeIn(duration: 250.ms).scale(begin: const Offset(.97, .97));
  }
}

class _Banner extends StatelessWidget {
  const _Banner();
  @override
  Widget build(BuildContext context) => const FeatureBanner(
        emoji: '👵',
        title: 'Giữ lại giọng ông bà',
        subtitle: 'Ông bà đọc kinh theo cung kinh quê nhà, kể chuyện đức tin, chúc lành cho cháu — làm kỷ niệm cho cả nhà.',
        color: Color(0xFFB07A4F),
      );
}

class _VoiceTile extends StatelessWidget {
  final VoiceNote note;
  final bool playing;
  final VoidCallback onPlay;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  const _VoiceTile(
      {required this.note, required this.playing, required this.onPlay, required this.onRename, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final c = const Color(0xFFB07A4F);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
      decoration: BoxDecoration(
        color:
            dark ? Color.lerp(const Color(0xFF221D30), c, playing ? .3 : .12) : Color.lerp(Colors.white, c, playing ? .2 : .07),
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(color: c.withValues(alpha: playing ? .7 : .25)),
      ),
      child: Row(children: [
        Semantics(
          button: true,
          label: playing ? 'Dừng' : 'Nghe',
          child: Bouncy(
            onTap: onPlay,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: playing ? c : c.withValues(alpha: .18), shape: BoxShape.circle),
              child: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded, color: playing ? Colors.white : c, size: 30),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(note.name, style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Row(children: [
              Flexible(
                child: Text('${note.date} · ${_fmt(note.ms)}',
                    style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              if (playing) const _Equalizer(),
            ]),
          ]),
        ),
        PopupMenuButton<String>(
          tooltip: 'Tuỳ chọn',
          onSelected: (v) => v == 'rename' ? onRename() : onDelete(),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'rename', child: Text('Đổi tên')),
            PopupMenuItem(value: 'delete', child: Text('Xoá')),
          ],
        ),
      ]),
    );
  }
}

/// Ba vạch nhún nhảy khi đang phát.
class _Equalizer extends StatelessWidget {
  const _Equalizer();
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < 3; i++)
        Container(
          width: 4,
          height: 14,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
        )
            .animate(onPlay: (ctl) => motionOff(context) ? null : ctl.repeat(reverse: true))
            .scaleY(begin: .3, end: 1, alignment: Alignment.bottomCenter, duration: (300 + i * 120).ms, curve: Curves.easeInOut),
    ]);
  }
}

class _WavePainter extends CustomPainter {
  final List<double> levels;
  final Color color;
  _WavePainter(this.levels, this.color);
  @override
  void paint(Canvas canvas, Size s) {
    const n = 48;
    final barW = s.width / n;
    final p = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = max(2.0, barW * .55);
    final data = levels.length > n ? levels.sublist(levels.length - n) : levels;
    for (var i = 0; i < n; i++) {
      final idx = i - (n - data.length);
      final v = idx >= 0 ? data[idx] : .04;
      final h = max(3.0, v * s.height * .9);
      final x = i * barW + barW / 2;
      canvas.drawLine(Offset(x, s.height / 2 - h / 2), Offset(x, s.height / 2 + h / 2),
          p..color = color.withValues(alpha: idx >= 0 ? .9 : .25));
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => true;
}
