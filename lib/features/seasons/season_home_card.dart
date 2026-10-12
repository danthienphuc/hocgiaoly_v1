import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../rewards/reward_common.dart';
import 'advent.dart';
import 'easter.dart';
import 'season_mode.dart';
import 'season_screen.dart';

/// Thẻ gọn trên màn Hôm nay: màu theo mùa, nội dung đúng mùa/tháng hôm nay, hoạt cảnh nhẹ.
/// Chạm để mở [SeasonScreen].
class SeasonHomeCard extends StatelessWidget {
  const SeasonHomeCard({super.key});

  static (String, String) texts(SeasonMode mode, DateTime today) {
    final s = AppState.i;
    final g = s.group;
    final lit = Liturgy.of(today);
    switch (mode) {
      case SeasonMode.advent:
        final allowed = adventCandlesAllowed(today);
        final litCount = adventCandlesLit(today);
        final day = jesseAvailable(today);
        final title = lit.season == Season.advent ? 'Mùa Vọng · tuần ${roman(lit.week.clamp(1, 4))}' : mode.label;
        if (allowed > litCount) return (title, 'Thắp nến tuần ${roman(allowed)} trên vòng nến');
        if (day > 0 && !s.progress.jesseOpened.contains('$day')) return (title, 'Treo biểu tượng ngày $day lên Cây Giêsê');
        return (title, 'Mùa chờ đón Chúa Giêsu');
      case SeasonMode.christmas:
        return ('Mùa Giáng Sinh', 'Đặt cọng rơm vào máng cỏ cho Chúa Hài Đồng');
      case SeasonMode.lent:
        final e = Liturgy.easter(today.year);
        if (today == e.subtract(const Duration(days: 2))) return ('Thứ Sáu Tuần Thánh', 'Thinh lặng bên Chúa Giêsu');
        final beans = beansInLent(lentYearFor(today));
        return (
          lit.week > 0 && lit.week < 6 ? 'Mùa Chay · tuần ${roman(lit.week)}' : lit.title,
          g == AgeGroup.chienCon || beans == 0 ? 'Một hy sinh nhỏ hôm nay' : 'Một hy sinh nhỏ hôm nay · lọ có $beans hạt',
        );
      case SeasonMode.easter:
        final d = today.difference(easterFor(today)).inDays + 1;
        return ('Mùa Phục Sinh', d >= 1 && d <= 50 ? 'Ngày $d/50 Alleluia' : 'Alleluia!');
      case SeasonMode.tet:
        final picked = (s.extraGet<Map>('tetLoc') ?? const {}).containsKey(ymd(today));
        if (lit.special != null) return (lit.special!, picked ? 'Đã hái lộc Lời Chúa hôm nay' : 'Hái lộc Lời Chúa đầu năm');
        return ('Những ngày Tết', 'Xem lại lộc Lời Chúa');
      case SeasonMode.ordinary:
        return ('Mùa Thường Niên', 'Tuần ${roman(lit.week)} · mùa lớn lên trong đời thường');
      case SeasonMode.joseph:
      case SeasonMode.may:
      case SeasonMode.sacredHeart:
      case SeasonMode.rosary:
      case SeasonMode.souls:
        final d = devotionFor(mode.month!);
        return (d?.title ?? mode.label, (d?.practice.isNotEmpty ?? false) ? d!.practice : mode.label);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final today = s.today;
        final lit = Liturgy.of(today);
        final mode = primaryMode(today);
        final (title, subtitle) = texts(mode, today);
        final dark = Theme.of(context).brightness == Brightness.dark;
        void open() => pushPage(context, const SeasonScreen());

        if (g == AgeGroup.monDe) {
          return Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('season-home-card'),
              borderRadius: BorderRadius.circular(AppSpace.radiusSm),
              onTap: open,
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpace.radiusSm),
                  border: Border.all(color: lit.color.color.withValues(alpha: .4)),
                ),
                child: Row(children: [
                  Container(width: 4, height: 40, decoration: BoxDecoration(color: lit.color.color, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('$title · áo lễ ${lit.color.label.toLowerCase()}', style: Theme.of(context).textTheme.titleSmall),
                      Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, color: lit.color.color),
                ]),
              ),
            ),
          );
        }

        final c = mode.color;
        return Bouncy(
          key: const Key('season-home-card'),
          onTap: open,
          child: Container(
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpace.radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? [Color.lerp(const Color(0xFF221D30), c, .35)!, const Color(0xFF221D30)]
                    : [Color.lerp(Colors.white, c, .35)!, Color.lerp(Colors.white, c, .08)!],
              ),
              border: Border(left: BorderSide(color: lit.color.color, width: 5)),
              boxShadow: dark ? null : [BoxShadow(color: c.withValues(alpha: .2), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Row(children: [
              SizedBox(width: 64, height: 72, child: Center(child: _ModeIcon(mode: mode, today: today))),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 6),
                  ColorChip('Áo lễ: ${lit.color.label}', color: lit.color.color),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: Color.lerp(c, Colors.black, .2)),
            ]),
          ),
        );
      },
    );
  }
}

class _ModeIcon extends StatelessWidget {
  final SeasonMode mode;
  final DateTime today;
  const _ModeIcon({required this.mode, required this.today});

  @override
  Widget build(BuildContext context) {
    final off = motionOff(context);
    Widget emoji(String e, {double size = 40}) => Text(e, style: TextStyle(fontSize: size));
    Widget anim(Widget w, Widget Function(Widget) f) => off ? w : f(w);
    switch (mode) {
      case SeasonMode.advent:
        return Candle(height: 64, lit: adventCandlesLit(today) > 0 || adventCandlesAllowed(today) > 0, wax: const Color(0xFF7B5EA7));
      case SeasonMode.souls:
        return const Candle(height: 64, wax: Color(0xFFF4EEE2));
      case SeasonMode.christmas:
        return Stack(clipBehavior: Clip.none, children: [
          anim(emoji('⭐'), (w) => w.animate(onPlay: (c) => c.repeat()).rotate(duration: 6.seconds)),
          const Positioned(right: -6, top: -4, child: Twinkle(size: 14)),
        ]);
      case SeasonMode.easter:
        return AnimatedAsset('sunrise', width: 60, height: 60, fallback: anim(emoji('🌅'), (w) => w.animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: .9, end: 1.1, duration: 1.seconds)));
      case SeasonMode.sacredHeart:
        return AnimatedAsset('heart', width: 60, height: 60, fallback: anim(emoji('❤️'), (w) => w.animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: .9, end: 1.1, duration: 600.ms)));
      case SeasonMode.ordinary:
        return AnimatedAsset('leaf', width: 60, height: 60, fallback: anim(emoji('🌿'), (w) => w.animate(onPlay: (c) => c.repeat(reverse: true)).rotate(begin: -.05, end: .05, duration: 1400.ms)));
      case SeasonMode.lent:
        return anim(emoji('🫘'), (w) => w.animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: -4, end: 4, duration: 900.ms, curve: Curves.easeInOut));
      case SeasonMode.tet:
      case SeasonMode.rosary:
      case SeasonMode.joseph:
        return anim(emoji(mode.emoji), (w) => w.animate(onPlay: (c) => c.repeat(reverse: true)).rotate(begin: -.06, end: .06, alignment: Alignment.topCenter, duration: 1100.ms));
      case SeasonMode.may:
        return Stack(clipBehavior: Clip.none, children: [
          anim(emoji('🌸'), (w) => w.animate(onPlay: (c) => c.repeat()).rotate(duration: 8.seconds)),
          const Positioned(right: -6, bottom: 0, child: Twinkle(size: 12)),
        ]);
    }
  }
}
