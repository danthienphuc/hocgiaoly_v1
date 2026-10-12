import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/profile.dart';
import '../../core/speech.dart';
import '../../ui/anim/effects.dart';
import '../../ui/widgets.dart';
import 'common/explore_common.dart';
import 'common/explore_extras.dart';

const _night = Color(0xFF0E0B1A);
const _soft = Color(0xFFEDE7FF);

/// #63 Danh sách bài cầu nguyện bằng trí tưởng tượng (🕊️🔥), lọc theo `groups` trong explore.json.
class ImaginativeListScreen extends StatefulWidget {
  const ImaginativeListScreen({super.key});
  @override
  State<ImaginativeListScreen> createState() => _ImaginativeListScreenState();
}

class _ImaginativeListScreenState extends State<ImaginativeListScreen> {
  @override
  void initState() {
    super.initState();
    if (ExploreExtras.imaginativeGroups == null) {
      ExploreExtras.load().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final list = ExploreExtras.imaginativeFor(g);
    return AppPage(
      title: 'Cầu nguyện tưởng tượng',
      children: [
        FeatureBanner(
          emoji: '🌌',
          title: 'Gặp Chúa trong Tin Mừng',
          subtitle: g == AgeGroup.monDe
              ? 'Đặt mình vào một cảnh Tin Mừng bằng các giác quan, rồi thưa chuyện với Chúa. Tìm chỗ yên tĩnh, đeo tai nghe nếu được.'
              : 'Con nhắm mắt lại, tưởng tượng mình đang ở bên Chúa Giê-su. Tìm một chỗ yên tĩnh nhé.',
          color: const Color(0xFF5B4DB2),
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          const ComingSoon(emoji: '🌌')
        else
          ...staggered([
            for (final p in list)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TapCard(
                  key: ValueKey('guided-${p.id}'),
                  emoji: '🕯️',
                  title: p.title,
                  subtitle: [
                    if (p.ref.isNotEmpty) '📖 ${p.ref}',
                    '${p.steps.length} bước · khoảng ${max(1, (p.steps.length * .6).round())} phút'
                  ].join('  ·  '),
                  color: const Color(0xFF5B4DB2),
                  onTap: () => pushPage(context, GuidedPrayerScreen(prayer: p)),
                ),
              ),
          ]),
      ],
    );
  }
}

/// Từng bước: màn tối dịu, nền sao, đọc to từng bước rồi tự chuyển sau một khoảng thinh lặng.
/// Luôn có nút tạm dừng / dừng (idea/02 §9).
class GuidedPrayerScreen extends StatefulWidget {
  final GuidedPrayer prayer;
  const GuidedPrayerScreen({super.key, required this.prayer});
  @override
  State<GuidedPrayerScreen> createState() => _GuidedPrayerScreenState();
}

class _GuidedPrayerScreenState extends State<GuidedPrayerScreen> with SingleTickerProviderStateMixin {
  /// -1: chuẩn bị (thở) · 0..n-1: các bước · n: kết thúc.
  int _step = -1;
  bool _paused = false;
  bool _voice = true;
  bool _auto = true;
  String? _lastSpeaking;
  late final AnimationController _countdown = AnimationController(vsync: this)..addStatusListener(_onCountdown);

  List<String> get _steps => widget.prayer.steps;
  Duration get _silence => AppState.i.group == AgeGroup.monDe ? const Duration(seconds: 9) : const Duration(seconds: 6);

  @override
  void initState() {
    super.initState();
    Speech.i.speaking.addListener(_onSpeech);
  }

  @override
  void dispose() {
    Speech.i.speaking.removeListener(_onSpeech);
    Speech.i.stop();
    _countdown.dispose();
    super.dispose();
  }

  void _onSpeech() {
    final now = Speech.i.speaking.value;
    final current = _currentText;
    // Vừa đọc xong bước hiện tại → thinh lặng rồi sang bước sau.
    if (current != null && _lastSpeaking == current && now == null && !_paused && _auto && mounted) {
      _startCountdown(_silence);
    }
    _lastSpeaking = now;
  }

  String? get _currentText => _step >= 0 && _step < _steps.length ? _steps[_step] : null;

  void _startCountdown(Duration d) {
    _countdown.duration = d;
    _countdown.forward(from: 0);
  }

  void _onCountdown(AnimationStatus s) {
    if (s != AnimationStatus.completed || _paused || !_auto) return;
    // Máy còn đang đọc (đọc lâu hơn ước lượng) → chờ đọc xong.
    if (_currentText != null && Speech.i.speaking.value == _currentText) return;
    _go(_step + 1);
  }

  void _go(int i) {
    if (!mounted) return;
    final n = _steps.length;
    final next = i.clamp(-1, n);
    setState(() {
      _step = next;
      _paused = false;
    });
    Speech.i.stop();
    _countdown.stop();
    _countdown.value = 0;
    final text = _currentText;
    if (text == null) {
      if (next == n) {
        AppState.i.addFlower(FlowerKind.prayer, note: widget.prayer.title);
      }
      return;
    }
    if (_voice) Speech.i.speak(text);
    if (_auto) _startCountdown(readingTime(text) + _silence);
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _countdown.stop();
      Speech.i.stop();
    } else {
      final text = _currentText;
      if (text == null) return;
      if (_voice) Speech.i.speak(text);
      if (_auto) _startCountdown(readingTime(text) + _silence);
    }
  }

  Future<void> _write() async {
    final g = AppState.i.group;
    final t = await askText(context,
        title: g == AgeGroup.monDe ? 'Bạn muốn ghi lại điều gì?' : 'Con muốn ghi lại điều gì?',
        hint: 'Chỉ lưu trong máy này',
        maxLines: 6);
    if (t == null || !mounted) return;
    AppState.i.addJournal('journal', '${widget.prayer.title}: $t', emoji: '🕯️');
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu vào nhật ký (riêng tư).')));
  }

  @override
  Widget build(BuildContext context) {
    final n = _steps.length;
    final dim = _step < 0 ? 0.0 : min(.45, .12 + .33 * (_step / max(1, n)));
    return Scaffold(
      backgroundColor: _night,
      body: Stack(children: [
        const Positioned.fill(child: FloatingBackground(color: Color(0xFF6C5CE7), stars: true)),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(duration: const Duration(seconds: 3), color: Colors.black.withValues(alpha: dim)),
          ),
        ),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                  child: Row(children: [
                    IconButton(
                      tooltip: 'Dừng',
                      color: _soft,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Column(children: [
                        Text(widget.prayer.title,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: _soft)),
                        if (widget.prayer.ref.isNotEmpty)
                          Text('📖 ${widget.prayer.ref}',
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: _soft.withValues(alpha: .7))),
                      ]),
                    ),
                    IconButton(
                      tooltip: _auto ? 'Đang tự chuyển bước' : 'Tự bấm bước sau',
                      color: _auto ? _soft : _soft.withValues(alpha: .5),
                      icon: Icon(_auto ? Icons.motion_photos_auto_rounded : Icons.touch_app_rounded),
                      onPressed: _toggleAuto,
                    ),
                    IconButton(
                      tooltip: _voice ? 'Tắt giọng đọc' : 'Bật giọng đọc',
                      color: _soft,
                      icon: Icon(_voice ? Icons.volume_up_rounded : Icons.volume_off_rounded),
                      onPressed: () {
                        setState(() => _voice = !_voice);
                        if (!_voice) Speech.i.stop();
                      },
                    ),
                  ]),
                ),
                if (_step >= 0 && _step < n)
                  Padding(padding: const EdgeInsets.only(top: 6), child: StepDots(count: n, index: _step, color: _soft)),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 900),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, a) => FadeTransition(opacity: a, child: child),
                    child: KeyedSubtree(key: ValueKey('gp-$_step'), child: _body(context)),
                  ),
                ),
                _controls(context),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _body(BuildContext context) {
    final n = _steps.length;
    final style = Theme.of(context).textTheme.headlineSmall?.copyWith(color: _soft, fontWeight: FontWeight.w500, height: 1.5);
    if (_step < 0) {
      return LayoutBuilder(builder: (context, box) {
        final size = min(220.0, box.maxHeight * .55);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(
                  AppState.i.group == AgeGroup.monDe
                      ? 'Ngồi cho thoải mái, lưng thẳng. Nếu muốn, hãy nhắm mắt lại.'
                      : 'Con ngồi cho thoải mái nhé. Nếu muốn, con nhắm mắt lại.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(color: _soft)),
              const SizedBox(height: 18),
              if (n == 0)
                const ComingSoon(emoji: '🌌')
              else
                BreathingCircle(color: const Color(0xFFB9A7FF), size: size, onDone: () => _go(0)),
            ]),
          ),
        );
      });
    }
    if (_step >= n) {
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(children: [
          const SizedBox(height: 8),
          AnimatedAsset('candle',
              width: 110, height: 150, fallback: const Center(child: Candle(height: 140, wax: Color(0xFFEDE7FF)))),
          const SizedBox(height: 16),
          Text(
                  AppState.i.group == AgeGroup.monDe
                      ? 'Từ từ mở mắt ra. Chúc bạn một ngày bình an.'
                      : 'Con từ từ mở mắt ra nhé. Chúc con bình an!',
                  textAlign: TextAlign.center,
                  style: style)
              .animate()
              .fadeIn(duration: 900.ms),
          const SizedBox(height: 22),
          Text(AppState.i.group == AgeGroup.monDe ? 'Bạn muốn ghi lại điều gì không?' : 'Con muốn ghi lại điều gì không?',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: _soft.withValues(alpha: .8))),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _write,
            style: OutlinedButton.styleFrom(foregroundColor: _soft, side: BorderSide(color: _soft.withValues(alpha: .5))),
            icon: const Text('✍️'),
            label: const Text('Ghi lại (riêng tư)'),
          ),
        ]),
      );
    }
    final text = _steps[_step];
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight - 32),
          child: Center(
            child: Text(text, textAlign: TextAlign.center, style: style)
                .animate()
                .fadeIn(duration: 1200.ms)
                .blurXY(begin: 6, end: 0, duration: 1200.ms)
                .slideY(begin: .05, end: 0, duration: 1200.ms, curve: Curves.easeOut),
          ),
        ),
      ),
    );
  }

  Widget _controls(BuildContext context) {
    final n = _steps.length;
    if (_step < 0) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: TextButton(
          onPressed: n == 0 ? null : () => _go(0),
          style: TextButton.styleFrom(foregroundColor: _soft),
          child: const Text('Bỏ qua phần thở'),
        ),
      );
    }
    if (_step >= n) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: BigButton('Amen · Xong', emoji: '🙏', onPressed: () => Navigator.of(context).maybePop()),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Row(children: [
        IconButton(
          tooltip: 'Bước trước',
          color: _soft,
          onPressed: _step == 0 ? null : () => _go(_step - 1),
          icon: const Icon(Icons.skip_previous_rounded, size: 30),
        ),
        const Spacer(),
        SizedBox(
          width: 72,
          height: 72,
          child: Stack(alignment: Alignment.center, children: [
            AnimatedBuilder(
              animation: _countdown,
              builder: (_, __) => SizedBox.expand(
                child: CircularProgressIndicator(
                  value: _auto ? _countdown.value : 0,
                  strokeWidth: 3,
                  color: _soft.withValues(alpha: .8),
                  backgroundColor: _soft.withValues(alpha: .15),
                ),
              ),
            ),
            IconButton.filled(
              key: const ValueKey('gp-pause'),
              tooltip: _paused ? 'Tiếp tục' : 'Tạm dừng',
              style: IconButton.styleFrom(
                  backgroundColor: _soft.withValues(alpha: .18), foregroundColor: _soft, minimumSize: const Size(56, 56)),
              onPressed: _togglePause,
              icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 30),
            ),
          ]),
        ),
        const Spacer(),
        IconButton(
          key: const ValueKey('gp-next'),
          tooltip: 'Bước sau',
          color: _soft,
          onPressed: () => _go(_step + 1),
          icon: const Icon(Icons.skip_next_rounded, size: 30),
        ),
      ]),
    );
  }

  /// Bật/tắt tự chuyển bước (cho người thích tự bấm "bước sau").
  void _toggleAuto() {
    setState(() => _auto = !_auto);
    final text = _currentText;
    if (!_auto) {
      _countdown.stop();
      _countdown.value = 0;
    } else if (text != null && !_paused) {
      _startCountdown(Speech.i.speaking.value == text ? readingTime(text) + _silence : _silence);
    }
  }
}
