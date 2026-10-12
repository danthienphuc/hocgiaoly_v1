// #78 Câu Lời Chúa của tuần: mỗi tuần thuộc một câu (câu in đầu bài của tuần trong thủ bản, nguyên văn).
// Lịch một tuần gợi ý: nghe → chữ mờ dần → chữ cái đầu → điền chỗ trống → đọc cho bố mẹ nghe.
// Cuối năm: "Con đã thuộc N câu Lời Chúa".
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../classroom/teach_parents.dart';
import 'learn_common.dart';
import 'learn_widgets.dart';
import 'memorize_screen.dart';
import 'quick_play.dart';

/// Bài có câu Lời Chúa của tuần: bài đang học, hoặc bài gần nhất sau đó có câu Lời Chúa (có văn bản).
/// Trả về null nếu cấp không có câu Lời Chúa nào (vd. khung bài Hiệp Thông chỉ có ký hiệu).
Lesson? weeklyVerseLesson() {
  final s = AppState.i;
  final cur = nextLesson();
  if (cur != null && cur.hasVerseText) return cur;
  final lv = s.level;
  if (lv == null) return null;
  final idx = cur == null ? 0 : lv.lessons.indexOf(cur);
  for (var k = 0; k < lv.lessons.length; k++) {
    final l = lv.lessons[(idx.clamp(0, lv.lessons.length - 1) + k) % lv.lessons.length];
    if (l.hasVerseText) return l;
  }
  return null;
}

class _DayPlan {
  final String day;
  final String emoji;
  final String task;
  const _DayPlan(this.day, this.emoji, this.task);
}

const _plan = [
  _DayPlan('T2', '🌕', 'Chữ mờ dần lượt 1–2'),
  _DayPlan('T3', '🌓', 'Chữ mờ dần lượt 3'),
  _DayPlan('T4', '🔤', 'Lượt 4 và chữ cái đầu'),
  _DayPlan('T5', '🌑', 'Lượt 5: đọc thuộc lòng'),
  _DayPlan('T6', '✏️', 'Điền chỗ trống'),
  _DayPlan('T7', '👨‍👩‍👧', 'Đọc thuộc cho bố mẹ nghe'),
  _DayPlan('CN', '👂', 'Nghe câu mới ở lớp, đọc to'),
];

class WeeklyVerseScreen extends StatelessWidget {
  final String? lessonId;
  const WeeklyVerseScreen({super.key, this.lessonId});

  void _openTask(BuildContext context, int weekdayIndex, Lesson les) {
    final id = verseId(les);
    final g = AppState.i.group;
    switch (weekdayIndex) {
      case 2:
        pushPage(context, MemorizeScreen(itemId: id, firstLetters: !g.isKid));
      case 4:
        pushPage(context, QuickPlayScreen(lessonId: les.id));
      case 5:
        pushPage(context, TeachParentsScreen(lessonId: les.id));
      default:
        pushPage(context, MemorizeScreen(itemId: id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: AppState.i, builder: (context, _) => _build(context));
  }

  Widget _build(BuildContext context) {
    final g = AppState.i.group;
    final les = lessonId != null ? Content.i.lesson(lessonId!) : weeklyVerseLesson();
    final v = les?.verse;
    if (les == null || v == null || v.text.isEmpty) {
      // Cấp chỉ có ký hiệu Kinh Thánh (khung Hiệp Thông): mời đọc đoạn của bài đang học.
      final ref = (lessonId != null ? Content.i.lesson(lessonId!) : nextLesson())?.scriptureRef ?? '';
      return AppPage(title: 'Câu Lời Chúa của tuần', children: [
        EmptyHint(
          emoji: '📖',
          text: ref.isEmpty
              ? 'Chưa có câu Lời Chúa cho cấp này.'
              : 'Cấp này chưa có văn bản câu Lời Chúa để học thuộc.\nMở Kinh Thánh đọc đoạn $ref cùng ${g.isTeen ? 'gia đình' : 'bố mẹ'} nhé.',
        ),
      ]);
    }
    final id = verseId(les);
    final memorized = AppState.i.progress.memorized.contains(id);
    final today = AppState.i.today.weekday - 1; // 0 = Thứ Hai
    final count = AppState.i.versesMemorized;
    final goal = g.isKid ? 20 : 40;
    final memorizedVerses =
        AppState.i.progress.memorized.where((m) => m.startsWith('verse:')).map(memoCard).whereType<MemoCard>().toList();
    final scheme = Theme.of(context).colorScheme;
    return AppPage(
      title: 'Câu Lời Chúa của tuần',
      bottom: memorized
          ? BigButton('Ôn lại: chữ mờ dần',
              emoji: '🌗', outlined: true, onPressed: () => pushPage(context, MemorizeScreen(itemId: id)))
          : BigButton('Hôm nay: ${_plan[today].task}',
              emoji: _plan[today].emoji, onPressed: () => _openTask(context, today, les)),
      children: [
        Hero(
          tag: 'weekly-verse',
          child: Material(
            type: MaterialType.transparency,
            child: ScriptureCard.verse(v,
                label: 'Câu Lời Chúa của tuần · ${les.label}',
                footer: memorized
                    ? const Text('🌻 Đã thuộc', style: TextStyle(fontWeight: FontWeight.w700))
                        .animate()
                        .scale(curve: Curves.elasticOut, duration: motion(context, 600.ms))
                    : null),
          ),
        ),
        const SizedBox(height: 14),
        GuideSays(g.isTeen
            ? 'Mỗi tuần một câu. Lặp lại ngắn mỗi ngày hiệu quả hơn học dồn một lần.'
            : 'Mỗi ngày một chút thôi, đến cuối tuần ${g.you} sẽ thuộc câu Lời Chúa này!'),
        SectionTitle('Lịch trong tuần', emoji: '🗓️'),
        SizedBox(
          height: 132,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < 7; i++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Bouncy(
                  onTap: () => _openTask(context, i, les),
                  child: () {
                    final isToday = i == today;
                    final past = i < today;
                    final box = AnimatedContainer(
                      duration: motion(context, const Duration(milliseconds: 300)),
                      width: 88,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isToday
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHighest.withValues(alpha: past ? .35 : .6),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isToday ? scheme.primary : Colors.transparent, width: 2),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(_plan[i].day, style: Theme.of(context).textTheme.labelLarge),
                        Text(_plan[i].emoji, style: const TextStyle(fontSize: 22)),
                        Text(_plan[i].task,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall),
                      ]),
                    );
                    return isToday ? box.glowPulse(context) : box;
                  }(),
                ),
              ),
          ]),
        ),
        SectionTitle('Cách học', emoji: '🧠'),
        TileGrid(tiles: [
          SquareTile(
            emoji: '🌗',
            title: 'Chữ mờ dần',
            subtitle: '5 lượt',
            color: const Color(0xFF7A5CFA),
            onTap: () => pushPage(context, MemorizeScreen(itemId: id)),
          ),
          if (!g.isKid)
            SquareTile(
              emoji: '🔤',
              title: 'Chữ cái đầu',
              subtitle: 'Nhớ lại cả câu',
              color: const Color(0xFF3E8ED0),
              onTap: () => pushPage(context, MemorizeScreen(itemId: id, firstLetters: true)),
            ),
          SquareTile(
            emoji: '✏️',
            title: g.isKid ? 'Đố vui' : 'Điền chỗ trống',
            subtitle: g.isKid ? 'Không tính giờ' : 'Chơi nhanh',
            color: const Color(0xFFF2A65A),
            onTap: () => pushPage(context, QuickPlayScreen(lessonId: les.id)),
          ),
          SquareTile(
            emoji: '🎙️',
            title: 'Ghi âm',
            subtitle: 'Đọc thuộc, nghe lại',
            color: const Color(0xFF59B36B),
            onTap: () => pushPage(context, MemorizeScreen(itemId: id)),
          ),
        ]),
        SectionTitle(g.isTeen ? 'Những câu bạn đã thuộc' : 'Sổ Lời Chúa của con', emoji: '📚'),
        Row(children: [
          ProgressRing(
            value: count / goal,
            size: 72,
            color: AppColors.gold,
            center: Text('$count', style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              count == 0
                  ? (g.isTeen ? 'Chưa có câu nào. Bắt đầu với câu của tuần này.' : 'Câu đầu tiên đang chờ ${g.you} đó!')
                  : '${g.youCap} đã thuộc $count câu Lời Chúa. Mục tiêu cả năm: $goal câu.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ]),
        const SizedBox(height: 10),
        ...staggered([
          for (final c in memorizedVerses)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TapCard(
                emoji: '🌻',
                compact: true,
                title: c.ref,
                subtitle: shorten(c.answer, 90),
                onTap: () => pushPage(context, MemorizeScreen(itemId: c.id)),
              ),
            ),
        ]),
        if (!memorized) ...[
          const SizedBox(height: 8),
          BigButton(g.isKid ? 'Bố mẹ xác nhận: con đã thuộc' : '${g.youCap} đã thuộc câu này',
              emoji: '🌻', outlined: true, onPressed: () {
            AppState.i.markMemorized(id);
            AppState.i.reviewCard(id, true);
          }),
        ],
      ],
    );
  }
}
