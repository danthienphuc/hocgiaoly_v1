// #104 Rung Chuông Vàng giáo lý — chế độ trình chiếu cho giáo lý viên (chiếu TV / máy chiếu, chữ rất to,
// hỗ trợ màn ngang). Chỉ thi đua KIẾN THỨC: câu hỏi lấy từ hỏi–đáp của bài; không lưu điểm từng em,
// không đưa vào sổ điểm. Cuối buổi khen nỗ lực của mọi đội và cả lớp đọc một kinh cảm ơn.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart';
import '../learn/learn_widgets.dart';
import '../prayers/prayer_detail.dart';

class GoldenBellScreen extends StatefulWidget {
  const GoldenBellScreen({super.key});
  @override
  State<GoldenBellScreen> createState() => _GoldenBellScreenState();
}

class _GoldenBellScreenState extends State<GoldenBellScreen> {
  late String _levelId = AppState.i.level?.id ?? 'cap2';
  final Set<String> _lessons = {};
  int _teams = 3;
  int _seconds = 20;
  int _count = 15;

  @override
  void initState() {
    super.initState();
    _defaultLessons();
  }

  void _defaultLessons() {
    _lessons.clear();
    final lv = Content.i.level(_levelId);
    if (lv == null) return;
    final done = lv.lessons.where((l) => AppState.i.progress.lessonsDone.contains(l.id)).map((l) => l.id);
    _lessons.addAll(done.isNotEmpty ? done : lv.lessons.take(5).map((l) => l.id));
  }

  List<QA> get _pool {
    final lv = Content.i.level(_levelId);
    return [
      for (final l in lv?.lessons ?? const <Lesson>[])
        if (_lessons.contains(l.id)) ...l.qa
    ];
  }

  @override
  Widget build(BuildContext context) {
    final lv = Content.i.level(_levelId);
    final pool = _pool;
    return AppPage(
      title: 'Rung Chuông Vàng',
      bottom: BigButton(
        pool.isEmpty ? 'Hãy chọn ít nhất một bài' : 'Bắt đầu trình chiếu (${min(_count, pool.length)} câu)',
        emoji: '🔔',
        onPressed: pool.isEmpty
            ? null
            : () {
                final qs = [...pool]..shuffle();
                pushPage(
                    context, GoldenBellPlay(questions: qs.take(_count).toList(), teams: _teams, seconds: _seconds));
              },
      ),
      children: [
        Center(
          child: AnimatedAsset('bell',
              width: 110,
              height: 110,
              fallback: const Text('🔔', style: TextStyle(fontSize: 72))
                  .animate(onPlay: (c) => reduceMotionOf(context) ? null : c.repeat(reverse: true))
                  .rotate(begin: -.04, end: .04, duration: 700.ms, curve: Curves.easeInOut)),
        ),
        const GuideSays('Chế độ trình chiếu cho giáo lý viên: chiếu lên TV, cả lớp chia đội, giơ bảng trả lời. '
            'Chỉ thi kiến thức — không lưu điểm của từng em.'),
        const SectionTitle('Cấp', emoji: '📚'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final l in orderedLevels)
            ChoiceChip(
              label: Text('${levelEmoji(l)} ${l.short}'),
              selected: l.id == _levelId,
              onSelected: (_) => setState(() {
                _levelId = l.id;
                _defaultLessons();
              }),
            ),
        ]),
        SectionTitle('Bài (${_lessons.length})',
            emoji: '📝',
            trailing: TextButton(
              onPressed: () => setState(() {
                if (_lessons.length == (lv?.lessons.length ?? 0)) {
                  _lessons.clear();
                } else {
                  _lessons.addAll(lv?.lessons.map((l) => l.id) ?? const []);
                }
              }),
              child: Text(_lessons.length == (lv?.lessons.length ?? 0) ? 'Bỏ chọn' : 'Chọn tất cả'),
            )),
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .4),
          borderRadius: BorderRadius.circular(AppSpace.radiusSm),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: ListView(shrinkWrap: true, children: [
              for (final l in lv?.lessons ?? const <Lesson>[])
                CheckboxListTile(
                  value: _lessons.contains(l.id),
                  dense: false,
                  title: Text(l.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${l.qa.length} câu'),
                  onChanged: (v) => setState(() => v == true ? _lessons.add(l.id) : _lessons.remove(l.id)),
                ),
            ]),
          ),
        ),
        const SectionTitle('Số đội', emoji: '👥'),
        Row(children: [
          IconButton.filledTonal(
            onPressed: _teams > 2 ? () => setState(() => _teams--) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 250)),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Text('$_teams đội',
                  key: ValueKey(_teams), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
            ),
          ),
          IconButton.filledTonal(
            onPressed: _teams < 6 ? () => setState(() => _teams++) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ]),
        const SectionTitle('Thời gian mỗi câu', emoji: '⏱️'),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 15, label: Text('15 giây')),
            ButtonSegment(value: 20, label: Text('20 giây')),
            ButtonSegment(value: 30, label: Text('30 giây')),
          ],
          selected: {_seconds},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _seconds = s.first),
        ),
        const SectionTitle('Số câu', emoji: '❓'),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 10, label: Text('10')),
            ButtonSegment(value: 15, label: Text('15')),
            ButtonSegment(value: 20, label: Text('20')),
          ],
          selected: {_count},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _count = s.first),
        ),
      ],
    );
  }
}

/// Màn trình chiếu: câu hỏi chữ rất to, đồng hồ đếm ngược, lật đáp án, cộng điểm đội.
class GoldenBellPlay extends StatefulWidget {
  final List<QA> questions;
  final int teams;
  final int seconds;
  const GoldenBellPlay({super.key, required this.questions, this.teams = 3, this.seconds = 20});
  @override
  State<GoldenBellPlay> createState() => _GoldenBellPlayState();
}

class _GoldenBellPlayState extends State<GoldenBellPlay> with TickerProviderStateMixin {
  late final AnimationController _timer = AnimationController(vsync: this, duration: Duration(seconds: widget.seconds));
  late final List<int> _scores = List.filled(widget.teams, 0);
  final Map<int, Set<int>> _awarded = {};
  int _i = 0;
  bool _revealed = false;
  bool _timeUp = false;
  bool _end = false;
  int _bellRings = 0;

  static const _teamColors = [
    Color(0xFF3E8ED0),
    Color(0xFFE76F8A),
    Color(0xFF59B36B),
    Color(0xFFF2A65A),
    Color(0xFF7A5CFA),
    Color(0xFF2BB3B1),
  ];

  @override
  void initState() {
    super.initState();
    _timer.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        HapticFeedback.heavyImpact();
        setState(() => _timeUp = true);
      }
    });
    if (widget.questions.isNotEmpty) _timer.forward();
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  void _reveal() {
    HapticFeedback.mediumImpact();
    _timer.stop();
    setState(() => _revealed = !_revealed);
  }

  void _next() {
    if (_i + 1 >= widget.questions.length) {
      _timer.stop();
      setState(() => _end = true);
      return;
    }
    setState(() {
      _i++;
      _revealed = false;
      _timeUp = false;
    });
    _timer.forward(from: 0);
  }

  void _toggleTimer() {
    setState(() {
      if (_timer.isAnimating) {
        _timer.stop();
      } else if (!_timeUp) {
        _timer.forward();
      }
    });
  }

  void _award(int team) {
    final set = _awarded.putIfAbsent(_i, () => {});
    HapticFeedback.selectionClick();
    setState(() {
      if (set.remove(team)) {
        _scores[team]--;
      } else {
        set.add(team);
        _scores[team]++;
      }
    });
  }

  double _fontFor(String text, double base) => base * sqrt(120 / max(text.length, 30)).clamp(.5, 1.0);

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF1B1530);
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: bg,
        appBarTheme: Theme.of(context).appBarTheme.copyWith(foregroundColor: Colors.white),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_end ? 'Kết thúc' : 'Câu ${_i + 1}/${widget.questions.length}',
              style: const TextStyle(color: Colors.white)),
          actions: [
            if (!_end)
              IconButton(
                tooltip: _timer.isAnimating ? 'Tạm dừng' : 'Chạy tiếp',
                onPressed: _toggleTimer,
                icon: Icon(_timer.isAnimating ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white),
              ),
            if (!_end)
              TextButton(
                onPressed: () => setState(() {
                  _timer.stop();
                  _end = true;
                }),
                child: const Text('Kết thúc', style: TextStyle(color: Colors.white70)),
              ),
          ],
        ),
        body: Stack(children: [
          const Positioned.fill(child: FloatingBackground(color: AppColors.gold, stars: true)),
          SafeArea(
            child: widget.questions.isEmpty
                ? const Center(child: Text('Chưa có câu hỏi.', style: TextStyle(color: Colors.white, fontSize: 22)))
                : AnimatedSwitcher(
                    duration: motion(context, const Duration(milliseconds: 450)),
                    child: _end ? _endView(context) : _playView(context),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _playView(BuildContext context) {
    final q = widget.questions[_i];
    return LayoutBuilder(
        key: const ValueKey('play'),
        builder: (context, c) {
          final landscape = c.maxWidth > c.maxHeight;
          final base = landscape ? min(c.maxHeight * .085, 54.0) : min(c.maxWidth * .075, 46.0);
          final card = _questionCard(context, q, base);
          final teams = _teamsView(context, landscape);
          final controls = Row(children: [
            Expanded(
              child: SizedBox(
                height: 60,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.ink),
                  onPressed: _reveal,
                  icon: const Icon(Icons.flip_rounded),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(_revealed ? 'Xem câu hỏi' : 'Lật đáp án', style: const TextStyle(fontSize: 18)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 60,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                  onPressed: _next,
                  icon: const Icon(Icons.skip_next_rounded),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(_i + 1 >= widget.questions.length ? 'Tổng kết' : 'Câu tiếp',
                        style: const TextStyle(fontSize: 18)),
                  ),
                ),
              ),
            ),
          ]);
          final timer = Stack(alignment: Alignment.center, children: [
            TimerRing(elapsed: _timer, seconds: widget.seconds, size: landscape ? 92 : 80),
            if (_timeUp)
              const Text('🔔', style: TextStyle(fontSize: 40))
                  .animate(onPlay: (c) => reduceMotionOf(context) ? null : c.repeat(reverse: true))
                  .rotate(begin: -.08, end: .08, duration: 300.ms),
          ]);
          if (landscape) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                    flex: 3, child: Column(children: [Expanded(child: card), const SizedBox(height: 10), controls])),
                const SizedBox(width: 16),
                SizedBox(
                  width: min(260, c.maxWidth * .3),
                  child: Column(children: [timer, const SizedBox(height: 10), Expanded(child: teams)]),
                ),
              ]),
            );
          }
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(children: [
              Row(children: [
                timer,
                const SizedBox(width: 12),
                Expanded(
                  child: Text(_timeUp ? 'Hết giờ! Giơ bảng lên nào!' : 'Các đội bàn nhau và viết đáp án lên bảng con.',
                      style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.3)),
                ),
              ]),
              const SizedBox(height: 10),
              Expanded(child: card),
              const SizedBox(height: 10),
              SizedBox(height: 132, child: teams),
              const SizedBox(height: 10),
              controls,
            ]),
          );
        });
  }

  Widget _questionCard(BuildContext context, QA q, double base) {
    final question = cleanText(q.q);
    final answer = cleanText(q.a);
    Widget face(String label, String text, Color c, {bool answer = false}) => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: answer ? const Color(0xFFFFF6DA) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: c, width: 4),
            boxShadow: [BoxShadow(color: c.withValues(alpha: .4), blurRadius: 30)],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 8),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Text(text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: _fontFor(text, base),
                        fontWeight: answer ? FontWeight.w600 : FontWeight.w900,
                        height: 1.3,
                      )),
                ),
              ),
            ),
          ]),
        );
    return AnimatedSwitcher(
      duration: motion(context, const Duration(milliseconds: 420)),
      transitionBuilder: (c, a) =>
          FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .9, end: 1.0).animate(a), child: c)),
      child: FlipCard(
        key: ValueKey('bell$_i'),
        flipped: _revealed,
        onTap: _reveal,
        front: face('CÂU ${_i + 1}', question, const Color(0xFF7A5CFA)),
        back: face('ĐÁP ÁN', answer, AppColors.gold, answer: true),
      ),
    );
  }

  Widget _teamsView(BuildContext context, bool landscape) {
    final awarded = _awarded[_i] ?? const {};
    final tiles = [
      for (var t = 0; t < widget.teams; t++)
        Padding(
          padding: EdgeInsets.only(right: landscape ? 0 : 10, bottom: landscape ? 10 : 0),
          child: Bouncy(
            onTap: () => _award(t),
            child: AnimatedContainer(
              duration: motion(context, const Duration(milliseconds: 250)),
              width: landscape ? double.infinity : 112,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _teamColors[t % _teamColors.length].withValues(alpha: awarded.contains(t) ? .95 : .35),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _teamColors[t % _teamColors.length], width: 2),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Đội ${t + 1}',
                      maxLines: 1,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                AnimatedSwitcher(
                  duration: motion(context, const Duration(milliseconds: 350)),
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: c),
                  child: Text('${_scores[t]}',
                      key: ValueKey('t$t-${_scores[t]}'),
                      style:
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 40, height: 1.1)),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(awarded.contains(t) ? '✓ +1 câu này' : 'Chạm để +1',
                      maxLines: 1, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                ),
              ]),
            ),
          ),
        ),
    ];
    return landscape ? ListView(children: tiles) : ListView(scrollDirection: Axis.horizontal, children: tiles);
  }

  Widget _endView(BuildContext context) {
    final p = Content.i.prayer('kinh_cam_on') ?? Content.i.prayer('kinh_doi_on');
    return ListView(key: const ValueKey('end'), padding: const EdgeInsets.all(20), children: [
      Center(
        child: AnimatedAsset('bell',
            width: 150,
            height: 150,
            fallback: Text('🔔', style: const TextStyle(fontSize: 96))
                .animate(key: ValueKey('ring$_bellRings'))
                .rotate(begin: -.1, end: .1, duration: motion(context, 180.ms))
                .then()
                .rotate(begin: .1, end: -.1, duration: motion(context, 180.ms))
                .then()
                .rotate(begin: -.1, end: 0, duration: motion(context, 180.ms))),
      ),
      const Text('Cả lớp đều đã cố gắng thật tuyệt!',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
      const SizedBox(height: 16),
      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
        for (var t = 0; t < widget.teams; t++)
          Container(
            width: 110,
            padding: const EdgeInsets.all(12),
            decoration:
                BoxDecoration(color: _teamColors[t % _teamColors.length], borderRadius: BorderRadius.circular(20)),
            child: Column(children: [
              Text('Đội ${t + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              Text('${_scores[t]}',
                  style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
            ]),
          )
              .animate(delay: motion(context, Duration(milliseconds: 120 * t)))
              .fadeIn()
              .scaleXY(begin: .6, curve: Curves.easeOutBack),
      ]),
      const SizedBox(height: 20),
      SizedBox(
        height: 60,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.ink),
          onPressed: () {
            HapticFeedback.heavyImpact();
            setState(() => _bellRings++);
            AppState.i.celebrate('🔔', 'Cả lớp rung chuông vàng!', 'Cảm ơn nỗ lực của mọi đội.');
          },
          icon: const Text('🔔', style: TextStyle(fontSize: 22)),
          label: const Text('Cả lớp rung chuông!', style: TextStyle(fontSize: 18)),
        ),
      ),
      const SizedBox(height: 12),
      if (p != null)
        SizedBox(
          height: 56,
          child: OutlinedButton.icon(
            style:
                OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
            onPressed: () => pushPage(context, PrayerDetailScreen(prayerId: p.id)),
            icon: const Text('🙏'),
            label: Text('Cả lớp đọc ${p.title}'),
          ),
        ),
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => Navigator.of(context).maybePop(),
        child: const Text('Đóng', style: TextStyle(color: Colors.white70)),
      ),
    ]);
  }
}
