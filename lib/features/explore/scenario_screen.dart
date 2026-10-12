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
import 'common/explore_common.dart';
import 'common/story_scene.dart';

const scenariosReadKey = 'scenariosRead';

/// Tìm câu Lời Chúa nguyên văn trong thủ bản theo ký hiệu (vd. "Ga 15,5"). Không có thì trả null.
Verse? findVerse(String ref) {
  String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s.]'), '');
  final key = norm(ref);
  if (key.isEmpty) return null;
  for (final (v, _) in Content.i.allVerses) {
    if (norm(v.ref) == key) return v;
  }
  return null;
}

List<Scenario> scenariosForGroup([AgeGroup? g]) =>
    Content.i.explore.scenarios.where((s) => s.groups.contains(g ?? AppState.i.group)).toList();

/// #62 "Con sẽ làm gì?" — danh sách tình huống theo hồ sơ.
class ScenarioListScreen extends StatefulWidget {
  const ScenarioListScreen({super.key});
  @override
  State<ScenarioListScreen> createState() => _ScenarioListScreenState();
}

class _ScenarioListScreenState extends State<ScenarioListScreen> {
  @override
  Widget build(BuildContext context) {
    final list = scenariosForGroup();
    final read = extraIds(scenariosReadKey);
    final g = AppState.i.group;
    return AppPage(
      title: byGroup('Con sẽ làm gì?', 'Con sẽ làm gì?', 'Tình huống khó'),
      children: [
        FeatureBanner(
          emoji: g == AgeGroup.monDe ? '🧭' : '🤔',
          title: byGroup('Con sẽ làm gì?', 'Con sẽ làm gì?', 'Bạn sẽ chọn thế nào?'),
          subtitle: byGroup(
            'Nghe truyện rồi chọn điều con sẽ làm.',
            'Mỗi lựa chọn dẫn tới một kết thúc. Luôn có thể làm lại!',
            'Những tình huống thật: mạng xã hội, bạn bè, gia đình. Không chấm điểm, không lưu lựa chọn.',
          ),
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          const ComingSoon(emoji: '🧭')
        else
          ...staggered([
            for (final s in list)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TapCard(
                  key: ValueKey('scenario-${s.id}'),
                  emoji: read.contains(s.id) ? '✅' : (g == AgeGroup.monDe ? '💬' : '🧩'),
                  title: s.title,
                  subtitle: s.commandment.isEmpty ? null : s.commandment,
                  color: colorFor(s.id),
                  onTap: () async {
                    await pushPage(context, ScenarioPlayScreen(scenario: s));
                    if (mounted) setState(() {});
                  },
                ),
              ),
          ]),
      ],
    );
  }
}

/// Chơi một truyện rẽ nhánh: cảnh → lựa chọn → … → kết thúc (Lời Chúa, lời khích lệ, sửa lại / chơi lại).
class ScenarioPlayScreen extends StatefulWidget {
  final Scenario scenario;
  const ScenarioPlayScreen({super.key, required this.scenario});
  @override
  State<ScenarioPlayScreen> createState() => _ScenarioPlayScreenState();
}

class _ScenarioPlayScreenState extends State<ScenarioPlayScreen> {
  late String _nodeId = widget.scenario.start;
  final List<String> _history = [];
  int _step = 0;

  Scenario get s => widget.scenario;
  ScenarioNode? get _node => s.nodes[_nodeId] ?? (s.nodes.isEmpty ? null : s.nodes.values.first);

  /// Kết thúc: có good (true/false) hoặc không còn lựa chọn. Nút kết vẫn có thể có lựa chọn (sửa lại).
  bool get _isEnd => _node == null || _node!.good != null || _node!.choices.isEmpty;

  void _choose(ScenarioChoice c) {
    HapticFeedback.selectionClick();
    setState(() {
      _history.add(_nodeId);
      _nodeId = c.next;
      _step++;
    });
    if (_isEnd) extraAddId(scenariosReadKey, s.id);
  }

  /// Quay về chỗ rẽ gần nhất (nút có từ 2 lựa chọn).
  void _retry() {
    var i = _history.length - 1;
    while (i >= 0 && (s.nodes[_history[i]]?.choices.length ?? 0) < 2) {
      i--;
    }
    setState(() {
      if (i < 0) {
        _nodeId = s.start;
        _history.clear();
      } else {
        _nodeId = _history[i];
        _history.removeRange(i, _history.length);
      }
      _step++;
    });
  }

  void _restart() => setState(() {
        _nodeId = s.start;
        _history.clear();
        _step++;
      });

  @override
  Widget build(BuildContext context) {
    final node = _node;
    return Scaffold(
      appBar: AppBar(title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: node == null
                ? const ComingSoon(emoji: '🧩')
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, a) {
                      final incoming = child.key == ValueKey('node-$_step');
                      return FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(begin: Offset(incoming ? .18 : -.18, 0), end: Offset.zero).animate(a),
                          child: ScaleTransition(scale: Tween(begin: .97, end: 1.0).animate(a), child: child),
                        ),
                      );
                    },
                    child: _NodeView(
                      key: ValueKey('node-$_step'),
                      scenario: s,
                      node: node,
                      isEnd: _isEnd,
                      depth: _history.length,
                      onChoose: _choose,
                      onRetry: _retry,
                      onRestart: _restart,
                      onDone: () => Navigator.of(context).maybePop(),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _NodeView extends StatelessWidget {
  final Scenario scenario;
  final ScenarioNode node;
  final bool isEnd;
  final int depth;
  final void Function(ScenarioChoice) onChoose;
  final VoidCallback onRetry;
  final VoidCallback onRestart;
  final VoidCallback onDone;
  const _NodeView({
    super.key,
    required this.scenario,
    required this.node,
    required this.isEnd,
    required this.depth,
    required this.onChoose,
    required this.onRetry,
    required this.onRestart,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final minimal = g == AgeGroup.monDe;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final good = node.good;
    final sceneEmoji = !isEnd
        ? (depth == 0 ? '🧒🤔' : '💭')
        : good == true
            ? '🌅😊'
            : good == false
                ? '🌱'
                : '📘';
    final palette = !isEnd
        ? null
        : (good == true
            ? ScenePalette.dawn
            : good == false
                ? ScenePalette.dusk
                : null);
    final paragraphs = node.text.split(RegExp(r'\n+')).where((p) => p.trim().isNotEmpty).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
      if (scenario.commandment.isNotEmpty && depth == 0 && !isEnd)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Chip(avatar: const Text('⚖️'), label: Text(scenario.commandment), side: BorderSide.none),
          ),
        ),
      if (!minimal)
        SizedBox(
          height: 150,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpace.radius),
            child: StoryScene(emoji: sceneEmoji, seed: scenario.id.hashCode + depth, palette: palette),
          ),
        )
      else
        Container(
          height: 6,
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: LinearGradient(colors: [
              Theme.of(context).colorScheme.primary,
              if (isEnd) (good == false ? AppColors.grape : AppColors.gold) else Theme.of(context).colorScheme.tertiary,
            ]),
          ),
        ).animate().scaleX(begin: 0, alignment: Alignment.centerLeft, duration: 500.ms, curve: Curves.easeOutCubic),
      const SizedBox(height: 14),
      if (isEnd) _EndingHeader(good: good),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF221D30) : (minimal ? Colors.white : AppColors.cream),
          borderRadius: BorderRadius.circular(AppSpace.radius),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < paragraphs.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(paragraphs[i],
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: g == AgeGroup.monDe ? 17 : 18))
                      .animate()
                      .fadeIn(delay: (150 + i * 220).ms, duration: 420.ms)
                      .slideY(begin: .2, curve: Curves.easeOutCubic),
                ),
            ]),
          ),
          SpeakButton(node.text),
        ]),
      ),
      const SizedBox(height: 14),
      if (!isEnd) ...[
        Text(byGroup('Con sẽ làm gì?', 'Con sẽ làm gì?', 'Bạn sẽ làm gì?'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (var i = 0; i < node.choices.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ChoiceButton(
              key: ValueKey('choice-$i'),
              letter: String.fromCharCode(65 + i),
              label: node.choices[i].label,
              color: colorFor('${scenario.id}$i'),
              onTap: () => onChoose(node.choices[i]),
            ),
          ).animate().fadeIn(delay: (350 + i * 120).ms, duration: 380.ms).slideX(begin: .15, curve: Curves.easeOutBack),
      ] else
        _Ending(node: node, depth: depth, onChoose: onChoose, onRetry: onRetry, onRestart: onRestart, onDone: onDone),
    ]);
  }
}

class _ChoiceButton extends StatelessWidget {
  final String letter;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ChoiceButton({super.key, required this.letter, required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Bouncy(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: dark ? Color.lerp(const Color(0xFF221D30), color, .18) : Color.lerp(Colors.white, color, .1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: .45), width: 1.5),
        ),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Text(letter, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600))),
        ]),
      ),
    );
  }
}

class _EndingHeader extends StatelessWidget {
  final bool? good;
  const _EndingHeader({required this.good});
  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final (anim, emoji, title) = switch (good) {
      true => ('sunrise', '🌅', byGroup('Thật đẹp!', 'Một lựa chọn thật đẹp!', 'Một lựa chọn tốt')),
      false => ('leaf', '🌱', byGroup('Mình cùng nghĩ lại nhé', 'Mình cùng nghĩ lại nhé', 'Thử nhìn lại một chút')),
      null => ('bell', '📘', 'Hết truyện'),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        AnimatedAsset(anim,
            width: 64,
            height: 64,
            repeat: false,
            fallback: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 46))
                  .animate()
                  .scale(begin: const Offset(.2, .2), duration: 700.ms, curve: Curves.elasticOut)
                  .then()
                  .shake(hz: 2, rotation: .05, duration: 600.ms),
            )),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: Theme.of(context).textTheme.headlineSmall)),
        if (good == true && g.showMascot) const Twinkle(size: 22),
      ]),
    ).animate().fadeIn(duration: 400.ms);
  }
}

class _Ending extends StatelessWidget {
  final ScenarioNode node;
  final int depth;
  final VoidCallback onRetry;
  final VoidCallback onRestart;
  final VoidCallback onDone;
  final void Function(ScenarioChoice) onChoose;
  const _Ending({
    required this.node,
    required this.depth,
    required this.onChoose,
    required this.onRetry,
    required this.onRestart,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final good = node.good;
    final verse = findVerse(node.verseRef);
    final cheer = switch (good) {
      true => byGroup(
          'Con đã chọn yêu thương. Hôm nay con thử làm như vậy ngoài đời nhé!',
          'Con đã chọn điều tốt. Hãy thử sống như vậy trong tuần này nhé!',
          'Bạn đã chọn điều tốt. Sống điều đó ngoài đời mới là phần khó và đẹp nhất.'),
      false => byGroup(
          'Ai cũng có lúc chọn chưa đúng. Mình dừng lại và làm lại được mà. Chúa luôn cho con cơ hội mới.',
          'Ai cũng có lúc chọn chưa tốt. Điều quan trọng là biết dừng lại và làm lại. Chúa luôn cho con cơ hội mới.',
          'Ai cũng có lúc chọn chưa tốt. Nhận ra và sửa lại là dấu hiệu của sự trưởng thành. Lòng thương xót của Chúa luôn mở ra một khởi đầu mới.'),
      null => byGroup('Con thử chơi lại để xem các ngả rẽ khác nhé!', 'Thử chơi lại để xem các ngả rẽ khác nhé!',
          'Bạn có thể xem lại các ngả rẽ khác.'),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (g.showMascot) AngelSays(cheer, mascotSize: 60) else Text(cheer, style: Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height: 12),
      if (verse != null)
        ScriptureCard.verse(verse, label: 'Lời Chúa')
      else if (node.verseRef.isNotEmpty)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.tertiary.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(AppSpace.radius),
          ),
          child: Row(children: [
            const Text('📖', style: TextStyle(fontSize: 24)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  'Lời Chúa: ${node.verseRef}\n${byGroup('Mở Kinh Thánh đọc cùng bố mẹ nhé.', 'Mở Kinh Thánh đọc câu này nhé.', 'Hãy mở Kinh Thánh đọc đoạn này.')}',
                  style: Theme.of(context).textTheme.bodyLarge),
            ),
          ]),
        ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
      if (g == AgeGroup.monDe) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
              '💬 Nếu bạn đang gặp chuyện giống vậy, hãy nói với một người lớn bạn tin cậy: bố mẹ, giáo lý viên hoặc cha xứ.',
              style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
      const SizedBox(height: 16),
      // Kết thúc vẫn có lựa chọn trong nội dung (vd. «Con muốn sửa lại» quay về nút trước) → hiện đúng các lựa chọn ấy.
      if (node.choices.isNotEmpty)
        for (var i = 0; i < node.choices.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BigButton(node.choices[i].label,
                key: ValueKey('choice-$i'), emoji: '🔁', onPressed: () => onChoose(node.choices[i])),
          ).animate().fadeIn(delay: (300 + i * 120).ms, duration: 350.ms).slideY(begin: .2)
      else if (good == false && depth > 0) ...[
        BigButton(byGroup('Con muốn sửa lại', 'Con muốn sửa lại', 'Chọn lại'),
            key: const ValueKey('retry'), emoji: '🔁', onPressed: onRetry),
        const SizedBox(height: 10),
      ],
      Row(children: [
        Expanded(child: BigButton('Chơi lại', emoji: '🔄', outlined: true, onPressed: onRestart)),
        const SizedBox(width: 10),
        Expanded(child: BigButton('Xong', emoji: '👍', onPressed: onDone)),
      ]),
    ]);
  }
}
