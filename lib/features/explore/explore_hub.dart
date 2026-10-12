import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../family/family_hub.dart';
import 'church/church_screen.dart';
import 'common/explore_common.dart';
import 'common/explore_extras.dart';
import 'creative/creative_hub.dart';
import 'imaginative_prayer.dart';
import 'sacrament_wheel.dart';
import 'scenario_screen.dart';
import 'stories_screen.dart';
import 'timeline_screen.dart';
import 'why_box.dart';
import '../../core/hooks.dart';

/// Một lối vào trong tab "Khám phá".
class _Entry {
  final String id;
  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final Widget Function() page;
  final String? badge;
  const _Entry(this.id, this.emoji, this.title, this.subtitle, this.color, this.page, {this.badge});
}

String? _ratio(int done, int total) => total == 0 ? null : '$done/$total';

/// Tab "Khám phá": lưới lối vào, thứ tự & mục hiển thị theo hồ sơ lứa tuổi.
class ExploreHubScreen extends StatelessWidget {
  const ExploreHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    ExploreExtras.load(); // nạp sẵn khoá phụ (lọc bài cầu nguyện theo hồ sơ)
    return ListenableBuilder(listenable: AppState.i, builder: (context, _) => _ExploreHubBody(group: AppState.i.group));
  }
}

class _ExploreHubBody extends StatelessWidget {
  final AgeGroup group;
  const _ExploreHubBody({required this.group});

  Map<String, _Entry> _entries() {
    final ex = Content.i.explore;
    final g = group;
    return {
      'stories': _Entry('stories', '📖', 'Truyện Kinh Thánh', g == AgeGroup.chienCon ? 'Nghe kể chuyện' : 'Lật trang, nghe đọc',
          const Color(0xFFF2A65A), () => const StoriesScreen(),
          badge: _ratio(ex.stories.where((s) => extraIds(storiesReadKey).contains(s.id)).length, ex.stories.length)),
      'church': _Entry('church', '⛪', 'Khám phá nhà thờ', g == AgeGroup.chienCon ? 'Chạm để xem' : 'Bàn thờ, nhà tạm…',
          const Color(0xFF3E8ED0), () => const ChurchScreen(),
          badge: _ratio(ex.churchSpots.where((s) => extraIds(churchSeenKey).contains(s.id)).length, ex.churchSpots.length)),
      'creative': _Entry('creative', '🎨', byGroup('Tô màu', 'Sáng tạo', 'Vẽ & viết'),
          byGroup('Tô tranh, vẽ', 'Tô, vẽ, viết thư', 'Lời cầu nguyện của bạn'), AppColors.rose, () => const CreativeHubScreen()),
      'family': _Entry('family', '🏠', 'Gia đình', byGroup('Cùng bố mẹ', 'Cả nhà cầu nguyện', 'Hội Thánh tại gia'),
          const Color(0xFF59B36B), () => const FamilyHubScreen()),
      'timeline': _Entry(
          'timeline', '📜', 'Dòng thời gian', 'Lịch sử Cứu độ', const Color(0xFF8E6CC4), () => const TimelineScreen(),
          badge: _ratio(ex.timeline.where((e) => extraIds(timelineSeenKey).contains(e.id)).length, ex.timeline.length)),
      'sacraments': _Entry(
          'sacraments', '🎡', 'Bánh xe Bí tích', sacramentHint(), const Color(0xFF2BB3A6), () => const SacramentWheelScreen()),
      'scenarios': _Entry(
          'scenarios',
          g == AgeGroup.monDe ? '🧭' : '🤔',
          g == AgeGroup.monDe ? 'Tình huống khó' : 'Con sẽ làm gì?',
          g == AgeGroup.monDe ? 'Bạn bè, mạng xã hội, gia đình' : 'Truyện chọn đường',
          const Color(0xFFE76F8A),
          () => const ScenarioListScreen(),
          badge: _ratio(
              scenariosForGroup(g).where((s) => extraIds(scenariosReadKey).contains(s.id)).length, scenariosForGroup(g).length)),
      'imaginative': _Entry(
          'imaginative',
          '🌌',
          g == AgeGroup.monDe ? 'Cầu nguyện tưởng tượng' : 'Gặp Chúa',
          g == AgeGroup.monDe ? 'Gặp Chúa trong Tin Mừng' : 'Cầu nguyện tưởng tượng',
          const Color(0xFF5B4DB2),
          () => const ImaginativeListScreen()),
      'why': _Entry('why', '❓', 'Hộp “Tại sao?”', 'Thắc mắc về đức tin', const Color(0xFFE9A23B), () => const WhyBoxScreen()),
    };
  }

  @override
  Widget build(BuildContext context) {
    final e = _entries();
    return switch (group) {
      AgeGroup.chienCon => _playful(context, [e['stories']!, e['church']!, e['creative']!, e['family']!]),
      AgeGroup.chungNhan => _playful(context, [
          e['stories']!,
          e['church']!,
          e['timeline']!,
          e['sacraments']!,
          e['scenarios']!,
          e['imaginative']!,
          e['creative']!,
          e['family']!,
        ]),
      AgeGroup.monDe => _minimal(context, [e['scenarios']!, e['why']!, e['imaginative']!, e['timeline']!],
          [e['sacraments']!, e['church']!, e['creative']!, e['family']!]),
    };
  }

  void _open(BuildContext context, _Entry entry) => pushPage(context, entry.page());

  Widget _litLine(BuildContext context) {
    final lit = Liturgy.of(AppState.i.today);
    return Row(children: [
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: lit.color.color, shape: BoxShape.circle),
      )
          .animate(onPlay: (c) => motionOff(context) ? null : c.repeat(reverse: true))
          .scaleXY(begin: .8, end: 1.15, duration: 1200.ms, curve: Curves.easeInOut),
      const SizedBox(width: 8),
      Expanded(
        child: Text('${lit.season.emoji} ${lit.season.label} · màu áo lễ ${lit.color.label.toLowerCase()}',
            style: Theme.of(context).textTheme.labelLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ]);
  }

  Widget _playful(BuildContext context, List<_Entry> entries) {
    final sheep = group == AgeGroup.chienCon;
    return AppPage(
      title: 'Khám phá',
      showBack: false,
      children: [
        AngelSays(sheep ? 'Hôm nay mình khám phá gì nào?' : 'Chọn một chuyến phiêu lưu đức tin nhé!',
            mascotSize: sheep ? 80 : 68),
        const SizedBox(height: 12),
        _litLine(context),
        const SizedBox(height: 14),
        TileGrid(tiles: [
          for (final en in entries)
            FitTile(
              key: ValueKey('hub-${en.id}'),
              emoji: en.emoji,
              title: en.title,
              // 🐑: ít chữ, emoji lớn.
              subtitle: sheep ? null : en.subtitle,
              color: en.color,
              badge: en.badge,
              onTap: () => _open(context, en),
              decoration: sheep && en.id == 'stories'
                  ? const Positioned(right: 0, bottom: 0, child: IgnorePointer(child: Twinkle(size: 18)))
                  : null,
            ),
        ]),
        ...Hooks.build(Hooks.exploreTiles, context),
        const SizedBox(height: 18),
        _Footer(sheep: sheep),
      ],
    );
  }

  Widget _minimal(BuildContext context, List<_Entry> main, List<_Entry> more) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget card(_Entry en) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TapCard(
            key: ValueKey('hub-${en.id}'),
            emoji: en.emoji,
            title: en.title,
            subtitle: en.subtitle,
            color: en.color,
            compact: true,
            trailing: en.badge == null
                ? null
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(en.badge!, style: Theme.of(context).textTheme.labelLarge),
                    Icon(Icons.chevron_right_rounded, color: en.color),
                  ]),
            onTap: () => _open(context, en),
          ),
        );
    return AppPage(
      title: 'Khám phá',
      showBack: false,
      children: [
        Text('Đào sâu đức tin — theo nhịp của bạn.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft))
            .animate()
            .fadeIn(duration: 400.ms),
        const SizedBox(height: 10),
        _litLine(context),
        const SizedBox(height: 16),
        ...staggered([for (final en in main) card(en)]),
        const SectionTitle('Thêm'),
        ...staggered([for (final en in more) card(en)]),
        ...Hooks.build(Hooks.exploreTiles, context),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  final bool sheep;
  const _Footer({required this.sheep});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(children: [
      const Floaty(child: Text('🌿', style: TextStyle(fontSize: 22))),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          sheep ? 'Khám phá xong, con kể cho bố mẹ nghe nhé!' : 'Mỗi điều khám phá được, hãy sống ra ngoài đời nhé!',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft),
        ),
      ),
    ]);
  }
}
