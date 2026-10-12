// #17 Điểm danh siêu nhanh (lưới tên, mặc định có mặt, chạm đổi C↔V, giữ để chọn Phép/Trễ, Lưu = 1 op att.put)
// #18 Hoàn toàn ngoại tuyến (hàng đợi + SyncBadge + màn "Thay đổi chờ gửi")
// #20a Điểm danh Thánh Lễ Chúa Nhật (buoi = le) bằng chạm tay (hoặc quét thẻ — qr_attendance.dart).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/content.dart';
import '../../core/sync/sync.dart';
import '../sync_setup/queue_screen.dart';
import '../../ui/sync_badge.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'qr_attendance.dart';
import 'teacher_common.dart';
import 'teacher_store.dart';

String buoiLabel(String buoi) => switch (buoi) {
      'le' => 'Thánh Lễ',
      'khac' => 'Sinh hoạt',
      _ => 'Buổi học',
    };

/// Đếm theo trạng thái.
Map<String, int> countStates(Iterable<String> states) {
  final out = {for (final s in attStates) s: 0};
  for (final s in states) {
    if (out.containsKey(s)) out[s] = out[s]! + 1;
  }
  return out;
}

/// Trạng thái tiếp theo khi chạm: Có mặt ↔ Vắng (Phép/Trễ → Có mặt).
String nextTap(String tt) => tt == 'C' ? 'V' : 'C';

class AttendanceScreen extends StatefulWidget {
  final String? lop;

  /// 'hoc' | 'le'
  final String buoi;
  final DateTime? day;
  const AttendanceScreen({super.key, this.lop, this.buoi = 'hoc', this.day});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late String? _lop = widget.lop ?? TeacherStore.i.currentClass;
  late String _buoi = widget.buoi;
  late DateTime _day = widget.day ?? teacherToday();
  final Map<String, String> _tt = {};
  final Set<String> _byQr = {};
  String? _loadedKey;
  bool _dirty = false;
  bool _saving = false;

  String get _ngay => ymd(_day);

  /// Nạp trạng thái buổi từ dữ liệu lớp (khi đổi buổi, hoặc khi chưa sửa gì mà dữ liệu đổi).
  void _load(TeacherClassData d) {
    final key = '${d.lop.ma}|$_ngay|$_buoi';
    final existing = d.attendanceOf(_ngay, _buoi);
    final fresh = <String, String>{for (final s in d.activeStudents) s.ma: existing[s.ma] ?? 'C'};
    if (_loadedKey == key && (_dirty || _same(fresh))) return;
    _loadedKey = key;
    _dirty = false;
    _tt
      ..clear()
      ..addAll(fresh);
    _byQr
      ..clear()
      ..addAll(d.att.where((r) => r.ngay == _ngay && r.buoi == _buoi && r.cach == 'qr').map((r) => r.hs));
  }

  bool _same(Map<String, String> m) => m.length == _tt.length && m.entries.every((e) => _tt[e.key] == e.value);

  void _set(String hs, String tt) {
    if (_tt[hs] == tt) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tt[hs] = tt;
      _byQr.remove(hs);
      _dirty = true;
    });
  }

  Future<void> _pick(StudentLite s) async {
    final v = await showAppSheet<String>(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(s.displayName, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        for (final tt in attStates)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Builder(
              builder: (ctx) => OutlinedButton(
                key: ValueKey('pick-$tt'),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: attColor(tt), width: _tt[s.ma] == tt ? 2.5 : 1),
                  foregroundColor: Color.lerp(attColor(tt), Colors.black, .3),
                ),
                onPressed: () => Navigator.pop(ctx, tt),
                child: Text('$tt · ${attLabel(tt)}'),
              ),
            ),
          ),
      ]),
    );
    if (v != null) _set(s.ma, v);
  }

  Future<void> _pickDay() async {
    final now = teacherToday();
    final d = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Chọn ngày điểm danh',
    );
    if (d != null) _changeDay(d);
  }

  void _changeDay(DateTime d) => setState(() {
        _day = dateOnly(d);
        _loadedKey = null;
      });

  Future<void> _save(TeacherClassData d) async {
    final lop = d.lop.ma;
    final items = [
      for (final s in d.activeStudents) AttItem(s.ma, _tt[s.ma] ?? 'C', cach: _byQr.contains(s.ma) ? 'qr' : 'tay'),
    ];
    if (items.isEmpty) return;
    setState(() => _saving = true);
    try {
      final op = await Sync.i.teacher.putAttendance(lop, _ngay, _buoi, items);
      TeacherStore.i.noteSaved(lop, _ngay, _buoi, op.ts);
      if (!mounted) return;
      setState(() => _dirty = false);
      showMsg(context, 'Đã lưu điểm danh ${items.length} em. App sẽ tự gửi khi có mạng.');
    } catch (e) {
      if (mounted) showErr(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TeacherListen(builder: (context) {
      final d = _lop == null ? null : TeacherStore.i.data(_lop!);
      if (d != null) _load(d);
      final count = countStates(_tt.values);
      return AppPage(
        title: _buoi == 'le' ? 'Điểm danh Thánh Lễ' : 'Điểm danh',
        actions: [
          IconButton(
            tooltip: 'Quét thẻ QR',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: _lop == null
                ? null
                : () => pushPage(context, QrScanAttendanceScreen(lop: _lop, buoi: _buoi, day: _day)),
          ),
        ],
        bottom: d == null || d.activeStudents.isEmpty
            ? null
            : BigButton(
                _saving ? 'Đang lưu…' : 'Lưu điểm danh (${_tt.length} em)',
                emoji: '💾',
                onPressed: _saving ? null : () => _save(d),
              ),
        children: [
          ClassChooser(
              value: _lop,
              onChanged: (l) => setState(() {
                    _lop = l;
                    _loadedKey = null;
                  })),
          Row(children: [
            const Flexible(child: SyncBadge()),
            const Spacer(),
            TextButton(onPressed: () => pushPage(context, const QueueScreen()), child: const Text('Chờ gửi')),
          ]),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'hoc', label: Text('Buổi học'), icon: Icon(Icons.menu_book_rounded)),
              ButtonSegment(value: 'le', label: Text('Thánh Lễ'), icon: Icon(Icons.church_rounded)),
            ],
            selected: {_buoi},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() {
              _buoi = s.first;
              _loadedKey = null;
            }),
          ),
          const SizedBox(height: 8),
          Row(children: [
            IconButton(
                tooltip: 'Ngày trước',
                onPressed: () => _changeDay(_day.subtract(const Duration(days: 1))),
                icon: const Icon(Icons.chevron_left_rounded)),
            Expanded(
              child: TextButton.icon(
                onPressed: _pickDay,
                icon: const Icon(Icons.event_rounded),
                label: Text(dayLabel(_day), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            IconButton(
                tooltip: 'Ngày sau',
                onPressed: () => _changeDay(_day.add(const Duration(days: 1))),
                icon: const Icon(Icons.chevron_right_rounded)),
          ]),
          ClassDataGate(lop: _lop, builder: (context, d) => _body(context, d, count)),
        ],
      );
    });
  }

  Widget _body(BuildContext context, TeacherClassData d, Map<String, int> count) {
    final students = d.activeStudents;
    final (state, err) = TeacherStore.i.sessionState(d.lop.ma, _ngay, _buoi);
    final other = _otherTeacher(d, state);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 4),
      Row(children: [
        for (final tt in attStates) ...[
          if (tt != 'C') const SizedBox(width: 6),
          Expanded(child: _CountChip(tt: tt, n: count[tt] ?? 0)),
        ],
      ]),
      const SizedBox(height: 8),
      _StateLine(state: state, error: err, dirty: _dirty),
      if (other != null) ...[const SizedBox(height: 8), InfoBox(emoji: '👥', text: other, color: const Color(0xFFD99A1E))],
      const SizedBox(height: 10),
      Text('Chạm để đổi Có mặt ↔ Vắng · nhấn giữ để chọn Phép / Trễ.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
      const SizedBox(height: 10),
      if (students.isEmpty)
        const InfoBox(emoji: '📭', text: 'Lớp chưa có học sinh.')
      else
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 520 ? 4 : 3;
          const gap = 8.0;
          final w = (c.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final (i, s) in students.indexed)
              SizedBox(
                width: w,
                child: _StudentCell(
                  key: ValueKey('att-${s.ma}'),
                  student: s,
                  tt: _tt[s.ma] ?? 'C',
                  qr: _byQr.contains(s.ma),
                  onTap: () => _set(s.ma, nextTap(_tt[s.ma] ?? 'C')),
                  onLongPress: () => _pick(s),
                ).animate(delay: (18 * (i < 24 ? i : 24)).ms).fadeIn(duration: 220.ms).scaleXY(begin: .94, curve: Curves.easeOutCubic),
              ),
          ]);
        }),
    ]);
  }

  /// Báo nếu buổi này đã được điểm danh trên máy khác (GLV khác) mà mình chưa lưu từ máy này.
  String? _otherTeacher(TeacherClassData d, SessionSync state) {
    if (state != SessionSync.recorded) return null;
    final recs = d.att.where((r) => r.ngay == _ngay && r.buoi == _buoi).toList();
    if (recs.isEmpty) return null;
    final latest = recs.map((r) => r.ts).reduce((a, b) => a > b ? a : b);
    final mine = TeacherStore.i.savedAt(d.lop.ma, _ngay, _buoi);
    if (mine != null && latest <= mine + 2000) return null;
    final when = latest > 0 ? ' lúc ${hm(DateTime.fromMillisecondsSinceEpoch(latest))} ${shortDay(ymd(DateTime.fromMillisecondsSinceEpoch(latest)))}' : '';
    return 'Buổi này đã được điểm danh trên máy khác (có thể là GLV khác)$when. '
        'Các ô đang hiện theo sổ; nếu bạn lưu, sổ sẽ cập nhật theo bạn.';
  }
}

class _CountChip extends StatelessWidget {
  final String tt;
  final int n;
  const _CountChip({required this.tt, required this.n});
  @override
  Widget build(BuildContext context) {
    final c = attColor(tt);
    return Container(
      key: ValueKey('count-$tt'),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
      child: Column(children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
          child: Text('$n', key: ValueKey(n), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Color.lerp(c, Colors.black, .25))),
        ),
        Text(switch (tt) { 'C' => 'Có mặt', 'V' => 'Vắng', 'P' => 'Phép', _ => 'Trễ' },
            maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelMedium),
      ]),
    );
  }
}

class _StateLine extends StatelessWidget {
  final SessionSync state;
  final String? error;
  final bool dirty;
  const _StateLine({required this.state, this.error, this.dirty = false});

  @override
  Widget build(BuildContext context) {
    final (emoji, text, color) = dirty
        ? ('✏️', 'Có thay đổi chưa lưu', const Color(0xFFD99A1E))
        : switch (state) {
            SessionSync.none => ('🆕', 'Buổi mới — chưa lưu', AppColors.inkSoft),
            SessionSync.saved => ('💾', 'Đã lưu trên máy · chờ gửi', const Color(0xFFD99A1E)),
            SessionSync.failed => ('⚠️', 'Máy chủ chưa nhận: ${error ?? 'xem "Thay đổi chờ gửi"'}', AppColors.rose),
            SessionSync.sent => ('📤', 'Đã gửi lên máy chủ', const Color(0xFF3E8ED0)),
            SessionSync.recorded => ('✅', 'Đã vào sổ', AppColors.leaf),
          };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey('$state|$dirty'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Text(emoji),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.labelLarge)),
        ]),
      ),
    );
  }
}

class _StudentCell extends StatelessWidget {
  final StudentLite student;
  final String tt;
  final bool qr;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _StudentCell({super.key, required this.student, required this.tt, required this.onTap, required this.onLongPress, this.qr = false});

  @override
  Widget build(BuildContext context) {
    final c = attColor(tt);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: '${student.displayName}: ${attLabel(tt)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: () {
          HapticFeedback.mediumImpact();
          onLongPress();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          decoration: BoxDecoration(
            color: c.withValues(alpha: tt == 'C' ? (dark ? .18 : .10) : (dark ? .34 : .22)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.withValues(alpha: tt == 'C' ? .35 : .9), width: tt == 'C' ? 1 : 2),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(
                child: Text(student.givenName,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                child: Text(tt, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
              ),
            ]),
            const SizedBox(height: 2),
            Text(
              '${student.tenThanh}${qr ? ' · QR' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft),
            ),
          ]),
        ),
      ),
    );
  }
}
