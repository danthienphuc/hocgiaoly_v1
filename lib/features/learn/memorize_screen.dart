// #69 Chữ biến mất dần (5 lượt) và #70 Chỉ hiện chữ cái đầu — cho kinh, hỏi–đáp và câu Lời Chúa.
// Chữ luôn là nguyên văn từ dữ liệu; chỉ cách hiện là thay đổi.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../kids_extras/qa_picture.dart';
import 'learn_common.dart';
import 'learn_widgets.dart';
import 'recorder.dart';

class MemorizeScreen extends StatefulWidget {
  final String itemId;

  /// Mở thẳng chế độ chữ cái đầu (#70).
  final bool firstLetters;
  const MemorizeScreen({super.key, required this.itemId, this.firstLetters = false});

  @override
  State<MemorizeScreen> createState() => _MemorizeScreenState();
}

class _Tok {
  final String text;
  final int line;
  final int pos;
  final int chunkLen;
  final bool amen;
  const _Tok(this.text, this.line, this.pos, this.chunkLen, this.amen);
}

final _amen = RegExp(r'^a-?men[.!]?$', caseSensitive: false);
final _chunkEnd = RegExp(r'[,;:.!?”"]$');

/// Cắt văn bản thành các cụm theo nhịp đọc (dấu phẩy, chấm, hai chấm…).
List<_Tok> _tokenize(String text) {
  final out = <_Tok>[];
  final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
  for (var li = 0; li < lines.length; li++) {
    final ws = words(lines[li]);
    var chunk = <String>[];
    void flush() {
      for (var k = 0; k < chunk.length; k++) {
        final w = chunk[k];
        out.add(_Tok(w, li, k, chunk.length, _amen.hasMatch(w)));
      }
      chunk = [];
    }

    for (final w in ws) {
      chunk.add(w);
      if (_chunkEnd.hasMatch(w)) flush();
    }
    flush();
  }
  return out;
}

/// Số âm tiết bị ẩn ở cuối mỗi cụm cho từng lượt (25% → 50% → chỉ còn âm tiết đầu → trống hết).
int _hiddenCount(int n, int round) {
  if (round <= 1) return 0;
  if (round >= 5) return n;
  final want = switch (round) { 2 => (n / 4).ceil(), 3 => (n / 2).ceil(), _ => n - 1 };
  return min(n - 1, want);
}

bool _isHidden(_Tok t, int round) {
  if (t.amen && round < 5) return false;
  return t.pos >= t.chunkLen - _hiddenCount(t.chunkLen, round);
}

final _edge = RegExp(r'^([^\p{L}\p{N}]*)(.*?)([^\p{L}\p{N}]*)$', unicode: true);

/// "chúng" → "c", "A-men." → "A-m.", "“Lạy" → "“L". Âm tiết mở đầu bằng nguyên âm giữ cả dấu ("ở" → "ở").
String firstLetterOf(String w) {
  final m = _edge.firstMatch(w);
  if (m == null) return w;
  final core = m.group(2) ?? '';
  if (core.isEmpty) return w;
  final letters = core.split('-').map((p) => p.isEmpty ? '' : p.characters.first).join('-');
  return '${m.group(1)}$letters${m.group(3)}';
}

class _MemorizeScreenState extends State<MemorizeScreen> {
  MemoCard? _card;
  List<_Tok> _toks = const [];
  int _round = 1;
  late bool _letters = widget.firstLetters;
  final Set<int> _revealed = {};
  int _hints = 0;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _card = memoCard(widget.itemId);
    _toks = _tokenize(_card?.answer ?? '');
  }

  void _setRound(int r) {
    HapticFeedback.selectionClick();
    setState(() {
      _round = r.clamp(1, 5);
      _revealed.clear();
    });
  }

  void _reveal(int i) {
    if (_revealed.contains(i)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _revealed.add(i);
      _hints++;
    });
  }

  void _finish({bool correct = true}) {
    final id = widget.itemId;
    if (correct) {
      final already = AppState.i.progress.memorized.contains(id);
      AppState.i.markMemorized(id);
      AppState.i.reviewCard(id, true);
      if (already) AppState.i.celebrate('🌻', 'Ôn lại thật tốt!', _card?.title);
    } else {
      AppState.i.reviewCard(id, false);
    }
    setState(() => _done = true);
  }

  String _guide(AgeGroup g) {
    if (_letters) {
      return g.isTeen
          ? 'Mỗi chữ chỉ còn chữ cái đầu. Đọc thành tiếng cả câu; chạm vào chữ nào quên để xem.'
          : 'Mỗi chữ chỉ còn chữ cái đầu. Con đọc to cả câu nhé, quên chữ nào thì chạm vào chữ đó.';
    }
    final you = g.you;
    return switch (_round) {
      1 => g.isTeen ? 'Lượt 1: đọc to toàn bộ một lần.' : 'Lượt 1: $you đọc to cả bài theo chữ nhé.',
      2 => g.isTeen ? 'Lượt 2: khoảng một phần tư số chữ đã ẩn.' : 'Một vài chữ đã trốn đi. $you vẫn đọc được chứ?',
      3 => g.isTeen ? 'Lượt 3: một nửa đã ẩn.' : 'Một nửa số chữ đã biến mất rồi!',
      4 => g.isTeen ? 'Lượt 4: chỉ còn chữ đầu mỗi cụm.' : 'Chỉ còn chữ đầu của mỗi cụm thôi.',
      _ => g.isTeen
          ? 'Lượt 5: trống hoàn toàn. Đọc thuộc lòng; chạm ô trống nếu cần gợi ý.'
          : 'Chữ đã biến mất hết. $you đọc thuộc lòng nhé! Chạm vào ô trống nếu cần gợi ý.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final card = _card;
    final g = AppState.i.group;
    if (card == null) {
      return const AppPage(
          title: 'Học thuộc', children: [EmptyHint(emoji: '🔎', text: 'Không tìm thấy nội dung này.')]);
    }
    final memorized = AppState.i.progress.memorized.contains(card.id);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(card.kind == MemoKind.prayer ? card.prompt : 'Học thuộc',
            maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (memorized)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Chip(label: const Text('🌻 Đã thuộc'), visualDensity: VisualDensity.compact)
                  .animate()
                  .scale(duration: motion(context, 400.ms), curve: Curves.elasticOut),
            ),
          Padding(padding: const EdgeInsets.only(right: 8), child: SpeakButton(card.answer, size: 44)),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 450)),
              child: _done ? _doneView(context, card, g) : _learnView(context, card, g, scheme),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _done ? null : _bottom(context, g),
    );
  }

  Widget _learnView(BuildContext context, MemoCard card, AgeGroup g, ColorScheme scheme) {
    final verse = card.kind == MemoKind.verse;
    final size = g.readingSize + (verse ? 2 : 1);
    final style = TextStyle(
      fontSize: size,
      height: 1.5,
      fontFamily: verse ? scriptureFont : null,
      fontWeight: verse ? FontWeight.w400 : FontWeight.w500,
      color: Theme.of(context).brightness == Brightness.dark ? Colors.white : AppColors.ink,
    );
    final lines = <int, List<Widget>>{};
    for (var i = 0; i < _toks.length; i++) {
      lines.putIfAbsent(_toks[i].line, () => []).add(_word(context, i, style, scheme));
    }
    return ListView(key: const ValueKey('learn'), padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
      if (!g.isKid)
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Chữ mờ dần'), icon: Text('🌗')),
            ButtonSegment(value: true, label: Text('Chữ cái đầu'), icon: Text('🔤')),
          ],
          selected: {_letters},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() {
            _letters = s.first;
            _revealed.clear();
          }),
        ),
      if (!_letters) ...[
        const SizedBox(height: 14),
        StepBar(emojis: const ['🌕', '🌔', '🌓', '🌒', '🌑'], current: _round - 1, onTap: (i) => _setRound(i + 1)),
      ],
      const SizedBox(height: 14),
      AnimatedSwitcher(
        duration: motion(context, const Duration(milliseconds: 300)),
        child: GuideSays(_guide(g), key: ValueKey('guide$_round$_letters')),
      ),
      const SizedBox(height: 14),
      if (card.kind == MemoKind.qa)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: .6),
            borderRadius: BorderRadius.circular(AppSpace.radiusSm),
          ),
          // #74 Mỗi câu một hình — ở lượt 5 (chữ trống hết) hình là gợi ý còn lại.
          child: Row(children: [
            QaPictureBadge(question: card.prompt, answer: card.answer, size: g.isKid ? 44 : 32),
            const SizedBox(width: 10),
            Expanded(child: ReadAloudText('H. ${card.prompt}', style: Theme.of(context).textTheme.titleMedium)),
          ]),
        ),
      if (card.kind == MemoKind.verse)
        Text(card.ref, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: scheme.tertiary)),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF221D30) : AppColors.cream,
          borderRadius: BorderRadius.circular(AppSpace.radius),
          border: Border.all(color: scheme.tertiary.withValues(alpha: .25)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (card.kind == MemoKind.qa) Text('T.', style: style.copyWith(fontWeight: FontWeight.w800)),
          for (final entry in lines.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Wrap(spacing: 6, runSpacing: 6, children: entry.value),
            ),
        ]),
      ),
      if (!g.isKid && _hints > 0)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Gợi ý đã dùng: $_hints', style: Theme.of(context).textTheme.labelLarge),
        ),
      const SizedBox(height: 18),
      RecorderPanel(id: card.id),
    ]);
  }

  Widget _word(BuildContext context, int i, TextStyle style, ColorScheme scheme) {
    final t = _toks[i];
    final revealed = _revealed.contains(i);
    if (_letters) {
      final shown = revealed ? t.text : firstLetterOf(t.text);
      return Semantics(
        button: !revealed,
        label: revealed ? t.text : 'Chữ ẩn, chạm để xem',
        child: GestureDetector(
          onTap: () => _reveal(i),
          child: AnimatedSwitcher(
            duration: motion(context, const Duration(milliseconds: 250)),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
            child: Text(
              shown,
              key: ValueKey('$i$revealed'),
              style: style.copyWith(
                color: revealed ? scheme.primary : null,
                fontWeight: revealed ? FontWeight.w700 : FontWeight.w800,
              ),
            ),
          ),
        ),
      );
    }
    final hidden = _isHidden(t, _round) && !revealed;
    final wasHidden = _isHidden(t, _round - 1);
    final text =
        Text(t.text, style: revealed ? style.copyWith(color: scheme.primary, fontWeight: FontWeight.w700) : style);
    if (!hidden) {
      if (revealed || (wasHidden && _round > 1)) {
        return text
            .animate(key: ValueKey('show$i$_round$revealed'))
            .fadeIn(duration: motion(context, 350.ms))
            .scaleXY(begin: .8);
      }
      return text;
    }
    final delay = motion(context, Duration(milliseconds: 18 * (i % 40)));
    final pill = Container(
      margin: EdgeInsets.symmetric(vertical: style.fontSize! * .22),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(8),
        border: Border(bottom: BorderSide(color: scheme.primary.withValues(alpha: .55), width: 2.5)),
      ),
    );
    final fresh = !wasHidden;
    return Semantics(
      button: true,
      label: 'Ô trống, chạm để xem gợi ý',
      child: GestureDetector(
        onTap: () => _reveal(i),
        child: Stack(children: [
          fresh
              ? text
                  .animate(key: ValueKey('hide$i$_round'), delay: delay)
                  .fadeOut(duration: motion(context, 520.ms))
                  .blurXY(end: 4, duration: motion(context, 520.ms))
                  .slideY(end: -.25, duration: motion(context, 520.ms))
              : Opacity(opacity: 0, child: text),
          Positioned.fill(
            child: fresh
                ? pill
                    .animate(key: ValueKey('pill$i$_round'), delay: delay + motion(context, 260.ms))
                    .fadeIn(duration: motion(context, 300.ms))
                    .scaleX(begin: 0, alignment: Alignment.centerLeft, curve: Curves.easeOutBack)
                : pill,
          ),
        ]),
      ),
    );
  }

  Widget _bottom(BuildContext context, AgeGroup g) {
    final Widget main;
    if (_letters) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            Expanded(
                child: BigButton('Còn khó', emoji: '🤔', outlined: true, onPressed: () => _finish(correct: false))),
            const SizedBox(width: 12),
            Expanded(child: BigButton('Nhớ được', emoji: '🙂', onPressed: _finish)),
          ]),
        ),
      );
    }
    if (_round < 5) {
      main = BigButton('Lượt ${_round + 1}', emoji: '✨', onPressed: () => _setRound(_round + 1));
    } else {
      main =
          BigButton(g.isKid ? 'Bố mẹ xác nhận: con đã thuộc' : '${g.youCap} đã thuộc', emoji: '🌻', onPressed: _finish);
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(children: [
          SizedBox(
            width: 56,
            height: 56,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(56, 56)),
              onPressed: _round > 1 ? () => _setRound(_round - 1) : null,
              child: const Icon(Icons.undo_rounded),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: AnimatedSwitcher(
                  duration: motion(context, const Duration(milliseconds: 250)),
                  child: KeyedSubtree(key: ValueKey(_round), child: main))),
        ]),
      ),
    );
  }

  Widget _doneView(BuildContext context, MemoCard card, AgeGroup g) {
    return ListView(key: const ValueKey('done'), padding: const EdgeInsets.all(16), children: [
      DoneView(
        emoji: '🌻',
        title: g.isTeen ? 'Đã ghi nhận.' : '${g.praise} ${g.youCap} đã thuộc!',
        subtitle: g.isTeen
            ? 'Thẻ này sẽ quay lại để ôn đúng lúc bạn sắp quên.'
            : 'Ngày mai mình ôn lại một chút để nhớ thật lâu nhé.',
        actions: [
          BigButton('Học lại từ đầu', emoji: '🔁', outlined: true, onPressed: () {
            setState(() {
              _done = false;
              _round = 1;
              _revealed.clear();
              _hints = 0;
            });
          }),
          BigButton('Xong', emoji: '✅', onPressed: () => Navigator.of(context).maybePop()),
        ],
      ),
    ]);
  }
}
