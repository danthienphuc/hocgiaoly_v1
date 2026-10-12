// #8 Bộ kinh nguyện: Kinh nền tảng, Phần Bổn, Kinh sáng / tối, Kính Đức Mẹ, các kinh khác;
// lối vào Lần hạt Mân Côi, Đàng Thánh Giá, Kinh 5 ngón tay. Với 🐑 chỉ hiện trước kinh nền tảng.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart';
import '../learn/learn_widgets.dart';
import 'five_finger_screen.dart';
import 'prayer_detail.dart';
import 'rosary_screen.dart';
import 'stations_screen.dart';

class PrayersScreen extends StatefulWidget {
  const PrayersScreen({super.key});
  @override
  State<PrayersScreen> createState() => _PrayersScreenState();
}

class _PrayersScreenState extends State<PrayersScreen> {
  bool _more = false;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final g = AppState.i.group;
    final groups = groupedPrayers();
    final showAll = !g.isKid || _more;
    final q = foldVi(_q.trim());
    bool match(Prayer p) => q.isEmpty || foldVi(p.title).contains(q) || foldVi(p.text).contains(q);

    final sections = <Widget>[];
    for (final grp in PrayerGroup.values) {
      if (!showAll && grp != PrayerGroup.foundational) continue;
      final list = groups[grp]!.where(match).toList();
      if (list.isEmpty) continue;
      sections.add(SectionTitle(grp.title, emoji: grp.emoji));
      for (final p in list) {
        sections.add(Padding(padding: const EdgeInsets.only(bottom: 10), child: _tile(context, p, grp, g)));
      }
    }

    return AppPage(
      title: 'Kinh nguyện',
      children: [
        if (g.showMascot)
          GuideSays(g.isKid
              ? 'Mình cùng đọc kinh với Chúa nhé! Chạm vào một kinh để đọc, chạm cái loa để nghe.'
              : 'Chọn một kinh để đọc, nghe đọc to, hoặc học thuộc.'),
        if (!g.isKid) ...[
          const SizedBox(height: 4),
          TextField(
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded), hintText: 'Tìm kinh (gõ không dấu cũng được)'),
            onChanged: (v) => setState(() => _q = v),
          ),
        ],
        const SizedBox(height: 14),
        if (q.isEmpty)
          TileGrid(tiles: [
            SquareTile(
              emoji: '📿',
              title: 'Lần hạt Mân Côi',
              subtitle: g.isKid ? 'Từng hạt với Mẹ' : 'Dẫn từng chục',
              color: const Color(0xFFE76F8A),
              onTap: () => pushPage(context, const RosaryScreen()),
            ),
            SquareTile(
              emoji: '✋',
              title: 'Kinh 5 ngón tay',
              subtitle: 'Cầu cho mọi người',
              color: const Color(0xFFF2A65A),
              onTap: () => pushPage(context, const FiveFingerScreen()),
            ),
            if (!g.isKid || _more)
              SquareTile(
                emoji: '✝️',
                title: 'Đàng Thánh Giá',
                subtitle: '14 chặng',
                color: const Color(0xFF7B5EA7),
                onTap: () => pushPage(context, const StationsScreen()),
              ),
          ]),
        ...sections,
        if (sections.isEmpty && q.isNotEmpty) const EmptyHint(emoji: '🔎', text: 'Không tìm thấy kinh nào.'),
        if (g.isKid)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 300)),
              child: _more
                  ? BigButton('Thu gọn',
                      key: const ValueKey('less'),
                      emoji: '🔼',
                      outlined: true,
                      onPressed: () => setState(() => _more = false))
                  : BigButton('Xem thêm kinh',
                      key: const ValueKey('more'),
                      emoji: '📖',
                      outlined: true,
                      onPressed: () => setState(() => _more = true)),
            ),
          ),
      ],
    );
  }

  Widget _tile(BuildContext context, Prayer p, PrayerGroup grp, AgeGroup g) {
    final memorized = AppState.i.progress.memorized.contains(p.id);
    final prayed = AppState.i.todayLog.prayed.contains(p.id);
    final first = p.text.split('\n').first;
    return Hero(
      tag: 'prayer-${p.id}',
      flightShuttleBuilder: (_, a, __, ___, ____) => FadeTransition(
        opacity: a,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(color: grp.color.withValues(alpha: .18), borderRadius: BorderRadius.circular(16)),
          child: Text(grp.emoji, style: const TextStyle(fontSize: 26)),
        ),
      ),
      child: TapCard(
        emoji: grp.emoji,
        color: grp.color,
        compact: !g.isKid,
        title: p.title,
        subtitle: memorized ? '🌻 Đã thuộc' : (g.isKid ? null : shorten(first, 70)),
        trailing:
            prayed ? const Text('🌸', style: TextStyle(fontSize: 22)).animate().scale(curve: Curves.elasticOut) : null,
        onTap: () => pushPage(context, PrayerDetailScreen(prayerId: p.id)),
      ),
    );
  }
}
