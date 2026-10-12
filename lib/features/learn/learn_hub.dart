// Tab "Học": cấp đang học, đổi cấp, danh sách phần → bài (tiến độ), "Học tiếp", tìm kiếm toàn văn (#16),
// và lối vào các cách học thuộc: ôn tập hôm nay (#68), Câu Lời Chúa của tuần (#78), chơi nhanh (#71),
// ôn trộn (#75), 3 thẻ trước giờ ngủ (#77), Con làm giáo lý viên (#66), Rung Chuông Vàng (#104),
// Ngôi nhà thờ trí nhớ (#79).
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../classroom/golden_bell.dart';
import '../classroom/teach_parents.dart';
import '../prayers/prayer_detail.dart';
import 'learn_common.dart';
import 'learn_widgets.dart';
import 'lesson_screen.dart';
import 'memory_palace.dart';
import 'quick_play.dart';
import 'review_cards.dart';
import 'weekly_verse.dart';
import '../../core/hooks.dart';

class LearnHubScreen extends StatefulWidget {
  const LearnHubScreen({super.key});
  @override
  State<LearnHubScreen> createState() => _LearnHubScreenState();
}

class _LearnHubScreenState extends State<LearnHubScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: AppState.i, builder: (context, _) => _build(context));
  }

  Widget _build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final lv = s.level;
    final searching = _query.trim().length >= 2;
    return AppPage(
      title: g.isTeen ? 'Học' : 'Học giáo lý',
      showBack: false,
      children: [
        if (lv == null)
          const EmptyHint(emoji: '📚', text: 'Chưa có nội dung bài học.')
        else ...[
          _levelHeader(context, lv, g),
          const SizedBox(height: 14),
          if (!g.isKid) _searchField(context),
          AnimatedSwitcher(
            duration: motion(context, const Duration(milliseconds: 300)),
            child: searching
                ? KeyedSubtree(key: const ValueKey('results'), child: _results(context, g))
                : KeyedSubtree(key: const ValueKey('home'), child: _home(context, lv, g)),
          ),
        ],
        ...Hooks.build(Hooks.learnTiles, context),
      ],
    );
  }

  // ───────────── Đầu trang: cấp đang học ─────────────

  Widget _levelHeader(BuildContext context, Level lv, AgeGroup g) {
    final done = lv.lessons.where((l) => AppState.i.progress.lessonsDone.contains(l.id)).length;
    final total = lv.lessons.length;
    final scheme = Theme.of(context).colorScheme;
    return Bouncy(
      onTap: () => _pickLevel(context),
      child: Container(
        constraints: const BoxConstraints(minHeight: 132),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [scheme.primary, Color.lerp(scheme.primary, scheme.tertiary, .55)!],
          ),
          boxShadow: [
            BoxShadow(color: scheme.primary.withValues(alpha: .3), blurRadius: 20, offset: const Offset(0, 8))
          ],
        ),
        child: Stack(children: [
          if (!reduceMotionOf(context))
            const Positioned.fill(
                child: Opacity(opacity: .6, child: FloatingBackground(color: Colors.white, stars: true))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(children: [
                        Text(levelEmoji(lv), style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(lv.short,
                              style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 14),
                              overflow: TextOverflow.ellipsis),
                        ),
                      ]),
                      const SizedBox(height: 4),
                      Text(lv.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20, height: 1.15)),
                      const SizedBox(height: 6),
                      Row(children: [
                        const Icon(Icons.swap_horiz_rounded, color: Colors.white70, size: 18),
                        const SizedBox(width: 4),
                        Text('Đổi cấp', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                      ]),
                    ]),
              ),
              ProgressRing(
                value: total == 0 ? 0 : done / total,
                size: 76,
                stroke: 8,
                color: Colors.white,
                center: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('$done',
                      style:
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20, height: 1)),
                  Text('/$total bài', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    ).animate().fadeIn(duration: motion(context, 400.ms)).slideY(begin: -.08, curve: Curves.easeOutCubic);
  }

  Future<void> _pickLevel(BuildContext context) async {
    final s = AppState.i;
    final cur = s.level?.id;
    final g = s.group;
    final curProgram = switch (s.level?.program) {
      null => s.active?.program ?? 'hongAn',
      'tuyenhua' => 'hongAn',
      final p => p,
    };
    // Chương trình đang học lên đầu; Giáo lý Hôn Nhân chỉ dành cho 🔥 (mục "Chương trình khác").
    final programs = [
      curProgram,
      for (final p in const ['hongAn', 'hiepThong'])
        if (p != curProgram) p,
      if (curProgram != 'honNhan' && g.isTeen) 'honNhan',
    ].where((p) => Content.i.levelsFor(p).isNotEmpty).toList();
    void pick(BuildContext ctx, Level l) {
      if (l.id != cur) switchLevel(l.id);
      Navigator.pop(ctx);
    }

    await showAppSheet<void>(
      context,
      child: Builder(
        builder: (ctx) {
          final t = Theme.of(ctx).textTheme;
          final scheme = Theme.of(ctx).colorScheme;
          final children = <Widget>[
            Text(g.isTeen ? 'Chọn cấp' : 'Con học cấp nào?', style: t.titleLarge),
          ];
          for (final program in programs) {
            final other = program == 'honNhan' && curProgram != 'honNhan';
            children.add(Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 8),
              child: Text(other ? 'Chương trình khác' : 'Bộ ${programLabel(program)}',
                  style: t.titleMedium?.copyWith(color: scheme.primary)),
            ));
            for (final group in levelGroups(program)) {
              if (program == 'hiepThong') {
                children.add(Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 6),
                  child: Text('${group.title}${group.subtitle.isEmpty ? '' : ' · ${group.subtitle}'}',
                      style: t.labelLarge),
                ));
                children.add(Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final l in group.levels)
                    ChoiceChip(
                      avatar: Text(levelEmoji(l)),
                      label: Text('Năm ${l.short.replaceAll(RegExp(r'\D'), '')} · ${l.ages}'),
                      selected: l.id == cur,
                      onSelected: (_) => pick(ctx, l),
                    ),
                ]));
                children.add(const SizedBox(height: 6));
                continue;
              }
              for (final l in group.levels) {
                children.add(Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TapCard(
                    emoji: levelEmoji(l),
                    title: levelName(l),
                    subtitle: '${l.ages} · ${l.lessons.length} bài${l.goal.isEmpty ? '' : ' · ${l.goal}'}',
                    color: l.id == cur ? scheme.primary : null,
                    trailing: l.id == cur ? const Icon(Icons.check_circle_rounded) : null,
                    compact: true,
                    onTap: () => pick(ctx, l),
                  ),
                ));
              }
            }
            if (program == 'hiepThong') {
              children.add(Text('Bộ Hiệp Thông hiện có tên bài và đoạn Kinh Thánh của từng bài; hỏi–đáp sẽ được bổ sung.',
                  style: t.bodySmall));
            }
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
        },
      ),
    );
  }

  // ───────────── Tìm kiếm (#16) ─────────────

  Widget _searchField(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: 'Tìm trong bài, hỏi–đáp, kinh…',
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Xoá',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                  ),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      );

  Widget _results(BuildContext context, AgeGroup g) {
    final hits = SearchIndex.i.search(_query);
    if (hits.isEmpty) {
      return const EmptyHint(emoji: '🔎', text: 'Không tìm thấy. Thử gõ ít chữ hơn, hoặc gõ không dấu.');
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${hits.length} kết quả', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      ...staggered([
        for (final h in hits.take(40))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _hitCard(context, h),
          ),
      ], stepMs: 25),
    ]);
  }

  Widget _hitCard(BuildContext context, SearchHit h) {
    final (emoji, kind) = switch (h.kind) {
      HitKind.lesson => ('📚', 'Bài học'),
      HitKind.qa => ('💬', 'Hỏi – đáp'),
      HitKind.prayer => ('🙏', 'Kinh'),
      HitKind.verse => ('📖', 'Lời Chúa'),
    };
    final scheme = Theme.of(context).colorScheme;
    return Bouncy(
      onTap: () {
        FocusScope.of(context).unfocus();
        switch (h.kind) {
          case HitKind.prayer:
            pushPage(context, PrayerDetailScreen(prayerId: h.prayerId!));
          case HitKind.qa:
            pushPage(context, LessonScreen(lessonId: h.lessonId!, initialStep: 1, focusQaId: h.qaId));
          case HitKind.verse:
          case HitKind.lesson:
            pushPage(context, LessonScreen(lessonId: h.lessonId!));
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: .5),
          borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(kind, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.primary)),
              HighlightText(h.title, _query, style: Theme.of(context).textTheme.titleMedium, maxLines: 2),
              const SizedBox(height: 2),
              HighlightText(_snippet(h.text, _query), _query,
                  style: Theme.of(context).textTheme.bodyMedium, maxLines: 3),
            ]),
          ),
        ]),
      ),
    );
  }

  /// Cắt đoạn văn quanh chỗ khớp đầu tiên.
  String _snippet(String text, String query) {
    final r = matchRanges(text, query);
    final flat = text.replaceAll('\n', ' ');
    if (r.isEmpty || r.first.$1 < 60) return shorten(flat, 160);
    final start = flat.lastIndexOf(' ', r.first.$1 - 40);
    return '…${shorten(flat.substring(start < 0 ? 0 : start + 1), 150)}';
  }

  // ───────────── Trang chính ─────────────

  Widget _home(BuildContext context, Level lv, AgeGroup g) {
    final next = nextLesson();
    final children = <Widget>[
      if (g.showMascot && next != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: GuideSays(
              g.isKid ? 'Hôm nay mình học bài “${next.title}” nhé!' : 'Sẵn sàng chưa? Bài tiếp theo: “${next.title}”.'),
        ),
      if (next != null) _continueCard(context, next, g),
      SectionTitle(g.isTeen ? 'Ghi nhớ' : 'Học thuộc & ôn tập', emoji: g.isTeen ? null : '🧠'),
      _memoryEntries(context, lv, g),
      if (!lv.hasQa) ...[
        // Khung bài chưa có hỏi–đáp: không có trò đố bố mẹ / Rung Chuông Vàng.
      ] else if (!g.isKid) ...[
        SectionTitle(g.isTeen ? 'Dạy lại & lớp học' : 'Cùng gia đình & lớp học', emoji: g.isTeen ? null : '👨‍👩‍👧'),
        ..._classEntries(context, g),
      ] else ...[
        const SizedBox(height: 12),
        TapCard(
          emoji: '👨‍👩‍👧',
          title: 'Con đọc cho bố mẹ nghe',
          subtitle: 'Con đọc câu hỏi và câu trả lời của bài',
          color: const Color(0xFF59B36B),
          onTap: () => pushPage(context, const TeachParentsScreen()),
        ),
      ],
      SectionTitle('Các bài học', emoji: g.isTeen ? null : '📚'),
      ..._lessonList(context, lv, g, next),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  Widget _continueCard(BuildContext context, Lesson next, AgeGroup g) {
    final scheme = Theme.of(context).colorScheme;
    final started = AppState.i.progress.lessonsDone.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(color: scheme.primary.withValues(alpha: .25)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(16)),
            child: Text(next.num == 0 ? '★' : '${next.num}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
          ).glowPulse(context),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(started ? 'Học tiếp' : 'Bắt đầu', style: Theme.of(context).textTheme.labelLarge),
              Text(next.title,
                  style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
        if (next.verse != null && next.verse!.text.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('“${shorten(next.verse!.text, 110)}”',
              style:
                  TextStyle(fontFamily: scriptureFont, fontSize: 16.5, height: 1.35, color: scheme.onPrimaryContainer)),
        ] else if (next.scriptureRef.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('📖 Đọc Lời Chúa: ${next.scriptureRef}',
              style: TextStyle(fontFamily: scriptureFont, fontSize: 16.5, height: 1.35, color: scheme.onPrimaryContainer)),
        ],
        const SizedBox(height: 12),
        BigButton(
          '${started ? 'Học tiếp' : 'Học'} ${next.num == 0 ? next.title : 'bài ${next.num}'}',
          emoji: '▶️',
          onPressed: () => pushPage(context, LessonScreen(lessonId: next.id)),
        ),
      ]),
    ).animate().fadeIn(duration: motion(context, 450.ms)).scaleXY(begin: .96, curve: Curves.easeOutBack);
  }

  Widget _memoryEntries(BuildContext context, Level lv, AgeGroup g) {
    final due = todayReviewIds();
    final verseLes = weeklyVerseLesson();
    final evening = AppState.i.clock().hour >= 17;
    // Cấp chưa có hỏi–đáp / câu Lời Chúa (khung Hiệp Thông): không hiện ô trò chơi, ôn trộn, Lời Chúa của tuần.
    final playable = canPlay();
    final hasVerse = verseLes != null;
    final bedtime = evening && (due.isNotEmpty || mixedReviewIds(count: 3).isNotEmpty);
    void openReview() =>
        pushPage(context, ReviewCardsScreen(cardIds: due, limit: g.reviewLimit, title: 'Ôn tập hôm nay'));
    void openVerse() => pushPage(context, const WeeklyVerseScreen());
    void openPlay() => pushPage(context, const QuickPlayScreen());
    void openMixed() =>
        pushPage(context, ReviewCardsScreen(cardIds: mixedReviewIds(), limit: 10, title: 'Ôn trộn bài'));
    void openBedtime() => pushPage(
        context,
        ReviewCardsScreen(
            cardIds: due.isEmpty ? mixedReviewIds(count: 3) : due, limit: 3, title: '3 thẻ trước giờ ngủ'));

    if (g.isTeen) {
      final items = <Widget>[
        TapCard(
          emoji: '🃏',
          compact: true,
          title: 'Ôn tập hôm nay',
          subtitle: due.isEmpty ? 'Không có thẻ đến hạn' : '${due.length} thẻ đến hạn',
          onTap: openReview,
        ),
        if (hasVerse)
          TapCard(
            emoji: '📖',
            compact: true,
            title: 'Câu Lời Chúa của tuần',
            subtitle: verseLes.verse?.ref ?? '',
            onTap: openVerse,
          ),
        if (playable)
          TapCard(
              emoji: '⏱️',
              compact: true,
              title: 'Chơi nhanh 60 giây',
              subtitle: 'Kỷ lục: ${QuickPlayScreen.best} câu',
              onTap: openPlay),
        if (playable)
          TapCard(
              emoji: '🔀', compact: true, title: 'Ôn trộn bài', subtitle: 'Xen kẽ câu của nhiều bài', onTap: openMixed),
        TapCard(
          emoji: '⛪',
          compact: true,
          title: 'Ngôi nhà thờ trí nhớ',
          subtitle: 'Mười Điều Răn trên lộ trình nhà thờ',
          onTap: () => pushPage(context, const MemoryPalaceScreen()),
        ),
        if (bedtime)
          TapCard(
              emoji: '🌙',
              compact: true,
              title: '3 thẻ trước giờ ngủ',
              subtitle: 'Một phút trước khi ngủ',
              onTap: openBedtime),
      ];
      return Column(
          children: staggered([for (final w in items) Padding(padding: const EdgeInsets.only(bottom: 10), child: w)]));
    }

    return TileGrid(tiles: [
      SquareTile(
        emoji: '🃏',
        title: g.isKid ? 'Ôn tập' : 'Ôn tập hôm nay',
        subtitle: g.isKid ? 'Thẻ sao' : (due.isEmpty ? 'Đã ôn xong' : 'Hộp thẻ'),
        color: const Color(0xFF3E8ED0),
        badge: due.isEmpty ? null : (g.isKid ? '⭐' : '${due.length}'),
        onTap: openReview,
      ),
      if (hasVerse)
        SquareTile(
          emoji: '📖',
          title: g.isKid ? 'Lời Chúa' : 'Lời Chúa của tuần',
          subtitle: verseLes.verse?.ref,
          color: const Color(0xFFE9B949),
          onTap: openVerse,
        ),
      if (playable)
        SquareTile(
          emoji: g.isKid ? '🎈' : '⏱️',
          title: g.isKid ? 'Đố vui' : 'Chơi nhanh 60s',
          subtitle: g.isKid ? 'Thong thả' : 'Kỷ lục: ${QuickPlayScreen.best}',
          color: const Color(0xFFF2A65A),
          onTap: openPlay,
        ),
      if (!g.isKid && playable)
        SquareTile(
          emoji: '🔀',
          title: 'Ôn trộn bài',
          subtitle: 'Nhiều bài xen kẽ',
          color: const Color(0xFF7A5CFA),
          onTap: openMixed,
        ),
      if (bedtime)
        SquareTile(
          emoji: '🌙',
          title: '3 thẻ trước giờ ngủ',
          subtitle: 'Một phút thôi',
          color: const Color(0xFF3E5BA9),
          onTap: openBedtime,
        ),
    ]);
  }

  List<Widget> _classEntries(BuildContext context, AgeGroup g) => [
        TapCard(
          emoji: '🎓',
          compact: true,
          title: g.isTeen ? 'Làm trợ giảng' : 'Con làm giáo lý viên',
          subtitle: g.isTeen ? 'Dạy lại bài cho người khác' : 'Đố bố mẹ câu hỏi của bài tuần này',
          color: const Color(0xFF59B36B),
          onTap: () => pushPage(context, const TeachParentsScreen()),
        ),
        const SizedBox(height: 10),
        TapCard(
          emoji: '🔔',
          compact: true,
          title: 'Rung Chuông Vàng',
          subtitle: 'Chế độ trình chiếu cho giáo lý viên',
          color: const Color(0xFFE9B949),
          onTap: () => pushPage(context, const GoldenBellScreen()),
        ),
      ];

  List<Widget> _lessonList(BuildContext context, Level lv, AgeGroup g, Lesson? next) {
    final out = <Widget>[];
    final done = AppState.i.progress.lessonsDone;
    final parts = lv.parts.isEmpty ? [const LessonPart(0, '')] : lv.parts;
    for (final part in parts) {
      final lessons = lv.parts.isEmpty ? lv.lessons : lv.lessonsInPart(part.num);
      if (lessons.isEmpty) continue;
      final doneCount = lessons.where((l) => done.contains(l.id)).length;
      if (part.title.isNotEmpty) {
        out.add(Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Row(children: [
            Expanded(
              child: Text(part.num == 0 ? part.title : 'Phần ${part.num} · ${part.title}',
                  style:
                      Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).colorScheme.primary)),
            ),
            Text('$doneCount/${lessons.length}', style: Theme.of(context).textTheme.labelLarge),
          ]),
        ));
      }
      for (var i = 0; i < lessons.length; i++) {
        final l = lessons[i];
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _LessonRow(lesson: l, done: done.contains(l.id), current: l.id == next?.id, big: g.isKid)
              .animate(delay: motion(context, Duration(milliseconds: 25 * (i < 12 ? i : 12))))
              .fadeIn(duration: motion(context, 280.ms))
              .slideX(begin: .05),
        ));
      }
      out.add(const SizedBox(height: 8));
    }
    return out;
  }
}

class _LessonRow extends StatelessWidget {
  final Lesson lesson;
  final bool done;
  final bool current;
  final bool big;
  const _LessonRow({required this.lesson, required this.done, required this.current, required this.big});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final badge = Hero(
      tag: 'lesson-${lesson.id}',
      child: AnimatedContainer(
        duration: motion(context, const Duration(milliseconds: 300)),
        width: big ? 48 : 42,
        height: big ? 48 : 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: done ? AppColors.leaf : (current ? scheme.primary : scheme.surfaceContainerHighest),
          borderRadius: BorderRadius.circular(14),
        ),
        child: done
            ? const Icon(Icons.check_rounded, color: Colors.white)
            : Text(lesson.num == 0 ? '★' : '${lesson.num}',
                style: TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 16, color: current ? Colors.white : scheme.onSurface)),
      ),
    );
    Widget row = Bouncy(
      onTap: () => pushPage(context, LessonScreen(lessonId: lesson.id)),
      child: Container(
        constraints: BoxConstraints(minHeight: big ? 68 : 60),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color:
              current ? scheme.primaryContainer.withValues(alpha: .7) : (dark ? const Color(0xFF221D30) : Colors.white),
          borderRadius: BorderRadius.circular(AppSpace.radiusSm + 2),
          border: Border.all(
              color: current ? scheme.primary : scheme.outlineVariant.withValues(alpha: .5), width: current ? 2 : 1),
        ),
        child: Row(children: [
          badge,
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(lesson.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: big ? 18 : 16, fontWeight: FontWeight.w700, height: 1.25)),
              if (current)
                Text('Đang học', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.primary))
              else if (lesson.qa.isNotEmpty)
                Text('${lesson.qa.length} câu hỏi', style: Theme.of(context).textTheme.labelSmall)
              else if (lesson.isReview || lesson.scriptureRef.isNotEmpty)
                Text(
                    [if (lesson.isReview) '🎉 Ôn & cử hành', if (lesson.scriptureRef.isNotEmpty) '📖 ${lesson.scriptureRef}']
                        .join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: scheme.primary),
        ]),
      ),
    );
    if (current) row = row.glowPulse(context, color: scheme.primary);
    return Semantics(label: done ? 'Đã học' : (current ? 'Bài đang học' : null), child: row);
  }
}
