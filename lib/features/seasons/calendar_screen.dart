import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../rewards/pilgrim_map.dart' show sacramentEmoji;
import '../rewards/reward_common.dart';
import '../rewards/saints_album.dart';
import 'lit_color.dart';

const _monthNames = ['', 'Tháng Một', 'Tháng Hai', 'Tháng Ba', 'Tháng Tư', 'Tháng Năm', 'Tháng Sáu', 'Tháng Bảy', 'Tháng Tám',
  'Tháng Chín', 'Tháng Mười', 'Tháng Mười Một', 'Tháng Mười Hai'];

String? _mmddOf(String? s) => s == null ? null : RegExp(r'\d{1,2}-\d{1,2}$').firstMatch(s)?.group(0)?.padLeft(5, '0');

/// Ngày đặc biệt của con (#89): sinh nhật, rửa tội, bổn mạng, ngày lãnh bí tích.
List<(String, String)> personalDays(DateTime d) {
  final p = AppState.i.active;
  if (p == null) return const [];
  final g = p.ageGroup;
  final key = mmdd(d);
  final out = <(String, String)>[];
  if (_mmddOf(p.birthday) == key) out.add(('🎂', 'Sinh nhật của ${g.you}'));
  if (_mmddOf(p.baptismDate) == key) out.add(('💧', 'Kỷ niệm ngày ${g.you} được rửa tội'));
  final patron = p.patronFeast ?? (p.patronSaintId == null ? null : Content.i.saint(p.patronSaintId!)?.feast);
  if (_mmddOf(patron) == key) out.add(('😇', 'Lễ thánh bổn mạng của ${g.you}'));
  if (p.sacramentDate == ymd(d)) out.add((sacramentEmoji(g), 'Ngày ${g.you} lãnh ${g.sacramentGoal}'));
  return out;
}

String rankLabel(String rank) => switch (rank) {
      'solemnity' => 'Lễ trọng',
      'feast' => 'Lễ kính',
      _ => 'Lễ nhớ',
    };

/// Lịch phụng vụ (#12): mỗi ngày tô màu áo lễ, đánh dấu lễ trọng, Tết và ngày đặc biệt của con.
class LiturgicalCalendarScreen extends StatefulWidget {
  const LiturgicalCalendarScreen({super.key});
  @override
  State<LiturgicalCalendarScreen> createState() => _LiturgicalCalendarScreenState();
}

class _LiturgicalCalendarScreenState extends State<LiturgicalCalendarScreen> {
  late DateTime _month = DateTime(AppState.i.today.year, AppState.i.today.month);
  int _dir = 1;

  void _go(int delta) => setState(() {
        _dir = delta;
        _month = DateTime(_month.year, _month.month + delta);
      });

  void _openDay(DateTime d) {
    final g = AppState.i.group;
    final lit = Liturgy.of(d);
    final saints = Content.i.saintsOn(d);
    final mine = personalDays(d);
    showAppSheet(
      context,
      child: Builder(
        builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: lit.color.color, shape: BoxShape.circle),
              child: Text('${d.day}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
            ).animate().scale(begin: const Offset(.4, .4), curve: Curves.elasticOut, duration: 600.ms),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(lit.headline, style: Theme.of(ctx).textTheme.titleLarge),
                Text('${weekdayName(d)}, ${d.day}/${d.month}/${d.year}', style: Theme.of(ctx).textTheme.bodyMedium),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ColorChip(lit.season.label, color: lit.color.color, emoji: lit.season.emoji),
            if (lit.week > 0) ColorChip('Tuần ${roman(lit.week)}', color: lit.color.color),
            ColorChip('Áo lễ ${lit.color.label.toLowerCase()}', color: lit.color.color),
            ColorChip('Năm Chúa Nhật ${lit.sundayCycle}', color: AppColors.grape),
            ColorChip('Năm ngày thường ${lit.weekdayCycle}', color: AppColors.grape),
          ]),
          if (lit.feast != null) ...[
            const SizedBox(height: 12),
            Text('${rankLabel(lit.feast!.rank)}: ${lit.feast!.name}', style: Theme.of(ctx).textTheme.titleMedium),
          ],
          if (lit.feast != null && lit.title != lit.headline) Text(lit.title, style: Theme.of(ctx).textTheme.bodyMedium),
          if (lit.special != null) ...[
            const SizedBox(height: 8),
            Text('🧧 ${lit.special}', style: Theme.of(ctx).textTheme.titleMedium),
          ],
          if (lit.month != null) ...[
            const SizedBox(height: 8),
            Text('${lit.month!.emoji} ${lit.month!.title}', style: Theme.of(ctx).textTheme.bodyLarge),
          ],
          for (final (e, t) in mine) ...[
            const SizedBox(height: 8),
            Text('$e $t', style: Theme.of(ctx).textTheme.titleMedium),
          ],
          const SizedBox(height: 10),
          Text(litMeaning(lit.color, g), style: Theme.of(ctx).textTheme.bodyMedium),
          if (saints.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final s in saints)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TapCard(
                  compact: true,
                  emoji: s.emoji,
                  title: s.name,
                  subtitle: s.title,
                  onTap: () {
                    Navigator.pop(ctx);
                    openSaint(context, s);
                  },
                ),
              ),
          ],
          const SizedBox(height: 12),
          BigButton('Đóng', outlined: true, onPressed: () => Navigator.pop(ctx)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = AppState.i.today;
    final isCurrent = _month.year == today.year && _month.month == today.month;
    final off = motionOff(context);
    final highlights = _highlights(_month);
    return AppPage(
      title: 'Lịch phụng vụ',
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
      children: [
        Row(children: [
          IconButton(key: const Key('cal-prev'), tooltip: 'Tháng trước', onPressed: () => _go(-1), icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: off ? 0 : 300),
              child: Text('${_monthNames[_month.month]}, ${_month.year}',
                  key: ValueKey(_month), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          IconButton(key: const Key('cal-next'), tooltip: 'Tháng sau', onPressed: () => _go(1), icon: const Icon(Icons.chevron_right_rounded)),
        ]),
        if (!isCurrent)
          Center(
            child: TextButton.icon(
              key: const Key('cal-today'),
              onPressed: () => setState(() {
                _dir = _month.isAfter(today) ? -1 : 1;
                _month = DateTime(today.year, today.month);
              }),
              icon: const Icon(Icons.today_rounded),
              label: const Text('Về hôm nay'),
            ),
          ),
        const SizedBox(height: 6),
        Row(children: [
          for (final w in const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'])
            Expanded(
              child: Center(
                child: Text(w,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: w == 'CN' ? const Color(0xFFD64545) : null)),
              ),
            ),
        ]),
        const SizedBox(height: 4),
        GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -200) _go(1);
            if (v > 200) _go(-1);
          },
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: off ? 0 : 350),
            transitionBuilder: (child, a) {
              final incoming = child.key == ValueKey(_month);
              final begin = Offset((incoming ? .25 : -.25) * _dir, 0);
              return FadeTransition(
                opacity: a,
                child: SlideTransition(position: Tween(begin: begin, end: Offset.zero).animate(a), child: child),
              );
            },
            layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, if (current != null) current]),
            child: _MonthGrid(key: ValueKey(_month), month: _month, today: today, onTap: _openDay),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in LitColor.values) ColorChip(c.label, color: c.color),
          const ColorChip('Lễ trọng', color: AppColors.gold, emoji: '★'),
          const ColorChip('Tết', color: Color(0xFFD64545), emoji: '🧧'),
          const ColorChip('Ngày của con', color: AppColors.grape, emoji: '🎂'),
        ]),
        if (highlights.isNotEmpty) ...[
          const SectionTitle('Những ngày lễ trong tháng', emoji: '⛪'),
          ...staggered([
            for (final (d, lit) in highlights)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openDay(d),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: lit.color.color.withValues(alpha: .2), shape: BoxShape.circle),
                      child: Text('${d.day}', style: Theme.of(context).textTheme.titleMedium),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(lit.special ?? lit.feast?.name ?? lit.headline, style: Theme.of(context).textTheme.titleSmall),
                        Text(
                          [
                            if (lit.feast != null) rankLabel(lit.feast!.rank),
                            for (final (_, t) in personalDays(d)) t,
                            'áo lễ ${lit.color.label.toLowerCase()}',
                          ].join(' · '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ],
      ],
    );
  }

  /// Lễ trọng/lễ kính, Tết, ngày của con trong tháng.
  List<(DateTime, LiturgicalDay)> _highlights(DateTime month) {
    final out = <(DateTime, LiturgicalDay)>[];
    final days = DateTime(month.year, month.month + 1, 0).day;
    for (var k = 1; k <= days; k++) {
      final d = DateTime(month.year, month.month, k);
      final lit = Liturgy.of(d);
      final big = lit.feast != null && lit.feast!.rank != 'memorial';
      if (big || lit.special != null || personalDays(d).isNotEmpty) out.add((d, lit));
    }
    return out;
  }
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final DateTime today;
  final ValueChanged<DateTime> onTap;
  const _MonthGrid({super.key, required this.month, required this.today, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final offset = first.weekday - 1;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((offset + days) / 7).ceil();
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cellH = MediaQuery.textScalerOf(context).scale(1) > 1.1 ? 60.0 : 56.0;
    return Column(children: [
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(
              child: Builder(builder: (context) {
                final n = r * 7 + c - offset + 1;
                if (n < 1 || n > days) return SizedBox(height: cellH);
                final d = DateTime(month.year, month.month, n);
                final lit = Liturgy.of(d);
                final col = lit.color.color;
                final isToday = d == today;
                final mine = personalDays(d);
                final solemn = lit.feast?.rank == 'solemnity';
                final marks = [
                  if (solemn) '★',
                  if (lit.special != null) '🧧',
                  for (final (e, _) in mine) e,
                ];
                return Semantics(
                  button: true,
                  label: '${d.day}/${d.month}: ${lit.headline}',
                  child: GestureDetector(
                    key: Key('cal-day-${ymd(d)}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(d),
                    child: Container(
                      height: cellH,
                      margin: const EdgeInsets.all(1.5),
                      decoration: BoxDecoration(
                        color: col.withValues(alpha: dark ? .22 : (lit.color == LitColor.white ? .14 : .16)),
                        borderRadius: BorderRadius.circular(10),
                        border: isToday ? Border.all(color: scheme.primary, width: 2.5) : null,
                      ),
                      child: Stack(children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(color: col, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10))),
                          ),
                        ),
                        Positioned.fill(
                          bottom: 4,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Text('$n',
                                    style: TextStyle(
                                      fontWeight: isToday || d.weekday == DateTime.sunday || solemn ? FontWeight.w800 : FontWeight.w600,
                                      fontSize: 15,
                                      color: d.weekday == DateTime.sunday ? const Color(0xFFD64545) : null,
                                    )),
                                if (marks.isNotEmpty)
                                  Text(marks.take(2).join(), style: TextStyle(fontSize: 10, color: solemn ? const Color(0xFFB8860B) : null)),
                              ]),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                );
              }),
            ),
        ]),
    ]);
  }
}
