// #37 "Lớp của con" — CHỈ trong khu phụ huynh (đã qua PIN): điểm danh (màu + ký hiệu C/V/P/T), điểm (nếu xứ cho),
// các buổi lễ đã ghi nhận, sự kiện sắp tới, "cập nhật lúc…", kéo để làm mới (lõi giới hạn 1 lần / 10 phút).
// Dữ liệu của con được mở niêm phong bằng mã cá nhân trên máy — giao diện của trẻ KHÔNG hiện điểm/vắng.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/profile.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../settings/settings_widgets.dart';
import 'bulletin.dart';
import 'family_common.dart';
import 'link_class.dart';

class MyClassScreen extends StatefulWidget {
  final String profileId;
  const MyClassScreen({super.key, required this.profileId});

  @override
  State<MyClassScreen> createState() => _MyClassScreenState();
}

class _MyClassScreenState extends State<MyClassScreen> {
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = profileById(widget.profileId);
      final v = viewOf(p);
      // Chưa có bản đệm hoặc đã cũ → tải (theo chính sách đệm của lõi, không ép).
      if (p != null && isLinked(p) && (v == null || v.isStale(Sync.i.now()))) _refresh(force: false, quiet: true);
    });
  }

  Future<void> _refresh({bool force = true, bool quiet = false}) async {
    final p = profileById(widget.profileId);
    if (p == null || !isLinked(p) || _refreshing) return;
    final code = ClassCode.parse(p.classCode)!;
    final before = Sync.i.snapshots.fetchedAt(p.classServer!, code);
    setState(() => _refreshing = true);
    String? msg;
    try {
      await Sync.i.links.refresh(p, force: force);
      final after = Sync.i.snapshots.fetchedAt(p.classServer!, code);
      if (force && after != null && after == before) {
        msg = 'Vừa cập nhật lúc ${hm(after)}. Có thể làm mới lại sau ít phút.';
      } else if (!quiet) {
        msg = 'Đã cập nhật.';
      }
    } on SyncError catch (e) {
      msg = e.message;
    } catch (_) {
      msg = 'Chưa tải được dữ liệu lớp. Kiểm tra mạng rồi thử lại.';
    }
    if (!mounted) return;
    setState(() => _refreshing = false);
    if (msg != null) showSnack(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppState.i, Sync.i.links]),
      builder: (context, _) {
        final p = profileById(widget.profileId);
        final name = p?.name.isNotEmpty == true ? p!.name : 'con';
        final v = viewOf(p);
        final children = <Widget>[
          if (p == null)
            const EmptyHint(emoji: '🍃', text: 'Hồ sơ này không còn trên máy.')
          else if (!isLinked(p)) ...[
            const EmptyHint(emoji: '🔗', text: 'Hồ sơ chưa liên kết với lớp giáo lý.'),
            BigButton('Liên kết lớp',
                emoji: '🔗', onPressed: () => pushPage(context, LinkClassScreen(profileId: p.id))),
          ] else if (v == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(children: [
                if (_refreshing)
                  const CircularProgressIndicator()
                else
                  const Text('📭', style: TextStyle(fontSize: 44)),
                const SizedBox(height: 12),
                Text(_refreshing ? 'Đang tải dữ liệu lớp…' : 'Chưa có dữ liệu lớp trên máy. Kéo xuống để tải.',
                    textAlign: TextAlign.center),
              ]),
            )
          else
            ..._content(context, p, v),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text('Lớp của $name'),
            actions: [
              if (p != null && isLinked(p))
                IconButton(
                  key: const ValueKey('myclass-refresh'),
                  tooltip: 'Làm mới',
                  onPressed: _refreshing ? null : () => _refresh(),
                  icon: _refreshing
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : const Icon(Icons.refresh_rounded),
                ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: RefreshIndicator(
                  onRefresh: () => _refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 8, AppSpace.gutter, 32),
                    children: children,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _content(BuildContext context, ChildProfile p, MyClassView v) {
    final t = Theme.of(context).textTheme;
    final today = AppState.i.today;
    final rec = v.record;
    final upcoming = classCalendar(v).where((e) => e.ngay.compareTo(ymd(today)) >= 0).take(6).toList();
    final news = activeBulletins(v, today);
    final out = <Widget>[
      _Header(view: v, now: Sync.i.now()),
      if (rec == null) ...[
        const SizedBox(height: 12),
        InfoNote(
          key: const ValueKey('myclass-norecord'),
          emoji: '⚠️',
          color: AppColors.rose,
          text: 'Mã cá nhân của ${p.name} không còn mở được dữ liệu (mã đã đổi hoặc con đã chuyển lớp). '
              'Hãy xin giáo lý viên phiếu liên kết mới.',
        ),
        const SizedBox(height: 10),
        BigButton('Quản lý liên kết',
            emoji: '🔗', outlined: true, onPressed: () => pushPage(context, LinkClassScreen(profileId: p.id))),
      ] else ...[
        const SizedBox(height: 12),
        Text('👤 ${rec.name}', key: const ValueKey('myclass-name'), style: t.titleMedium),
        const SectionTitle('Điểm danh', emoji: '📋'),
        _Attendance(record: rec, sessions: v.snap.buoi),
        const SectionTitle('Thánh lễ đã ghi nhận', emoji: '⛪'),
        _Masses(dates: rec.m),
        const SectionTitle('Điểm', emoji: '📝'),
        if (v.snap.xemDiem)
          _Scores(record: rec)
        else
          const InfoNote(
              emoji: '🔒', text: 'Giáo xứ không hiển thị điểm cho phụ huynh. Xin hỏi trực tiếp giáo lý viên nếu cần.'),
      ],
      if (upcoming.isNotEmpty) ...[
        const SectionTitle('Sắp tới', emoji: '🗓️'),
        SettingsCard(children: [
          for (final e in upcoming)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(eventEmoji(e.loai), style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.date == null ? e.ngay : dayLabel(e.date!), style: t.labelLarge),
                    Text(e.tieuDe.isEmpty ? e.kindLabel : e.tieuDe, style: t.bodyMedium),
                    if (e.ghiChu.isNotEmpty) Text(e.ghiChu, style: softText(context)),
                  ]),
                ),
              ]),
            ),
        ]),
      ],
      const SizedBox(height: 16),
      TapCard(
        key: const ValueKey('myclass-bulletin'),
        emoji: '📌',
        title: 'Bảng tin giáo xứ',
        subtitle: news.isEmpty ? 'Chưa có tin mới' : '${news.length} tin còn hạn',
        color: AppColors.gold,
        compact: true,
        onTap: () => pushPage(context, BulletinScreen(profileId: p.id)),
      ),
      SacramentSuggestionCard(profile: p, view: v),
      const SizedBox(height: 10),
      TapCard(
        emoji: '🔗',
        title: 'Quản lý liên kết',
        subtitle: 'Lời nhắc của giáo xứ, huỷ liên kết',
        compact: true,
        onTap: () => pushPage(context, LinkClassScreen(profileId: p.id)),
      ),
      const SizedBox(height: 16),
      const InfoNote(
        emoji: '🔒',
        text: 'Trang này chỉ có trong khu phụ huynh. Giao diện của con không hiện điểm hay buổi vắng — '
            'điểm danh là để cùng con cố gắng, không để trách phạt.',
      ),
    ];
    return familyMotionOff(context)
        ? out
        : [
            for (var i = 0; i < out.length; i++)
              out[i]
                  .animate(delay: (25 * (i < 10 ? i : 10)).ms)
                  .fadeIn(duration: 260.ms)
                  .slideY(begin: .06, curve: Curves.easeOutCubic),
          ];
  }
}

class _Header extends StatelessWidget {
  final MyClassView view;
  final DateTime now;
  const _Header({required this.view, required this.now});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final lop = view.classInfo;
    final at = view.fetchedAt;
    final stale = view.isStale(now);
    return FamilyPanel(
      color: Theme.of(context).colorScheme.primary,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🏫', style: TextStyle(fontSize: 34)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(lop.ten.isEmpty ? 'Lớp ${lop.ma}' : lop.ten, style: t.titleLarge),
              if (view.pub?.tenXu.isNotEmpty == true) Text(view.pub!.tenXu, style: softText(context)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        if (lop.glv != null && lop.glv!.isNotEmpty) Text('🧑‍🏫 Giáo lý viên: ${lop.glv}', style: t.bodyMedium),
        if (lop.lichHoc.isNotEmpty)
          Text('🗓️ ${lop.lichHoc}${lop.phong.isEmpty ? '' : ' · ${lop.phong}'}', style: t.bodyMedium),
        const SizedBox(height: 6),
        Text(
          at == null ? 'Chưa cập nhật' : 'Cập nhật lúc ${hm(at)} ${dm(at)}${stale ? ' — kéo xuống để làm mới' : ''}',
          key: const ValueKey('myclass-updated'),
          style: softText(context)?.copyWith(fontWeight: stale ? FontWeight.w700 : null),
        ),
      ]),
    );
  }
}

class _Attendance extends StatelessWidget {
  final MyRecord record;
  final List<String> sessions;
  const _Attendance({required this.record, required this.sessions});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final a = record.a;
    final n = sessions.length > a.length ? sessions.length : a.length;
    if (n == 0) return Text('Chưa có buổi học nào được điểm danh.', style: t.bodyLarge);
    final counts = <String, int>{};
    for (var i = 0; i < a.length; i++) {
      counts[a[i].toUpperCase()] = (counts[a[i].toUpperCase()] ?? 0) + 1;
    }
    final present = (counts['C'] ?? 0) + (counts['T'] ?? 0);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Có mặt $present/$n buổi', key: const ValueKey('myclass-present'), style: t.titleMedium),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < n; i++)
          _AttChip(
            date: i < sessions.length ? ymdShort(sessions[i]) : '#${i + 1}',
            style: attStyle(i < a.length ? a[i] : '-'),
          ),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 6, children: [
        for (final c in const ['C', 'T', 'P', 'V'])
          Row(mainAxisSize: MainAxisSize.min, children: [
            _Dot(style: attStyle(c)),
            const SizedBox(width: 6),
            Text('${attStyle(c).label}${counts[c] == null ? '' : ' (${counts[c]})'}', style: t.bodyMedium),
          ]),
      ]),
    ]);
  }
}

class _Dot extends StatelessWidget {
  final AttStyle style;
  const _Dot({required this.style});
  @override
  Widget build(BuildContext context) => Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: style.color, shape: BoxShape.circle),
        child: Text(style.code, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
      );
}

class _AttChip extends StatelessWidget {
  final String date;
  final AttStyle style;
  const _AttChip({required this.date, required this.style});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      container: true,
      label: '$date: ${style.label}',
      excludeSemantics: true,
      child: Container(
        width: 58,
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: style.color.withValues(alpha: dark ? .3 : .14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: style.color.withValues(alpha: .55)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(style.code,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: dark ? Colors.white : style.color)),
          FittedBox(child: Text(date, style: Theme.of(context).textTheme.labelSmall)),
        ]),
      ),
    );
  }
}

class _Masses extends StatelessWidget {
  final List<String> dates;
  const _Masses({required this.dates});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (dates.isEmpty) {
      return Text('Chưa có buổi lễ nào được ghi nhận ở lớp. Gia đình vẫn ghi nhận đi lễ trong app của con.',
          style: t.bodyLarge);
    }
    final sorted = [...dates]..sort();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${sorted.length} lần dự lễ được giáo lý viên ghi nhận',
          key: const ValueKey('myclass-masses'), style: t.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final d in sorted.reversed.take(12))
          Chip(
              avatar: const Text('🌹'),
              label: Text(ymdShort(d)),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
      ]),
    ]);
  }
}

class _Scores extends StatelessWidget {
  final MyRecord record;
  const _Scores({required this.record});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final rows = [...record.s]..sort((a, b) => a.dot.compareTo(b.dot));
    if (rows.isEmpty && record.hk == null) return Text('Chưa có điểm.', style: t.bodyLarge);
    return SettingsCard(children: [
      for (final s in rows)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(scoreKindLabel(s.loai), style: t.titleSmall),
                Text(ymdShort(s.dot), style: softText(context)),
              ]),
            ),
            Text(fmtScore(s.diem), style: t.titleLarge),
          ]),
        ),
      if (record.hk != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(children: [
            Expanded(child: Text('Hạnh kiểm', style: t.titleSmall)),
            Text(conductLabel(record.hk!), style: t.titleMedium),
          ]),
        ),
    ]);
  }
}
