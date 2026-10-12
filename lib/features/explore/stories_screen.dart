import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/speech.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'common/explore_common.dart';
import 'common/story_scene.dart';

const storiesReadKey = 'storiesRead';

/// #57 Danh sách truyện Kinh Thánh có tranh.
class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key});
  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  @override
  Widget build(BuildContext context) {
    final stories = Content.i.explore.stories;
    final read = extraIds(storiesReadKey);
    final g = AppState.i.group;
    final color = Theme.of(context).colorScheme.primary;
    return AppPage(
      title: 'Truyện Kinh Thánh',
      children: [
        FeatureBanner(
          emoji: '📖',
          title: byGroup('Nghe kể chuyện Chúa', 'Truyện Kinh Thánh có tranh', 'Truyện Kinh Thánh'),
          subtitle: byGroup('Lật từng trang, bấm 🔊 để nghe kể nhé!', 'Lật trang, nghe đọc và trả lời câu hỏi cuối truyện.',
              'Đọc lại những trang Kinh Thánh quen thuộc.'),
          color: color,
        ),
        if (g.showMascot && stories.isNotEmpty) ...[
          const SizedBox(height: 12),
          AngelSays(byGroup('Con chọn một truyện, mình cùng nghe nhé!', 'Chọn một truyện để đọc nào!', '')),
        ],
        const SizedBox(height: 8),
        if (stories.isEmpty)
          const ComingSoon(emoji: '📚')
        else
          ...staggered([
            for (final s in stories)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _StoryCard(
                  story: s,
                  read: read.contains(s.id),
                  onTap: () async {
                    await pushPage(context, StoryReaderScreen(story: s));
                    if (mounted) setState(() {});
                  },
                ),
              ),
          ]),
      ],
    );
  }
}

class _StoryCard extends StatelessWidget {
  final BibleStory story;
  final bool read;
  final VoidCallback onTap;
  const _StoryCard({required this.story, required this.read, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = colorFor(story.id);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Bouncy(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 96),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          color: dark ? Color.lerp(const Color(0xFF221D30), c, .15) : Color.lerp(Colors.white, c, .08),
          border: Border.all(color: c.withValues(alpha: .25)),
        ),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: 76,
              height: 76,
              child: Hero(
                tag: 'story-${story.id}',
                child: StoryScene(emoji: story.emoji, seed: story.id.hashCode, emojiScale: 1.2),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(story.title, style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (story.ref.isNotEmpty)
                  Text('📖 ${story.ref}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft)),
                Text('· ${story.pages.length} trang',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft)),
              ]),
            ]),
          ),
          if (read)
            const Padding(padding: EdgeInsets.only(left: 6), child: Text('✅', style: TextStyle(fontSize: 22)))
          else
            Icon(Icons.chevron_right_rounded, color: c),
        ]),
      ),
    );
  }
}

/// Đọc một truyện: bìa → các trang lật (PageView parallax, đọc to) → câu hỏi → kết.
class StoryReaderScreen extends StatefulWidget {
  final BibleStory story;
  const StoryReaderScreen({super.key, required this.story});
  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen> {
  final PageController _pc = PageController();
  int _index = 0;
  late bool _autoRead = AppState.i.group.readAloudEverywhere;

  BibleStory get s => widget.story;
  bool get _hasQuestion => s.question.trim().isNotEmpty;

  /// 0 = bìa, 1..n = trang truyện, n+1 = câu hỏi (nếu có), cuối = kết.
  int get _count => 1 + s.pages.length + (_hasQuestion ? 1 : 0) + 1;

  @override
  void dispose() {
    Speech.i.stop();
    _pc.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i < 0 || i >= _count) return;
    HapticFeedback.selectionClick();
    if (motionOff(context)) {
      _pc.jumpToPage(i);
    } else {
      _pc.animateToPage(i, duration: const Duration(milliseconds: 480), curve: Curves.easeOutCubic);
    }
  }

  void _onPage(int i) {
    setState(() => _index = i);
    Speech.i.stop();
    if (_autoRead) {
      final text = _speechFor(i);
      if (text != null) Speech.i.speak(text);
    }
  }

  String? _speechFor(int i) {
    if (i == 0) return '${s.title}.';
    if (i <= s.pages.length) return s.pages[i - 1].text;
    if (_hasQuestion && i == s.pages.length + 1) return s.question;
    return null;
  }

  void _finish() {
    final first = extraAddId(storiesReadKey, s.id);
    if (first) {
      AppState.i.celebrate('📖', byGroup('Con đã nghe xong truyện!', 'Đọc xong một truyện!', 'Đã đọc xong'), s.title);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
            child: Row(children: [
              IconButton(
                tooltip: 'Đóng',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(s.title, style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  StepDots(count: _count, index: _index, color: scheme.primary),
                ]),
              ),
              Tooltip(
                message: _autoRead ? 'Tắt tự đọc' : 'Bật tự đọc',
                child: IconButton(
                  icon: Icon(_autoRead ? Icons.record_voice_over_rounded : Icons.voice_over_off_rounded),
                  color: _autoRead ? scheme.primary : null,
                  onPressed: () {
                    setState(() => _autoRead = !_autoRead);
                    if (!_autoRead) Speech.i.stop();
                  },
                ),
              ),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pc,
              itemCount: _count,
              onPageChanged: _onPage,
              itemBuilder: (context, i) => AnimatedBuilder(
                animation: _pc,
                builder: (context, _) {
                  final page =
                      _pc.hasClients && _pc.position.haveDimensions ? (_pc.page ?? _index.toDouble()) : _index.toDouble();
                  final delta = (i - page).clamp(-1.0, 1.0);
                  return _pageFor(i, delta);
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Row(children: [
              SizedBox(
                width: 64,
                height: AppSpace.button,
                child: OutlinedButton(
                  onPressed: _index == 0 ? null : () => _go(_index - 1),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(56, 56)),
                  child: const Icon(Icons.arrow_back_rounded),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _index == _count - 1
                    ? BigButton(byGroup('Xong rồi!', 'Hoàn thành', 'Hoàn thành'), emoji: '🌟', onPressed: _finish)
                    : BigButton(_index == 0 ? 'Bắt đầu' : 'Trang sau',
                        emoji: _index == 0 ? '📖' : '👉', onPressed: () => _go(_index + 1)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _pageFor(int i, double delta) {
    if (i == 0) return _cover(delta);
    if (i <= s.pages.length) return _storyPage(i - 1, delta);
    if (_hasQuestion && i == s.pages.length + 1) return _questionPage(delta);
    return _endPage(delta);
  }

  Widget _sceneBox({required String emoji, required int seed, required double delta, Object? hero, double scale = 1}) {
    Widget scene = StoryScene(emoji: emoji, seed: seed, parallax: delta, emojiScale: scale);
    if (hero != null) scene = Hero(tag: hero, child: scene);
    return ClipRRect(borderRadius: BorderRadius.circular(28), child: scene);
  }

  Widget _cover(double delta) {
    final g = AppState.i.group;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(children: [
        Expanded(
          flex: 11,
          child: _sceneBox(emoji: s.emoji, seed: s.id.hashCode, delta: delta, hero: 'story-${s.id}', scale: 1.15),
        ),
        const SizedBox(height: 14),
        Flexible(
          flex: 7,
          child: SingleChildScrollView(
            child: Column(children: [
              Text(s.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall)
                  .animate()
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: .2),
              if (s.ref.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.tertiary.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Text('📖 Kinh Thánh: ${s.ref}', style: Theme.of(context).textTheme.labelLarge),
                ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
              ],
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SpeakButton('${s.title}.', size: 52),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(g == AgeGroup.chienCon ? 'Bấm loa để nghe kể nhé!' : 'Vuốt sang để lật trang',
                      style: Theme.of(context).textTheme.bodyLarge),
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _storyPage(int k, double delta) {
    final page = s.pages[k];
    final g = AppState.i.group;
    final size = switch (g) { AgeGroup.chienCon => 23.0, AgeGroup.chungNhan => 20.0, AgeGroup.monDe => 18.0 };
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(children: [
        Expanded(
            flex: 11,
            child: _sceneBox(emoji: page.emoji.isEmpty ? s.emoji : page.emoji, seed: s.id.hashCode + k + 1, delta: delta)),
        const SizedBox(height: 12),
        Flexible(
          flex: 8,
          child: Opacity(
            opacity: (1 - delta.abs() * .8).clamp(0.0, 1.0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF221D30) : AppColors.cream,
                borderRadius: BorderRadius.circular(AppSpace.radius),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: ValueListenableBuilder<String?>(
                      valueListenable: Speech.i.speaking,
                      builder: (context, current, _) {
                        Widget t = Text(page.text, style: TextStyle(fontSize: size, height: 1.45, fontWeight: FontWeight.w600));
                        if (current == page.text && !motionOff(context)) {
                          t = t
                              .animate(onPlay: (c) => c.repeat())
                              .shimmer(duration: 1800.ms, color: Theme.of(context).colorScheme.primary.withValues(alpha: .5));
                        }
                        return t;
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(children: [
                  SpeakButton(page.text, size: 48),
                  const SizedBox(height: 6),
                  Text('${k + 1}/${s.pages.length}', style: Theme.of(context).textTheme.labelSmall),
                ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _questionPage(double delta) {
    final g = AppState.i.group;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SingleChildScrollView(
        child: Column(children: [
          SizedBox(height: 150, child: _sceneBox(emoji: '🤔💭', seed: 99, delta: delta)),
          const SizedBox(height: 16),
          if (g.showMascot)
            AngelSays(byGroup('Con nghĩ sao? Kể cho bố mẹ nghe nhé!', 'Con nghĩ sao? Hãy trả lời thật lòng nhé.', '')),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppSpace.radius),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('💬', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 10),
              Expanded(child: Text(s.question, style: Theme.of(context).textTheme.titleLarge)),
              SpeakButton(s.question),
            ]),
          ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(.92, .92), curve: Curves.easeOutBack),
          if (s.ref.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Đọc trong Kinh Thánh: ${s.ref}', style: Theme.of(context).textTheme.labelLarge),
          ],
        ]),
      ),
    );
  }

  Widget _endPage(double delta) {
    final g = AppState.i.group;
    final text = byGroup('Hôm nay đủ rồi, con ra chơi nhé!', 'Cảm ơn con đã đọc truyện. Hãy kể lại cho cả nhà nghe nhé!',
        'Hãy dành một phút lặng thinh với đoạn Lời Chúa này.');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SingleChildScrollView(
        child: Column(children: [
          const SizedBox(height: 12),
          Stack(alignment: Alignment.center, children: [
            AnimatedAsset('star',
                width: 160,
                height: 160,
                fallback: Text('🌟', style: const TextStyle(fontSize: 96))
                    .animate(onPlay: (c) => motionOff(context) ? null : c.repeat(reverse: true))
                    .scaleXY(begin: .9, end: 1.08, duration: 900.ms, curve: Curves.easeInOut)),
            const Positioned(top: 8, right: 18, child: Twinkle(size: 22)),
            const Positioned(bottom: 18, left: 14, child: Twinkle(size: 16)),
          ]),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall)
              .animate()
              .fadeIn(duration: 500.ms)
              .slideY(begin: .2),
          const SizedBox(height: 10),
          if (g.showMascot) SpeakButton(text, size: 52),
        ]),
      ),
    );
  }
}
