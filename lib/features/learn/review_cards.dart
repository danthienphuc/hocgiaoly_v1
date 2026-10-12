// Thẻ lật Leitner nhìn thấy được (#68), ôn trộn bài (#75), 3 thẻ trước giờ ngủ (#77).
// Màn này được các phần khác (Phút Gặp Chúa, kinh tối…) mở lại với danh sách id thẻ.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/srs.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../kids_extras/qa_picture.dart';
import 'learn_common.dart';
import 'learn_widgets.dart';
import 'memorize_screen.dart';

class ReviewCardsScreen extends StatefulWidget {
  /// Id thẻ: id hỏi–đáp (`cap1_b01_q1`), id kinh (`kinh_lay_cha`), câu Lời Chúa `verse:lessonId`.
  final List<String> cardIds;

  /// Số thẻ tối đa trong phiên (≤ 0 = tất cả). Mặc định 3 (#77 "3 thẻ trước giờ ngủ").
  final int limit;
  final String title;
  const ReviewCardsScreen({super.key, required this.cardIds, this.limit = 3, this.title = 'Ôn tập'});

  @override
  State<ReviewCardsScreen> createState() => _ReviewCardsScreenState();
}

class _ReviewCardsScreenState extends State<ReviewCardsScreen> {
  late final List<MemoCard> _deck;
  late final List<MemoCard> _queue;
  int _index = 0;
  bool _flipped = false;
  bool _busy = false;
  LeitnerFlight? _flight;
  int _flightSeq = 0;
  int _remembered = 0;
  int? _lastBox;

  @override
  void initState() {
    super.initState();
    _deck = widget.cardIds.toSet().map(memoCard).whereType<MemoCard>().toList();
    final today = AppState.i.today;
    final due = _deck.where((c) => Leitner.isDue(AppState.i.card(c.id), today)).toList()
      ..sort((a, b) => AppState.i.boxOf(a.id).compareTo(AppState.i.boxOf(b.id)));
    final rest = _deck.where((c) => !due.contains(c)).toList()
      ..sort((a, b) => AppState.i.boxOf(a.id).compareTo(AppState.i.boxOf(b.id)));
    final ordered = [...due, ...rest];
    final picked = widget.limit <= 0 ? ordered : ordered.take(widget.limit).toList();
    _queue = interleave(picked);
  }

  MemoCard? get _current => _index < _queue.length ? _queue[_index] : null;

  void _flip() {
    if (_busy) return;
    HapticFeedback.selectionClick();
    setState(() => _flipped = !_flipped);
  }

  void _answer(bool correct) {
    final c = _current;
    if (c == null || _busy) return;
    final from = AppState.i.boxOf(c.id);
    AppState.i.reviewCard(c.id, correct);
    final to = AppState.i.boxOf(c.id);
    if (correct) {
      _remembered++;
      HapticFeedback.lightImpact();
    }
    setState(() {
      _busy = true;
      _lastBox = to;
      _flight = LeitnerFlight(++_flightSeq, from, to);
    });
  }

  void _afterFlight() {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _flight = null;
      _flipped = false;
      _index++;
    });
    if (_index >= _queue.length && _queue.isNotEmpty) {
      AppState.i
          .celebrate('⭐', 'Ôn xong ${_queue.length} thẻ!', '${AppState.i.group.praise} Hẹn gặp lại thẻ đúng lúc.');
    }
  }

  void _showBox(int box) {
    final cards = _deck.where((c) => AppState.i.boxOf(c.id) == box).toList();
    final g = AppState.i.group;
    showAppSheet<void>(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(g.isKid ? 'Tầng mây $box' : 'Ngăn $box', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          box >= 5
              ? 'Thuộc lòng — ôn lại sau ${Leitner.intervalDays[box]} ngày.'
              : 'Ôn lại sau ${Leitner.intervalDays[box]} ngày.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        if (cards.isEmpty) const EmptyHint(emoji: '📭', text: 'Ngăn này chưa có thẻ nào.'),
        ...staggered([
          for (final c in cards)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TapCard(emoji: c.emoji, title: shorten(c.prompt, 90), compact: true),
            ),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final total = _queue.length;
    final c = _current;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(children: [
                LeitnerBoxes(
                  counts: boxCounts(_deck.map((e) => e.id)),
                  flight: _flight,
                  onFlightEnd: _afterFlight,
                  highlight: _flight == null ? null : _lastBox,
                  onTapBox: g.isKid ? null : _showBox,
                ),
                const SizedBox(height: 10),
                if (total > 0)
                  Row(children: [
                    Expanded(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: total == 0 ? 0 : (_index / total)),
                        duration: motion(context, const Duration(milliseconds: 500)),
                        builder: (context, v, _) => ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(value: v, minHeight: 8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('${(_index + 1).clamp(1, total)}/$total', style: Theme.of(context).textTheme.labelLarge),
                  ]),
                const SizedBox(height: 12),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: motion(context, const Duration(milliseconds: 420)),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(.25, 0), end: Offset.zero)
                            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
                        child: child,
                      ),
                    ),
                    child: total == 0
                        ? _empty(context, g)
                        : c == null
                            ? _summary(context, g)
                            : KeyedSubtree(key: ValueKey('card$_index'), child: _cardView(context, c, g)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
      bottomNavigationBar: c == null || total == 0 ? null : _actions(context, g),
    );
  }

  Widget _cardView(BuildContext context, MemoCard c, AgeGroup g) {
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight.clamp(220.0, 460.0);
      return Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          height: h,
          width: double.infinity,
          child: FlipCard(
            flipped: _flipped,
            onTap: _flip,
            front: _face(context, c, g, front: true),
            back: _face(context, c, g, front: false),
          ),
        ),
      );
    });
  }

  Widget _face(BuildContext context, MemoCard c, AgeGroup g, {required bool front}) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = front ? scheme.primary : scheme.tertiary;
    final verse = c.kind == MemoKind.verse;
    final mainText =
        front ? (c.kind == MemoKind.verse ? 'Câu Lời Chúa ${c.ref}\n(${c.lesson?.title ?? ''})' : c.prompt) : c.answer;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [Color.lerp(const Color(0xFF221D30), color, .3)!, const Color(0xFF221D30)]
              : [Color.lerp(Colors.white, color, .16)!, Colors.white],
        ),
        border: Border.all(color: color.withValues(alpha: .35), width: 1.5),
        boxShadow:
            dark ? null : [BoxShadow(color: color.withValues(alpha: .15), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(c.emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(front ? c.kindLabel : (g.isKid ? 'Đáp án' : 'Mặt sau'),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color)),
          ),
          LeitnerDots(AppState.i.boxOf(c.id)),
          const SizedBox(width: 4),
          SpeakButton(front ? mainText : c.answer, size: 44),
        ]),
        const SizedBox(height: 8),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: front ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
                children: [
                  // #74 Mỗi câu một hình (mặt trước; 🐑 hình to hơn).
                  if (front && c.kind == MemoKind.qa) ...[
                    QaPictureBadge(question: c.prompt, answer: c.answer, size: g.isKid ? 56 : 38),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    front && c.kind == MemoKind.qa ? 'H. $mainText' : mainText,
                    textAlign: front ? TextAlign.center : TextAlign.start,
                    style: TextStyle(
                      fontSize: front ? g.readingSize + 2 : g.readingSize,
                      height: 1.45,
                      fontWeight: front ? FontWeight.w800 : FontWeight.w500,
                      fontFamily: verse && !front ? scriptureFont : null,
                      color: dark ? Colors.white : AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (front)
          Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('👆', style: TextStyle(fontSize: 20)).glowPulse(context),
              const SizedBox(width: 6),
              Flexible(
                child: Text(g.isTeen ? 'Nhớ lại trong đầu, rồi chạm để lật' : 'Nhớ thử rồi chạm để lật thẻ',
                    style: Theme.of(context).textTheme.labelLarge, maxLines: 2, textAlign: TextAlign.center),
              ),
            ]),
          )
        else if (c.lesson != null)
          Text(c.lesson!.label,
              style: Theme.of(context).textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }

  Widget _actions(BuildContext context, AgeGroup g) {
    final (no, yes) = switch (g) {
      AgeGroup.chienCon => ('Con chưa nhớ', 'Con nhớ rồi'),
      AgeGroup.chungNhan => ('Chưa nhớ', 'Nhớ rồi'),
      AgeGroup.monDe => ('Quên', 'Nhớ được'),
    };
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: AnimatedSwitcher(
          duration: motion(context, const Duration(milliseconds: 300)),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child:
                SlideTransition(position: Tween(begin: const Offset(0, .4), end: Offset.zero).animate(a), child: child),
          ),
          child: !_flipped
              ? BigButton('Lật thẻ', key: const ValueKey('flip'), emoji: '🔄', onPressed: _busy ? null : _flip)
              : Row(key: const ValueKey('grade'), children: [
                  Expanded(
                      child:
                          BigButton(no, emoji: '🤔', outlined: true, onPressed: _busy ? null : () => _answer(false))),
                  const SizedBox(width: 12),
                  Expanded(child: BigButton(yes, emoji: '🙂', onPressed: _busy ? null : () => _answer(true))),
                ]),
        ),
      ),
    );
  }

  Widget _empty(BuildContext context, AgeGroup g) => ListView(key: const ValueKey('empty'), children: [
        const EmptyHint(emoji: '🌤️', text: 'Hôm nay chưa có thẻ nào cần ôn.'),
        if (g.showMascot) GuideSays('${g.youCap} học một bài mới rồi quay lại ôn nhé!'),
        const SizedBox(height: 16),
        BigButton('Xong', emoji: '✅', onPressed: () => Navigator.of(context).maybePop()),
      ]);

  Widget _summary(BuildContext context, AgeGroup g) {
    final n = _queue.length;
    return ListView(key: const ValueKey('summary'), children: [
      DoneView(
        emoji: g.isKid ? '🌟' : '⭐',
        title: g.isTeen ? 'Xong $n thẻ.' : '${g.praise} Xong $n thẻ!',
        subtitle: g.isTeen
            ? '$_remembered thẻ đã lên ngăn mới. Đủ cho hôm nay.'
            : '$_remembered thẻ đã bay lên ngăn mới. Hôm nay đủ rồi, ${g.you} nghỉ ngơi nhé!',
        actions: [
          if (_queue.length == 1 && Content.i.prayer(_queue.first.id) != null)
            BigButton('Học thuộc bằng chữ mờ dần',
                emoji: '🌗',
                outlined: true,
                onPressed: () => pushPage(context, MemorizeScreen(itemId: _queue.first.id))),
          BigButton('Xong', emoji: '✅', onPressed: () => Navigator.of(context).maybePop(_remembered)),
        ],
      ),
      if (g.showMascot) const Center(child: AngelMascot(size: 90)),
    ]).animate().fadeIn(duration: motion(context, 400.ms));
  }
}
