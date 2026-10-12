import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/app_state.dart';
import '../../core/liturgy.dart';
import '../../ui/widgets.dart';
import '../rewards/reward_common.dart';
import 'advent.dart';
import 'calendar_screen.dart';
import 'christmas.dart';
import 'easter.dart';
import 'lent.dart';
import 'lit_color.dart';
import 'months.dart';
import 'season_mode.dart';
import 'tet.dart';

/// Trải nghiệm mùa phụng vụ (#91–#97). Tự chọn theo hôm nay (mùa + tháng + Tết);
/// thanh chọn phía trên cho xem các mùa khác.
class SeasonScreen extends StatefulWidget {
  final SeasonMode? initial;
  const SeasonScreen({super.key, this.initial});
  @override
  State<SeasonScreen> createState() => _SeasonScreenState();
}

class _SeasonScreenState extends State<SeasonScreen> {
  late SeasonMode _mode = widget.initial ?? primaryMode(AppState.i.today);
  final _chipKeys = {for (final m in SeasonMode.values) m: GlobalKey()};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollChip(jump: true));
  }

  void _scrollChip({bool jump = false}) {
    final ctx = _chipKeys[_mode]?.currentContext;
    if (ctx == null || !mounted) return;
    Scrollable.ensureVisible(ctx,
        alignment: .5, duration: jump || motionOff(context) ? Duration.zero : const Duration(milliseconds: 350));
  }

  void _select(SeasonMode m) {
    if (m == _mode) return;
    setState(() => _mode = m);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollChip());
  }

  String? _previewNote(SeasonMode m, DateTime today) {
    final y = today.year;
    return switch (m) {
      SeasonMode.advent => 'Mùa Vọng bắt đầu ${dayMonth(nextAdvent(today))}.',
      SeasonMode.christmas => 'Mùa Giáng Sinh bắt đầu 25/12.',
      SeasonMode.lent => 'Mùa Chay bắt đầu ${dayMonth(lentDays(lentYearFor(today)).first)}.',
      SeasonMode.easter => 'Phục Sinh: ${dayMonth(easterFor(today))}.',
      SeasonMode.tet => () {
          final t = Liturgy.tet(y);
          final next = t != null && !today.isAfter(t.add(const Duration(days: 6))) ? t : Liturgy.tet(y + 1);
          return next == null ? 'Tết Nguyên Đán.' : 'Mùng Một Tết: ${dayMonth(next)}/${next.year}.';
        }(),
      SeasonMode.ordinary => null,
      _ => 'Trải nghiệm này dành cho tháng ${m.month}.',
    };
  }

  Widget _body(SeasonMode m, DateTime today) => switch (m) {
        SeasonMode.advent => AdventView(today: today),
        SeasonMode.christmas => ChristmasView(today: today),
        SeasonMode.lent => LentView(today: today),
        SeasonMode.easter => EasterView(today: today),
        SeasonMode.ordinary => OrdinaryView(today: today),
        SeasonMode.tet => TetView(today: today),
        SeasonMode.joseph => JosephView(today: today),
        SeasonMode.may => MayView(today: today),
        SeasonMode.sacredHeart => SacredHeartView(today: today),
        SeasonMode.rosary => RosaryMonthView(today: today),
        SeasonMode.souls => SoulsView(today: today),
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final today = s.today;
        final active = activeModes(today);
        final lit = Liturgy.of(today);
        final note = active.contains(_mode) ? null : _previewNote(_mode, today);
        return AppPage(
          title: '${_mode.emoji} ${_mode.label}',
          actions: [
            IconButton(
              key: const Key('open-calendar'),
              tooltip: 'Lịch phụng vụ',
              icon: const Icon(Icons.calendar_month_rounded),
              onPressed: () => pushPage(context, const LiturgicalCalendarScreen()),
            ),
          ],
          children: [
            _TodayStrip(lit: lit),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final m in seasonModeOrder)
                    Padding(
                      key: _chipKeys[m],
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: Key('mode-${m.name}'),
                        selected: m == _mode,
                        onSelected: (_) => _select(m),
                        selectedColor: m.color.withValues(alpha: .25),
                        avatar: active.contains(m) ? Icon(Icons.circle, size: 10, color: m.color) : null,
                        label: Text('${m.emoji} ${m.label}'),
                      ),
                    ),
                ],
              ),
            ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Đang xem trước · $note', style: Theme.of(context).textTheme.bodyMedium),
              ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: Duration(milliseconds: motionOff(context) ? 0 : 420),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, if (current != null) current]),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(a), child: child),
              ),
              child: KeyedSubtree(key: ValueKey(_mode), child: _body(_mode, today)),
            ),
            const SectionTitle('Màu áo lễ', emoji: '🎨'),
            LitColorCard(date: today),
          ],
        );
      },
    );
  }
}

/// Dải nhỏ đầu trang: hôm nay là ngày gì trong năm phụng vụ.
class _TodayStrip extends StatelessWidget {
  final LiturgicalDay lit;
  const _TodayStrip({required this.lit});
  @override
  Widget build(BuildContext context) {
    final c = lit.color.color;
    final off = motionOff(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(colors: [c.withValues(alpha: .22), c.withValues(alpha: .04)]),
      ),
      child: Row(children: [
        Container(width: 14, height: 14, decoration: BoxDecoration(color: c, shape: BoxShape.circle))
            .animate(onPlay: (ctl) => off ? null : ctl.repeat(reverse: true))
            .scaleXY(begin: .8, end: 1.15, duration: 900.ms),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(lit.headline, style: Theme.of(context).textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
            Text('${lit.season.label} · áo lễ ${lit.color.label.toLowerCase()} · năm ${lit.sundayCycle}/${lit.weekdayCycle}',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      ]),
    );
  }
}
