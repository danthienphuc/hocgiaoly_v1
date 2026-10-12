// Chuẩn bị bí tích (kế hoạch §2, hàng "Chuẩn bị bí tích"):
//  🐑 Xưng tội & Rước Lễ Lần Đầu — lộ trình theo tuần, xét mình, tập xưng tội, tập rước lễ, đếm ngược.
//  🕊️ Thêm Sức — cây 7 ơn Chúa Thánh Thần, chọn thánh bổn mạng, mỗi tuần một nhiệm vụ làm chứng/phục vụ.
//  🔥 Tuyên hứa — tìm hiểu ơn gọi, dự án phục vụ, ngân hàng hỏi–đáp Tuyên hứa.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../core/profile.dart';
import '../../../ui/anim/effects.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../../learn/lesson_screen.dart';
import '../../prayers/prayer_detail.dart';
import '../gestures.dart';
import '../kx_common.dart';
import '../kx_data.dart';
import 'communion_practice.dart';
import 'confession_practice.dart';
import 'examen_screen.dart';
import 'gifts_tree.dart';
import 'patron_picker.dart';
import 'service_project.dart';
import 'tuyenhua_bank.dart';
import 'vocation.dart';
import 'witness_mission.dart';

enum SacTrack { firstCommunion, confirmation, commitment }

extension SacTrackX on SacTrack {
  String get emoji => switch (this) {
        SacTrack.firstCommunion => '🐑',
        SacTrack.confirmation => '🕊️',
        SacTrack.commitment => '🔥',
      };
  String get title => switch (this) {
        SacTrack.firstCommunion => 'Xưng tội & Rước Lễ Lần Đầu',
        SacTrack.confirmation => 'Thêm Sức',
        SacTrack.commitment => 'Tuyên hứa Vào Đời',
      };
  String get short => switch (this) {
        SacTrack.firstCommunion => 'Rước Lễ',
        SacTrack.confirmation => 'Thêm Sức',
        SacTrack.commitment => 'Tuyên hứa',
      };
  Color get color => switch (this) {
        SacTrack.firstCommunion => const Color(0xFFF2A65A),
        SacTrack.confirmation => const Color(0xFFD64545),
        SacTrack.commitment => const Color(0xFF7A5CFA),
      };
}

/// Chặng bí tích theo lớp đang học (hồ sơ đi theo chặng bí tích, không theo năm sinh — idea/01 §2.2).
SacTrack trackFor(ChildProfile? p) {
  final id = p?.levelId ?? '';
  final ht = RegExp(r'^ht(\d+)$').firstMatch(id);
  if (id == 'cap1') return SacTrack.firstCommunion;
  if (id == 'cap2') return SacTrack.confirmation;
  if (id == 'cap3' || id == 'tuyenhua' || id == 'honnhan') return SacTrack.commitment;
  if (ht != null) {
    final n = int.parse(ht.group(1)!);
    return n <= 3 ? SacTrack.firstCommunion : (n <= 6 ? SacTrack.confirmation : SacTrack.commitment);
  }
  return switch (p?.ageGroup ?? AgeGroup.chungNhan) {
    AgeGroup.chienCon => SacTrack.firstCommunion,
    AgeGroup.chungNhan => SacTrack.confirmation,
    AgeGroup.monDe => SacTrack.commitment,
  };
}

class SacramentPrepScreen extends StatefulWidget {
  final SacTrack? initial;
  const SacramentPrepScreen({super.key, this.initial});
  @override
  State<SacramentPrepScreen> createState() => _SacramentPrepScreenState();
}

class _SacramentPrepScreenState extends State<SacramentPrepScreen> {
  late SacTrack _track = widget.initial ?? trackFor(AppState.i.active);

  Future<void> _open(Widget page) async {
    await pushPage(context, page);
    if (mounted) setState(() {});
  }

  Future<void> _setDate() async {
    final p = AppState.i.active;
    if (p == null) return;
    if (!await askParentPin(context, reason: 'Phụ huynh nhập ngày lãnh bí tích')) return;
    if (!mounted) return;
    final today = AppState.i.today;
    final cur = p.sacramentDate == null ? null : parseYmd(p.sacramentDate!);
    final d = await showDatePicker(
      context: context,
      initialDate: cur != null && !cur.isBefore(today) ? cur : today.add(const Duration(days: 60)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
      helpText: 'Ngày lãnh bí tích',
    );
    if (d == null) return;
    p.sacramentDate = ymd(d);
    AppState.i.updateProfile(p);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => KxLoader(
        builder: (context) => ListenableBuilder(
          listenable: AppState.i,
          builder: (context, _) {
            final g = AppState.i.group;
            final days = AppState.i.daysUntilSacrament();
            return AppPage(
              title: 'Chuẩn bị bí tích',
              children: [
                _TrackHero(track: _track),
                const SizedBox(height: 12),
                _TrackTabs(selected: _track, onChanged: (t) => setState(() => _track = t)),
                const SizedBox(height: 12),
                if (days != null)
                  _Countdown(days: days, date: AppState.i.active!.sacramentDate!, color: _track.color, onEdit: _setDate)
                else
                  TapCard(
                    key: const ValueKey('sac-setdate'),
                    emoji: '📅',
                    title: g == AgeGroup.monDe ? 'Nhập ngày lãnh bí tích' : 'Bố mẹ nhập ngày lãnh bí tích',
                    subtitle: 'Để app đếm ngược và gợi ý việc chuẩn bị theo tuần.',
                    color: _track.color,
                    compact: true,
                    onTap: _setDate,
                  ),
                const SizedBox(height: 4),
                ...switch (_track) {
                  SacTrack.firstCommunion => _firstCommunion(context, days),
                  SacTrack.confirmation => _confirmation(context),
                  SacTrack.commitment => _commitment(context),
                },
                const SizedBox(height: 18),
                const Center(child: DraftTag()),
              ],
            );
          },
        ),
      );

  // ───────────── 🐑 Xưng tội & Rước Lễ Lần Đầu ─────────────

  List<Widget> _firstCommunion(BuildContext context, int? days) {
    final items = KidsExtras.data.fcRoadmap;
    final done = items.where(_isDone).length;
    return [
      const SizedBox(height: 10),
      KxGuide(byGroup('Mình cùng chuẩn bị đón Chúa Giêsu nhé! Mỗi tuần một chặng nhỏ.',
          'Mỗi tuần một chặng: học bài, tập xét mình, tập xưng tội, tập rước lễ.', '')),
      const SizedBox(height: 10),
      TileGrid(tiles: [
        kxTile('fc-examen', '🔍', 'Xét mình', 'Theo tuổi · không lưu', const Color(0xFF3E8ED0),
            () => _open(const ExamenScreen())),
        kxTile('fc-confess', '✋', 'Tập xưng tội', 'Đóng vai 5 ngón tay', const Color(0xFF59B36B),
            () => _open(const ConfessionPracticeScreen())),
        kxTile('fc-communion', '🍞', 'Tập rước lễ', 'Từng bước có hình', const Color(0xFFF2A65A),
            () => _open(const CommunionPracticeScreen())),
        kxTile('fc-gesture', '✝️', 'Cử điệu', 'Làm dấu, bái gối', const Color(0xFF7A5CFA), () => _open(const GestureScreen())),
      ]),
      SectionTitle('Lộ trình theo tuần', emoji: '🗺️', trailing: Text('$done/${items.length}', style: Theme.of(context).textTheme.labelLarge)),
      if (items.isEmpty)
        const EmptyHint(emoji: '✍️', text: 'Lộ trình đang được soạn.')
      else
        _Roadmap(items: items, weeksLeft: days == null ? null : (days / 7).ceil(), isDone: _isDone, onOpen: _openItem, onToggle: (it) {
          kxToggleId('kx_fc_done', it.id);
          if (_isDone(it)) AppState.i.celebrate(it.emoji, 'Xong một chặng!', it.title);
        }),
    ];
  }

  bool _isDone(KxRoadmapItem it) {
    final s = AppState.i;
    if (extraIds('kx_fc_done').contains(it.id)) return true;
    return switch (it.kind) {
      'lesson' => it.lessonId != null && s.progress.lessonsDone.contains(it.lessonId),
      'prayer' => it.prayerId != null && s.progress.memorized.contains(it.prayerId),
      'examen' || 'confession' || 'communion' || 'gesture' => kxPracticed(it.kind),
      _ => false,
    };
  }

  void _openItem(KxRoadmapItem it) {
    switch (it.kind) {
      case 'lesson':
        if (it.lessonId != null && Content.i.lesson(it.lessonId!) != null) _open(LessonScreen(lessonId: it.lessonId!));
      case 'prayer':
        if (it.prayerId != null && Content.i.prayer(it.prayerId!) != null) _open(PrayerDetailScreen(prayerId: it.prayerId!));
      case 'examen':
        _open(const ExamenScreen());
      case 'confession':
        _open(const ConfessionPracticeScreen());
      case 'communion':
        _open(const CommunionPracticeScreen());
      case 'gesture':
        _open(const GestureScreen());
    }
  }

  // ───────────── 🕊️ Thêm Sức ─────────────

  List<Widget> _confirmation(BuildContext context) {
    final p = AppState.i.active;
    final patron = p?.patronSaintId == null ? null : Content.i.saint(p!.patronSaintId!);
    return [
      const SizedBox(height: 10),
      KxGuide(byGroup('Chúa Thánh Thần ban bảy ơn để con thành chứng nhân của Chúa!',
          'Chuẩn bị Thêm Sức: tìm hiểu 7 ơn, chọn thánh bổn mạng, mỗi tuần một nhiệm vụ.', '')),
      const SizedBox(height: 10),
      TileGrid(tiles: [
        kxTile('cf-gifts', '🌳', 'Cây 7 ơn', 'Chạm từng cành', const Color(0xFFD64545), () => _open(const GiftsTreeScreen())),
        kxTile('cf-patron', patron?.emoji ?? '😇', 'Thánh bổn mạng', patron?.name ?? 'Chọn một người bạn trên trời',
            const Color(0xFFE9B949), () => _open(const PatronPickerScreen())),
        kxTile('cf-mission', '🌼', 'Nhiệm vụ tuần', 'Làm chứng · phục vụ', const Color(0xFF59B36B),
            () => _open(const WitnessMissionScreen())),
        if (Content.i.lesson('cap2_b37') != null)
          kxTile('cf-lesson', '📖', 'Bài Thêm Sức', 'Hỏi–đáp nguyên văn', const Color(0xFF3E8ED0),
              () => _open(const LessonScreen(lessonId: 'cap2_b37'))),
      ]),
      const SizedBox(height: 12),
      const WitnessMissionCard(),
      for (final id in const ['cap2_b37_q3', 'cap2_b37_q5'])
        if (kxQa(id) != null) ...[const SizedBox(height: 10), KxQaCard(kxQa(id)!, color: const Color(0xFFD64545))],
    ];
  }

  // ───────────── 🔥 Tuyên hứa ─────────────

  List<Widget> _commitment(BuildContext context) {
    final def = kxQa('tuyenhua_q1');
    return [
      const SizedBox(height: 10),
      KxGuide(byGroup('Tuyên hứa là nói “Con tin” bằng cả cuộc sống!', 'Tuyên hứa: tuyên xưng đức tin và sẵn sàng dấn thân.',
          'Trọng tâm là hiểu và xác tín — không chỉ thuộc lòng.')),
      const SizedBox(height: 10),
      TileGrid(tiles: [
        kxTile('cm-vocation', '🌾', 'Ơn gọi', 'Gia đình · linh mục · tu sĩ · giáo dân', const Color(0xFF7A5CFA),
            () => _open(const VocationScreen())),
        kxTile('cm-service', '🤲', 'Dự án phục vụ', 'Kế hoạch · nhật ký · suy niệm', const Color(0xFF59B36B),
            () => _open(const ServiceProjectScreen())),
        kxTile('cm-bank', '❓', 'Hỏi–đáp Tuyên hứa', 'Ngân hàng câu hỏi', const Color(0xFF3E8ED0),
            () => _open(const TuyenHuaBankScreen())),
        kxTile('cm-why', '✍️', 'Vì sao tôi tuyên hứa?', 'Ghi riêng vào nhật ký', const Color(0xFFE76F8A), () async {
          final txt = await askText(context,
              title: AppState.i.group == AgeGroup.monDe ? 'Vì sao bạn muốn tuyên hứa?' : 'Vì sao con muốn tuyên hứa?',
              hint: 'Chỉ lưu trong máy, trong nhật ký riêng.',
              maxLines: 8);
          if (txt != null) {
            AppState.i.addJournal('journal', txt, emoji: '🔥');
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu vào Nhật ký với Chúa 🔒')));
            }
          }
        }),
      ]),
      if (def != null) ...[const SizedBox(height: 12), KxQaCard(def, color: const Color(0xFF7A5CFA))],
    ];
  }
}

// ───────────────────────────── Phần đầu ─────────────────────────────

class _TrackHero extends StatelessWidget {
  final SacTrack track;
  const _TrackHero({required this.track});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = track.color;
    final big = Text(track.emoji, style: const TextStyle(fontSize: 52));
    return AnimatedContainer(
      duration: kxDur(context, const Duration(milliseconds: 500)),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [Color.lerp(const Color(0xFF221D30), c, .4)!, Color.lerp(const Color(0xFF221D30), c, .12)!]
              : [Color.lerp(Colors.white, c, .35)!, Color.lerp(Colors.white, c, .08)!],
        ),
      ),
      child: Row(children: [
        SizedBox(
          width: 72,
          height: 72,
          child: Stack(alignment: Alignment.center, children: [
            if (!motionOff(context)) const Positioned.fill(child: AnimatedAsset('sparkle', fallback: SizedBox())),
            Floaty(child: big),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(AppState.i.group == AgeGroup.monDe ? 'Hành trình tới' : 'Mình cùng chuẩn bị',
                style: Theme.of(context).textTheme.labelLarge),
            Text(track.title, style: Theme.of(context).textTheme.titleLarge),
          ]),
        ),
      ]),
    ).animate(key: ValueKey(track)).fadeIn(duration: kxDur(context, 300.ms)).slideX(begin: .05);
  }
}

class _TrackTabs extends StatelessWidget {
  final SacTrack selected;
  final ValueChanged<SacTrack> onChanged;
  const _TrackTabs({required this.selected, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(children: [
      for (final t in SacTrack.values) ...[
        if (t.index > 0) const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            button: true,
            selected: t == selected,
            label: t.title,
            child: Bouncy(
              key: ValueKey('track-${t.name}'),
              onTap: () => onChanged(t),
              child: AnimatedContainer(
                duration: kxDur(context, const Duration(milliseconds: 250)),
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: t == selected ? t.color.withValues(alpha: .22) : scheme.surfaceContainerHighest.withValues(alpha: .5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: t == selected ? t.color : Colors.transparent, width: 2),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(t.emoji, style: const TextStyle(fontSize: 20)),
                    Text(t.short, style: Theme.of(context).textTheme.labelLarge),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}

/// Đếm ngược tới ngày lãnh bí tích (#44): vòng tiến độ 12 tuần + số ngày chạy dần.
class _Countdown extends StatelessWidget {
  final int days;
  final String date;
  final Color color;
  final VoidCallback onEdit;
  const _Countdown({required this.days, required this.date, required this.color, required this.onEdit});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final g = AppState.i.group;
    String nice;
    try {
      nice = DateFormat('EEEE, d/M/y', 'vi').format(parseYmd(date));
    } catch (_) {
      nice = date;
    }
    final weeks = (days / 7).ceil();
    return KxPanel(
      key: const ValueKey('sac-countdown'),
      color: color,
      child: Row(children: [
        ProgressRing(
          value: 1 - min(days, 84) / 84,
          size: 86,
          stroke: 8,
          color: color,
          center: TweenAnimationBuilder<int>(
            tween: IntTween(begin: motionOff(context) ? days : days + 30, end: days),
            duration: kxDur(context, const Duration(milliseconds: 1100)),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$v', style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
              Text('ngày', style: t.labelSmall),
            ]),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              days == 0 ? 'Hôm nay là ngày lãnh bí tích! 🎉' : (weeks <= 1 ? 'Tuần cuối cùng!' : 'Còn $weeks tuần'),
              style: t.titleMedium,
            ),
            const SizedBox(height: 2),
            Text(nice, style: t.bodyMedium),
            if (days > 0 && g != AgeGroup.monDe) ...[
              const SizedBox(height: 4),
              Text('Mỗi ngày một chút, ${g.you} sẽ sẵn sàng!', style: t.bodySmall),
            ],
          ]),
        ),
        IconButton(tooltip: 'Đổi ngày (phụ huynh)', onPressed: onEdit, icon: const Icon(Icons.edit_calendar_rounded)),
      ]),
    ).animate().fadeIn(duration: kxDur(context, 400.ms)).scale(begin: const Offset(.96, .96));
  }
}

// ───────────────────────────── Lộ trình tuần ─────────────────────────────

class _Roadmap extends StatelessWidget {
  final List<KxRoadmapItem> items;
  final int? weeksLeft;
  final bool Function(KxRoadmapItem) isDone;
  final void Function(KxRoadmapItem) onOpen;
  final void Function(KxRoadmapItem) onToggle;
  const _Roadmap({required this.items, required this.weeksLeft, required this.isDone, required this.onOpen, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final byWeek = <int, List<KxRoadmapItem>>{};
    for (final it in items) {
      byWeek.putIfAbsent(it.week, () => []).add(it);
    }
    final weeks = byWeek.keys.toList()..sort((a, b) => b.compareTo(a));
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final rows = <Widget>[];
    for (var wi = 0; wi < weeks.length; wi++) {
      final w = weeks[wi];
      final current = weeksLeft != null && (w == weeksLeft || (w == 0 && weeksLeft == 0));
      final passed = weeksLeft != null && w > weeksLeft!;
      final list = byWeek[w]!;
      final allDone = list.every(isDone);
      final label = w == 0 ? 'Ngày lễ' : 'T−$w';
      rows.add(IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 52,
            child: Column(children: [
              _WeekNode(label: label, current: current, done: allDone, color: scheme.primary),
              if (wi < weeks.length - 1)
                Expanded(
                  child: Container(
                    width: 4,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      color: (allDone ? AppColors.leaf : scheme.outlineVariant).withValues(alpha: .7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 6),
                  child: Text(
                    current ? 'Tuần này ✨' : (passed ? '$label · đã qua' : (w == 0 ? 'Ngày lễ 🎉' : 'Còn $w tuần')),
                    style: t.labelLarge?.copyWith(color: current ? scheme.primary : null),
                  ),
                ),
                for (final it in list) _RoadmapRow(item: it, done: isDone(it), onOpen: () => onOpen(it), onToggle: () => onToggle(it)),
              ]),
            ),
          ),
        ]),
      ).animate(delay: kxDur(context, Duration(milliseconds: 50 * min(wi, 10)))).fadeIn(duration: kxDur(context, 300.ms)).slideX(begin: .06));
    }
    return Column(children: rows);
  }
}

class _WeekNode extends StatelessWidget {
  final String label;
  final bool current;
  final bool done;
  final Color color;
  const _WeekNode({required this.label, required this.current, required this.done, required this.color});
  @override
  Widget build(BuildContext context) {
    Widget node = Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.leaf : (current ? color : Theme.of(context).colorScheme.surfaceContainerHighest),
        boxShadow: current ? [BoxShadow(color: color.withValues(alpha: .45), blurRadius: 14)] : null,
      ),
      child: current
          ? const Text('🐑', style: TextStyle(fontSize: 22))
          : FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(done ? '✓' : label,
                    style: TextStyle(fontWeight: FontWeight.w900, color: done ? Colors.white : null, fontSize: 13)),
              ),
            ),
    );
    if (current && !motionOff(context)) {
      node = node.animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: .94, end: 1.06, duration: 900.ms);
    }
    return node;
  }
}

class _RoadmapRow extends StatelessWidget {
  final KxRoadmapItem item;
  final bool done;
  final VoidCallback onOpen;
  final VoidCallback onToggle;
  const _RoadmapRow({required this.item, required this.done, required this.onOpen, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final les = item.lessonId == null ? null : Content.i.lesson(item.lessonId!);
    // "Ngoài đời": nguyên văn mục Thực hành của giáo án (lesson.practice) khi có.
    final sub = les?.practice ?? item.detail;
    final openable = const {'lesson', 'prayer', 'examen', 'confession', 'communion', 'gesture'}.contains(item.kind);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: done ? AppColors.leaf.withValues(alpha: .12) : scheme.surfaceContainerHighest.withValues(alpha: .45),
          borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        ),
        child: Row(children: [
          Semantics(
            button: true,
            checked: done,
            label: done ? 'Bỏ đánh dấu ${item.title}' : 'Đánh dấu xong ${item.title}',
            child: InkWell(
              key: ValueKey('fc-check-${item.id}'),
              borderRadius: BorderRadius.circular(30),
              onTap: onToggle,
              child: SizedBox(
                width: 52,
                height: 56,
                child: Center(
                  child: AnimatedContainer(
                    duration: kxDur(context, const Duration(milliseconds: 250)),
                    curve: Curves.easeOutBack,
                    width: done ? 30 : 26,
                    height: done ? 30 : 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? AppColors.leaf : Colors.transparent,
                      border: Border.all(color: done ? AppColors.leaf : scheme.outline, width: 2),
                    ),
                    child: done ? const Icon(Icons.check_rounded, size: 20, color: Colors.white) : null,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: openable ? onOpen : onToggle,
              borderRadius: BorderRadius.circular(AppSpace.radiusSm),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 8, 10),
                child: Row(children: [
                  Text(item.emoji, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(item.title,
                          style: t.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800, decoration: done ? TextDecoration.lineThrough : null)),
                      if (sub != null && sub.isNotEmpty && AppState.i.group != AgeGroup.chienCon)
                        Text(les?.practice != null ? 'Ngoài đời: $sub' : sub,
                            style: t.bodySmall?.copyWith(color: kxInkSoft(context)), maxLines: 3, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  if (openable) Icon(Icons.chevron_right_rounded, color: scheme.primary),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
