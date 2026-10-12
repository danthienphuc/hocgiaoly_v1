// #71 Chơi nhanh 60 giây: trắc nghiệm, điền chỗ trống, xếp câu, nối cột — sinh tự động từ hỏi–đáp và
// câu Lời Chúa nguyên văn (#6). Đối thủ là "con của hôm qua": chỉ so với kỷ lục của chính mình.
// Sai thì hiện ngay đáp án đúng, không trừ điểm. Kết quả mỗi câu cập nhật hộp Leitner (#68).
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
import 'learn_common.dart';
import 'learn_widgets.dart';

// ───────────────────────────── Câu đố ─────────────────────────────

sealed class PlayItem {
  final List<String> cardIds;
  const PlayItem(this.cardIds);
  String get label;
  String get emoji;
}

class McqItem extends PlayItem {
  final String prompt;
  final List<String> options;
  final int correct;
  const McqItem(super.cardIds, this.prompt, this.options, this.correct);
  @override
  String get label => 'Trắc nghiệm';
  @override
  String get emoji => '🔘';
}

class FillItem extends PlayItem {
  final String before;
  final String after;
  final String answer;
  final List<String> options;
  final String source;
  const FillItem(super.cardIds, this.before, this.after, this.answer, this.options, this.source);
  @override
  String get label => 'Điền chỗ trống';
  @override
  String get emoji => '✏️';
}

class OrderItem extends PlayItem {
  final String prompt;
  final List<String> chunks;
  final List<int> shuffled;
  const OrderItem(super.cardIds, this.prompt, this.chunks, this.shuffled);
  @override
  String get label => 'Xếp thành câu';
  @override
  String get emoji => '🧩';
}

class MatchItem extends PlayItem {
  final List<String> left;
  final List<String> right;

  /// rightOrder[i] = chỉ số bên phải đúng cho mục trái i.
  final List<int> rightOf;
  const MatchItem(super.cardIds, this.left, this.right, this.rightOf);
  @override
  String get label => 'Nối cột';
  @override
  String get emoji => '🔗';
}

final _punct = RegExp(r'^([^\p{L}\p{N}]*)(.*?)([^\p{L}\p{N}]*)$', unicode: true);

/// Bộ sinh câu đố từ một nhóm bài.
class PlayGenerator {
  final List<Lesson> lessons;
  final String levelId;
  final Random r;
  final AgeGroup group;
  PlayGenerator({required this.lessons, required this.levelId, required this.r, required this.group});

  late final List<QA> _qas = [for (final l in lessons) ...l.qa]..shuffle(r);
  late final List<(String, String, String)> _texts = () {
    final out = <(String, String, String)>[];
    for (final l in lessons) {
      final v = l.verse;
      if (v != null && v.text.isNotEmpty) out.add((v.text, verseId(l), 'Lời Chúa · ${v.ref}'));
      for (final q in l.qa) {
        final a = cleanText(q.a);
        final n = words(a).length;
        if (n >= 5 && n <= 32 && !a.contains('\n')) out.add((a, q.id, cleanText(q.q)));
      }
    }
    out.shuffle(r);
    return out;
  }();
  late final List<String> _bank = () {
    final seen = <String>{};
    final out = <String>[];
    final lv = Content.i.level(levelId);
    for (final l in lv?.lessons ?? const <Lesson>[]) {
      final sources = [if (l.hasVerseText) l.verse!.text, for (final q in l.qa) cleanText(q.a)];
      for (final s in sources) {
        for (final w in words(s)) {
          final core = _core(w);
          final f = foldVi(core);
          if (_goodBlank(core) && seen.add(f)) out.add(core);
        }
      }
    }
    return out;
  }();
  int _qi = 0, _ti = 0;

  static String _core(String w) => _punct.firstMatch(w)?.group(2) ?? w;

  static bool _goodBlank(String core) {
    final f = foldVi(core);
    return f.length >= 3 && RegExp(r'^[a-z]+$').hasMatch(f) && !keywordsStop(f);
  }

  static bool keywordsStop(String f) => keywords(f).isEmpty;

  QA? _nextQa() => _qas.isEmpty ? null : _qas[_qi++ % _qas.length];
  (String, String, String)? _nextText() => _texts.isEmpty ? null : _texts[_ti++ % _texts.length];

  McqItem? mcq() {
    final qa = _nextQa();
    if (qa == null) return null;
    final m = mcqFor(qa, levelId, r, options: group.isKid ? 3 : 4, maxLen: 120);
    if (m.options.length < 2) return null;
    return McqItem([qa.id], m.prompt, m.options, m.correct);
  }

  FillItem? fill() {
    final t = _nextText();
    if (t == null) return null;
    var toks = words(t.$1);
    var tail = '';
    if (toks.length > 34) {
      toks = toks.take(34).toList();
      tail = ' …';
    }
    final candidates = [
      for (var i = 0; i < toks.length; i++)
        if (_goodBlank(_core(toks[i]))) i
    ];
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => _core(toks[b]).length.compareTo(_core(toks[a]).length));
    final k = candidates[r.nextInt(min(4, candidates.length))];
    final m = _punct.firstMatch(toks[k])!;
    final answer = m.group(2)!;
    final key = foldVi(answer);
    final pool = _bank.where((w) => foldVi(w) != key).toList()..shuffle(r);
    final opts = [answer, ...pool.take(group.isKid ? 2 : 3)]..shuffle(r);
    final before = '${toks.take(k).join(' ')}${k > 0 ? ' ' : ''}${m.group(1)}';
    final after = '${m.group(3)}${k + 1 < toks.length ? ' ' : ''}${toks.skip(k + 1).join(' ')}$tail';
    return FillItem([t.$2], before, after, answer, opts, t.$3);
  }

  OrderItem? order() {
    for (var tries = 0; tries < 4; tries++) {
      final t = _nextText();
      if (t == null) return null;
      var segment = t.$1;
      var ws = words(segment);
      if (ws.length > 14) {
        final parts = segment.split(RegExp(r'(?<=[.;:!?])\s+')).where((p) {
          final n = words(p).length;
          return n >= 4 && n <= 14;
        }).toList();
        if (parts.isEmpty) continue;
        segment = parts[r.nextInt(parts.length)];
        ws = words(segment);
      }
      if (ws.length < 3) continue;
      final size = ws.length <= 6 ? 1 : (ws.length / 5).ceil();
      final chunks = <String>[];
      for (var i = 0; i < ws.length; i += size) {
        chunks.add(ws.sublist(i, min(i + size, ws.length)).join(' '));
      }
      if (chunks.length < 3) continue;
      final idx = List.generate(chunks.length, (i) => i);
      for (var k = 0; k < 6; k++) {
        idx.shuffle(r);
        if (!_isSorted(idx)) break;
      }
      if (_isSorted(idx)) idx.setAll(0, idx.reversed.toList());
      final prompt = t.$3.startsWith('Lời Chúa') ? 'Xếp lại câu ${t.$3}' : 'Xếp lại câu trả lời: ${shorten(t.$3, 80)}';
      return OrderItem([t.$2], prompt, chunks, idx);
    }
    return null;
  }

  static bool _isSorted(List<int> l) {
    for (var i = 1; i < l.length; i++) {
      if (l[i] < l[i - 1]) return false;
    }
    return true;
  }

  MatchItem? match() {
    if (_qas.length < 3) return null;
    final picked = <QA>[];
    final seen = <String>{};
    for (var k = 0; k < _qas.length * 2 && picked.length < 3; k++) {
      final q = _nextQa()!;
      final key = foldVi(cleanText(q.a));
      if (seen.add(key) && seen.add('q:${foldVi(cleanText(q.q))}')) picked.add(q);
    }
    if (picked.length < 3) return null;
    final left = picked.map((q) => shorten(cleanText(q.q), 64)).toList();
    final rightRaw = picked.map((q) => shorten(cleanText(q.a), 70)).toList();
    final order = [0, 1, 2]..shuffle(r);
    if (_isSorted(order)) order.setAll(0, [2, 0, 1]);
    final right = [for (final i in order) rightRaw[i]];
    final rightOf = [for (var i = 0; i < 3; i++) order.indexOf(i)];
    return MatchItem(picked.map((q) => q.id).toList(), left, right, rightOf);
  }

  List<PlayItem> build(int n) {
    final kinds = group.isKid ? const [0, 1] : const [0, 1, 2, 3];
    final out = <PlayItem>[];
    var guard = 0;
    while (out.length < n && guard++ < n * 4) {
      final kind = kinds[out.length % kinds.length];
      final item = switch (kind) { 0 => mcq(), 1 => fill(), 2 => order(), _ => match() } ?? mcq();
      if (item != null) out.add(item);
    }
    return out;
  }
}

/// Các bài dùng để chơi: một bài, hoặc các bài đã học của cấp hiện tại (ít nhất 3 bài).
/// Bỏ qua bài không có hỏi–đáp và không có văn bản câu Lời Chúa (vd. khung bài Hiệp Thông).
List<Lesson> playLessons({String? lessonId}) {
  if (lessonId != null) {
    final l = Content.i.lesson(lessonId);
    if (l != null) {
      if (l.qa.length >= 3) return [l];
      final lv = Content.i.level(l.levelId);
      final idx = lv?.lessons.indexOf(l) ?? -1;
      if (lv != null && idx >= 0) {
        return memoLessons(lv.lessons.sublist(max(0, idx - 2), min(lv.lessons.length, idx + 2)));
      }
      return memoLessons([l]);
    }
  }
  final s = AppState.i;
  final lv = s.level;
  if (lv == null) return const [];
  final pool = memoLessons(lv.lessons);
  final done = pool.where((l) => s.progress.lessonsDone.contains(l.id)).toList();
  if (done.length >= 3) return done;
  final cur = s.currentLesson;
  final idx = cur == null ? 0 : max(0, pool.indexOf(cur));
  return pool.take(max(idx + 1, 3)).toList();
}

/// Có câu đố nào để chơi không (cấp / bài có hỏi–đáp hoặc câu Lời Chúa).
bool canPlay({String? lessonId}) => playLessons(lessonId: lessonId).isNotEmpty;

// ───────────────────────────── Màn chơi ─────────────────────────────

class QuickPlayScreen extends StatefulWidget {
  final String? lessonId;

  /// Ôn trộn nhiều bài (#75).
  final bool mixed;
  final int? seed;
  const QuickPlayScreen({super.key, this.lessonId, this.mixed = false, this.seed});

  static const maxPerDay = 3;
  static const _countKey = 'quickPlays';
  static const _bestKey = 'quickBest';

  static int get playedToday => dailyCount(_countKey);
  static int get best => (AppState.i.extraGet<num>(_bestKey) ?? 0).toInt();

  @override
  State<QuickPlayScreen> createState() => _QuickPlayScreenState();
}

enum _Phase { intro, play, result }

class _QuickPlayScreenState extends State<QuickPlayScreen> with TickerProviderStateMixin {
  static const seconds = 60;
  late final AnimationController _timer = AnimationController(vsync: this, duration: const Duration(seconds: seconds));
  late final AnimationController _fb = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
  _Phase _phase = _Phase.intro;
  List<PlayItem> _items = const [];
  int _index = 0;
  int _score = 0;
  int _answered = 0;
  bool _locked = false;
  bool? _lastCorrect;
  bool _newBest = false;
  final Set<String> _reviewed = {};

  bool get _timed => !AppState.i.group.isKid;

  late final bool _playable = canPlay(lessonId: widget.lessonId);

  @override
  void initState() {
    super.initState();
    _timer.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _fb.addStatusListener((s) {
      if (s == AnimationStatus.completed) _next();
    });
  }

  @override
  void dispose() {
    _timer.dispose();
    _fb.dispose();
    super.dispose();
  }

  void _start() {
    final g = AppState.i.group;
    final lessons = playLessons(lessonId: widget.lessonId);
    final levelId = lessons.isEmpty ? (AppState.i.level?.id ?? g.defaultLevelId) : lessons.first.levelId;
    final gen = PlayGenerator(lessons: lessons, levelId: levelId, r: Random(widget.seed), group: g);
    setState(() {
      _items = gen.build(g.isKid ? 6 : 40);
      _index = 0;
      _score = 0;
      _answered = 0;
      _locked = false;
      _lastCorrect = null;
      _reviewed.clear();
      _phase = _items.isEmpty ? _Phase.result : _Phase.play;
    });
    if (_timed && _items.isNotEmpty) _timer.forward(from: 0);
  }

  void _resolve(PlayItem item, bool correct) {
    if (_locked || _phase != _Phase.play) return;
    for (final id in item.cardIds) {
      if (_reviewed.add(id)) AppState.i.reviewCard(id, correct);
    }
    if (correct) HapticFeedback.lightImpact();
    setState(() {
      _locked = true;
      _lastCorrect = correct;
      _answered++;
      if (correct) _score++;
    });
    _fb.duration = Duration(milliseconds: correct ? 650 : 1700);
    _fb.forward(from: 0);
  }

  void _next() {
    if (!mounted || _phase != _Phase.play) return;
    if (_index + 1 >= _items.length) {
      _finish();
      return;
    }
    setState(() {
      _index++;
      _locked = false;
      _lastCorrect = null;
    });
  }

  void _finish() {
    if (!mounted || _phase != _Phase.play) return;
    _timer.stop();
    _fb.stop();
    final best = QuickPlayScreen.best;
    _newBest = _score > best && _score > 0;
    bumpDailyCount(QuickPlayScreen._countKey);
    if (_newBest) {
      AppState.i.extraSet(QuickPlayScreen._bestKey, _score);
      AppState.i.celebrate('🏅', 'Kỷ lục mới của chính ${AppState.i.group.you}!', '$_score câu đúng');
    }
    setState(() => _phase = _Phase.result);
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    return Scaffold(
      appBar: AppBar(
        title: Text(g.isKid ? 'Đố vui' : (widget.mixed ? 'Ôn trộn 60 giây' : 'Chơi nhanh 60 giây')),
        actions: [
          if (_phase == _Phase.play)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: AnimatedSwitcher(
                  duration: motion(context, const Duration(milliseconds: 350)),
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: c),
                  child: Text('⭐ $_score', key: ValueKey(_score), style: Theme.of(context).textTheme.titleLarge),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _phase == _Phase.intro &&
              QuickPlayScreen.playedToday < QuickPlayScreen.maxPerDay &&
              _playable
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: BigButton('Bắt đầu', emoji: '▶️', onPressed: _start),
              ),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 400)),
              child: switch (_phase) {
                _Phase.intro => _intro(context, g),
                _Phase.play => _play(context, g),
                _Phase.result => _result(context, g),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context, AgeGroup g) {
    final played = QuickPlayScreen.playedToday;
    final enough = played >= QuickPlayScreen.maxPerDay;
    if (!_playable) {
      return ListView(key: const ValueKey('intro'), padding: const EdgeInsets.all(16), children: [
        EmptyHint(
          emoji: '📖',
          text: g.isTeen
              ? 'Phần này chưa có hỏi–đáp hay câu Lời Chúa để chơi.'
              : 'Bài này chưa có câu đố. ${g.youCap} đọc Lời Chúa cùng bố mẹ nhé!',
        ),
      ]);
    }
    return ListView(key: const ValueKey('intro'), padding: const EdgeInsets.all(16), children: [
      Center(
        child: AnimatedAsset('star',
            width: 140,
            height: 140,
            fallback: Center(
              child: Text(g.isKid ? '🎈' : '⏱️', style: const TextStyle(fontSize: 88))
                  .animate(onPlay: (c) => reduceMotionOf(context) ? null : c.repeat(reverse: true))
                  .rotate(begin: -.03, end: .03, duration: 900.ms),
            )),
      ),
      const SizedBox(height: 8),
      Text(
        g.isKid ? 'Đố vui thong thả' : '60 giây — trả lời được bao nhiêu câu?',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall,
      ).animate().fadeIn().slideY(begin: .2),
      const SizedBox(height: 12),
      ...staggered([
        if (!g.isKid)
          const TapCard(
              emoji: '🔘', title: 'Trắc nghiệm · Điền chỗ trống', subtitle: 'Chọn đáp án đúng', compact: true),
        if (!g.isKid)
          const TapCard(emoji: '🧩', title: 'Xếp câu · Nối cột', subtitle: 'Chạm hoặc kéo để xếp lại', compact: true),
        if (g.isKid)
          const TapCard(
              emoji: '🙂',
              title: '6 câu đố, không tính giờ',
              subtitle: 'Con cứ từ từ, bố mẹ đọc cùng con nhé',
              compact: true),
        TapCard(
          emoji: '🏅',
          title: g.isTeen ? 'Đối thủ là bạn của hôm qua' : 'Đối thủ là chính con của hôm qua',
          subtitle: QuickPlayScreen.best > 0
              ? 'Kỷ lục của ${g.you}: ${QuickPlayScreen.best} câu'
              : 'Chưa có kỷ lục — bắt đầu thôi!',
          compact: true,
        ),
      ].map((w) => Padding(padding: const EdgeInsets.only(bottom: 10), child: w)).toList()),
      const SizedBox(height: 8),
      if (enough)
        GuideSays(g.isTeen
            ? 'Hôm nay bạn đã chơi $played ván. Nghỉ một chút rồi mai chơi tiếp nhé.'
            : 'Hôm nay ${g.you} chơi $played ván rồi. Ra chơi với mọi người thôi!'),
    ]);
  }

  Widget _play(BuildContext context, AgeGroup g) {
    final item = _items[_index];
    return Column(key: const ValueKey('play'), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Row(children: [
          if (_timed)
            TimerRing(elapsed: _timer, seconds: seconds, size: 58)
          else
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).colorScheme.primaryContainer),
              child: Text('${_index + 1}/${_items.length}', style: Theme.of(context).textTheme.titleMedium),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 300)),
              child: Row(key: ValueKey(_index), children: [
                Text(item.emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Flexible(child: Text(item.label, style: Theme.of(context).textTheme.titleMedium)),
              ]),
            ),
          ),
          AnimatedSwitcher(
            duration: motion(context, const Duration(milliseconds: 250)),
            child: _lastCorrect == null
                ? const SizedBox(width: 40, key: ValueKey('none'))
                : Text(_lastCorrect! ? '🎉' : '💡', key: ValueKey('fb$_index'), style: const TextStyle(fontSize: 30))
                    .animate()
                    .scale(begin: const Offset(.2, .2), duration: motion(context, 400.ms), curve: Curves.elasticOut),
          ),
        ]),
      ),
      Expanded(
        child: AnimatedSwitcher(
          duration: motion(context, const Duration(milliseconds: 380)),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(.3, 0), end: Offset.zero)
                  .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
              child: child,
            ),
          ),
          child: SingleChildScrollView(
            key: ValueKey('item$_index'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: switch (item) {
              McqItem() => McqView(item: item, onDone: (ok) => _resolve(item, ok)),
              FillItem() => _FillView(item: item, onDone: (ok) => _resolve(item, ok)),
              OrderItem() => _OrderView(item: item, onDone: (ok) => _resolve(item, ok)),
              MatchItem() => _MatchView(item: item, onDone: (ok) => _resolve(item, ok)),
            },
          ),
        ),
      ),
    ]);
  }

  Widget _result(BuildContext context, AgeGroup g) {
    final played = QuickPlayScreen.playedToday;
    final enough = played >= QuickPlayScreen.maxPerDay;
    return ListView(key: const ValueKey('result'), padding: const EdgeInsets.all(16), children: [
      const SizedBox(height: 12),
      Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: _score.toDouble()),
          duration: motion(context, const Duration(milliseconds: 900)),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Text('${v.round()}',
              style: Theme.of(context)
                  .textTheme
                  .displayLarge
                  ?.copyWith(fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary)),
        ),
      ),
      Text(_items.isEmpty ? 'Chưa có câu hỏi cho phần này.' : 'câu đúng / $_answered câu',
          textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      if (_newBest)
        Center(
          child: Chip(label: Text('🏅 Kỷ lục mới của ${g.you}!'))
              .animate()
              .scale(duration: motion(context, 600.ms), curve: Curves.elasticOut)
              .then()
              .shimmer(duration: 1200.ms),
        )
      else if (QuickPlayScreen.best > 0)
        Text('Kỷ lục của ${g.you}: ${QuickPlayScreen.best} câu', textAlign: TextAlign.center),
      const SizedBox(height: 16),
      GuideSays(enough
          ? (g.isTeen ? 'Đủ cho hôm nay rồi. Hẹn bạn ngày mai!' : 'Hôm nay đủ rồi, ${g.you} ra chơi nhé!')
          : (g.isTeen
              ? 'Các câu vừa chơi đã được ghi vào hộp thẻ.'
              : 'Những câu vừa chơi đã bay vào hộp thẻ của ${g.you} rồi đó!')),
      const SizedBox(height: 16),
      if (!enough) ...[
        BigButton('Chơi ván nữa', emoji: '🔁', outlined: true, onPressed: _start),
        const SizedBox(height: 10),
      ],
      BigButton('Xong', emoji: '✅', onPressed: () => Navigator.of(context).maybePop()),
    ]);
  }
}

// ───────────────────────────── Các dạng câu ─────────────────────────────

/// Câu trắc nghiệm (dùng chung cho Chơi nhanh, Đố trước khi học).
class McqView extends StatefulWidget {
  final McqItem item;
  final void Function(bool correct) onDone;

  /// Không hiện đúng/sai (Đố trước khi học #76): chỉ ghi nhận lựa chọn.
  final bool blind;
  final int? initial;
  final void Function(int index)? onPick;
  const McqView({super.key, required this.item, required this.onDone, this.blind = false, this.initial, this.onPick});
  @override
  State<McqView> createState() => _McqViewState();
}

class _McqViewState extends State<McqView> {
  late int? _picked = widget.initial;

  void _tap(int i) {
    if (_picked != null && !widget.blind) return;
    HapticFeedback.selectionClick();
    setState(() => _picked = i);
    widget.onPick?.call(i);
    widget.onDone(i == widget.item.correct);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final g = AppState.i.group;
    final item = widget.item;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(AppSpace.radius)),
        child: ReadAloudText(item.prompt,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(color: scheme.onPrimaryContainer, height: 1.3)),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < item.options.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _option(context, i, scheme, g)
              .animate(delay: motion(context, Duration(milliseconds: 60 * i)))
              .fadeIn(duration: motion(context, 260.ms))
              .slideX(begin: .08),
        ),
    ]);
  }

  Widget _option(BuildContext context, int i, ColorScheme scheme, AgeGroup g) {
    final item = widget.item;
    final answered = _picked != null && !widget.blind;
    final isRight = i == item.correct;
    final isPicked = i == _picked;
    Color bg = scheme.surfaceContainerHighest.withValues(alpha: .6);
    Color border = Colors.transparent;
    if (widget.blind && isPicked) {
      bg = scheme.primaryContainer;
      border = scheme.primary;
    } else if (answered && isRight) {
      bg = AppColors.leaf.withValues(alpha: .22);
      border = AppColors.leaf;
    } else if (answered && isPicked) {
      bg = const Color(0xFFF2A65A).withValues(alpha: .2);
      border = const Color(0xFFF2A65A);
    }
    Widget w = Bouncy(
      onTap: () => _tap(i),
      child: AnimatedContainer(
        duration: motion(context, const Duration(milliseconds: 260)),
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 2),
        ),
        child: Row(children: [
          AnimatedContainer(
            duration: motion(context, const Duration(milliseconds: 260)),
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: border == Colors.transparent ? scheme.surface : border),
            child: Text(
              answered && isRight ? '✓' : String.fromCharCode(65 + i),
              style: TextStyle(
                  fontWeight: FontWeight.w900, color: border == Colors.transparent ? scheme.primary : Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(item.options[i], style: TextStyle(fontSize: g.isKid ? 18 : 16, height: 1.35))),
        ]),
      ),
    );
    if (answered && isPicked && !isRight) {
      w = w.animate().shakeX(hz: 4, amount: 5, duration: motion(context, 400.ms));
    } else if (answered && isRight) {
      w = w.animate().scaleXY(begin: 1, end: 1.03, duration: motion(context, 200.ms)).then().scaleXY(end: 1 / 1.03);
    }
    return w;
  }
}

class _FillView extends StatefulWidget {
  final FillItem item;
  final void Function(bool) onDone;
  const _FillView({required this.item, required this.onDone});
  @override
  State<_FillView> createState() => _FillViewState();
}

class _FillViewState extends State<_FillView> {
  String? _picked;

  void _pick(String w) {
    if (_picked != null) return;
    HapticFeedback.selectionClick();
    setState(() => _picked = w);
    widget.onDone(foldVi(w) == foldVi(widget.item.answer));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final g = AppState.i.group;
    final item = widget.item;
    final ok = _picked != null && foldVi(_picked!) == foldVi(item.answer);
    final style = TextStyle(
        fontSize: g.readingSize + 1,
        height: 1.6,
        fontFamily: item.source.startsWith('Lời Chúa') ? scriptureFont : null);
    final blank = AnimatedContainer(
      duration: motion(context, const Duration(milliseconds: 300)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: _picked == null
            ? scheme.primary.withValues(alpha: .12)
            : ok
                ? AppColors.leaf.withValues(alpha: .25)
                : const Color(0xFFF2A65A).withValues(alpha: .25),
        borderRadius: BorderRadius.circular(10),
        border: Border(bottom: BorderSide(color: scheme.primary, width: 2.5)),
      ),
      child: Text(_picked == null ? '        ' : (ok ? item.answer : '${item.answer} ✓'),
          style: style.copyWith(fontWeight: FontWeight.w800, height: 1.2)),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(item.source,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: scheme.tertiary),
          maxLines: 2,
          overflow: TextOverflow.ellipsis),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF221D30) : AppColors.cream,
          borderRadius: BorderRadius.circular(AppSpace.radius),
        ),
        child: Text.rich(TextSpan(style: style, children: [
          TextSpan(text: item.before),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _picked == null && !reduceMotionOf(context)
                ? blank.animate(onPlay: (c) => c.repeat(reverse: true)).fade(begin: .55, end: 1, duration: 700.ms)
                : blank
                    .animate()
                    .scale(begin: const Offset(.7, .7), duration: motion(context, 350.ms), curve: Curves.easeOutBack),
          ),
          TextSpan(text: item.after),
        ])),
      ),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
        for (var i = 0; i < item.options.length; i++)
          _chip(context, item.options[i], scheme)
              .animate(delay: motion(context, Duration(milliseconds: 70 * i)))
              .fadeIn()
              .scaleXY(begin: .7, curve: Curves.easeOutBack),
      ]),
    ]);
  }

  Widget _chip(BuildContext context, String w, ColorScheme scheme) {
    final picked = _picked == w;
    final right = foldVi(w) == foldVi(widget.item.answer);
    final color = _picked == null
        ? scheme.secondaryContainer
        : right
            ? AppColors.leaf.withValues(alpha: .3)
            : picked
                ? const Color(0xFFF2A65A).withValues(alpha: .3)
                : scheme.surfaceContainerHighest;
    return Bouncy(
      onTap: () => _pick(w),
      child: AnimatedContainer(
        duration: motion(context, const Duration(milliseconds: 250)),
        constraints: const BoxConstraints(minHeight: 52, minWidth: 64),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(40)),
        child: Text(w, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _OrderView extends StatefulWidget {
  final OrderItem item;
  final void Function(bool) onDone;
  const _OrderView({required this.item, required this.onDone});
  @override
  State<_OrderView> createState() => _OrderViewState();
}

class _OrderViewState extends State<_OrderView> {
  final List<int> _placed = [];
  bool? _ok;

  void _place(int idx) {
    if (_ok != null || _placed.contains(idx)) return;
    HapticFeedback.selectionClick();
    setState(() => _placed.add(idx));
    if (_placed.length == widget.item.chunks.length) {
      var ok = true;
      for (var i = 0; i < _placed.length; i++) {
        if (widget.item.chunks[_placed[i]] != widget.item.chunks[i]) ok = false;
      }
      setState(() => _ok = ok);
      widget.onDone(ok);
    }
  }

  void _unplace(int idx) {
    if (_ok != null) return;
    setState(() => _placed.remove(idx));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = widget.item;
    final pool = item.shuffled.where((i) => !_placed.contains(i)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(item.prompt, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      DragTarget<int>(
        onAcceptWithDetails: (d) => _place(d.data),
        builder: (context, cand, _) => AnimatedContainer(
          duration: motion(context, const Duration(milliseconds: 250)),
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _ok == null
                ? (cand.isNotEmpty
                    ? scheme.primary.withValues(alpha: .12)
                    : scheme.surfaceContainerHighest.withValues(alpha: .5))
                : _ok!
                    ? AppColors.leaf.withValues(alpha: .18)
                    : const Color(0xFFF2A65A).withValues(alpha: .18),
            borderRadius: BorderRadius.circular(AppSpace.radius),
            border: Border.all(color: cand.isNotEmpty ? scheme.primary : scheme.outlineVariant, width: 2),
          ),
          child: _placed.isEmpty
              ? Center(
                  child: Text('Chạm (hoặc kéo) các mảnh vào đây theo đúng thứ tự',
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium))
              : Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final i in _placed)
                    _piece(context, item.chunks[i], scheme.primary, onTap: () => _unplace(i))
                        .animate(key: ValueKey('placed$i'))
                        .scaleXY(begin: .6, duration: motion(context, 280.ms), curve: Curves.easeOutBack),
                ]),
        ),
      ),
      if (_ok == false) ...[
        const SizedBox(height: 10),
        Text('Câu đúng: ${item.chunks.join(' ')}',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700))
            .animate()
            .fadeIn(),
      ],
      const SizedBox(height: 16),
      Wrap(spacing: 8, runSpacing: 10, alignment: WrapAlignment.center, children: [
        for (final i in pool)
          Draggable<int>(
            data: i,
            feedback: Material(color: Colors.transparent, child: _piece(context, item.chunks[i], scheme.tertiary)),
            childWhenDragging: Opacity(opacity: .3, child: _piece(context, item.chunks[i], scheme.secondary)),
            child: _piece(context, item.chunks[i], scheme.secondary, onTap: () => _place(i)),
          ),
      ]),
    ]);
  }

  Widget _piece(BuildContext context, String text, Color c, {VoidCallback? onTap}) => Bouncy(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.withValues(alpha: .5)),
          ),
          child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
      );
}

class _MatchView extends StatefulWidget {
  final MatchItem item;
  final void Function(bool) onDone;
  const _MatchView({required this.item, required this.onDone});
  @override
  State<_MatchView> createState() => _MatchViewState();
}

class _MatchViewState extends State<_MatchView> {
  int? _left;
  final Map<int, int> _matched = {};
  int _mistakes = 0;
  int _shake = 0;
  int? _wrongRight;
  static const _pairColors = [Color(0xFF3E8ED0), Color(0xFF59B36B), Color(0xFFE76F8A)];

  void _tapLeft(int i) {
    if (_matched.containsKey(i)) return;
    HapticFeedback.selectionClick();
    setState(() => _left = i);
  }

  void _tapRight(int j) {
    final l = _left;
    if (l == null || _matched.containsValue(j)) return;
    if (widget.item.rightOf[l] == j) {
      HapticFeedback.lightImpact();
      setState(() {
        _matched[l] = j;
        _left = null;
      });
      if (_matched.length == widget.item.left.length) widget.onDone(_mistakes == 0);
    } else {
      setState(() {
        _mistakes++;
        _shake++;
        _wrongRight = j;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = widget.item;
    Widget cell(String text, {required bool selected, Color? matchColor, required VoidCallback onTap}) => Bouncy(
          onTap: onTap,
          child: AnimatedContainer(
            duration: motion(context, const Duration(milliseconds: 250)),
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: matchColor?.withValues(alpha: .2) ??
                  (selected ? scheme.primaryContainer : scheme.surfaceContainerHighest.withValues(alpha: .6)),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: matchColor ?? (selected ? scheme.primary : Colors.transparent), width: 2),
            ),
            child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.3)),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Chạm một câu hỏi bên trái, rồi chạm câu trả lời hợp bên phải.',
          style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(children: [
            for (var i = 0; i < item.left.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: cell(item.left[i],
                    selected: _left == i,
                    matchColor: _matched.containsKey(i) ? _pairColors[i % 3] : null,
                    onTap: () => _tapLeft(i)),
              ),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(children: [
            for (var j = 0; j < item.right.length; j++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: () {
                  final owner = _matched.entries.where((e) => e.value == j).map((e) => e.key).firstOrNull;
                  final w = cell(item.right[j],
                      selected: false,
                      matchColor: owner == null ? null : _pairColors[owner % 3],
                      onTap: () => _tapRight(j));
                  return _wrongRight == j
                      ? w
                          .animate(key: ValueKey('shake$_shake'))
                          .shakeX(hz: 5, amount: 5, duration: motion(context, 350.ms))
                      : w;
                }(),
              ),
          ]),
        ),
      ]),
    ]);
  }
}
