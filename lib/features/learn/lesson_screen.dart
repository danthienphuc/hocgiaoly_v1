// Màn bài học theo cấu trúc giáo án 5 bước (#2): Lời Chúa → Bài học hỏi–đáp (#5 che đáp án / đọc to)
// → Cầu nguyện → Sinh hoạt → Quyết tâm sống. Có "Đố trước khi học" (#76) và liên kết xoắn ốc (#3).
// Bài chưa có hỏi–đáp (khung Hiệp Thông) bỏ bước hỏi–đáp, không có đố/thẻ: chỉ đọc đoạn Kinh Thánh theo
// ký hiệu, cầu nguyện, sinh hoạt và quyết tâm chung. Bài Hôn Nhân có thêm "Gợi ý suy nghĩ" và lời cầu nguyện riêng.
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
import '../classroom/teach_parents.dart';
import 'learn_common.dart';
import 'learn_widgets.dart';
import 'memorize_screen.dart';
import 'quick_play.dart';
import 'review_cards.dart';
import '../../core/hooks.dart';

enum _Step { pre, word, qa, pray, activity, live }

extension on _Step {
  String get emoji => switch (this) {
        _Step.pre => '❓',
        _Step.word => '📖',
        _Step.qa => '💬',
        _Step.pray => '🙏',
        _Step.activity => '🎲',
        _Step.live => '🌱',
      };
  String get label => switch (this) {
        _Step.pre => 'Đố trước',
        _Step.word => 'Lời Chúa',
        _Step.qa => 'Bài học',
        _Step.pray => 'Cầu nguyện',
        _Step.activity => 'Sinh hoạt',
        _Step.live => 'Sống Lời Chúa',
      };
}

/// Kinh gợi ý cho bước Cầu nguyện, theo chủ đề bài (kinh lấy nguyên văn từ prayers.json).
String suggestPrayerId(Lesson lesson) {
  final t = foldVi(lesson.title);
  final rules = <(List<String>, String)>[
    (['me ', 'maria', 'ma-ri-a', 'trinh', 'man coi'], 'kinh_kinh_mung'),
    (['thanh than'], 'kinh_duc_chua_thanh_than'),
    (['hoa giai', 'sam hoi', 'toi', 'xet minh'], 'kinh_an_nan_toi'),
    (['dieu ran'], 'kinh_muoi_dieu_ran'),
    (['moi phuc'], 'kinh_tam_moi_phuc_that'),
    (['giu-se', 'giuse'], 'kinh_thanh_giu_se'),
    (['duc tin', 'tin kinh', 'mac khai'], 'kinh_tin'),
    (['cay', 'hy vong'], 'kinh_cay'),
    (['bac ai', 'yeu thuong', 'men'], 'kinh_men'),
    (['cau nguyen', 'lay cha', 'thanh the', 'thanh le'], 'kinh_lay_cha'),
    (['sang tao', 'ba ngoi'], 'kinh_sang_danh'),
  ];
  for (final (keys, id) in rules) {
    if (keys.any(t.contains) && Content.i.prayer(id) != null) return id;
  }
  const fallback = ['kinh_sang_danh', 'kinh_lay_cha', 'dau_thanh_gia'];
  for (final id in fallback) {
    if (Content.i.prayer(id) != null) return id;
  }
  return Content.i.prayers.isEmpty ? '' : Content.i.prayers.first.id;
}

class LessonScreen extends StatefulWidget {
  final String lessonId;

  /// Bước mở đầu (0 = Lời Chúa, 1 = Bài học…).
  final int initialStep;

  /// Câu hỏi–đáp cần làm nổi bật (mở từ kết quả tìm kiếm).
  final String? focusQaId;
  const LessonScreen({super.key, required this.lessonId, this.initialStep = 0, this.focusQaId});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  Lesson? _lesson;
  late final List<_Step> _steps;
  late final PageController _pages;
  int _page = 0;
  late bool _cover = !AppState.i.group.isKid;
  final Set<int> _revealed = {};
  List<McqItem> _quiz = const [];
  late List<int?> _before;
  late List<int?> _after;
  final _focusKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final les = Content.i.lesson(widget.lessonId);
    _lesson = les;
    final g = AppState.i.group;
    final done = les != null && AppState.i.progress.lessonsDone.contains(les.id);
    final showPre = les != null && !g.isKid && les.qa.length >= 2 && !done && widget.initialStep == 0;
    final withQa = les == null || les.qa.isNotEmpty;
    _steps = [if (showPre) _Step.pre, _Step.word, if (withQa) _Step.qa, _Step.pray, _Step.activity, _Step.live];
    const base = [_Step.word, _Step.qa, _Step.pray, _Step.activity, _Step.live];
    final wanted = base[widget.initialStep.clamp(0, base.length - 1)];
    _page = showPre ? 0 : max(0, _steps.indexOf(wanted));
    _pages = PageController(initialPage: _page);
    if (les != null && les.qa.isNotEmpty) {
      final r = Random(les.id.hashCode);
      final qas = [...les.qa]..shuffle(r);
      _quiz = [
        for (final q in qas.take(3))
          () {
            final m = mcqFor(q, les.levelId, r, options: 3, maxLen: 110);
            return McqItem([q.id], m.prompt, m.options, m.correct);
          }(),
      ];
    }
    _before = List.filled(_quiz.length, null);
    _after = List.filled(_quiz.length, null);
    if (widget.focusQaId != null) {
      _cover = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _focusKey.currentContext;
        if (c != null && c.mounted) {
          Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 400), alignment: .2);
        }
      });
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int i) {
    final target = i.clamp(0, _steps.length - 1);
    HapticFeedback.selectionClick();
    setState(() => _page = target);
    if (reduceMotionOf(context)) {
      _pages.jumpToPage(target);
    } else {
      _pages.animateToPage(target, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    }
  }

  void _complete() {
    final les = _lesson!;
    AppState.i.completeLesson(les.id);
    final lv = Content.i.level(les.levelId);
    final idx = lv?.lessons.indexOf(les) ?? -1;
    final next = lv != null && idx >= 0 && idx + 1 < lv.lessons.length ? lv.lessons[idx + 1] : null;
    final g = AppState.i.group;
    showAppSheet<void>(
      context,
      child: DoneView(
        emoji: '🎒',
        title: g.isTeen ? 'Hoàn thành bài.' : '${g.praise} ${g.youCap} học xong bài rồi!',
        subtitle: les.practice != null && les.practice!.isNotEmpty
            ? 'Tuần này nhớ: ${cleanText(les.practice!)}'
            : 'Giờ ${g.you} mang điều đã học vào cuộc sống nhé.',
        actions: [
          if (next != null)
            Builder(
              builder: (ctx) => BigButton('Bài tiếp: ${next.title}', emoji: '➡️', outlined: true, onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context)
                    .pushReplacement(MaterialPageRoute(builder: (_) => LessonScreen(lessonId: next.id)));
              }),
            ),
          Builder(
            builder: (ctx) => BigButton('Về danh sách bài', emoji: '📚', onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).maybePop(true);
            }),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final les = _lesson;
    if (les == null) {
      return const AppPage(title: 'Bài học', children: [EmptyHint(emoji: '🔎', text: 'Không tìm thấy bài này.')]);
    }
    final g = AppState.i.group;
    final done = AppState.i.progress.lessonsDone.contains(les.id);
    final lv = Content.i.level(les.levelId);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(lv == null ? 'Bài học' : lv.short),
        actions: [
          if (done)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(child: Text('✅ Đã học', style: TextStyle(fontWeight: FontWeight.w700))),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(children: [
                  Hero(
                    tag: 'lesson-${les.id}',
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient:
                            LinearGradient(colors: [scheme.primary, Color.lerp(scheme.primary, scheme.tertiary, .5)!]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(les.num == 0 ? '★' : '${les.num}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(les.title,
                        style: Theme.of(context).textTheme.titleLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: StepBar(emojis: [for (final s in _steps) s.emoji], current: _page, onTap: _go),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 4),
                child: AnimatedSwitcher(
                  duration: motion(context, const Duration(milliseconds: 250)),
                  child: Text('${_steps[_page].label} · ${_page + 1}/${_steps.length}',
                      key: ValueKey(_page), style: Theme.of(context).textTheme.labelLarge),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [for (final s in _steps) _pageFor(context, s, les, g)],
                ),
              ),
            ]),
          ),
        ),
      ),
      bottomNavigationBar: _bottom(context, les, done, g),
    );
  }

  Widget _bottom(BuildContext context, Lesson les, bool done, AgeGroup g) {
    final last = _page >= _steps.length - 1;
    final Widget main = last
        ? BigButton(done ? 'Học xong bài (ôn lại)' : 'Học xong bài', emoji: '🎒', onPressed: _complete)
        : BigButton('Tiếp: ${_steps[_page + 1].label}', emoji: '➡️', onPressed: () => _go(_page + 1));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(children: [
          SizedBox(
            width: 56,
            height: 56,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(56, 56)),
              onPressed: _page > 0 ? () => _go(_page - 1) : null,
              child: const Icon(Icons.arrow_back_rounded),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 280)),
              transitionBuilder: (c, a) => FadeTransition(
                  opacity: a, child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(a), child: c)),
              child: KeyedSubtree(key: ValueKey('$last$_page'), child: main),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _pageFor(BuildContext context, _Step s, Lesson les, AgeGroup g) {
    final children = switch (s) {
      _Step.pre => _pre(context, les, g),
      _Step.word => _word(context, les, g),
      _Step.qa => _qa(context, les, g),
      _Step.pray => _pray(context, les, g),
      _Step.activity => _activity(context, les, g),
      _Step.live => _live(context, les, g),
    };
    return ListView(
      key: PageStorageKey('step-${s.name}'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: staggered(children, stepMs: 60),
    );
  }

  // ───────────── Bước 0: Đố trước khi học (#76) ─────────────

  List<Widget> _pre(BuildContext context, Lesson les, AgeGroup g) => [
        GuideSays(g.isTeen
            ? 'Đoán thử 3 câu trước khi học. Không chấm điểm — học xong bạn sẽ đố lại và tự so sánh.'
            : 'Đoán thử 3 câu trước khi học nhé! Không chấm điểm, đoán sai cũng không sao. Học xong mình đố lại.'),
        const SizedBox(height: 16),
        for (var i = 0; i < _quiz.length; i++) ...[
          Text('Câu ${i + 1}', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          McqView(
            key: ValueKey('pre$i'),
            item: _quiz[i],
            blind: true,
            initial: _before[i],
            onPick: (k) => setState(() => _before[i] = k),
            onDone: (_) {},
          ),
          const SizedBox(height: 18),
        ],
      ];

  // ───────────── Bước 1: Lời Chúa ─────────────

  List<Widget> _word(BuildContext context, Lesson les, AgeGroup g) {
    final v = les.verse;
    return [
      if (g.showMascot)
        GuideSays(g.isKid
            ? 'Mình cùng lắng nghe Lời Chúa nhé! Con chạm vào cái loa để nghe đọc.'
            : 'Cùng lắng nghe Lời Chúa trước khi học bài nhé.')
      else
        const GuideSays('Đọc chậm câu Lời Chúa. Dừng lại ở chữ chạm đến bạn.'),
      const SizedBox(height: 16),
      if (les.isReview) ...[
        _infoCard(
            context,
            '🎉',
            g.isTeen ? 'Bài ôn tập & cử hành' : 'Bài ôn và cử hành',
            g.isTeen
                ? 'Nhìn lại các bài vừa học, cùng lớp hoặc gia đình dâng lời cảm tạ Chúa.'
                : 'Hôm nay mình cùng nhìn lại các bài vừa học và hát mừng, cảm ơn Chúa nhé!',
            Theme.of(context).colorScheme.secondary),
        const SizedBox(height: 12),
      ],
      if ((v == null || v.text.isEmpty) && les.scriptureRef.isNotEmpty)
        _readingCard(context, les, g)
      else if (v == null || v.text.isEmpty)
        const EmptyHint(emoji: '📖', text: 'Bài này không có câu Lời Chúa riêng.')
      else ...[
        Stack(clipBehavior: Clip.none, children: [
          ScriptureCard.verse(v, label: 'Lời Chúa của bài'),
          if (!g.isTeen)
            Positioned(
              right: -4,
              top: -30,
              child: IgnorePointer(
                child: AnimatedAsset('dove',
                    width: 64,
                    height: 64,
                    fallback: const Text('🕊️', style: TextStyle(fontSize: 34))
                        .animate(onPlay: (c) => reduceMotionOf(context) ? null : c.repeat(reverse: true))
                        .moveY(begin: 0, end: -8, duration: 1400.ms, curve: Curves.easeInOut)),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: BigButton('Học thuộc',
                emoji: '🌗', outlined: true, onPressed: () => pushPage(context, MemorizeScreen(itemId: verseId(les)))),
          ),
          if (!g.isKid) ...[
            const SizedBox(width: 10),
            Expanded(
              child: BigButton('Chữ cái đầu',
                  emoji: '🔤',
                  outlined: true,
                  onPressed: () => pushPage(context, MemorizeScreen(itemId: verseId(les), firstLetters: true))),
            ),
          ],
        ]),
        if (AppState.i.progress.memorized.contains(verseId(les)))
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Center(child: Text('🌻 Đã thuộc câu Lời Chúa này')),
          ),
      ],
      if (les.note != null) ...[
        const SizedBox(height: 16),
        _infoCard(context, '📝', 'Ghi chú cho giáo lý viên', les.note!, Theme.of(context).colorScheme.outline,
            small: true),
      ],
    ];
  }

  /// Bài chỉ có ký hiệu Kinh Thánh (bộ Hiệp Thông): mời mở Kinh Thánh đọc cùng người lớn.
  Widget _readingCard(BuildContext context, Lesson les, AgeGroup g) {
    final ref = les.scriptureRef;
    final c = Theme.of(context).colorScheme.tertiary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ask = g.isTeen
        ? 'Mở Kinh Thánh, đọc chậm đoạn $ref. Dừng lại ở câu chạm đến bạn.'
        : 'Mở Kinh Thánh đọc đoạn $ref cùng bố mẹ hoặc giáo lý viên.';
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [Color.lerp(const Color(0xFF221D30), c, .25)!, const Color(0xFF221D30)]
              : [Color.lerp(AppColors.cream, c, .14)!, AppColors.cream],
        ),
        border: Border.all(color: c.withValues(alpha: .3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('📖', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Expanded(
            child: Text('Đoạn Lời Chúa của bài',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Color.lerp(c, Colors.black, dark ? 0 : .25))),
          ),
          SpeakButton(ask, size: 40),
        ]),
        const SizedBox(height: 8),
        Text(ref,
            style: TextStyle(
                fontFamily: scriptureFont,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                height: 1.25,
                color: dark ? Colors.white : AppColors.ink)),
        const SizedBox(height: 8),
        Text(ask, style: TextStyle(fontSize: g.readingSize - 2, height: 1.45)),
      ]),
    );
  }

  Widget _infoCard(BuildContext context, String emoji, String title, String text, Color c, {bool small = false}) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(AppSpace.radiusSm),
          border: Border.all(color: c.withValues(alpha: .25)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(emoji, style: TextStyle(fontSize: small ? 18 : 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: small ? Theme.of(context).textTheme.labelLarge : Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(text, style: small ? Theme.of(context).textTheme.bodySmall : Theme.of(context).textTheme.bodyMedium),
            ]),
          ),
        ]),
      );

  // ───────────── Bước 2: Bài học hỏi–đáp (#5) ─────────────

  List<Widget> _qa(BuildContext context, Lesson les, AgeGroup g) {
    final scheme = Theme.of(context).colorScheme;
    final all = les.qa.map((q) => '${cleanText(q.q)} ${cleanText(q.a)}').join('. ');
    final links = spiralLinks(les);
    return [
      Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
        decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: .5), borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          const Text('🙈', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Expanded(child: Text('Che đáp án', style: Theme.of(context).textTheme.titleMedium)),
          Switch(
            value: _cover,
            onChanged: (v) => setState(() {
              _cover = v;
              _revealed.clear();
            }),
          ),
          if (all.isNotEmpty) SpeakButton(all, size: 44),
        ]),
      ),
      const SizedBox(height: 12),
      if (les.qa.isEmpty) const EmptyHint(emoji: '📄', text: 'Bài này chưa có hỏi–đáp.'),
      for (var i = 0; i < les.qa.length; i++) ...[
        _qaCard(context, les.qa[i], i, g, scheme),
        const SizedBox(height: 12),
      ],
      if (les.qa.isNotEmpty)
        BigButton('Ôn thẻ bài này',
            emoji: '🃏',
            outlined: true,
            onPressed: () => pushPage(
                context, ReviewCardsScreen(cardIds: lessonCardIds(les), limit: 0, title: 'Thẻ · ${les.title}'))),
      if (les.reflect.isNotEmpty) ...[
        SectionTitle('Gợi ý suy nghĩ', emoji: g.isTeen ? null : '💭'),
        for (var i = 0; i < les.reflect.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer.withValues(alpha: .45),
                borderRadius: BorderRadius.circular(AppSpace.radiusSm),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${i + 1}.', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(width: 8),
                Expanded(child: Text(les.reflect[i], style: TextStyle(fontSize: g.readingSize - 2, height: 1.45))),
              ]),
            ),
          ),
      ],
      for (final extra in Hooks.lessonExtras) extra(context, les),
      if (links.isNotEmpty) ...[
        SectionTitle(g.isTeen ? 'Bài này ở cấp khác' : 'Bài này ở cấp khác', emoji: '🌀'),
        for (final l in links)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TapCard(
              emoji: levelEmoji(l.level),
              title: '${l.level.short} · ${l.lesson.label}',
              subtitle: l.deeper
                  ? (g.isTeen ? 'Đào sâu hơn ở cấp cao hơn.' : 'Lên cấp này, ${g.you} sẽ học sâu hơn.')
                  : (g.isTeen
                      ? 'Bạn đã gặp chủ đề này ở cấp dưới — giờ học sâu hơn.'
                      : 'Bài này ${g.you} đã học ở ${l.level.short}, giờ mình học sâu hơn.'),
              compact: true,
              onTap: () => pushPage(context, LessonScreen(lessonId: l.lesson.id, initialStep: 1)),
            ),
          ),
      ],
    ];
  }

  Widget _qaCard(BuildContext context, QA qa, int i, AgeGroup g, ColorScheme scheme) {
    final q = cleanText(qa.q);
    final a = cleanText(qa.a);
    final hidden = _cover && !_revealed.contains(i);
    final focus = widget.focusQaId == qa.id;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: focus ? _focusKey : null,
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF221D30) : Colors.white,
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border:
            Border.all(color: focus ? scheme.tertiary : scheme.primary.withValues(alpha: .15), width: focus ? 2.5 : 1),
        boxShadow: dark
            ? null
            : [BoxShadow(color: scheme.primary.withValues(alpha: .07), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(8)),
            child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('H. $q', style: TextStyle(fontSize: g.readingSize, fontWeight: FontWeight.w800, height: 1.35)),
          ),
          SpeakButton(hidden ? q : '$q. $a', size: 44),
        ]),
        const SizedBox(height: 8),
        AnimatedSize(
          duration: motion(context, const Duration(milliseconds: 320)),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: motion(context, const Duration(milliseconds: 320)),
            transitionBuilder: (c, an) => FadeTransition(
              opacity: an,
              child:
                  SlideTransition(position: Tween(begin: const Offset(0, -.1), end: Offset.zero).animate(an), child: c),
            ),
            child: hidden
                ? Semantics(
                    key: ValueKey('cover$i'),
                    button: true,
                    label: 'Xem đáp án',
                    child: Bouncy(
                      onTap: () => setState(() => _revealed.add(i)),
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 56),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer.withValues(alpha: .7),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('👀  Chạm để xem đáp án', style: Theme.of(context).textTheme.titleMedium),
                      ).glowPulse(context),
                    ),
                  )
                : Padding(
                    key: ValueKey('ans$i'),
                    padding: const EdgeInsets.only(left: 4, right: 6),
                    child: Text('T. $a', style: TextStyle(fontSize: g.readingSize - 1, height: 1.5)),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Row(children: [
          LeitnerDots(AppState.i.boxOf(qa.id)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(qa.ref,
                style: Theme.of(context).textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          TextButton.icon(
            onPressed: () => pushPage(context, MemorizeScreen(itemId: qa.id)),
            icon: const Text('🌗'),
            label: const Text('Học thuộc'),
          ),
        ]),
      ]),
    );
  }

  // ───────────── Bước 3: Cầu nguyện ─────────────

  List<Widget> _pray(BuildContext context, Lesson les, AgeGroup g) {
    // Bài có lời cầu nguyện riêng (Giáo lý Hôn Nhân) dùng chính lời ấy; bài khác gợi ý một kinh theo chủ đề.
    final own = les.prayer;
    final pid = own != null ? 'Lời nguyện · ${les.label}' : suggestPrayerId(les);
    final p = own != null
        ? Prayer(id: pid, title: 'Lời cầu nguyện của bài', text: own, level: les.levelId)
        : Content.i.prayer(pid);
    final prayed = AppState.i.todayLog.prayed.contains(pid);
    return [
      Center(
        child: SizedBox(
          height: 130,
          child: AnimatedAsset('candle',
              width: 110, height: 130, fallback: Candle(height: 120, wax: Theme.of(context).colorScheme.primary)),
        ),
      ),
      const SizedBox(height: 8),
      GuideSays(g.isTeen
          ? 'Lặng thinh một chút. Thưa với Chúa bằng lời của bạn về điều vừa học, rồi đọc chậm lời kinh.'
          : '${g.youCap} chắp tay, thở chậm. Thưa với Chúa: “Con cảm ơn Chúa vì điều con vừa học.” Rồi mình cùng đọc kinh nhé.'),
      const SizedBox(height: 16),
      if (p != null)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.tertiary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(AppSpace.radius),
            border: Border.all(color: Theme.of(context).colorScheme.tertiary.withValues(alpha: .3)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(p.title, style: Theme.of(context).textTheme.titleLarge)),
              SpeakButton(p.text, size: 44),
            ]),
            const SizedBox(height: 8),
            Text(p.text, style: TextStyle(fontSize: g.readingSize, height: 1.55)),
          ]),
        ),
      const SizedBox(height: 16),
      AnimatedSwitcher(
        duration: motion(context, const Duration(milliseconds: 350)),
        child: prayed
            ? Center(
                key: const ValueKey('prayed'),
                child: Text('🌸 Đã dâng lời kinh này hôm nay', style: Theme.of(context).textTheme.titleMedium)
                    .animate()
                    .scale(duration: motion(context, 500.ms), curve: Curves.elasticOut),
              )
            : BigButton(g.isTeen ? 'Đã cầu nguyện' : 'Con đã cầu nguyện',
                key: const ValueKey('pray'),
                emoji: '🙏',
                onPressed: p == null
                    ? null
                    : () {
                        AppState.i.logPrayer(pid);
                        setState(() {});
                      }),
      ),
    ];
  }

  // ───────────── Bước 4: Sinh hoạt ─────────────

  List<Widget> _activity(BuildContext context, Lesson les, AgeGroup g) {
    if (!les.hasMemoContent) return _freeActivity(context, les, g);
    final firstCard = les.hasVerseText ? verseId(les) : (les.qa.isEmpty ? null : les.qa.first.id);
    final cards = lessonCardIds(les);
    return [
      GuideSays(g.isKid
          ? 'Mình chơi một chút với bài này nhé!'
          : g.isTeen
              ? 'Chọn một cách ôn bài.'
              : 'Chọn trò chơi để ôn bài này nhé!'),
      const SizedBox(height: 14),
      TileGrid(tiles: [
        SquareTile(
          emoji: g.isKid ? '🎈' : '⏱️',
          title: g.isKid ? 'Đố vui' : 'Chơi nhanh',
          subtitle: g.isKid ? 'Không tính giờ' : '60 giây',
          color: const Color(0xFFF2A65A),
          onTap: () => pushPage(context, QuickPlayScreen(lessonId: les.id)),
        ),
        if (cards.isNotEmpty)
          SquareTile(
            emoji: '🃏',
            title: 'Thẻ lật',
            subtitle: '${cards.length} thẻ',
            color: const Color(0xFF3E8ED0),
            onTap: () => pushPage(context, ReviewCardsScreen(cardIds: cards, limit: 0, title: 'Thẻ · ${les.title}')),
          ),
        if (firstCard != null)
          SquareTile(
            emoji: '🌗',
            title: 'Chữ mờ dần',
            subtitle: les.hasVerseText ? 'Câu Lời Chúa' : 'Câu hỏi đầu',
            color: const Color(0xFF7A5CFA),
            onTap: () => pushPage(context, MemorizeScreen(itemId: firstCard)),
          ),
        if (les.qa.isNotEmpty)
          SquareTile(
            emoji: '👨‍👩‍👧',
            title: g.isKid
                ? 'Đọc cho bố mẹ'
                : g.isTeen
                    ? 'Làm trợ giảng'
                    : 'Con làm GLV',
            subtitle: g.isTeen ? 'Dạy lại cho người khác' : 'Đố bố mẹ',
            color: const Color(0xFF59B36B),
            onTap: () => pushPage(context, TeachParentsScreen(lessonId: les.id)),
          ),
      ]),
    ];
  }

  /// Bài chưa có hỏi–đáp: gợi ý sinh hoạt chung (không đố, không thẻ).
  List<Widget> _freeActivity(BuildContext context, Lesson les, AgeGroup g) {
    final ref = les.scriptureRef;
    final ideas = switch (g) {
      AgeGroup.chienCon => [
          ('🗣️', 'Kể lại cho bố mẹ', ref.isEmpty ? 'Con kể lại điều con vừa học.' : 'Con kể lại đoạn $ref bằng lời của con.'),
          ('🖍️', 'Vẽ một bức tranh', 'Con vẽ điều con thích nhất trong bài hôm nay.'),
          ('🎵', 'Hát mừng Chúa', 'Cả nhà hát một bài hát về Chúa mà con thích.'),
        ],
      AgeGroup.chungNhan => [
          ('🗣️', 'Kể lại', ref.isEmpty ? 'Con kể lại bài học cho một người trong nhà.' : 'Con kể lại đoạn $ref cho một người trong nhà.'),
          ('✏️', 'Một câu nhớ đời', 'Con chép một câu con thích nhất trong đoạn Lời Chúa vào sổ.'),
          ('🎭', 'Đóng vai', 'Cùng anh chị em đóng lại câu chuyện trong bài.'),
        ],
      AgeGroup.monDe => [
          ('💬', 'Chia sẻ', 'Kể cho một người bạn hoặc bố mẹ điều bạn rút ra từ bài.'),
          ('✍️', 'Viết lời nguyện', ref.isEmpty ? 'Viết một lời nguyện ngắn từ bài học.' : 'Viết một lời nguyện ngắn từ đoạn $ref.'),
          ('🎧', 'Tìm một bài hát', 'Tìm một bài thánh ca hợp với chủ đề bài và nghe chậm một lần.'),
        ],
    };
    return [
      GuideSays(g.isTeen ? 'Chọn một cách để sống lại bài học.' : 'Mình chọn một việc vui để nhớ bài này nhé!'),
      const SizedBox(height: 14),
      for (final (emoji, title, text) in ideas)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TapCard(emoji: emoji, title: title, subtitle: text, compact: true),
        ),
    ];
  }

  // ───────────── Bước 5: Quyết tâm sống ─────────────

  List<Widget> _live(BuildContext context, Lesson les, AgeGroup g) {
    final key = 'resolve:${les.id}';
    final committed = AppState.i.extraGet<bool>(key) ?? false;
    final practice = les.practice == null ? '' : cleanText(les.practice!);
    final homework = les.homework == null ? '' : cleanText(les.homework!);
    final scheme = Theme.of(context).colorScheme;
    final before = _before.where((e) => e != null).length;
    return [
      Center(
        child: AnimatedAsset('bloom',
            width: 110,
            height: 110,
            fallback: Text('🌱', style: const TextStyle(fontSize: 64))
                .animate(onPlay: (c) => reduceMotionOf(context) ? null : c.repeat(reverse: true))
                .scaleXY(begin: .92, end: 1.06, duration: 1300.ms, curve: Curves.easeInOut)),
      ),
      if (practice.isNotEmpty)
        _liveCard(context, '🌱', 'Thực hành', practice, scheme.primary)
      else
        _liveCard(
            context,
            '🌱',
            'Quyết tâm sống',
            g.isTeen
                ? 'Tuần này, chọn một việc cụ thể để sống điều vừa học.'
                : 'Tuần này ${g.you} chọn một việc nhỏ để sống điều vừa học nhé.',
            scheme.primary),
      if (homework.isNotEmpty) ...[
        const SizedBox(height: 12),
        _liveCard(context, '🏠', 'Bài làm ở nhà', homework, scheme.tertiary),
      ],
      const SizedBox(height: 14),
      AnimatedSwitcher(
        duration: motion(context, const Duration(milliseconds: 350)),
        child: committed
            ? Center(
                key: const ValueKey('c'),
                child: Text(g.isTeen ? '✓ Bạn đã nhận quyết tâm này' : '💛 Con đã nhận quyết tâm này',
                        style: Theme.of(context).textTheme.titleMedium)
                    .animate()
                    .fadeIn()
                    .scaleXY(begin: .8, curve: Curves.easeOutBack),
              )
            : BigButton(g.isTeen ? 'Tôi nhận quyết tâm này' : 'Con sẽ làm điều này',
                key: const ValueKey('n'), emoji: '💛', outlined: true, onPressed: () {
                AppState.i.extraSet(key, true);
                setState(() {});
              }),
      ),
      if (_quiz.isNotEmpty && before > 0) ..._postQuiz(context, g),
    ];
  }

  Widget _liveCard(BuildContext context, String emoji, String title, String text, Color c) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(AppSpace.radius),
          border: Border.all(color: c.withValues(alpha: .25)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ]),
          const SizedBox(height: 8),
          ReadAloudText(text, style: Theme.of(context).textTheme.bodyLarge),
        ]),
      );

  List<Widget> _postQuiz(BuildContext context, AgeGroup g) {
    final allAfter = _after.every((e) => e != null);
    final rightBefore = [for (var i = 0; i < _quiz.length; i++) _before[i] == _quiz[i].correct].where((e) => e).length;
    final rightAfter = [for (var i = 0; i < _quiz.length; i++) _after[i] == _quiz[i].correct].where((e) => e).length;
    final learned = max(0, rightAfter - rightBefore);
    return [
      SectionTitle('Đố lại 3 câu', emoji: '❓'),
      Text(
          g.isTeen
              ? 'Cùng các câu lúc đầu bài. Lần này có đáp án.'
              : 'Đây là 3 câu lúc nãy. Lần này mình xem đáp án nhé!',
          style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 12),
      for (var i = 0; i < _quiz.length; i++) ...[
        McqView(
          key: ValueKey('post$i'),
          item: _quiz[i],
          initial: _after[i],
          onPick: (k) => setState(() => _after[i] = k),
          onDone: (_) {},
        ),
        if (_after[i] != null && _before[i] != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Lúc đầu: ${_before[i] == _quiz[i].correct ? 'đúng ✓' : 'chưa đúng'} · Bây giờ: ${_after[i] == _quiz[i].correct ? 'đúng ✓' : 'chưa đúng'}',
              style: Theme.of(context).textTheme.labelLarge,
            ).animate().fadeIn(),
          ),
        const SizedBox(height: 16),
      ],
      if (allAfter)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: .18), borderRadius: BorderRadius.circular(AppSpace.radius)),
          child: Text(
            learned > 0
                ? '${g.youCap} đã biết thêm $learned điều mới! ($rightBefore → $rightAfter câu đúng)'
                : '$rightAfter/${_quiz.length} câu đúng. ${g.isTeen ? 'Ôn lại thẻ để nhớ lâu hơn.' : 'Mình ôn thẻ thêm chút nhé!'}',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ).animate().scale(duration: motion(context, 500.ms), curve: Curves.elasticOut),
    ];
  }
}
