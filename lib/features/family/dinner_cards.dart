import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../explore/common/explore_common.dart';

class TalkCard {
  final String id;
  final String label;
  final String emoji;
  final String front;
  final String? back;
  final String? backLabel;
  final Color color;
  const TalkCard(
      {required this.id,
      required this.label,
      required this.emoji,
      required this.front,
      this.back,
      this.backLabel,
      required this.color});
}

/// Chồng thẻ của hôm nay: thẻ của ngày (ổn định theo ngày) + thẻ theo bài đang học + các thẻ khác.
List<TalkCard> buildTalkDeck() {
  final today = AppState.i.today;
  final cards = Content.i.family.dinnerCards;
  final deck = <TalkCard>[];
  int? todayIdx;
  if (cards.isNotEmpty) {
    final pick = pickForDay(cards, today);
    todayIdx = cards.indexOf(pick);
    deck.add(TalkCard(id: 'day', label: 'Câu hỏi hôm nay', emoji: '🍚', front: pick, color: const Color(0xFFF2A65A)));
  }
  final les = AppState.i.currentLesson;
  if (les != null) {
    if (les.qa.isNotEmpty) {
      final q = pickForDay(les.qa, today, salt: 1);
      deck.add(TalkCard(
        id: 'lesson-q',
        label: 'Theo bài đang học · ${les.label}',
        emoji: '🧠',
        front: q.q,
        back: q.a,
        backLabel: 'Đáp án tham khảo (thủ bản${q.ref.isEmpty ? '' : ', ${q.ref}'})',
        color: const Color(0xFF3E8ED0),
      ));
    }
    final doIt = (les.practice ?? '').trim().isNotEmpty ? les.practice! : (les.homework ?? '').trim();
    if (doIt.isNotEmpty) {
      deck.add(
          TalkCard(id: 'lesson-do', label: 'Cả nhà cùng làm tuần này', emoji: '🤲', front: doIt, color: const Color(0xFF59B36B)));
    }
  }
  if (cards.length > 1) {
    final start = (todayIdx ?? 0) + 1;
    for (var k = 0; k < min(cards.length - 1, 10); k++) {
      final c = cards[(start + k) % cards.length];
      deck.add(TalkCard(id: 'c$k', label: 'Thẻ khác', emoji: '💭', front: c, color: colorFor(c)));
    }
  }
  return deck;
}

/// #107 Thẻ trò chuyện bữa cơm: chồng thẻ vuốt (xoay/bay), lật để xem đáp án tham khảo.
class DinnerCardsScreen extends StatefulWidget {
  const DinnerCardsScreen({super.key});
  @override
  State<DinnerCardsScreen> createState() => _DinnerCardsScreenState();
}

class _DinnerCardsScreenState extends State<DinnerCardsScreen> with SingleTickerProviderStateMixin {
  late final List<TalkCard> _deck = buildTalkDeck();
  late final AnimationController _fly = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  int _top = 0;
  Offset _drag = Offset.zero;
  Offset _from = Offset.zero;
  Offset _to = Offset.zero;
  bool _flipped = false;
  bool _leaving = false;
  double _width = 360;

  @override
  void initState() {
    super.initState();
    _fly.addListener(() => setState(() => _drag = Offset.lerp(_from, _to, Curves.easeOutCubic.transform(_fly.value))!));
  }

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  TalkCard _card(int k) => _deck[(_top + k) % _deck.length];

  Future<void> _animateTo(Offset target, {Duration? d}) async {
    _from = _drag;
    _to = target;
    _fly.duration = d ?? const Duration(milliseconds: 380);
    if (motionOff(context)) {
      setState(() => _drag = target);
      return;
    }
    await _fly.forward(from: 0);
  }

  Future<void> _next({int dir = 1}) async {
    if (_deck.length < 2 || _leaving) return;
    _leaving = true;
    HapticFeedback.lightImpact();
    await _animateTo(Offset(dir * _width * 1.4, _drag.dy + 40));
    if (!mounted) return;
    setState(() {
      _top = (_top + 1) % _deck.length;
      _drag = Offset.zero;
      _flipped = false;
      _leaving = false;
    });
  }

  Future<void> _prev() async {
    if (_deck.length < 2 || _leaving) return;
    HapticFeedback.selectionClick();
    setState(() {
      _top = (_top - 1 + _deck.length) % _deck.length;
      _flipped = false;
      _drag = Offset(-_width * 1.3, 0);
    });
    await _animateTo(Offset.zero, d: const Duration(milliseconds: 450));
  }

  void _flip() {
    if (_deck.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _flipped = !_flipped);
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final noContent = Content.i.family.dinnerCards.isEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Thẻ bữa cơm')),
      body: SafeArea(
        top: false,
        child: _deck.isEmpty
            ? ListView(padding: const EdgeInsets.all(16), children: const [ComingSoon(emoji: '🍚')])
            : Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Text(
                    g == AgeGroup.monDe
                        ? 'Trò chuyện, không phải kiểm tra bài. Người lớn chia sẻ trước nhé.'
                        : 'Mỗi ngày một câu, khoảng 2 phút. Người lớn trả lời trước, rồi đến con!',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(builder: (context, box) {
                    final w = min(box.maxWidth - 40, 420.0);
                    final h = min(box.maxHeight - 30, w * 1.25);
                    _width = box.maxWidth;
                    final progress = (_drag.dx.abs() / (w * .6)).clamp(0.0, 1.0);
                    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                      for (var k = min(2, _deck.length - 1); k >= 1; k--)
                        Transform.translate(
                          offset: Offset(0, (k - progress) * 16),
                          child: Transform.scale(
                            scale: 1 - (k - progress) * .05,
                            child: Transform.rotate(
                              angle: (k.isEven ? -1 : 1) * (k - progress) * .03,
                              child: SizedBox(width: w, height: h, child: _Face(card: _card(k), back: false)),
                            ),
                          ),
                        ),
                      GestureDetector(
                        key: const ValueKey('dinner-top'),
                        onTap: _flip,
                        onPanUpdate: (d) => setState(() => _drag += d.delta),
                        onPanEnd: (d) {
                          final v = d.velocity.pixelsPerSecond.dx;
                          if (_drag.dx.abs() > w * .32 || v.abs() > 900) {
                            _next(dir: (_drag.dx + v * .1).sign.toInt() == 0 ? 1 : (_drag.dx + v * .1).sign.toInt());
                          } else {
                            _animateTo(Offset.zero, d: const Duration(milliseconds: 300));
                          }
                        },
                        child: Transform.translate(
                          offset: _drag,
                          child: Transform.rotate(
                            angle: _drag.dx / max(1, w) * .35,
                            child: SizedBox(
                              width: w,
                              height: h,
                              child: FlipCard(
                                key: ValueKey('flip-$_top'),
                                flipped: _flipped,
                                front: _Face(card: _card(0), back: false),
                                back: _Face(card: _card(0), back: true),
                              ),
                            ),
                          ),
                        ),
                      ).animate(key: ValueKey('in-$_top')).fadeIn(duration: 250.ms),
                    ]);
                  }),
                ),
                if (noContent)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text('✍️ Bộ thẻ bữa cơm đang được soạn — tạm dùng thẻ theo bài đang học.',
                        textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(children: [
                    SizedBox(
                      width: 60,
                      child: OutlinedButton(
                        key: const ValueKey('dinner-prev'),
                        onPressed: _deck.length < 2 ? null : _prev,
                        style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                        child: const Icon(Icons.undo_rounded),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BigButton(
                        _flipped ? 'Mặt trước' : 'Lật thẻ',
                        key: const ValueKey('dinner-flip'),
                        emoji: '🔄',
                        outlined: true,
                        onPressed: _flip,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BigButton('Thẻ khác',
                          key: const ValueKey('dinner-next'), emoji: '👉', onPressed: _deck.length < 2 ? null : () => _next()),
                    ),
                  ]),
                ),
              ]),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  final TalkCard card;
  final bool back;
  const _Face({required this.card, required this.back});

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final c = card.color;
    final text = back ? (card.back ?? 'Không có đáp án đúng/sai — mỗi người chia sẻ cảm nghĩ của mình nhé.') : card.front;
    final big = g == AgeGroup.chienCon ? 26.0 : 23.0;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: back
              ? [const Color(0xFF2B2440), Color.lerp(const Color(0xFF2B2440), c, .45)!]
              : [Color.lerp(Colors.white, c, .32)!, Color.lerp(Colors.white, c, .1)!],
        ),
        boxShadow: [BoxShadow(color: c.withValues(alpha: .28), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration:
                  BoxDecoration(color: (back ? Colors.white : c).withValues(alpha: .2), borderRadius: BorderRadius.circular(30)),
              child: Text(back ? '📖 ${card.backLabel ?? 'Gợi ý'}' : '${card.emoji} ${card.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: back ? Colors.white : AppColors.ink)),
            ).animate().fadeIn(duration: 300.ms),
          ),
        ]),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: back ? big - 3 : big,
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                    color: back ? Colors.white : AppColors.ink),
              ),
            ),
          ),
        ),
        Row(children: [
          SpeakButton(text, size: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              back ? 'Chạm để quay lại mặt trước' : (card.back != null ? 'Chạm để xem đáp án tham khảo' : 'Vuốt sang để đổi thẻ'),
              style: TextStyle(fontSize: 13.5, color: back ? Colors.white70 : AppColors.inkSoft, fontWeight: FontWeight.w600),
            ),
          ),
          if (!back) const Floaty(amount: 4, child: Text('👆', style: TextStyle(fontSize: 20))),
        ]),
      ]),
    );
  }
}
