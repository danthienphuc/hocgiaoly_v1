import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/badges.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../ui/anim/garden.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../seasons/calendar_screen.dart';
import '../seasons/season_mode.dart';
import '../seasons/season_screen.dart';
import 'badges_screen.dart';
import 'certificates.dart';
import 'flower_basket.dart';
import 'journey.dart';
import 'mustard.dart';
import 'pilgrim_map.dart';
import 'reward_common.dart';
import 'saints_album.dart';
import 'week_streak.dart';

/// Tab thứ 5: "Vườn nho" (🐑🕊️) hoặc "Hành trình" (🔥).
/// 🐑🕊️: Vườn Nho (#98) · chuỗi tuần (#13) · Hạt Cải (#102) · Giỏ Hoa (#99) · Album (#100) ·
/// Huy hiệu (#103) · Bản đồ hành hương (#101) · Chứng nhận (#105).
/// 🔥: thống kê riêng tư tối giản, lịch nhiệt 12 tuần, cột mốc dạng chữ.
class GardenHubScreen extends StatelessWidget {
  const GardenHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) => AppState.i.group == AgeGroup.monDe ? const JourneyView() : const _KidsGarden(),
    );
  }
}

class _KidsGarden extends StatelessWidget {
  const _KidsGarden();

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final lit = Liturgy.of(s.today);
    final mode = primaryMode(s.today);
    final inBasket = s.flowersInBasket;
    final saints = Content.i.saints;
    final opened = saints.where((x) => s.progress.saints.contains(x.id)).length;
    final lv = s.level;
    final lessons = lv?.lessons ?? const [];
    final cur = s.currentLesson;
    final curIdx = cur == null ? 0 : lessons.indexWhere((l) => l.id == cur.id);
    final partsDone = lv == null ? 0 : partProgress(lv).where((p) => p.$3 > 0 && p.$2 >= p.$3).length;
    final days = s.daysUntilSacrament();
    final tiles = <Widget>[
      _HubTile(
        key: const Key('tile-basket'),
        emoji: '💐',
        title: g == AgeGroup.chienCon ? 'Giỏ hoa' : 'Giỏ Hoa Thiêng',
        subtitle: inBasket == 0 ? 'Chờ hoa mới' : '$inBasket bông trong giỏ',
        color: AppColors.rose,
        badge: inBasket > 0 ? '$inBasket' : null,
        onTap: () => pushPage(context, const FlowerBasketScreen()),
      ),
      _HubTile(
        key: const Key('tile-album'),
        emoji: '😇',
        title: 'Album Các Thánh',
        subtitle: saints.isEmpty ? 'Nội dung đang soạn' : '$opened/${saints.length} thẻ',
        color: AppColors.gold,
        onTap: () => pushPage(context, const SaintsAlbumScreen()),
      ),
      _HubTile(
        key: const Key('tile-badges'),
        emoji: latestBadgeEmoji() ?? '🏅',
        title: 'Huy hiệu',
        subtitle: '${earnedBadgeCount()}/${badgeDefs.length} cột mốc',
        color: AppColors.grape,
        onTap: () => pushPage(context, const BadgesScreen()),
      ),
      _HubTile(
        key: const Key('tile-map'),
        emoji: '🗺️',
        title: 'Bản đồ hành hương',
        subtitle: lessons.isEmpty ? 'Đang soạn' : 'Chặng ${curIdx < 0 ? 1 : curIdx + 1}/${lessons.length}',
        color: const Color(0xFF3E8ED0),
        onTap: () => pushPage(context, const PilgrimMapScreen()),
      ),
      _HubTile(
        key: const Key('tile-cert'),
        emoji: '📜',
        title: 'Chứng nhận',
        subtitle: partsDone == 0 ? 'Học xong một phần để nhận' : '$partsDone phần đã xong',
        color: AppColors.leaf,
        onTap: () => pushPage(context, const CertificatesScreen()),
      ),
      _HubTile(
        key: const Key('tile-season'),
        emoji: mode.emoji,
        title: mode.label,
        subtitle: 'Trải nghiệm theo mùa',
        color: mode.color,
        onTap: () => pushPage(context, const SeasonScreen()),
      ),
      _HubTile(
        key: const Key('tile-calendar'),
        emoji: '🗓️',
        title: 'Lịch phụng vụ',
        subtitle: 'Áo lễ hôm nay: ${lit.color.label}',
        color: lit.color.color,
        onTap: () => pushPage(context, const LiturgicalCalendarScreen()),
      ),
    ];
    return AppPage(
      title: g.gardenTabLabel,
      showBack: false,
      children: [
        const _VineCard(),
        const SizedBox(height: 14),
        const WeekStreakCard(),
        const SizedBox(height: 14),
        const MustardCard(),
        if (days != null) ...[
          const SizedBox(height: 14),
          TapCard(
            key: const Key('sacrament-countdown'),
            emoji: sacramentEmoji(g),
            title: days == 0 ? 'Hôm nay là ngày trọng đại!' : 'Còn $days ngày',
            subtitle: 'tới ngày ${g.you} lãnh ${g.sacramentGoal}',
            color: AppColors.gold,
            onTap: () => pushPage(context, const PilgrimMapScreen()),
          ),
        ],
        SectionTitle('Kho báu của ${g.you}', emoji: '🎁'),
        TileGrid(tiles: tiles),
        const SizedBox(height: 12),
        Text(noLeaderboardNote(g), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Vườn Nho lớn (#98, Ga 15,5). Chạm để xem hoạt cảnh tưới. Cây không bao giờ héo — chỉ "chờ con".
class _VineCard extends StatefulWidget {
  const _VineCard();
  @override
  State<_VineCard> createState() => _VineCardState();
}

class _VineCardState extends State<_VineCard> {
  int _tick = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final garden = s.garden;
    final lit = Liturgy.of(s.today);
    final hour = s.clock().hour;
    final night = hour >= 19 || hour < 5;
    final today = s.today;
    final waiting = garden.prayerDays > 0 &&
        ![0, 1, 2].any((k) => s.peekDay(today.subtract(Duration(days: k)))?.prayedToday ?? false);
    final fresh = garden.prayerDays == 0;
    final verse = findVerse(ref: 'Ga 15,5', startsWith: 'Thầy là cây nho');
    final off = motionOff(context);
    final verseText = verse == null ? 'Ga 15,5' : '${verse.text}. ${verse.ref}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        child: GestureDetector(
          key: const Key('vine-garden'),
          onTap: () => setState(() => _tick++),
          child: SizedBox(
            height: g == AgeGroup.chienCon ? 300 : 250,
            child: Stack(children: [
              Positioned.fill(
                child: VineGarden(state: garden, waterTick: _tick, night: night, accent: lit.color.color, reduceMotion: off),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: _GlassChip(text: 'Vườn Nho của ${g.you}', emoji: '🍇'),
              ),
              if (waiting || fresh)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Center(
                    child: _GlassChip(
                      text: fresh ? 'Cây nho đang chờ lần tưới đầu tiên' : 'Vườn nho đang chờ ${g.you}',
                      emoji: '🌙',
                    ).animate(onPlay: (c) => off ? null : c.repeat(reverse: true)).fadeIn(duration: 1400.ms, begin: .7),
                  ),
                )
              else
                const Positioned(right: 12, bottom: 12, child: _GlassChip(text: 'Chạm để tưới', emoji: '💧')),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: VerseLine(verse: verse, fallbackRef: 'Ga 15,5')),
        if (g.readAloudEverywhere) ...[const SizedBox(width: 8), SpeakButton(verseText)],
      ]),
      if (g != AgeGroup.chienCon) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          StatPill(emoji: '💧', value: '${garden.prayerDays}', label: 'ngày tưới', color: AppColors.sky),
          StatPill(emoji: '🌼', value: '${garden.deeds}', label: 'việc lành', color: AppColors.gold),
          StatPill(emoji: '🍇', value: '${garden.memorized}', label: 'câu đã thuộc', color: AppColors.grape),
        ]),
      ],
    ]);
  }
}

class _GlassChip extends StatelessWidget {
  final String text;
  final String emoji;
  const _GlassChip({required this.text, required this.emoji});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .82),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 8)],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink, fontSize: 14)),
          ),
        ]),
      );
}

/// Ô lớn trong lưới "Kho báu" — cao cố định theo cỡ chữ, không bao giờ tràn.
class _HubTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String? subtitle;
  final Color color;
  final VoidCallback? onTap;
  final String? badge;
  const _HubTile({super.key, required this.emoji, required this.title, this.subtitle, required this.color, this.onTap, this.badge});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scaler = MediaQuery.textScalerOf(context);
    final off = motionOff(context);
    final h = 28 + 44 + 8 + scaler.scale(16) * 1.5 * 2 + scaler.scale(12) * 1.5 * 2;
    return Bouncy(
      onTap: onTap,
      child: Container(
        height: h,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [Color.lerp(const Color(0xFF221D30), color, .3)!, Color.lerp(const Color(0xFF221D30), color, .12)!]
                : [Color.lerp(Colors.white, color, .28)!, Color.lerp(Colors.white, color, .1)!],
          ),
          boxShadow: dark ? null : [BoxShadow(color: color.withValues(alpha: .18), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Stack(children: [
          ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(emoji, style: const TextStyle(fontSize: 34)),
                const SizedBox(height: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(subtitle!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
              ]),
            ),
          ),
          if (badge != null)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
                child: Text(badge!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
              ).animate(onPlay: (c) => off ? null : c.repeat(reverse: true)).scaleXY(begin: 1, end: 1.12, duration: 800.ms),
            ),
        ]),
      ),
    );
  }
}
