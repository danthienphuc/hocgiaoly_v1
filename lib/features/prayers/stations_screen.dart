// Đàng Thánh Giá 14 chặng (Mùa Chay #93): lật từng chặng như lật trang sách (hoạt cảnh 3D).
// Tên chặng và lời kinh lấy từ seasons.json (theo sách giáo phận đang dùng); nếu chưa có thì báo đang soạn.
// Đi hết 14 chặng → huy hiệu "Đàng Thánh Giá" (#103).
import 'dart:math';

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
import '../learn/learn_common.dart';
import '../learn/learn_widgets.dart';

class StationsScreen extends StatefulWidget {
  const StationsScreen({super.key});
  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> {
  late final List<Station> _stations = [...Content.i.seasons.stations]..sort((a, b) => a.n.compareTo(b.n));
  final PageController _pages = PageController();
  int _page = 0;
  final Set<int> _seen = {0};
  bool _finished = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int i) {
    final t = i.clamp(0, _stations.length - 1);
    HapticFeedback.selectionClick();
    if (reduceMotionOf(context)) {
      _pages.jumpToPage(t);
    } else {
      _pages.animateToPage(t, duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    }
  }

  void _finish() {
    final missing = [
      for (var i = 0; i < _stations.length; i++)
        if (!_seen.contains(i)) i
    ];
    if (missing.isNotEmpty) {
      _go(missing.first);
      return;
    }
    HapticFeedback.mediumImpact();
    final g = AppState.i.group;
    if (AppState.i.extraGet<bool>('stationsDone') != true) {
      AppState.i.extraSet('stationsDone', true);
    }
    AppState.i.celebrate(
        '✝️', g.isTeen ? 'Đã đi hết 14 chặng' : 'Con đã đi hết 14 chặng!', 'Cảm ơn Chúa Giêsu đã yêu thương chúng ta.');
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    if (_stations.isEmpty) {
      return AppPage(title: 'Đàng Thánh Giá', children: [
        const SizedBox(height: 24),
        Center(child: Candle(height: 120, wax: Theme.of(context).colorScheme.primary)),
        const EmptyHint(emoji: '✝️', text: 'Nội dung 14 chặng Đàng Thánh Giá đang được soạn theo sách của giáo phận.'),
        GuideSays(g.isTeen
            ? 'Trong lúc chờ, bạn có thể cùng gia đình đi Đàng Thánh Giá ở nhà thờ chiều thứ Sáu.'
            : 'Trong lúc chờ, con cùng bố mẹ đi Đàng Thánh Giá ở nhà thờ chiều thứ Sáu nhé.'),
      ]);
    }
    final scheme = Theme.of(context).colorScheme;
    final last = _page >= _stations.length - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Đàng Thánh Giá')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Wrap(alignment: WrapAlignment.center, spacing: 4, runSpacing: 4, children: [
                  for (var i = 0; i < _stations.length; i++)
                    GestureDetector(
                      onTap: () => _go(i),
                      child: AnimatedContainer(
                        duration: motion(context, const Duration(milliseconds: 300)),
                        width: i == _page ? 26 : 18,
                        height: 18,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == _page
                              ? scheme.primary
                              : _seen.contains(i)
                                  ? scheme.primary.withValues(alpha: .45)
                                  : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text('✝',
                            style: TextStyle(fontSize: 10, color: _seen.contains(i) ? Colors.white : Colors.white70)),
                      ),
                    ),
                ]),
              ),
              Expanded(
                child: _finished
                    ? _done(context, g)
                    : PageView.builder(
                        controller: _pages,
                        itemCount: _stations.length,
                        onPageChanged: (i) => setState(() {
                          _page = i;
                          _seen.add(i);
                        }),
                        itemBuilder: (context, i) => AnimatedBuilder(
                          animation: _pages,
                          builder: (context, child) {
                            var delta = 0.0;
                            if (_pages.hasClients && _pages.position.haveDimensions) {
                              delta = (_pages.page ?? _page.toDouble()) - i;
                            } else {
                              delta = (_page - i).toDouble();
                            }
                            delta = delta.clamp(-1.0, 1.0);
                            return Opacity(
                              opacity: (1 - delta.abs() * .6).clamp(0.0, 1.0),
                              child: Transform(
                                alignment: delta > 0 ? Alignment.centerRight : Alignment.centerLeft,
                                transform: Matrix4.identity()
                                  ..setEntry(3, 2, .0015)
                                  ..rotateY(delta * pi / 2.6),
                                child: child,
                              ),
                            );
                          },
                          child: _stationCard(context, _stations[i], i, g),
                        ),
                      ),
              ),
            ]),
          ),
        ),
      ),
      bottomNavigationBar: _finished
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(children: [
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(56, 56)),
                      onPressed: _page > 0 ? () => _go(_page - 1) : null,
                      child: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: last
                        ? BigButton(
                            _seen.length >= _stations.length ? 'Xong Đàng Thánh Giá' : 'Đi các chặng còn lại',
                            emoji: '✝️',
                            onPressed: _finish,
                          )
                        : BigButton('Chặng ${_stations[_page + 1].n}', emoji: '➡️', onPressed: () => _go(_page + 1)),
                  ),
                ]),
              ),
            ),
    );
  }

  Widget _stationCard(BuildContext context, Station s, int i, AgeGroup g) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors:
                dark ? [const Color(0xFF2D2342), const Color(0xFF1C1828)] : [const Color(0xFFF3ECFA), AppColors.paper],
          ),
          border: Border.all(color: const Color(0xFF7B5EA7).withValues(alpha: .35)),
          boxShadow: dark
              ? null
              : [
                  BoxShadow(
                      color: const Color(0xFF7B5EA7).withValues(alpha: .15),
                      blurRadius: 20,
                      offset: const Offset(0, 10))
                ],
        ),
        child: ListView(padding: const EdgeInsets.all(18), children: [
          Row(children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Color(0xFF7B5EA7), shape: BoxShape.circle),
              child: Text('${s.n}',
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text('Chặng ${s.n}', style: Theme.of(context).textTheme.labelLarge)),
            if (s.prayer.isNotEmpty || s.title.isNotEmpty)
              SpeakButton('Chặng ${s.n}. ${s.title}. ${s.prayer}', size: 44),
          ]),
          const SizedBox(height: 14),
          Text(s.title, style: Theme.of(context).textTheme.headlineSmall)
              .animate(key: ValueKey('t$i'))
              .fadeIn(duration: motion(context, 400.ms))
              .slideY(begin: .2),
          const SizedBox(height: 10),
          Center(
            child: const Text('✝️', style: TextStyle(fontSize: 48))
                .animate(onPlay: (c) => reduceMotionOf(context) ? null : c.repeat(reverse: true))
                .scaleXY(begin: .95, end: 1.05, duration: 1600.ms, curve: Curves.easeInOut),
          ),
          const SizedBox(height: 10),
          if (s.prayer.isNotEmpty)
            Text(s.prayer,
                style: TextStyle(fontSize: g.readingSize, height: 1.55, color: dark ? Colors.white : AppColors.ink)),
          const SizedBox(height: 12),
          Text(
            g.isTeen
                ? 'Dừng lại một chút trước chặng này.'
                : 'Con dừng lại một chút, nhìn Chúa Giêsu và nói lời yêu mến Chúa.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.primary, fontStyle: FontStyle.italic),
          ),
        ]),
      ),
    );
  }

  Widget _done(BuildContext context, AgeGroup g) => ListView(padding: const EdgeInsets.all(16), children: [
        DoneView(
          emoji: '✝️',
          title: g.isTeen ? 'Đã đi hết 14 chặng.' : 'Con đã đi hết 14 chặng!',
          subtitle: g.isTeen
              ? 'Mang Thánh Giá của mình hôm nay với tình yêu.'
              : 'Hôm nay con làm một việc nhỏ để an ủi Chúa Giêsu nhé.',
          actions: [BigButton('Xong', emoji: '✅', onPressed: () => Navigator.of(context).maybePop())],
        ),
      ]);
}
