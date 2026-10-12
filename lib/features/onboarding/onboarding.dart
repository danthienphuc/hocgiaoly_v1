import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart';
import '../../core/hooks.dart';

/// Lần đầu mở app: chào → chọn hồ sơ lứa tuổi → tên + tên thánh → chọn cấp giáo lý.
/// Bố mẹ có thể cài cho con; nhiều hồ sơ dùng chung một máy được thêm sau trong khu phụ huynh.
class OnboardingScreen extends StatefulWidget {
  /// true khi mở từ khu phụ huynh để thêm hồ sơ (không phải lần đầu).
  final bool addingProfile;
  const OnboardingScreen({super.key, this.addingProfile = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _step = 0;
  AgeGroup? _group;
  final _name = TextEditingController();
  final _saint = TextEditingController();
  String? _avatar;
  String? _levelId;
  String _program = 'hongAn';

  static const _avatars = ['🐑', '🕊️', '🔥', '🌸', '⭐', '🌻', '🦁', '🐟', '🌈', '🎈', '🍇', '⚽'];

  @override
  void initState() {
    super.initState();
    if (widget.addingProfile) _step = 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.addingProfile) _page.jumpToPage(1);
    });
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _page.dispose();
    _name.dispose();
    _saint.dispose();
    super.dispose();
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    _page.animateToPage(step, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
  }

  bool get _canNext => switch (_step) {
        0 => true,
        1 => _group != null,
        2 => _name.text.trim().isNotEmpty,
        _ => true,
      };

  void _finish() {
    final g = _group ?? AgeGroup.chungNhan;
    AppState.i.addProfile(
      name: _name.text,
      saintName: _saint.text,
      group: g,
      avatar: _avatar ?? g.emoji,
      levelId: _levelId ?? defaultLevelFor(_program, g),
      program: _program,
    );
    AppState.i.celebrate('🎉', 'Chào ${_name.text.trim()}!', 'Mỗi ngày một phút gặp Chúa nhé.');
    if (widget.addingProfile && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pages = [_welcome(context), _chooseGroup(context), _nameStep(context), _levelStep(context)];
    return Scaffold(
      body: FloatingBackground(
        color: (_group ?? AgeGroup.chungNhan).seed,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                  child: Row(children: [
                    if (_step > (widget.addingProfile ? 1 : 0))
                      IconButton(onPressed: () => _go(_step - 1), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Quay lại')
                    else if (widget.addingProfile)
                      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded), tooltip: 'Đóng')
                    else
                      const SizedBox(width: 48, height: 48),
                    const Spacer(),
                    for (var i = 0; i < pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _step ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i <= _step ? scheme.primary : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                  ]),
                ),
                Expanded(
                  child: PageView(controller: _page, physics: const NeverScrollableScrollPhysics(), children: pages),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 8, AppSpace.gutter, 16),
                  child: BigButton(
                    switch (_step) {
                      0 => 'Bắt đầu',
                      3 => 'Vào app thôi!',
                      _ => 'Tiếp tục',
                    },
                    emoji: _step == 3 ? '🚀' : null,
                    onPressed: !_canNext ? null : () => _step == 3 ? _finish() : _go(_step + 1),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.all(AppSpace.gutter), children: [
      const SizedBox(height: 12),
      SizedBox(
        height: 200,
        child: AnimatedAsset('dove', fallback: Text('🕊️', style: const TextStyle(fontSize: 110), textAlign: TextAlign.center)),
      ).animate().fadeIn(duration: 600.ms).scale(begin: const Offset(.8, .8), curve: Curves.easeOutBack),
      Text('Học Giáo Lý', textAlign: TextAlign.center, style: t.headlineMedium)
          .animate(delay: 200.ms)
          .fadeIn()
          .slideY(begin: .3),
      const SizedBox(height: 8),
      Text('Mỗi ngày một phút gặp Chúa.\nHọc giáo lý, cầu nguyện và làm việc lành — vui như một chuyến phiêu lưu!',
              textAlign: TextAlign.center, style: t.bodyLarge)
          .animate(delay: 350.ms)
          .fadeIn()
          .slideY(begin: .3),
      const SizedBox(height: 24),
      ...staggered([
        const _Feature('📖', 'Bài giáo lý thật', 'Theo thủ bản Hồng Ân Huấn Giáo 3 cấp'),
        const _Feature('🙏', 'Phút Gặp Chúa', 'Vài phút mỗi sáng và tối'),
        const _Feature('🍇', 'Vườn nho của con', 'Lớn lên mỗi ngày con cầu nguyện'),
        const _Feature('🔒', 'Riêng tư, không quảng cáo', 'Mọi thứ chỉ lưu trong máy'),
      ], stepMs: 90),
      ...Hooks.build(Hooks.onboardingExtras, context),
    ]);
  }

  Widget _chooseGroup(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.all(AppSpace.gutter), children: [
      Text('Ai đang dùng app?', style: t.headlineSmall).animate().fadeIn().slideX(begin: -.1),
      const SizedBox(height: 4),
      Text('Mỗi lứa tuổi có cách học và giao diện riêng. Bố mẹ có thể chọn giúp con.', style: t.bodyMedium),
      const SizedBox(height: 16),
      for (final (i, g) in AgeGroup.values.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _GroupCard(
            group: g,
            selected: _group == g,
            onTap: () => setState(() {
              _group = g;
              _avatar ??= g.emoji;
              _levelId = defaultLevelFor(_program, g);
            }),
          ).animate(delay: (80 * i).ms).fadeIn().slideY(begin: .2, curve: Curves.easeOutCubic),
        ),
    ]);
  }

  Widget _nameStep(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final g = _group ?? AgeGroup.chungNhan;
    return ListView(padding: const EdgeInsets.all(AppSpace.gutter), children: [
      Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: Container(
            key: ValueKey(_avatar),
            width: 110,
            height: 110,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: g.seed.withValues(alpha: .18)),
            child: Text(_avatar ?? g.emoji, style: const TextStyle(fontSize: 60)),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Text(g == AgeGroup.monDe ? 'Bạn tên gì?' : 'Con tên gì?', style: t.headlineSmall),
      const SizedBox(height: 10),
      TextField(
        controller: _name,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(hintText: 'Tên gọi (vd. An)', prefixIcon: Icon(Icons.person_rounded)),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _saint,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'Tên thánh (vd. Maria, Giuse) — không bắt buộc', prefixIcon: Icon(Icons.auto_awesome)),
      ),
      const SizedBox(height: 18),
      Text('Chọn hình đại diện', style: t.titleMedium),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final a in _avatars)
          Bouncy(
            onTap: () => setState(() => _avatar = a),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _avatar == a ? g.seed.withValues(alpha: .3) : Theme.of(context).colorScheme.surfaceContainerHighest,
                border: Border.all(color: _avatar == a ? g.seed : Colors.transparent, width: 3),
              ),
              child: Text(a, style: const TextStyle(fontSize: 28)),
            ),
          ),
      ]),
    ]);
  }

  Widget _levelStep(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final g = _group ?? AgeGroup.chungNhan;
    final selected = _levelId ?? defaultLevelFor(_program, g);
    final hasHt = Content.i.levelsFor('hiepThong').isNotEmpty;
    final marriage = g == AgeGroup.monDe ? Content.i.levelsFor('honNhan') : const <Level>[];
    Widget levelCard(Level lv) {
      final on = selected == lv.id;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TapCard(
          emoji: switch (lv.id) { 'cap1' => '🍞', 'cap2' => '🕊️', 'cap3' => '🔥', _ => levelEmoji(lv) },
          title: levelName(lv),
          subtitle: lv.program == 'hiepThong'
              ? '${lv.ages} · ${lv.lessons.length} bài${lv.goal.isEmpty ? '' : ' · Chủ đề: ${lv.goal}'}'
              : '${lv.ages} · ${lv.lessons.length} bài · hướng tới ${lv.goal}',
          color: on ? g.seed : Colors.grey,
          trailing: on
              ? Icon(Icons.check_circle_rounded, color: g.seed).animate().scale(curve: Curves.elasticOut, duration: 500.ms)
              : const SizedBox(width: 24),
          onTap: () => setState(() => _levelId = lv.id),
        ),
      );
    }

    final children = <Widget>[
      Text('${g.youCap} đang học cấp nào?', style: t.headlineSmall),
      const SizedBox(height: 4),
      Text('Chọn chương trình giáo xứ đang dùng. Gợi ý theo lứa tuổi — đổi được bất cứ lúc nào.', style: t.bodyMedium),
      const SizedBox(height: 14),
      if (hasHt) ...[
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'hongAn', label: Text('Hồng Ân')),
            ButtonSegment(value: 'hiepThong', label: Text('Hiệp Thông')),
          ],
          selected: {_program},
          onSelectionChanged: (sel) => setState(() {
            _program = sel.first;
            _levelId = defaultLevelFor(_program, g);
          }),
        ),
        const SizedBox(height: 14),
      ],
    ];
    if (_program == 'hiepThong') {
      // Năm đang chọn hiện ngay dưới nút chương trình; bên dưới là các năm theo giai đoạn.
      final cur = Content.i.level(selected);
      if (cur != null && cur.program == 'hiepThong') children.add(levelCard(cur));
      for (final group in levelGroups('hiepThong')) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text('${group.title}${group.subtitle.isEmpty ? '' : ' · ${group.subtitle}'}', style: t.titleMedium),
        ));
        children.add(Wrap(spacing: 8, runSpacing: 8, children: [
          for (final lv in group.levels)
            ChoiceChip(
              label: Text('Năm ${lv.short.replaceAll(RegExp(r'\D'), '')} · ${lv.ages}'),
              selected: selected == lv.id,
              selectedColor: g.seed.withValues(alpha: .25),
              onSelected: (_) => setState(() => _levelId = lv.id),
            ),
        ]));
        children.add(const SizedBox(height: 10));
      }
      children.add(Text(
        'Bộ Hiệp Thông hiện có tên bài và đoạn Kinh Thánh của từng bài; hỏi–đáp sẽ được bổ sung.',
        style: t.bodySmall,
      ));
    } else {
      for (final group in levelGroups('hongAn')) {
        for (final lv in group.levels) {
          children.add(levelCard(lv));
        }
      }
    }
    if (marriage.isNotEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text('Chương trình khác', style: t.titleMedium),
      ));
      for (final lv in marriage) {
        children.add(levelCard(lv));
      }
    }
    return ListView(padding: const EdgeInsets.all(AppSpace.gutter), children: children);
  }
}

class _Feature extends StatelessWidget {
  final String emoji;
  final String title;
  final String sub;
  const _Feature(this.emoji, this.title, this.sub);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TapCard(emoji: emoji, title: title, subtitle: sub, compact: true),
      );
}

class _GroupCard extends StatelessWidget {
  final AgeGroup group;
  final bool selected;
  final VoidCallback onTap;
  const _GroupCard({required this.group, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = group.seed;
    return Bouncy(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          color: selected ? c.withValues(alpha: .18) : Theme.of(context).cardTheme.color,
          border: Border.all(color: selected ? c : c.withValues(alpha: .25), width: selected ? 3 : 1.5),
          boxShadow: selected ? [BoxShadow(color: c.withValues(alpha: .25), blurRadius: 20, offset: const Offset(0, 8))] : null,
        ),
        child: Row(children: [
          AnimatedScale(
            scale: selected ? 1.15 : 1,
            duration: const Duration(milliseconds: 300),
            curve: Curves.elasticOut,
            child: Text(group.emoji, style: const TextStyle(fontSize: 46)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(group.label, style: t.titleLarge),
              Text(group.ages, style: t.labelLarge?.copyWith(color: c)),
              const SizedBox(height: 2),
              Text('Hướng tới: ${group.sacramentGoal}', style: t.bodyMedium),
            ]),
          ),
          AnimatedOpacity(
            opacity: selected ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Icon(Icons.check_circle_rounded, color: c, size: 30),
          ),
        ]),
      ),
    );
  }
}
