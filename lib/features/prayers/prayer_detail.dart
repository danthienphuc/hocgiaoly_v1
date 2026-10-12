// Chi tiết một kinh (#8): văn bản to, phông dễ đọc, đọc to, học thuộc (#69 / #70 / thẻ #68),
// nút "Con đã đọc kinh này" ghi vào nhật ký cầu nguyện (một bông hoa thiêng mỗi ngày).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart';
import '../learn/learn_widgets.dart';
import '../learn/memorize_screen.dart';
import '../learn/review_cards.dart';
import '../kids_extras/karaoke.dart';

/// Nhóm kinh để hiển thị (thứ tự ưu tiên khi một kinh thuộc nhiều nhóm).
enum PrayerGroup { foundational, catechism, morning, evening, mary, other }

extension PrayerGroupX on PrayerGroup {
  String get title => switch (this) {
        PrayerGroup.foundational => 'Kinh nền tảng',
        PrayerGroup.catechism => 'Phần Bổn',
        PrayerGroup.morning => 'Kinh sáng',
        PrayerGroup.evening => 'Kinh tối',
        PrayerGroup.mary => 'Kính Đức Mẹ',
        PrayerGroup.other => 'Các kinh khác',
      };
  String get emoji => switch (this) {
        PrayerGroup.foundational => '✝️',
        PrayerGroup.catechism => '📜',
        PrayerGroup.morning => '🌅',
        PrayerGroup.evening => '🌙',
        PrayerGroup.mary => '🌹',
        PrayerGroup.other => '🙏',
      };
  Color get color => switch (this) {
        PrayerGroup.foundational => const Color(0xFFE9B949),
        PrayerGroup.catechism => const Color(0xFF7A5CFA),
        PrayerGroup.morning => const Color(0xFFF2A65A),
        PrayerGroup.evening => const Color(0xFF3E5BA9),
        PrayerGroup.mary => const Color(0xFFE76F8A),
        PrayerGroup.other => const Color(0xFF3BA776),
      };
}

const _maryIds = ['kinh_lay_nu_vuong', 'kinh_hay_nho', 'kinh_trong_cay', 'kinh_truyen_tin'];

PrayerGroup prayerGroupOf(Prayer p) {
  if (Prayer.foundational.contains(p.id)) return PrayerGroup.foundational;
  if (Prayer.catechismLists.contains(p.id)) return PrayerGroup.catechism;
  if (Prayer.morning.contains(p.id)) return PrayerGroup.morning;
  if (Prayer.evening.contains(p.id)) return PrayerGroup.evening;
  final t = foldVi(p.title);
  final mary = _maryIds.contains(p.id) || t.contains('me ') || t.contains('nu vuong') || t.contains('duc ba');
  if (mary) return PrayerGroup.mary;
  return PrayerGroup.other;
}

/// Các kinh theo nhóm, giữ thứ tự gợi ý trong các danh sách của [Prayer].
Map<PrayerGroup, List<Prayer>> groupedPrayers() {
  final out = {for (final g in PrayerGroup.values) g: <Prayer>[]};
  for (final p in Content.i.prayers) {
    out[prayerGroupOf(p)]!.add(p);
  }
  int order(List<String> ids, Prayer p) {
    final i = ids.indexOf(p.id);
    return i < 0 ? 99 : i;
  }

  out[PrayerGroup.foundational]!.sort((a, b) => order(Prayer.foundational, a).compareTo(order(Prayer.foundational, b)));
  out[PrayerGroup.catechism]!
      .sort((a, b) => order(Prayer.catechismLists, a).compareTo(order(Prayer.catechismLists, b)));
  out[PrayerGroup.morning]!.sort((a, b) => order(Prayer.morning, a).compareTo(order(Prayer.morning, b)));
  out[PrayerGroup.evening]!.sort((a, b) => order(Prayer.evening, a).compareTo(order(Prayer.evening, b)));
  return out;
}

class PrayerDetailScreen extends StatefulWidget {
  final String prayerId;
  const PrayerDetailScreen({super.key, required this.prayerId});
  @override
  State<PrayerDetailScreen> createState() => _PrayerDetailScreenState();
}

class _PrayerDetailScreenState extends State<PrayerDetailScreen> {
  static const _fontKey = 'prayerFontScale';
  int _flowerTick = 0;

  double get _scale => (AppState.i.extraGet<num>(_fontKey) ?? 1.0).toDouble().clamp(.85, 1.6);

  void _setScale(double v) {
    AppState.i.extraSet(_fontKey, double.parse(v.clamp(.85, 1.6).toStringAsFixed(2)));
    setState(() {});
  }

  void _prayed() {
    HapticFeedback.mediumImpact();
    AppState.i.logPrayer(widget.prayerId);
    setState(() => _flowerTick++);
  }

  @override
  Widget build(BuildContext context) {
    final p = Content.i.prayer(widget.prayerId);
    if (p == null) {
      return const AppPage(title: 'Kinh', children: [EmptyHint(emoji: '🔎', text: 'Không tìm thấy kinh này.')]);
    }
    final g = AppState.i.group;
    final group = prayerGroupOf(p);
    final memorized = AppState.i.progress.memorized.contains(p.id);
    final prayedToday = AppState.i.todayLog.prayed.contains(p.id);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final size = (g.readingSize + 2) * _scale;
    final lines = p.text.split('\n').where((l) => l.trim().isNotEmpty).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [Padding(padding: const EdgeInsets.only(right: 8), child: SpeakButton(p.text, size: 44))],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
              Row(children: [
                Hero(
                  tag: 'prayer-${p.id}',
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: group.color.withValues(alpha: .18), borderRadius: BorderRadius.circular(16)),
                    child: Text(group.emoji, style: const TextStyle(fontSize: 26)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(group.title, style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 4),
                    Row(children: [
                      LeitnerDots(AppState.i.boxOf(p.id)),
                      if (memorized) ...[
                        const SizedBox(width: 8),
                        const Text('🌻 Đã thuộc').animate().fadeIn().scale(curve: Curves.elasticOut),
                      ],
                    ]),
                  ]),
                ),
                IconButton(
                  tooltip: 'Chữ nhỏ hơn',
                  onPressed: _scale > .86 ? () => _setScale(_scale - .1) : null,
                  icon: const Text('A−', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  tooltip: 'Chữ to hơn',
                  onPressed: _scale < 1.59 ? () => _setScale(_scale + .1) : null,
                  icon: const Text('A+', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                ),
              ]),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF221D30) : AppColors.cream,
                  borderRadius: BorderRadius.circular(AppSpace.radius),
                  border: Border.all(color: group.color.withValues(alpha: .35)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (var i = 0; i < lines.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _line(context, lines[i], size, scheme, g),
                    )
                        .animate(delay: motion(context, Duration(milliseconds: 40 * (i < 15 ? i : 15))))
                        .fadeIn(duration: motion(context, 350.ms))
                        .slideY(begin: .1),
                ]),
              ),
              SectionTitle(g.isTeen ? 'Học thuộc' : 'Học thuộc kinh này', emoji: '🌗'),
              TileGrid(tiles: [
                SquareTile(
                  emoji: '🌗',
                  title: 'Chữ mờ dần',
                  subtitle: '5 lượt',
                  color: const Color(0xFF7A5CFA),
                  onTap: () =>
                      pushPage(context, MemorizeScreen(itemId: p.id)).then((_) => mounted ? setState(() {}) : null),
                ),
                if (!g.isKid)
                  SquareTile(
                    emoji: '🔤',
                    title: 'Chữ cái đầu',
                    subtitle: 'Nhớ lại cả câu',
                    color: const Color(0xFF3E8ED0),
                    onTap: () => pushPage(context, MemorizeScreen(itemId: p.id, firstLetters: true))
                        .then((_) => mounted ? setState(() {}) : null),
                  ),
                // #58 Đọc theo kiểu karaoke — chữ sáng theo giọng đọc.
                SquareTile(
                  key: const ValueKey('prayer-karaoke'),
                  emoji: '🎤',
                  title: g.isKid ? 'Đọc theo' : 'Chữ chạy',
                  subtitle: 'Karaoke',
                  color: const Color(0xFFE9B949),
                  onTap: () => pushPage(context, KaraokeScreen(prayerId: p.id)),
                ),
                SquareTile(
                  emoji: '🃏',
                  title: 'Thẻ ôn',
                  subtitle: 'Hộp Leitner',
                  color: const Color(0xFFF2A65A),
                  onTap: () => pushPage(context, ReviewCardsScreen(cardIds: [p.id], limit: 1, title: p.title))
                      .then((_) => mounted ? setState(() {}) : null),
                ),
              ]),
            ]),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 350)),
              child: prayedToday
                  ? BigButton(g.isTeen ? 'Đã đọc hôm nay 🌸' : 'Con đã dâng kinh này hôm nay 🌸',
                      key: const ValueKey('done'), outlined: true, onPressed: null)
                  : BigButton(g.isTeen ? 'Tôi đã đọc kinh này' : 'Con đã đọc kinh này',
                      key: const ValueKey('todo'), emoji: '🙏', onPressed: _prayed),
            ),
            if (_flowerTick > 0 && !reduceMotionOf(context))
              Positioned(
                top: -10,
                child: IgnorePointer(
                  child: const Text('🌸 +1', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900))
                      .animate(key: ValueKey('flower$_flowerTick'))
                      .moveY(begin: 0, end: -110, duration: 1100.ms, curve: Curves.easeOutCubic)
                      .scaleXY(begin: .6, end: 1.3, duration: 600.ms)
                      .then()
                      .fadeOut(duration: 400.ms),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _line(BuildContext context, String line, double size, ColorScheme scheme, AgeGroup g) {
    final t = line.trim();
    final leader = t.startsWith('–') || t.startsWith('-');
    final response = t.startsWith('+');
    final body = (leader || response) ? t.substring(1).trim() : t;
    final style = TextStyle(fontSize: size, height: 1.55, fontWeight: response ? FontWeight.w700 : FontWeight.w500);
    final text = ReadAloudText(body, style: style);
    if (!leader && !response) return text;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        margin: EdgeInsets.only(top: size * .25, right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: (response ? scheme.tertiary : scheme.primary).withValues(alpha: .15),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(response ? 'Thưa' : 'Xướng', style: Theme.of(context).textTheme.labelSmall),
      ),
      Expanded(child: text),
    ]);
  }
}
