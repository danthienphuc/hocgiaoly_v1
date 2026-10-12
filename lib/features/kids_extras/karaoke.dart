// #58 Đọc kinh theo kiểu karaoke: tô sáng từng chữ đồng bộ với giọng đọc của máy.
// - Dùng flutter_tts `setProgressHandler(text, start, end, word)` (Android API 26+, iOS, web có sự kiện ranh giới chữ).
// - Máy / nền tảng không gửi sự kiện tiến độ (hoặc không có TTS): tô theo nhịp thời gian ước lượng theo âm tiết.
// - Chữ kinh: NGUYÊN VĂN prayers.json (chỉ bỏ dấu "–"/"+" đầu dòng xướng–đáp khi hiển thị nhịp).
// Cung kinh thu âm thật (giọng cộng đoàn của giáo phận) sẽ bổ sung sau.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/speech.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'kx_common.dart';

const karaokePrayerIds = [
  'dau_thanh_gia',
  'kinh_lay_cha',
  'kinh_kinh_mung',
  'kinh_sang_danh',
  'kinh_an_nan_toi',
  'kinh_tin_kinh',
  'kinh_truyen_tin',
];

class KaraokeWord {
  final String shown;
  final int line;

  /// Vị trí [start, end) trong chuỗi gửi cho TTS.
  final int start;
  final int end;

  /// Thời lượng ước lượng (ms) — dùng khi không có sự kiện tiến độ.
  final int ms;

  /// 'lead' (xướng) | 'resp' (thưa) | '' — chỉ để tô màu nhãn.
  final String role;
  const KaraokeWord(this.shown, this.line, this.start, this.end, this.ms, this.role);
}

class KaraokeScript {
  final List<KaraokeWord> words;
  final String spoken;
  const KaraokeScript(this.words, this.spoken);
  int get totalMs => words.fold(0, (a, w) => a + w.ms);
}

/// Cắt kinh thành chữ + chuỗi đọc (bỏ gạch nối trong tên riêng "Ma-ri-a" → "Maria" để máy đọc trơn).
KaraokeScript buildKaraoke(String text, AgeGroup g) {
  final perSyllable = switch (g) { AgeGroup.chienCon => 620, AgeGroup.chungNhan => 520, AgeGroup.monDe => 450 };
  final words = <KaraokeWord>[];
  final b = StringBuffer();
  final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
  for (var li = 0; li < lines.length; li++) {
    var line = lines[li].trim();
    var role = '';
    if (line.startsWith('–') || line.startsWith('-')) {
      role = 'lead';
      line = line.substring(1).trim();
    } else if (line.startsWith('+')) {
      role = 'resp';
      line = line.substring(1).trim();
    }
    final tokens = line.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    for (var k = 0; k < tokens.length; k++) {
      final w = tokens[k];
      final spoken = w.replaceAll(RegExp(r'(?<=\p{L})-(?=\p{L})', unicode: true), '');
      if (b.isNotEmpty) b.write(' ');
      final start = b.length;
      b.write(spoken);
      final syll = w.split('-').where((x) => x.isNotEmpty).length.clamp(1, 6);
      var ms = perSyllable * syll;
      if (RegExp(r'[,;:]$').hasMatch(w)) ms += 280;
      if (RegExp(r'[.!?…]$').hasMatch(w)) ms += 520;
      if (k == tokens.length - 1) ms += 360;
      words.add(KaraokeWord(w, li, start, b.length, ms, role));
    }
  }
  return KaraokeScript(words, b.toString());
}

/// Bộ máy karaoke: ưu tiên sự kiện tiến độ của TTS, dự phòng bằng đồng hồ.
class KaraokeEngine extends ChangeNotifier {
  final KaraokeScript script;
  final AgeGroup group;
  KaraokeEngine(this.script, this.group);

  int index = -1;
  bool playing = false;

  /// 'tts' khi máy gửi sự kiện tiến độ; 'timer' khi tô theo ước lượng.
  String mode = 'timer';
  bool get done => index >= script.words.length;

  Timer? _tick;
  Timer? _watchdog;
  /// Thời gian đã trôi (cộng theo nhịp đồng hồ — chạy đúng cả trong test thời gian giả).
  int _elapsed = 0;
  int _baseIndex = 0;
  bool _gotProgress = false;
  bool _disposed = false;
  VoidCallback? onFinished;

  /// Bắt đầu đọc. [voice] = false: chỉ tô theo nhịp (trẻ tự đọc to).
  Future<void> start({bool voice = true}) async {
    await stop(silent: true);
    index = 0;
    playing = true;
    _gotProgress = false;
    notifyListeners();
    if (voice) {
      final tts = await _KaraokeTts.claim(
        onProgress: _onProgress,
        onDone: _onTtsDone,
        onError: () => _startTimer(fromIndex: index < 0 ? 0 : index),
      );
      if (!playing || _disposed) return;
      if (tts != null) {
        try {
          await tts.setSpeechRate(group.speechRate);
          await tts.speak(script.spoken);
          // Không có sự kiện tiến độ sau 1,4 giây → chuyển sang tô theo nhịp (vẫn giữ giọng đọc).
          _watchdog = Timer(const Duration(milliseconds: 1400), () {
            if (!_gotProgress && playing) _startTimer(fromIndex: 0, elapsedMs: 1400);
          });
          return;
        } catch (_) {
          // rơi xuống chế độ đồng hồ
        }
      }
    }
    _startTimer(fromIndex: 0);
  }

  void _startTimer({required int fromIndex, int elapsedMs = 0}) {
    if (_disposed || !playing) return;
    mode = 'timer';
    _baseIndex = fromIndex;
    _elapsed = elapsedMs;
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 60), (_) {
      _elapsed += 60;
      var t = _elapsed;
      var i = _baseIndex;
      while (i < script.words.length && t >= script.words[i].ms) {
        t -= script.words[i].ms;
        i++;
      }
      if (i != index) {
        index = i;
        notifyListeners();
      }
      if (i >= script.words.length) _finish();
    });
  }

  void _onProgress(int start) {
    if (!playing) return;
    _gotProgress = true;
    mode = 'tts';
    _tick?.cancel();
    _watchdog?.cancel();
    var i = 0;
    for (var k = 0; k < script.words.length; k++) {
      if (script.words[k].start <= start) i = k;
    }
    if (i != index) {
      index = i;
      notifyListeners();
    }
  }

  void _onTtsDone() {
    if (!playing) return;
    if (mode == 'tts' || !_gotProgress) {
      // Đã đọc xong: nếu đang tô theo đồng hồ mà chậm hơn giọng đọc thì nhảy tới cuối.
      _finish();
    }
  }

  void _finish() {
    _tick?.cancel();
    _watchdog?.cancel();
    final was = playing;
    playing = false;
    index = script.words.length;
    if (!_disposed) notifyListeners();
    if (was) onFinished?.call();
  }

  Future<void> stop({bool silent = false}) async {
    _tick?.cancel();
    _watchdog?.cancel();
    final was = playing;
    playing = false;
    if (was && !silent && !_disposed) notifyListeners();
    await _KaraokeTts.stop();
  }

  @override
  void dispose() {
    _disposed = true;
    _tick?.cancel();
    _watchdog?.cancel();
    _KaraokeTts.release();
    unawaited(_KaraokeTts.stop());
    super.dispose();
  }
}

/// Một FlutterTts dùng riêng cho karaoke. Kênh 'flutter_tts' chỉ có một bộ nhận sự kiện, nên khi bắt đầu
/// karaoke app "giành lại" kênh; các bộ xử lý ở đây vẫn làm đúng việc của Speech.i (xoá trạng thái đang đọc)
/// để nút loa ở nơi khác không bị kẹt.
class _KaraokeTts {
  static FlutterTts? _tts;
  static void Function(int start)? _onProgress;
  static VoidCallback? _onDone;
  static VoidCallback? _onError;

  static Future<FlutterTts?> claim({
    required void Function(int start) onProgress,
    required VoidCallback onDone,
    required VoidCallback onError,
  }) async {
    _onProgress = onProgress;
    _onDone = onDone;
    _onError = onError;
    try {
      await Speech.i.stop();
      final t = _tts ??= FlutterTts();
      const MethodChannel('flutter_tts').setMethodCallHandler(t.platformCallHandler);
      t.setProgressHandler((text, start, end, word) => _onProgress?.call(start));
      t.setCompletionHandler(() {
        Speech.i.speaking.value = null;
        _onDone?.call();
      });
      t.setCancelHandler(() => Speech.i.speaking.value = null);
      t.setErrorHandler((_) {
        Speech.i.speaking.value = null;
        _onError?.call();
      });
      await t.setLanguage('vi-VN');
      await t.setPitch(1.05);
      return t;
    } catch (e) {
      debugPrint('Karaoke: TTS không khả dụng, tô chữ theo nhịp ($e)');
      return null;
    }
  }

  static void release() {
    _onProgress = null;
    _onDone = null;
    _onError = null;
  }

  static Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {}
  }
}

// ───────────────────────────── Màn hình ─────────────────────────────

class KaraokeListScreen extends StatelessWidget {
  const KaraokeListScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final main = [for (final id in karaokePrayerIds) Content.i.prayer(id)].whereType<Prayer>().toList();
    final others = Content.i.prayers.where((p) => !karaokePrayerIds.contains(p.id)).toList();
    return AppPage(
      title: 'Đọc kinh theo chữ chạy',
      children: [
        FeatureBanner(
          emoji: '🎤',
          title: byGroup('Đọc kinh theo chữ sáng', 'Karaoke kinh nguyện', 'Đọc theo nhịp'),
          subtitle: 'Chữ sáng lên đúng lúc máy đọc tới. Cung kinh thu âm thật sẽ bổ sung sau.',
          color: AppColors.gold,
        ),
        const SizedBox(height: 12),
        TileGrid(tiles: [
          for (final p in main)
            kxTile('karaoke-${p.id}', g == AgeGroup.chienCon ? '🎵' : '🎤', p.title, '${p.text.split(RegExp(r'\s+')).length} chữ',
                AppColors.gold, () => pushPage(context, KaraokeScreen(prayerId: p.id))),
        ]),
        if (others.isNotEmpty && g != AgeGroup.chienCon) ...[
          const SectionTitle('Các kinh khác', emoji: '📜'),
          ...staggered([
            for (final p in others)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TapCard(
                  emoji: '🎤',
                  title: p.title,
                  compact: true,
                  color: AppColors.gold,
                  onTap: () => pushPage(context, KaraokeScreen(prayerId: p.id)),
                ),
              ),
          ]),
        ],
      ],
    );
  }
}

class KaraokeScreen extends StatefulWidget {
  final String prayerId;
  const KaraokeScreen({super.key, required this.prayerId});
  @override
  State<KaraokeScreen> createState() => _KaraokeScreenState();
}

class _KaraokeScreenState extends State<KaraokeScreen> {
  KaraokeEngine? _engine;
  bool _voice = true;
  final _scroll = ScrollController();
  final Map<int, GlobalKey> _lineKeys = {};
  int _lastLine = -1;

  @override
  void initState() {
    super.initState();
    final p = Content.i.prayer(widget.prayerId);
    if (p != null) {
      _engine = KaraokeEngine(buildKaraoke(p.text, AppState.i.group), AppState.i.group)
        ..addListener(_onTick)
        ..onFinished = _onFinished;
    }
  }

  @override
  void dispose() {
    _engine?.removeListener(_onTick);
    _engine?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onTick() {
    if (!mounted) return;
    setState(() {});
    final e = _engine!;
    if (e.index >= 0 && e.index < e.script.words.length) {
      final line = e.script.words[e.index].line;
      if (line != _lastLine) {
        _lastLine = line;
        final ctx = _lineKeys[line]?.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx, alignment: .3, duration: kxDur(context, const Duration(milliseconds: 350)));
        }
      }
    }
  }

  void _onFinished() {
    if (!mounted) return;
    AppState.i.logPrayer(widget.prayerId);
    final g = AppState.i.group;
    AppState.i.celebrate(
        '🎵', g == AgeGroup.monDe ? 'Đã đọc xong' : 'Con đọc theo xong rồi!', Content.i.prayer(widget.prayerId)?.title);
  }

  Future<void> _toggle() async {
    final e = _engine;
    if (e == null) return;
    HapticFeedback.selectionClick();
    if (e.playing) {
      await e.stop();
    } else {
      _lastLine = -1;
      if (_scroll.hasClients) _scroll.jumpTo(0);
      await e.start(voice: _voice);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = Content.i.prayer(widget.prayerId);
    final e = _engine;
    if (p == null || e == null) {
      return const AppPage(title: 'Đọc theo', children: [EmptyHint(emoji: '🔎', text: 'Không tìm thấy kinh này.')]);
    }
    final g = AppState.i.group;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final words = e.script.words;
    final size = switch (g) { AgeGroup.chienCon => 24.0, AgeGroup.chungNhan => 21.0, AgeGroup.monDe => 19.0 };
    final lines = <int, List<int>>{};
    for (var i = 0; i < words.length; i++) {
      lines.putIfAbsent(words[i].line, () => []).add(i);
    }
    final progress = words.isEmpty ? 0.0 : (e.index.clamp(0, words.length) / words.length);
    return Scaffold(
      appBar: AppBar(title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(children: [
              // Thanh tiến độ + trạng thái cố định phía trên (không cuộn theo lời kinh).
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: Column(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: progress),
                      duration: kxDur(context, const Duration(milliseconds: 250)),
                      builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 8, color: AppColors.gold),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    e.playing
                        ? (e.mode == 'tts' ? 'Đang đọc — chữ chạy theo giọng đọc' : 'Đang tô theo nhịp')
                        : (e.done ? 'Xong! 🎉' : 'Chạm “Bắt đầu” rồi đọc theo chữ sáng'),
                    key: const ValueKey('karaoke-status'),
                    textAlign: TextAlign.center,
                    style: t.labelLarge,
                  ),
                ]),
              ),
              Expanded(
                child: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                  const SizedBox(height: 10),
                  KxPanel(
                    color: AppColors.gold,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(children: [
                      const Text('🎵', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Hiện dùng giọng đọc của máy. Cung kinh thu âm thật (giọng cộng đoàn) sẽ bổ sung sau.',
                          style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ]),
                  ),
                  if (g.showMascot) ...[
                    const SizedBox(height: 10),
                    KxGuide(byGroup('Nhìn chữ sáng và đọc to theo nhé!', 'Đọc to theo chữ đang sáng.', '')),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF221D30) : AppColors.cream,
                      borderRadius: BorderRadius.circular(AppSpace.radius),
                      border: Border.all(color: AppColors.gold.withValues(alpha: .4)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (final entry in lines.entries)
                        Padding(
                          key: _lineKeys.putIfAbsent(entry.key, GlobalKey.new),
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.end, children: [
                            if (words[entry.value.first].role.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (words[entry.value.first].role == 'resp' ? scheme.tertiary : scheme.primary)
                                      .withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(words[entry.value.first].role == 'resp' ? 'Thưa' : 'Xướng', style: t.labelSmall),
                              ),
                            for (final i in entry.value)
                              _Word(
                                key: ValueKey('kw$i'),
                                text: words[i].shown,
                                state: i < e.index ? 1 : (i == e.index ? 2 : 0),
                                size: size,
                                ball: g == AgeGroup.chienCon,
                              ),
                          ]),
                        ),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            Semantics(
              button: true,
              label: _voice ? 'Đang bật giọng đọc' : 'Tự đọc, không có tiếng',
              child: SizedBox(
                width: 64,
                height: AppSpace.button,
                child: OutlinedButton(
                  key: const ValueKey('karaoke-voice'),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(56, AppSpace.button)),
                  onPressed: e.playing ? null : () => setState(() => _voice = !_voice),
                  child: Icon(_voice ? Icons.volume_up_rounded : Icons.volume_off_rounded),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BigButton(
                e.playing ? 'Dừng' : (e.done ? 'Đọc lại' : 'Bắt đầu'),
                key: const ValueKey('karaoke-toggle'),
                emoji: e.playing ? '⏹️' : '▶️',
                color: AppColors.gold,
                onPressed: _toggle,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Word extends StatelessWidget {
  final String text;

  /// 0 chưa tới · 1 đã qua · 2 đang đọc
  final int state;
  final double size;
  final bool ball;
  const _Word({super.key, required this.text, required this.state, required this.size, required this.ball});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? Colors.white : AppColors.ink;
    final color = switch (state) {
      2 => AppColors.ink,
      1 => Color.lerp(base, AppColors.gold, .6)!,
      _ => base.withValues(alpha: .55),
    };
    Widget w = AnimatedContainer(
      duration: kxDur(context, const Duration(milliseconds: 160)),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: state == 2 ? AppColors.gold : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        boxShadow: state == 2 ? [BoxShadow(color: AppColors.gold.withValues(alpha: .5), blurRadius: 10)] : null,
      ),
      child: Text(text,
          style:
              TextStyle(fontSize: size, height: 1.3, fontWeight: state == 2 ? FontWeight.w900 : FontWeight.w600, color: color)),
    );
    if (!ball) return w;
    // 🐑: ngôi sao nhỏ nhảy trên chữ đang đọc (chừa chỗ sẵn để dòng không nhảy).
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        height: 16,
        child: state == 2
            ? const Text('⭐', style: TextStyle(fontSize: 13))
                .animate(onPlay: (c) => motionOff(context) ? null : c.repeat(reverse: true))
                .moveY(begin: 2, end: -2, duration: 260.ms)
            : null,
      ),
      w,
    ]);
  }
}
