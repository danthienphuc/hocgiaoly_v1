import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../ui/anim/confetti.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'reward_common.dart';

const _greyscale = ColorFilter.matrix([
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
]);

const _martyrRed = Color(0xFFD64545);

/// "MM-DD" → "dd/MM".
String feastLabel(String feast) {
  final p = feast.split('-');
  return p.length == 2 ? '${int.tryParse(p[1]) ?? p[1]}/${int.tryParse(p[0]) ?? p[0]}' : feast;
}

/// Vị thánh mừng kính hôm nay, hoặc vị sắp tới gần nhất. Trả về (thánh, ngày lễ, là hôm nay?).
(Saint, DateTime, bool)? saintOfDayOrNext(DateTime today) {
  final todays = Content.i.saintsOn(today);
  if (todays.isNotEmpty) {
    final patron = AppState.i.active?.patronSaintId;
    final pick = todays.firstWhere((s) => s.id == patron,
        orElse: () => todays.firstWhere((s) => s.vietnamese, orElse: () => todays.first));
    return (pick, dateOnly(today), true);
  }
  (Saint, DateTime)? best;
  for (final s in Content.i.saints) {
    final d = nextOccurrence(s.feast, today);
    if (d == null) continue;
    if (best == null || d.isBefore(best.$2)) best = (s, d);
  }
  return best == null ? null : (best.$1, best.$2, false);
}

enum _Filter { all, vietnam, opened }

/// Album Thẻ Các Thánh (#100). Không ngẫu nhiên: thẻ nào cũng mở bằng việc ĐỌC hạnh thánh.
/// 🔥: "Những người đi trước" — danh sách bài đọc ngắn, không gọi là album.
class SaintsAlbumScreen extends StatefulWidget {
  final bool vietnamOnly;
  const SaintsAlbumScreen({super.key, this.vietnamOnly = false});
  @override
  State<SaintsAlbumScreen> createState() => _SaintsAlbumScreenState();
}

class _SaintsAlbumScreenState extends State<SaintsAlbumScreen> {
  late _Filter _filter = widget.vietnamOnly ? _Filter.vietnam : _Filter.all;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final title = g == AgeGroup.monDe ? 'Những người đi trước' : 'Album Thẻ Các Thánh';
        final saints = [...Content.i.saints]..sort((a, b) => a.feast.compareTo(b.feast));
        if (saints.isEmpty) {
          return AppPage(title: title, children: const [
            SizedBox(height: 16),
            ContentPending('Hạnh các thánh', emoji: '😇'),
          ]);
        }
        final opened = s.progress.saints;
        final openedCount = saints.where((x) => opened.contains(x.id)).length;
        final patron = s.active?.patronSaintId == null ? null : Content.i.saint(s.active!.patronSaintId!);
        final todayIds = Content.i.saintsOn(s.today).map((x) => x.id).toSet();
        final filtered = switch (_filter) {
          _Filter.all => saints,
          _Filter.vietnam => saints.where((x) => x.vietnamese).toList(),
          _Filter.opened => saints.where((x) => opened.contains(x.id)).toList(),
        };
        // Vị thánh hôm nay lên đầu album.
        final shown = [
          ...filtered.where((x) => todayIds.contains(x.id)),
          ...filtered.where((x) => !todayIds.contains(x.id)),
        ];
        final intro = g == AgeGroup.monDe
            ? 'Bạn đã đọc về $openedCount người đi trước.'
            : '${g.youCap} đã làm quen với $openedCount vị thánh.';
        return AppPage(title: title, children: [
          Row(children: [
            if (g == AgeGroup.chungNhan) ...[
              ProgressRing(
                value: saints.isEmpty ? 0 : openedCount / saints.length,
                size: 56,
                color: AppColors.gold,
                center: const Text('😇', style: TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(intro, style: Theme.of(context).textTheme.titleMedium),
                Text(
                  g == AgeGroup.monDe
                      ? 'Đọc hết một bài để đánh dấu đã đọc.'
                      : 'Đọc (hoặc nghe) hết hạnh một vị thánh để mở thẻ của ngài.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ]),
            ),
          ]),
          if (patron != null) ...[
            const SizedBox(height: 14),
            _PatronBanner(saint: patron, unlocked: opened.contains(patron.id), group: g),
          ],
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in _Filter.values)
              ChoiceChip(
                key: Key('saint-filter-${f.name}'),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
                label: Text(switch (f) {
                  _Filter.all => 'Tất cả',
                  _Filter.vietnam => '🇻🇳 Tử Đạo Việt Nam',
                  _Filter.opened => g == AgeGroup.monDe ? 'Đã đọc' : 'Đã mở',
                }),
              ),
          ]),
          const SizedBox(height: 14),
          if (shown.isEmpty)
            EmptyHint(
              emoji: _filter == _Filter.opened ? '📖' : '🇻🇳',
              text: _filter == _Filter.opened
                  ? 'Chưa có thẻ nào. Hãy đọc hạnh một vị thánh nhé!'
                  : 'Truyện các Thánh Tử Đạo Việt Nam đang được soạn.',
            )
          else if (g == AgeGroup.monDe)
            ...staggered([
              for (final x in shown)
                _SaintListRow(saint: x, read: opened.contains(x.id), today: todayIds.contains(x.id)),
            ])
          else
            LayoutBuilder(builder: (context, c) {
              final cols = g == AgeGroup.chienCon ? 2 : (c.maxWidth > 520 ? 4 : 3);
              const gap = 10.0;
              final w = (c.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(spacing: gap, runSpacing: gap, children: [
                for (var i = 0; i < shown.length; i++)
                  SizedBox(
                    width: w,
                    child: _SaintTile(
                      saint: shown[i],
                      unlocked: opened.contains(shown[i].id),
                      patron: shown[i].id == patron?.id,
                      today: todayIds.contains(shown[i].id),
                      big: g == AgeGroup.chienCon,
                    ),
                  ).animate(delay: (30 * min(i, 15)).ms).fadeIn(duration: 300.ms).scaleXY(begin: .9, curve: Curves.easeOutBack),
              ]);
            }),
        ]);
      },
    );
  }
}

void openSaint(BuildContext context, Saint saint, {String heroTag = ''}) =>
    pushPage(context, SaintDetailScreen(saint: saint, heroTag: heroTag));

class _PatronBanner extends StatelessWidget {
  final Saint saint;
  final bool unlocked;
  final AgeGroup group;
  const _PatronBanner({required this.saint, required this.unlocked, required this.group});
  @override
  Widget build(BuildContext context) {
    final tag = 'saint-patron-${saint.id}';
    final off = motionOff(context);
    Widget card = Bouncy(
      key: const Key('patron-banner'),
      onTap: () => openSaint(context, saint, heroTag: tag),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          gradient: const LinearGradient(colors: [Color(0xFFFFE7A3), Color(0xFFF6C453)]),
          boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: .4), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Row(children: [
          Stack(clipBehavior: Clip.none, children: [
            Hero(tag: tag, child: Text(saint.emoji, style: const TextStyle(fontSize: 46))),
            const Positioned(right: -8, top: -6, child: Twinkle(size: 18, color: Colors.white)),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(group == AgeGroup.monDe ? 'Thánh bổn mạng của bạn' : 'Thánh bổn mạng của con',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.ink)),
              Text(saint.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.ink)),
              Text(unlocked ? 'Lễ kính ${feastLabel(saint.feast)} · thẻ đặc biệt' : 'Đọc hạnh ngài để mở thẻ đặc biệt',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.ink),
        ]),
      ),
    );
    if (!off) card = card.animate(onPlay: (c) => c.repeat()).shimmer(duration: 2200.ms, delay: 1800.ms, color: Colors.white54);
    return card;
  }
}

class _SaintTile extends StatelessWidget {
  final Saint saint;
  final bool unlocked;
  final bool patron;
  final bool today;
  final bool big;
  const _SaintTile({required this.saint, required this.unlocked, required this.patron, required this.today, required this.big});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tag = 'saint-album-${saint.id}';
    final base = saint.vietnamese ? _martyrRed : AppColors.gold;
    final emoji = Text(saint.emoji, style: TextStyle(fontSize: big ? 54 : 40));
    return Bouncy(
      key: Key('saint-tile-${saint.id}'),
      onTap: () => openSaint(context, saint, heroTag: tag),
      child: AspectRatio(
        aspectRatio: .74,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: unlocked
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color.lerp(Colors.white, base, .25)!, Color.lerp(Colors.white, base, .55)!],
                  )
                : null,
            color: unlocked ? null : (dark ? const Color(0xFF2A2438) : const Color(0xFFEDEAF2)),
            border: Border.all(color: patron ? AppColors.gold : base.withValues(alpha: unlocked ? .7 : .15), width: patron ? 3 : 1.5),
            boxShadow: unlocked ? [BoxShadow(color: base.withValues(alpha: .25), blurRadius: 10, offset: const Offset(0, 4))] : null,
          ),
          child: Stack(children: [
            Positioned.fill(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Hero(
                      tag: tag,
                      child: unlocked ? emoji : Opacity(opacity: .28, child: ColorFiltered(colorFilter: _greyscale, child: emoji)),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Flexible(
                  flex: 2,
                  child: Text(
                    saint.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontSize: big ? 15 : 13,
                          color: unlocked ? AppColors.ink : null,
                        ),
                  ),
                ),
                const SizedBox(height: 2),
                Flexible(
                  child: Text(unlocked ? feastLabel(saint.feast) : 'Đọc để mở',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: unlocked ? AppColors.inkSoft : null)),
                ),
              ]),
            ),
            if (!unlocked) const Positioned(right: 0, top: 0, child: Icon(Icons.lock_rounded, size: 18, color: Colors.black38)),
            if (today) Positioned(left: 0, top: 0, child: _Tag('Hôm nay', color: Theme.of(context).colorScheme.primary)),
            if (patron) const Positioned(left: 0, bottom: 0, child: Text('⭐', style: TextStyle(fontSize: 16))),
            if (unlocked) const Positioned(right: 2, top: 2, child: Twinkle(size: 12)),
          ]),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  const _Tag(this.text, {required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
      );
}

class _SaintListRow extends StatelessWidget {
  final Saint saint;
  final bool read;
  final bool today;
  const _SaintListRow({required this.saint, required this.read, required this.today});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      key: Key('saint-tile-${saint.id}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => openSaint(context, saint),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)))),
        child: Row(children: [
          SizedBox(
            width: 52,
            child: Text(feastLabel(saint.feast), style: Theme.of(context).textTheme.labelLarge?.copyWith(color: scheme.primary)),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(saint.name, style: Theme.of(context).textTheme.titleSmall),
              if (saint.title.isNotEmpty)
                Text(saint.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          if (today) Padding(padding: const EdgeInsets.only(right: 6), child: _Tag('Hôm nay', color: scheme.primary)),
          Icon(read ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 20, color: read ? scheme.primary : scheme.outlineVariant),
        ]),
      ),
    );
  }
}

/// Hạnh một vị thánh: đọc hết → "Con đã đọc xong" → thẻ lật mở có lấp lánh.
class SaintDetailScreen extends StatefulWidget {
  final Saint saint;
  final String heroTag;
  const SaintDetailScreen({super.key, required this.saint, this.heroTag = ''});
  @override
  State<SaintDetailScreen> createState() => _SaintDetailScreenState();
}

class _SaintDetailScreenState extends State<SaintDetailScreen> {
  int _burst = 0;

  void _unlock() {
    AppState.i.unlockSaint(widget.saint.id);
    if (!motionOff(context)) setState(() => _burst++);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final saint = widget.saint;
        final unlocked = s.progress.saints.contains(saint.id);
        final text = saint.textFor(g);
        final isPatron = s.active?.patronSaintId == saint.id;
        final doneLabel = switch (g) {
          AgeGroup.chienCon => 'Con đã nghe / đọc xong',
          AgeGroup.chungNhan => 'Con đã đọc xong',
          AgeGroup.monDe => 'Đã đọc xong',
        };
        final bigText = g == AgeGroup.chienCon;
        return AppPage(
          title: g == AgeGroup.monDe ? saint.name : 'Hạnh các thánh',
          bottom: unlocked
              ? BigButton(g == AgeGroup.monDe ? 'Đã đọc' : 'Đã có trong album',
                  key: const Key('saint-done'), emoji: '✅', outlined: true, onPressed: () => Navigator.maybePop(context))
              : BigButton(doneLabel, key: const Key('saint-read'), emoji: '📖', onPressed: text.isEmpty ? null : _unlock),
          children: [
            if (g != AgeGroup.monDe)
              SizedBox(
                height: bigText ? 320 : 300,
                child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                  FlipCard(
                    flipped: unlocked,
                    front: _CardBack(width: 200, height: 280, group: g),
                    back: _CardFace(saint: saint, heroTag: widget.heroTag, width: 200, height: 280, patron: isPatron),
                  ),
                  if (unlocked) ...[
                    const Positioned(left: 40, top: 20, child: Twinkle(size: 22)),
                    const Positioned(right: 36, top: 60, child: Twinkle(size: 16)),
                    const Positioned(left: 56, bottom: 30, child: Twinkle(size: 14, color: Colors.white)),
                    const Positioned(right: 52, bottom: 16, child: Twinkle(size: 20)),
                  ],
                  if (_burst > 0)
                    Positioned.fill(
                      child: ConfettiBurst(key: ValueKey('burst$_burst'), count: 46, emojis: [saint.emoji, '✨', '⭐']),
                    ),
                ]),
              )
            else
              Row(children: [
                Text(saint.emoji, style: const TextStyle(fontSize: 36)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(saint.title.isEmpty ? 'Lễ kính ${feastLabel(saint.feast)}' : saint.title,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
              ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ColorChip('Lễ kính ${feastLabel(saint.feast)}', color: AppColors.gold, emoji: '📅'),
              if (saint.vietnamese) const ColorChip('Thánh Tử Đạo Việt Nam', color: _martyrRed, emoji: '🇻🇳'),
              if (saint.virtue.isNotEmpty) ColorChip(saint.virtue, color: AppColors.leaf, emoji: '🌱'),
              if (isPatron) const ColorChip('Thánh bổn mạng', color: AppColors.grape, emoji: '⭐'),
            ]),
            SectionTitle(g == AgeGroup.monDe ? 'Câu chuyện' : 'Hạnh thánh',
                emoji: '📖', trailing: text.isEmpty ? null : SpeakButton('${saint.name}. $text')),
            if (text.isEmpty)
              const ContentPending('Hạnh vị thánh này')
            else
              Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: bigText ? 20 : null, height: 1.55)),
            if (saint.invocation.isNotEmpty) ...[
              const SizedBox(height: 16),
              SoftPanel(
                color: AppColors.grape,
                child: Row(children: [
                  const Text('🙏', style: TextStyle(fontSize: 26)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(saint.invocation, style: Theme.of(context).textTheme.titleMedium)),
                ]),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CardFace extends StatelessWidget {
  final Saint saint;
  final String heroTag;
  final double width;
  final double height;
  final bool patron;
  const _CardFace({required this.saint, required this.heroTag, required this.width, required this.height, required this.patron});
  @override
  Widget build(BuildContext context) {
    final base = saint.vietnamese ? _martyrRed : AppColors.gold;
    final emoji = Text(saint.emoji, style: const TextStyle(fontSize: 92));
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(Colors.white, base, .18)!, Color.lerp(Colors.white, base, .6)!],
        ),
        border: Border.all(color: patron ? AppColors.gold : Colors.white, width: 5),
        boxShadow: [BoxShadow(color: base.withValues(alpha: .45), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: width - 28,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (patron) Text('⭐ Bổn mạng ⭐', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.ink)),
            heroTag.isEmpty ? emoji : Hero(tag: heroTag, child: emoji),
            const SizedBox(height: 8),
            Text(saint.name,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.ink)),
            if (saint.title.isNotEmpty)
              Text(saint.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
            const SizedBox(height: 6),
            Text(feastLabel(saint.feast), style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.ink)),
          ]),
        ),
      ),
    );
  }
}

/// Mặt sau thẻ (chưa mở): hoa văn vẽ bằng code.
class _CardBack extends StatelessWidget {
  final double width;
  final double height;
  final AgeGroup group;
  const _CardBack({required this.width, required this.height, required this.group});
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: AppColors.grape.withValues(alpha: .35), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: CustomPaint(
            painter: _CardBackPainter(),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lock_rounded, color: Colors.white, size: 40),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    group == AgeGroup.chienCon ? 'Nghe hạnh thánh để mở thẻ' : 'Đọc hạnh thánh để mở thẻ',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}

class _CardBackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF5B3E96), Color(0xFF2E2160)],
          ).createShader(r));
    final line = Paint()
      ..color = Colors.white.withValues(alpha: .12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (var d = 12.0; d < s.width + s.height; d += 18) {
      canvas.drawLine(Offset(d, 0), Offset(d - s.height, s.height), line);
      canvas.drawLine(Offset(d - s.height, 0), Offset(d, s.height), line);
    }
    final c = s.center(Offset.zero);
    for (var k = 1; k <= 3; k++) {
      canvas.drawCircle(c, 30.0 * k, Paint()
        ..color = const Color(0xFFE9B949).withValues(alpha: .35 / k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(r.deflate(8), const Radius.circular(18)),
      Paint()
        ..color = const Color(0xFFE9B949)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_CardBackPainter old) => false;
}
