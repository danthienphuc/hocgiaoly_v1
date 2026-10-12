// #66 "Con làm giáo lý viên": trẻ cầm máy, đố cha mẹ câu hỏi của bài tuần này, lật đáp án nguyên văn
// đọc to, chấm Đúng / Gần đúng / Chưa đúng, rồi tự giải thích bằng lời của mình. Bố mẹ khen con — app không chấm.
// Có chế độ "Học cùng" cho gia đình có bố/mẹ tân tòng hoặc chưa có đạo: không biến trò chơi thành kiểm tra.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart';
import '../learn/learn_widgets.dart';
import '../learn/recorder.dart';

class TeachParentsScreen extends StatefulWidget {
  /// Bài dùng để đố; mặc định là bài đang học của tuần này.
  final String? lessonId;
  const TeachParentsScreen({super.key, this.lessonId});

  @override
  State<TeachParentsScreen> createState() => _TeachParentsScreenState();
}

enum _Phase { intro, ask, explain, end }

enum _Grade { right, close, notYet }

class _TeachParentsScreenState extends State<TeachParentsScreen> {
  Lesson? _lesson;
  List<QA> _qs = const [];
  _Phase _phase = _Phase.intro;
  bool _together = false;
  int _i = 0;
  bool _flipped = false;
  final List<_Grade> _grades = [];
  bool _praised = false;

  @override
  void initState() {
    super.initState();
    final les = widget.lessonId != null ? Content.i.lesson(widget.lessonId!) : nextLesson();
    _lesson = les;
    final n = AppState.i.group.isKid ? 3 : 5;
    final pool = [...?les?.qa];
    if (pool.length > n) pool.shuffle(Random(les.hashCode ^ AppState.i.today.day));
    _qs = pool.take(n).toList();
  }

  String _title(AgeGroup g) => switch (g) {
        AgeGroup.chienCon => 'Con đọc cho bố mẹ nghe',
        AgeGroup.chungNhan => 'Con làm giáo lý viên',
        AgeGroup.monDe => 'Làm trợ giảng',
      };

  void _flip() {
    HapticFeedback.selectionClick();
    setState(() => _flipped = !_flipped);
  }

  void _grade(_Grade g) {
    HapticFeedback.lightImpact();
    _grades.add(g);
    _advance();
  }

  void _advance() {
    setState(() {
      _flipped = false;
      if (_i + 1 < _qs.length) {
        _i++;
      } else {
        _phase = _Phase.explain;
      }
    });
  }

  String _dinnerQuestion(AgeGroup g) {
    final cards = Content.i.family.dinnerCards;
    if (cards.isNotEmpty) return pickForDay(cards, AppState.i.today, salt: 11);
    final t = _lesson?.title ?? 'bài giáo lý';
    return 'Bữa tối nay, cả nhà kể cho nhau nghe: trong bài “$t”, điều gì làm mình nhớ nhất?';
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    return Scaffold(
      appBar: AppBar(title: Text(_title(g))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 400)),
              child: switch (_phase) {
                _Phase.intro => _intro(context, g),
                _Phase.ask => _ask(context, g),
                _Phase.explain => _explain(context, g),
                _Phase.end => _end(context, g),
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar: _phase == _Phase.ask
          ? _askActions(context, g)
          : _phase == _Phase.intro && _qs.isNotEmpty
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: BigButton('Bắt đầu',
                        emoji: '▶️',
                        onPressed: () => setState(() {
                              _phase = _Phase.ask;
                              _i = 0;
                              _grades.clear();
                              _flipped = false;
                            })),
                  ),
                )
              : null,
    );
  }

  Widget _intro(BuildContext context, AgeGroup g) {
    final les = _lesson;
    return ListView(key: const ValueKey('intro'), padding: const EdgeInsets.all(16), children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Text('🧒', style: TextStyle(fontSize: 64))
              .animate()
              .slideX(begin: -.5, duration: motion(context, 600.ms), curve: Curves.easeOutBack),
          const Text('📖', style: TextStyle(fontSize: 40))
              .animate(onPlay: (c) => reduceMotionOf(context) ? null : c.repeat(reverse: true))
              .moveY(begin: 0, end: -8, duration: 900.ms),
          const Text('👨‍👩‍👧', style: TextStyle(fontSize: 64))
              .animate()
              .slideX(begin: .5, duration: motion(context, 600.ms), curve: Curves.easeOutBack),
        ]),
      ),
      const SizedBox(height: 12),
      GuideSays(switch (g) {
        AgeGroup.chienCon => 'Hôm nay con làm người đọc! Con đọc câu hỏi và câu trả lời cho bố mẹ nghe nhé.',
        AgeGroup.chungNhan => 'Hôm nay con là giáo lý viên! Con đọc câu hỏi, bố mẹ trả lời, rồi con lật đáp án đọc to.',
        AgeGroup.monDe =>
          'Dạy lại là cách nhớ lâu nhất. Đọc câu hỏi cho người nghe, rồi đọc đáp án và giải thích bằng lời của bạn.',
      }),
      const SizedBox(height: 16),
      if (les == null || _qs.isEmpty)
        const EmptyHint(emoji: '📭', text: 'Chưa có câu hỏi cho bài này.')
      else ...[
        TapCard(emoji: '📚', title: les.label, subtitle: '${_qs.length} câu hỏi của bài', compact: true),
        const SizedBox(height: 16),
        if (!g.isKid) ...[
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Đố vui'), icon: Text('❓')),
              ButtonSegment(value: true, label: Text('Học cùng'), icon: Text('🤝')),
            ],
            selected: {_together},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _together = s.first),
          ),
          const SizedBox(height: 8),
          Text(
            _together
                ? 'Học cùng: ${g.you} đọc câu hỏi và đáp án, người nghe lắng nghe và hỏi lại — không ai bị “kiểm tra”.'
                : g.isTeen
                    ? 'Mẹo: người nghe có thể cố ý trả lời sai một câu để bạn giải thích lại.'
                    : 'Mẹo vui: bố mẹ được phép cố ý trả lời sai một câu để con sửa!',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
        ],
      ],
    ]);
  }

  Widget _ask(BuildContext context, AgeGroup g) {
    final q = _qs[_i];
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget face(bool front) {
      final text = front ? 'H. ${cleanText(q.q)}' : 'T. ${cleanText(q.a)}';
      final c = front ? scheme.primary : scheme.tertiary;
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          color: dark ? Color.lerp(const Color(0xFF221D30), c, .2) : Color.lerp(Colors.white, c, .1),
          border: Border.all(color: c.withValues(alpha: .4), width: 2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(front ? (g.isKid ? 'Con đọc câu hỏi' : 'Câu hỏi') : 'Đáp án (đọc to)',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: c)),
            ),
            SpeakButton(text, size: 44),
          ]),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              child: Text(text,
                  style: TextStyle(
                      fontSize: g.readingSize + (front ? 3 : 1),
                      height: 1.45,
                      fontWeight: front ? FontWeight.w800 : FontWeight.w500)),
            ),
          ),
        ]),
      );
    }

    return Padding(
      key: const ValueKey('ask'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(children: [
        Row(children: [
          for (var k = 0; k < _qs.length; k++)
            Expanded(
              child: AnimatedContainer(
                duration: motion(context, const Duration(milliseconds: 300)),
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: k < _i
                      ? scheme.primary
                      : k == _i
                          ? scheme.tertiary
                          : scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        Text('Câu ${_i + 1}/${_qs.length}', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Expanded(
          child: AnimatedSwitcher(
            duration: motion(context, const Duration(milliseconds: 380)),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child:
                  SlideTransition(position: Tween(begin: const Offset(.3, 0), end: Offset.zero).animate(a), child: c),
            ),
            child: FlipCard(
              key: ValueKey('q$_i'),
              flipped: _flipped,
              onTap: _flip,
              front: face(true),
              back: face(false),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _askActions(BuildContext context, AgeGroup g) {
    final Widget child;
    if (!_flipped) {
      child = BigButton(g.isKid ? 'Lật xem câu trả lời' : 'Lật đáp án',
          key: const ValueKey('flip'), emoji: '🔄', onPressed: _flip);
    } else if (_together || g.isKid) {
      child = BigButton(_i + 1 < _qs.length ? 'Câu tiếp' : 'Xong các câu',
          key: const ValueKey('next'), emoji: '➡️', onPressed: _advance);
    } else {
      Widget grade(String emoji, String label, _Grade v, {bool primary = false}) => Expanded(
            child: SizedBox(
              height: 64,
              child: primary
                  ? FilledButton(
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                      onPressed: () => _grade(v),
                      child: _gradeLabel(emoji, label, Colors.white),
                    )
                  : OutlinedButton(
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                      onPressed: () => _grade(v),
                      child: _gradeLabel(emoji, label, null),
                    ),
            ),
          );
      child = Row(key: const ValueKey('grade'), children: [
        grade('❓', 'Chưa đúng', _Grade.notYet),
        const SizedBox(width: 8),
        grade('🔄', 'Gần đúng', _Grade.close),
        const SizedBox(width: 8),
        grade('✅', 'Đúng rồi', _Grade.right, primary: true),
      ]);
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: AnimatedSwitcher(duration: motion(context, const Duration(milliseconds: 250)), child: child),
      ),
    );
  }

  Widget _gradeLabel(String emoji, String label, Color? color) =>
      Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: color)),
      ]);

  Widget _explain(BuildContext context, AgeGroup g) {
    return ListView(key: const ValueKey('explain'), padding: const EdgeInsets.all(16), children: [
      GuideSays(g.isKid
          ? 'Con giỏi quá! Giờ con kể cho bố mẹ nghe: con thích câu nào nhất? Vì sao?'
          : g.isTeen
              ? 'Chọn một câu và giải thích bằng lời của bạn, như đang nói với một em nhỏ.'
              : 'Bây giờ con giải thích một câu bằng lời của con nhé. Ví dụ: “Bố mẹ biết không, câu này nghĩa là…”'),
      const SizedBox(height: 16),
      if (_lesson != null) RecorderPanel(id: 'giai_thich_${_lesson!.id}'),
      const SizedBox(height: 20),
      Text('Dành cho bố mẹ', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      AnimatedSwitcher(
        duration: motion(context, const Duration(milliseconds: 350)),
        child: _praised
            ? Center(
                key: const ValueKey('praised'),
                child: const Text('👏👏👏', style: TextStyle(fontSize: 48))
                    .animate(onPlay: (c) => reduceMotionOf(context) ? null : c.repeat(reverse: true))
                    .scaleXY(begin: .9, end: 1.1, duration: 500.ms),
              )
            : BigButton(g.isTeen ? 'Giải thích rõ lắm!' : 'Con giải thích hay lắm!',
                key: const ValueKey('praise'), emoji: '👏', onPressed: () {
                AppState.i.celebrate('👏', g.isTeen ? 'Giải thích rõ lắm!' : 'Bố mẹ khen con giải thích hay lắm!',
                    'Dạy lại là cách nhớ lâu nhất.');
                setState(() => _praised = true);
              }),
      ),
      const SizedBox(height: 12),
      BigButton('Tiếp', emoji: '➡️', outlined: true, onPressed: () => setState(() => _phase = _Phase.end)),
    ]);
  }

  Widget _end(BuildContext context, AgeGroup g) {
    final right = _grades.where((x) => x == _Grade.right).length;
    final close = _grades.where((x) => x == _Grade.close).length;
    final quiz = !_together && !g.isKid && _grades.isNotEmpty;
    return ListView(key: const ValueKey('end'), padding: const EdgeInsets.all(16), children: [
      DoneView(
        emoji: '🎓',
        title: g.isTeen ? 'Buổi trợ giảng xong!' : 'Cảm ơn thầy cô giáo lý nhỏ!',
        subtitle: quiz
            ? 'Bố mẹ trả lời đúng $right câu${close > 0 ? ', gần đúng $close câu' : ''}. Cả nhà cùng học thật vui!'
            : 'Cả nhà vừa cùng nhau học Lời Chúa. Thật tuyệt!',
      ),
      if (g.showMascot) const Center(child: AngelMascot(size: 80)),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: .15), borderRadius: BorderRadius.circular(AppSpace.radius)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('🍚 Câu hỏi cho bữa cơm tối', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          ReadAloudText(_dinnerQuestion(g), style: Theme.of(context).textTheme.bodyLarge),
        ]),
      ).animate().fadeIn(delay: motion(context, 500.ms)).slideY(begin: .2),
      const SizedBox(height: 16),
      BigButton('Xong', emoji: '✅', onPressed: () => Navigator.of(context).maybePop()),
    ]);
  }
}
