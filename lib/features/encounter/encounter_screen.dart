import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../core/models.dart';
import '../../core/speech.dart';
import '../../ui/anim/effects.dart';
import '../../ui/anim/garden.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../home/daily_picks.dart';

/// "Phút Gặp Chúa" (#80) — các bước cố định, nội dung & độ dài theo ngày và theo hồ sơ.
/// 🐑 2–3 phút làm cùng bố mẹ · 🕊️ 3–5 phút tự làm · 🔥 5–10 phút Lectio Divina (#64) + Examen.
class EncounterScreen extends StatefulWidget {
  final bool morning;
  const EncounterScreen({super.key, required this.morning});
  @override
  State<EncounterScreen> createState() => _EncounterScreenState();
}

enum _Step { arrive, word, ponder, talk, review, mission, examen, offering, finish }

class _EncounterScreenState extends State<EncounterScreen> {
  late final List<_Step> _steps;
  int _i = 0;
  bool _canContinue = true;
  final DateTime _start = DateTime.now();
  final Set<String> _talked = {};
  String? _lectioWord;
  int _waterTick = 0;
  bool _saved = false;

  AgeGroup get g => AppState.i.group;

  @override
  void initState() {
    super.initState();
    final m = widget.morning;
    _steps = switch (g) {
      AgeGroup.chienCon => [
          _Step.arrive,
          _Step.word,
          _Step.talk,
          if (m) _Step.mission else ...[_Step.review, _Step.examen],
          _Step.finish,
        ],
      AgeGroup.chungNhan => [
          _Step.arrive,
          _Step.word,
          _Step.ponder,
          _Step.talk,
          _Step.review,
          if (m) _Step.mission else _Step.examen,
          _Step.finish,
        ],
      AgeGroup.monDe => [
          _Step.arrive,
          _Step.word,
          _Step.ponder,
          _Step.talk,
          if (m) ...[_Step.offering, _Step.mission] else ...[_Step.review, _Step.examen],
          _Step.finish,
        ],
    };
    _canContinue = _steps.first != _Step.arrive;
  }

  @override
  void dispose() {
    Speech.i.stop();
    super.dispose();
  }

  void _next() {
    Speech.i.stop();
    HapticFeedback.selectionClick();
    if (_i + 1 >= _steps.length) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _i++;
      _canContinue = _steps[_i] != _Step.arrive;
    });
    if (_steps[_i] == _Step.finish) _complete();
  }

  void _complete() {
    if (_saved) return;
    _saved = true;
    final minutes = DateTime.now().difference(_start).inMinutes.clamp(1, 30);
    // Hoạt cảnh tưới nước chạy trước, rồi mới ghi nhận (pháo giấy).
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() => _waterTick++);
      Future.delayed(const Duration(milliseconds: 1600), () {
        AppState.i.completeEncounter(morning: widget.morning, minutes: minutes);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final day = Liturgy.of(AppState.i.today);
    final dark = g == AgeGroup.monDe || !widget.morning;
    final step = _steps[_i];
    final accent = widget.morning ? g.seed : const Color(0xFF8E7CFF);
    final page = Theme(
      data: dark ? AppTheme.build(group: g, lit: day.color, brightness: Brightness.dark) : Theme.of(context),
      child: Scaffold(
        backgroundColor: dark ? const Color(0xFF15121F) : AppColors.paper,
        body: FloatingBackground(
          color: dark ? const Color(0xFF8E7CFF) : day.color.color,
          stars: dark,
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                    child: Row(children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.close_rounded, color: dark ? Colors.white : AppColors.ink),
                        tooltip: 'Đóng',
                      ),
                      Expanded(
                        child: ClipRRect(
                          key: const ValueKey('progress'),
                          borderRadius: BorderRadius.circular(8),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: (_i + 1) / _steps.length),
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, __) => LinearProgressIndicator(
                              value: v,
                              minHeight: 8,
                              color: accent,
                              backgroundColor: accent.withValues(alpha: .18),
                            ),
                          ),
                        ),
                      ),
                      if (step == _Step.arrive)
                        TextButton(
                          onPressed: _next,
                          child: Text('Bỏ qua', style: TextStyle(color: dark ? Colors.white70 : AppColors.inkSoft)),
                        ),
                    ]),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 450),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(begin: const Offset(.08, 0), end: Offset.zero).animate(a),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(key: ValueKey(_i), child: _buildStep(context, step, dark, accent)),
                    ),
                  ),
                  if (step != _Step.arrive)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 8, AppSpace.gutter, 16),
                      child: BigButton(
                        step == _Step.finish ? 'Amen 🙏' : 'Tiếp tục',
                        color: accent,
                        onPressed: _canContinue ? _next : null,
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
    return page;
  }

  Widget _buildStep(BuildContext context, _Step step, bool dark, Color accent) {
    final t = Theme.of(context).textTheme;
    final ink = dark ? Colors.white : AppColors.ink;
    TextStyle? h(TextStyle? s) => s?.copyWith(color: ink);
    Widget scroll(List<Widget> children) => ListView(
          padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 16, AppSpace.gutter, 16),
          children: children,
        );

    switch (step) {
      case _Step.arrive:
        final sign = Content.i.prayer('dau_thanh_gia');
        return scroll([
          if (g.showMascot) AngelSays(g == AgeGroup.chienCon
              ? 'Mình cùng làm dấu thánh giá, rồi thở thật chậm nhé. Bố mẹ ngồi cạnh con nha!'
              : 'Hãy tìm một chỗ yên tĩnh. Làm dấu thánh giá và thở thật chậm.'),
          if (!g.showMascot)
            Text('Dừng lại một chút.', style: h(t.headlineSmall)).animate().fadeIn(duration: 800.ms),
          const SizedBox(height: 18),
          Center(
            child: BreathingCircle(
              cycles: g == AgeGroup.chienCon ? 2 : 3,
              color: accent,
              size: 230,
              onDone: () {
                if (mounted) _next();
              },
            ),
          ),
          const SizedBox(height: 18),
          Text('${g.youCap} đang ở trước mặt Chúa.', textAlign: TextAlign.center, style: h(t.titleLarge))
              .animate(delay: 600.ms)
              .fadeIn(duration: 900.ms),
          if (sign != null) ...[
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(child: Text('✝️ ${sign.text}', textAlign: TextAlign.center, style: t.bodyLarge?.copyWith(color: ink))),
              const SizedBox(width: 8),
              SpeakButton(sign.text, size: 40),
            ]),
          ],
        ]);

      case _Step.word:
        final v = DailyPicks.verseOfDay();
        return scroll([
          Text(g == AgeGroup.monDe ? 'Đọc chậm — hai lần' : 'Lời Chúa hôm nay', style: h(t.headlineSmall)),
          const SizedBox(height: 6),
          Text(
              g == AgeGroup.monDe
                  ? 'Đọc chậm rãi. Lần thứ hai, chạm vào một từ chạm đến bạn.'
                  : (g == AgeGroup.chienCon ? 'Bố mẹ đọc cho con nghe, hoặc chạm nút loa.' : 'Đọc chậm, lắng nghe Chúa nói.'),
              style: t.bodyMedium?.copyWith(color: ink.withValues(alpha: .8))),
          const SizedBox(height: 14),
          if (v != null) ...[
            if (g == AgeGroup.monDe)
              _LectioVerse(
                verse: v.$1,
                selected: _lectioWord,
                onWord: (w) => setState(() => _lectioWord = w),
              )
            else
              ScriptureCard.verse(v.$1, label: 'Trích bài: ${v.$2.title}'),
            if (_lectioWord != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('Bạn đã chọn: “$_lectioWord”', style: t.titleMedium?.copyWith(color: accent)),
              ).animate().fadeIn().slideY(begin: .3),
          ] else
            const EmptyHint(emoji: '📖', text: 'Chưa có câu Lời Chúa.'),
        ]);

      case _Step.ponder:
        return scroll([
          Text(g == AgeGroup.monDe ? 'Suy' : 'Nghĩ một chút', style: h(t.headlineSmall)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(AppSpace.radius),
            ),
            child: Row(children: [
              const Text('💭', style: TextStyle(fontSize: 40))
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .moveY(begin: 0, end: -6, duration: 1500.ms),
              const SizedBox(width: 14),
              Expanded(child: Text(DailyPicks.thinkQuestion(), style: t.titleLarge?.copyWith(color: ink))),
            ]),
          ).animate().fadeIn().scale(begin: const Offset(.95, .95)),
          const SizedBox(height: 14),
          Text(
            g == AgeGroup.monDe
                ? 'Không cần trả lời ngay. Hãy để câu hỏi ở lại với bạn vài giây.'
                : 'Con có thể nói câu trả lời với bố mẹ, hoặc thầm thì với Chúa.',
            style: t.bodyMedium?.copyWith(color: ink.withValues(alpha: .8)),
          ),
        ]);

      case _Step.talk:
        return scroll([
          Text(g == AgeGroup.monDe ? 'Thưa chuyện với Chúa' : 'Con thưa chuyện với Chúa', style: h(t.headlineSmall)),
          const SizedBox(height: 6),
          Text('Chạm vào từng ô và nói với Chúa bằng lời của ${g.you}.',
              style: t.bodyMedium?.copyWith(color: ink.withValues(alpha: .8))),
          const SizedBox(height: 14),
          for (final (i, item) in const [
            ('thanks', '🙏', 'Cảm ơn', 'Con cảm ơn Chúa vì…'),
            ('sorry', '💗', 'Xin lỗi', 'Lạy Chúa, con xin lỗi vì… Xin Chúa giúp con sửa đổi.'),
            ('help', '🤲', 'Xin giúp', 'Xin Chúa giúp con / giúp người con thương…'),
          ].indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TalkCard(
                emoji: item.$2,
                title: item.$3,
                prompt: item.$4,
                done: _talked.contains(item.$1),
                color: [AppColors.gold, AppColors.rose, AppColors.sky][i],
                onTap: () async {
                  setState(() => _talked.add(item.$1));
                  if (item.$1 == 'thanks') {
                    final txt = await askText(context,
                        title: DailyPicks.gratitudePrompt(), hint: 'Viết một điều (không bắt buộc)', action: 'Bỏ vào lọ biết ơn');
                    if (txt != null) AppState.i.addJournal('gratitude', txt, emoji: '🙏');
                  } else if (item.$1 == 'help') {
                    final txt = await askText(context,
                        title: '${g.youCap} muốn cầu nguyện cho ai?', hint: 'vd. Bà nội đang ốm (không bắt buộc)', action: 'Thêm vào ý cầu nguyện');
                    if (txt != null) AppState.i.addIntention(txt);
                  }
                },
              ).animate(delay: (120 * i).ms).fadeIn().slideX(begin: .15),
            ),
          if (_lectioWord != null && g == AgeGroup.monDe)
            Text('Gợi ý: nói với Chúa vì sao từ “$_lectioWord” chạm đến bạn.',
                style: t.bodyMedium?.copyWith(color: ink.withValues(alpha: .8))),
        ]);

      case _Step.review:
        final cards = DailyPicks.reviewCards(limit: 3);
        if (cards.isEmpty) {
          final prayer = Content.i.prayer(Prayer.foundational[AppState.i.today.day % Prayer.foundational.length]);
          return scroll([
            Text('Cùng đọc một kinh', style: h(t.headlineSmall)),
            const SizedBox(height: 12),
            if (prayer != null) _PrayerCard(prayer: prayer),
          ]);
        }
        return _InlineReview(cardIds: cards, dark: dark);

      case _Step.mission:
        final m = DailyPicks.missionOfDay();
        final lesson = AppState.i.currentLesson;
        return scroll([
          Text(g == AgeGroup.monDe ? 'Sống' : 'Việc lành hôm nay', style: h(t.headlineSmall)),
          const SizedBox(height: 14),
          if (m != null)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.rose.withValues(alpha: .25), AppColors.gold.withValues(alpha: .2)]),
                borderRadius: BorderRadius.circular(AppSpace.radius),
              ),
              child: Column(children: [
                Text(m.emoji, style: const TextStyle(fontSize: 56))
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scaleXY(begin: 1, end: 1.12, duration: 900.ms),
                const SizedBox(height: 10),
                Text(m.text, textAlign: TextAlign.center, style: t.titleLarge?.copyWith(color: ink)),
                const SizedBox(height: 8),
                Text('Làm xong thì vào "Hôm nay" chạm ✓ để hoa nở trong vườn nhé.',
                    textAlign: TextAlign.center, style: t.bodyMedium?.copyWith(color: ink.withValues(alpha: .8))),
              ]),
            ).animate().fadeIn().scale(begin: const Offset(.9, .9), curve: Curves.easeOutBack),
          if (lesson?.practice != null) ...[
            const SizedBox(height: 14),
            TapCard(emoji: '🎒', title: 'Quyết tâm của bài đang học', subtitle: lesson!.practice, color: g.seed),
          ],
        ]);

      case _Step.offering:
        final offering = DailyPicks.morningOffering();
        final official = Content.i.prayer('kinh_dang_minh_khi_thuc_day');
        return scroll([
          Text('Dâng ngày', style: h(t.headlineSmall)),
          const SizedBox(height: 14),
          _QuoteBox(text: offering, color: accent, dark: dark),
          if (official != null) ...[
            const SizedBox(height: 14),
            _PrayerCard(prayer: official),
          ],
        ]);

      case _Step.examen:
        final steps = DailyPicks.examen();
        final evening = Content.i.prayer('kinh_pho_dang');
        return scroll([
          Text(g == AgeGroup.monDe ? 'Xét mình (Examen)' : 'Nhìn lại một ngày', style: h(t.headlineSmall)),
          const SizedBox(height: 6),
          Text('Chúa luôn yêu thương và sẵn sàng tha thứ. Không cần viết ra — chỉ cần thật lòng.',
              style: t.bodyMedium?.copyWith(color: ink.withValues(alpha: .8))),
          const SizedBox(height: 12),
          for (final (i, s) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: dark ? Colors.white.withValues(alpha: .07) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.emoji, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${i + 1}. ${s.title}', style: t.titleMedium?.copyWith(color: ink)),
                      const SizedBox(height: 2),
                      Text(s.prompt, style: t.bodyMedium?.copyWith(color: ink.withValues(alpha: .85))),
                    ]),
                  ),
                ]),
              ).animate(delay: (150 * i).ms).fadeIn(duration: 500.ms).slideY(begin: .2),
            ),
          if (evening != null) ...[const SizedBox(height: 8), _PrayerCard(prayer: evening)],
          if (g != AgeGroup.chienCon) ...[
            const SizedBox(height: 8),
            Text('Nhật ký xét mình chỉ lưu trong máy${g == AgeGroup.monDe ? ', không ai khác đọc được' : ''}.',
                style: t.bodySmall?.copyWith(color: ink.withValues(alpha: .7))),
          ],
        ]);

      case _Step.finish:
        final s = AppState.i;
        return scroll([
          Text(DailyPicks.encouragement(), textAlign: TextAlign.center, style: h(t.headlineSmall))
              .animate()
              .fadeIn(duration: 600.ms)
              .slideY(begin: .2),
          const SizedBox(height: 14),
          if (g != AgeGroup.monDe)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpace.radius),
              child: SizedBox(
                height: 230,
                child: VineGarden(
                  state: s.garden,
                  waterTick: _waterTick,
                  night: !widget.morning,
                  reduceMotion: MediaQuery.of(context).disableAnimations,
                ),
              ),
            ).animate().fadeIn(duration: 500.ms).scale(begin: const Offset(.92, .92))
          else
            SizedBox(height: 160, child: AnimatedAsset('dove', fallback: const Text('🕊️', style: TextStyle(fontSize: 90), textAlign: TextAlign.center))),
          const SizedBox(height: 16),
          _QuoteBox(text: DailyPicks.blessing(), color: accent, dark: dark),
          const SizedBox(height: 10),
          Text(widget.morning ? 'Chúc ${g.you} một ngày bình an!' : 'Chúc ${g.you} ngủ ngon trong vòng tay Chúa.',
              textAlign: TextAlign.center, style: t.titleMedium?.copyWith(color: ink)),
        ]);
    }
  }
}

class _TalkCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String prompt;
  final bool done;
  final Color color;
  final VoidCallback onTap;
  const _TalkCard({required this.emoji, required this.title, required this.prompt, required this.done, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Bouncy(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: done ? color.withValues(alpha: .3) : (dark ? Colors.white.withValues(alpha: .07) : Colors.white),
          borderRadius: BorderRadius.circular(AppSpace.radius),
          border: Border.all(color: color.withValues(alpha: done ? .9 : .35), width: done ? 2.5 : 1.5),
        ),
        child: Row(children: [
          AnimatedScale(
            scale: done ? 1.2 : 1,
            duration: const Duration(milliseconds: 400),
            curve: Curves.elasticOut,
            child: Text(emoji, style: const TextStyle(fontSize: 36)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t.titleMedium?.copyWith(color: dark ? Colors.white : AppColors.ink)),
              Text(prompt, style: t.bodyMedium?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft)),
            ]),
          ),
          if (done) Icon(Icons.favorite_rounded, color: color).animate().scale(curve: Curves.elasticOut, duration: 600.ms),
        ]),
      ),
    );
  }
}

/// Lectio Divina 🔥: chạm vào một từ trong câu Lời Chúa để dừng lại với nó.
class _LectioVerse extends StatelessWidget {
  final Verse verse;
  final String? selected;
  final ValueChanged<String> onWord;
  const _LectioVerse({required this.verse, required this.selected, required this.onWord});

  @override
  Widget build(BuildContext context) {
    final words = verse.text.split(RegExp(r'\s+'));
    final accent = Theme.of(context).colorScheme.tertiary;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(color: accent.withValues(alpha: .4)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 2, runSpacing: 6, children: [
          for (final (i, w) in words.indexed)
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onWord(w.replaceAll(RegExp(r'[“”",.;:!?]'), ''));
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                decoration: BoxDecoration(
                  color: selected != null && w.contains(selected!) && selected!.isNotEmpty ? accent.withValues(alpha: .35) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(w, style: const TextStyle(fontFamily: scriptureFont, fontSize: 21, height: 1.35, color: Colors.white)),
              ),
            ).animate(delay: (25 * i).ms).fadeIn(duration: 400.ms),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text(verse.ref, style: TextStyle(color: accent, fontWeight: FontWeight.w800))),
          SpeakButton('${verse.text}. ${verse.ref}', size: 40),
        ]),
      ]),
    );
  }
}

class _QuoteBox extends StatelessWidget {
  final String text;
  final Color color;
  final bool dark;
  const _QuoteBox({required this.text, required this.color, required this.dark});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color.withValues(alpha: dark ? .2 : .12),
          borderRadius: BorderRadius.circular(AppSpace.radius),
        ),
        child: Row(children: [
          Expanded(
            child: Text(text,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: dark ? Colors.white : AppColors.ink, height: 1.4)),
          ),
          const SizedBox(width: 8),
          SpeakButton(text, size: 40),
        ]),
      ).animate().fadeIn(duration: 600.ms);
}

class _PrayerCard extends StatelessWidget {
  final Prayer prayer;
  const _PrayerCard({required this.prayer});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: .07) : Colors.white,
        borderRadius: BorderRadius.circular(AppSpace.radius),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(prayer.title, style: t.titleMedium?.copyWith(color: dark ? Colors.white : AppColors.ink))),
          SpeakButton(prayer.text, size: 40),
        ]),
        const SizedBox(height: 8),
        Text(prayer.text, style: t.bodyLarge?.copyWith(color: dark ? Colors.white.withValues(alpha: .9) : AppColors.ink)),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => AppState.i.logPrayer(prayer.id),
            icon: const Icon(Icons.check_rounded),
            label: Text(AppState.i.group == AgeGroup.monDe ? 'Mình đã đọc kinh này' : 'Con đã đọc kinh này'),
          ),
        ),
      ]),
    );
  }
}

/// Ôn 3 thẻ ngay trong Phút Gặp Chúa / trước giờ ngủ (#77) — lật thẻ, tự chấm.
class _InlineReview extends StatefulWidget {
  final List<String> cardIds;
  final bool dark;
  const _InlineReview({required this.cardIds, required this.dark});
  @override
  State<_InlineReview> createState() => _InlineReviewState();
}

class _InlineReviewState extends State<_InlineReview> {
  int _k = 0;
  bool _flipped = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ink = widget.dark ? Colors.white : AppColors.ink;
    if (_k >= widget.cardIds.length) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('🌻', style: TextStyle(fontSize: 72)).animate().scale(curve: Curves.elasticOut, duration: 800.ms),
          const SizedBox(height: 10),
          Text('Ôn xong rồi!', style: t.headlineSmall?.copyWith(color: ink)),
        ]),
      );
    }
    final qa = Content.i.qa(widget.cardIds[_k]);
    if (qa == null) return const SizedBox();
    final box = AppState.i.boxOf(qa.id);
    Widget face(String label, String text, Color c) => Container(
          constraints: const BoxConstraints(minHeight: 220),
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: widget.dark ? Color.lerp(const Color(0xFF221D30), c, .25) : Color.lerp(Colors.white, c, .12),
            borderRadius: BorderRadius.circular(AppSpace.radius),
            border: Border.all(color: c.withValues(alpha: .5), width: 2),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(label, style: t.labelLarge?.copyWith(color: c)),
              const Spacer(),
              SpeakButton(text, size: 40),
            ]),
            const SizedBox(height: 10),
            Text(text, style: t.titleMedium?.copyWith(color: ink, height: 1.4)),
          ]),
        );
    return ListView(padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 16, AppSpace.gutter, 16), children: [
      Row(children: [
        Text('Ôn ${_k + 1}/${widget.cardIds.length}', style: t.headlineSmall?.copyWith(color: ink)),
        const Spacer(),
        Text('Ngăn ${box == 0 ? 1 : box}/5', style: t.labelLarge?.copyWith(color: ink.withValues(alpha: .7))),
      ]),
      const SizedBox(height: 12),
      FlipCard(
        flipped: _flipped,
        onTap: () => setState(() => _flipped = !_flipped),
        front: face('Hỏi', qa.q, AppColors.sky),
        back: face('Thưa', qa.a, AppColors.leaf),
      ),
      const SizedBox(height: 10),
      Text(_flipped ? 'Con có nhớ đúng không?' : 'Chạm thẻ để lật xem đáp án',
          textAlign: TextAlign.center, style: t.bodyMedium?.copyWith(color: ink.withValues(alpha: .8))),
      const SizedBox(height: 12),
      if (_flipped)
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => _grade(qa.id, false),
              child: const Text('Chưa nhớ'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () => _grade(qa.id, true),
              child: const Text('Nhớ rồi!'),
            ),
          ),
        ]).animate().fadeIn().slideY(begin: .3),
    ]);
  }

  void _grade(String id, bool ok) {
    AppState.i.reviewCard(id, ok);
    setState(() {
      _k++;
      _flipped = false;
    });
  }
}
