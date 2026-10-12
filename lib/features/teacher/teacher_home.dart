// Trang chủ giáo lý viên: chọn lớp, trạng thái đồng bộ, lưới chức năng (#17–#30, #46) + ô do module khác cắm
// (Hooks.teacherHomeTiles — vd. "Quản trị xứ đoàn", "In phiếu liên kết"), đổi PIN, khoá máy, đăng xuất.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/content.dart' show ymd;
import '../../core/hooks.dart';
import '../../core/sync/sync.dart';
import '../sync_setup/queue_screen.dart';
import '../../ui/sync_badge.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'activities.dart';
import 'attendance.dart';
import 'exam.dart';
import 'gradebook.dart';
import 'intentions.dart';
import 'lesson_plan.dart';
import 'present_lesson.dart';
import 'qr_attendance.dart';
import 'seating.dart';
import 'stats.dart';
import 'teacher_common.dart';
import 'teacher_gate.dart';
import 'teacher_store.dart';
import 'training.dart';

class TeacherHomeScreen extends StatefulWidget {
  final bool root;
  const TeacherHomeScreen({super.key, this.root = false});
  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  bool _pulling = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoPull());
  }

  /// Tải lớp lần đầu / khi dữ liệu đã cũ hơn 30 phút (mất mạng thì dùng đệm).
  Future<void> _autoPull() async {
    final lop = TeacherStore.i.currentClass;
    if (lop == null || !mounted) return;
    final last = Sync.i.teacher.lastPulled(lop);
    if (last != null && Sync.i.now().difference(last) < const Duration(minutes: 30)) return;
    await _pull(lop);
  }

  Future<void> _pull(String lop, {bool fresh = false}) async {
    if (_pulling) return;
    setState(() {
      _pulling = true;
      _error = null;
    });
    try {
      await Sync.i.teacher.pull(lop, fresh: fresh);
      if (fresh && mounted) showMsg(context, 'Đã cập nhật dữ liệu lớp $lop.');
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _pulling = false);
    }
  }

  void _open(Widget page, {bool needsData = true}) {
    final lop = TeacherStore.i.currentClass;
    if (needsData && (lop == null || TeacherStore.i.data(lop) == null)) {
      showMsg(context, lop == null ? 'Bạn chưa được phân lớp nào.' : 'Chưa có dữ liệu lớp — hãy kết nối mạng và bấm "Làm mới".');
      return;
    }
    pushPage(context, page);
  }

  @override
  Widget build(BuildContext context) {
    return TeacherListen(builder: (context) {
      final me = Sync.i.auth.me;
      final lop = TeacherStore.i.currentClass;
      final d = lop == null ? null : TeacherStore.i.data(lop);
      final t = Theme.of(context).textTheme;
      final pendingMine = Sync.i.writer.ops.where((o) => !o.anon && o.owner == me?.ma).length;
      final care = d == null ? 0 : needsCare(d).length;
      final intents = d == null ? 0 : activeIntentions(d.yNguyen, teacherToday()).length;
      final lesson = upcomingLesson(d);
      final classTiles = <Widget>[
        SquareTile(emoji: '✅', title: 'Điểm danh', subtitle: 'Chạm từng em', color: AppColors.leaf, onTap: () => _open(AttendanceScreen(lop: lop))),
        SquareTile(emoji: '📷', title: 'Quét thẻ QR', subtitle: 'Điểm danh nhanh', color: const Color(0xFF3E8ED0), onTap: () => _open(QrScanAttendanceScreen(lop: lop))),
        SquareTile(
            emoji: '⛪',
            title: 'Điểm danh lễ',
            subtitle: 'Thánh Lễ Chúa Nhật',
            color: AppColors.grape,
            onTap: () => _open(AttendanceScreen(lop: lop, buoi: 'le', day: lastSunday(teacherToday())))),
        SquareTile(emoji: '📒', title: 'Sổ điểm', subtitle: 'Miệng, 15 phút, hạnh kiểm', color: const Color(0xFFD99A1E), onTap: () => _open(GradebookScreen(lop: lop))),
        SquareTile(
            emoji: '📊',
            title: 'Chuyên cần',
            subtitle: care > 0 ? '$care em cần quan tâm' : 'Thống kê theo em, buổi',
            badge: care > 0 ? '$care' : null,
            color: AppColors.rose,
            onTap: () => _open(StatsScreen(lop: lop))),
        SquareTile(
            emoji: '🕯️',
            title: 'Ý cầu nguyện',
            subtitle: intents > 0 ? '$intents ý đang hiện' : 'Của cả lớp',
            color: AppColors.gold,
            onTap: () => _open(ClassIntentionsScreen(lop: lop))),
        SquareTile(emoji: '🪑', title: 'Sơ đồ chỗ ngồi', subtitle: 'Ghi chú riêng từng em', color: const Color(0xFF2BB3B1), onTap: () => _open(SeatingScreen(lop: lop))),
        SquareTile(emoji: '🪪', title: 'In thẻ QR', subtitle: 'A4, 12 thẻ / trang', color: AppColors.inkSoft, onTap: () => _open(QrCardsScreen(lop: lop))),
      ];
      final teachTiles = <Widget>[
        SquareTile(emoji: '✍️', title: 'Giáo án', subtitle: 'Soạn 5 bước, kho chung', color: AppColors.grape, onTap: () => _open(PlansScreen(initialLevelId: defaultLevelId(d)), needsData: false)),
        SquareTile(emoji: '📝', title: 'Đề kiểm tra', subtitle: 'Trộn mã đề, in PDF', color: const Color(0xFF3E8ED0), onTap: () => _open(ExamScreen(levelId: defaultLevelId(d)), needsData: false)),
        SquareTile(emoji: '📽️', title: 'Trình chiếu', subtitle: lesson == null ? 'Chiếu bài lên TV' : 'Bài ${lesson.num}: ${lesson.title}', color: AppColors.rose, onTap: () => _open(const PresentSetupScreen(), needsData: false)),
        SquareTile(emoji: '🎲', title: 'Kho sinh hoạt', subtitle: 'Trò chơi, băng reo, cử điệu', color: AppColors.leaf, onTap: () => _open(const ActivitiesScreen(), needsData: false)),
        SquareTile(emoji: '📘', title: 'Huấn luyện GLV', subtitle: '17 bài', color: const Color(0xFF2BB3B1), onTap: () => _open(const TrainingScreen(), needsData: false)),
        SquareTile(
            emoji: '📤',
            title: 'Chờ gửi',
            subtitle: pendingMine > 0 ? '$pendingMine thay đổi' : 'Đã gửi hết',
            badge: pendingMine > 0 ? '$pendingMine' : null,
            color: AppColors.inkSoft,
            onTap: () => _open(const QueueScreen(), needsData: false)),
      ];
      final extra = Hooks.build(Hooks.teacherHomeTiles, context);
      return AppPage(
        title: 'Khu giáo lý viên',
        showBack: !widget.root,
        actions: [
          IconButton(tooltip: 'Khoá máy', onPressed: () => Sync.i.auth.lock(), icon: const Icon(Icons.lock_outline_rounded)),
        ],
        children: [
          Row(children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Text(_initial(me?.ten), style: t.titleMedium),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Xin chào, ${me?.ten ?? 'giáo lý viên'}', style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  [if (Sync.i.config?.tenXu.isNotEmpty == true) Sync.i.config!.tenXu, if (me != null) me.ma, if (me?.isAdmin == true) 'Quản trị'].join(' · '),
                  style: t.bodySmall?.copyWith(color: AppColors.inkSoft),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ]),
            ),
          ]).animate().fadeIn(duration: 300.ms).slideX(begin: -.04),
          const SizedBox(height: 10),
          const Align(alignment: Alignment.centerLeft, child: SyncBadge()),
          const SizedBox(height: 10),
          ClassChooser(
            value: lop,
            onChanged: (l) {
              TeacherStore.i.selectClass(l);
              if (Sync.i.teacher.classData(l) == null) _pull(l);
            },
          ),
          if (lop == null)
            const InfoBox(emoji: '📭', text: 'Bạn chưa được phân lớp nào. Hãy liên hệ admin xứ đoàn để được thêm vào lớp.')
          else
            _classCard(context, lop, d),
          if (_error != null) ...[
            const SizedBox(height: 8),
            InfoBox(emoji: '⚠️', text: _error!, color: AppColors.rose),
          ],
          const SectionTitle('Lớp học', emoji: '🏫'),
          TileGrid(tiles: classTiles),
          const SectionTitle('Soạn bài & dạy', emoji: '📚'),
          TileGrid(tiles: teachTiles),
          if (extra.isNotEmpty) ...[
            const SectionTitle('Quản lý', emoji: '🗂️'),
            TileGrid(tiles: extra),
          ],
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () => changePinFlow(context), icon: const Icon(Icons.password_rounded), label: const Text('Đổi PIN'))),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => confirmLogout(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Đăng xuất'),
              ),
            ),
          ]),
        ],
      );
    });
  }

  static String _initial(String? name) {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    return parts.isEmpty ? 'G' : parts.last.characters.first.toUpperCase();
  }

  Widget _classCard(BuildContext context, String lop, TeacherClassData? d) {
    final t = Theme.of(context).textTheme;
    final last = Sync.i.teacher.lastPulled(lop);
    final lines = <String>[
      if (d != null) '${d.activeStudents.length} em${d.lop.lichHoc.isEmpty ? '' : ' · ${d.lop.lichHoc}'}${d.lop.phong.isEmpty ? '' : ' · ${d.lop.phong}'}',
      if (last != null) 'Cập nhật lúc ${hm(last)} ${shortDay(ymd(last))}${(d?.pendingOverlay ?? 0) > 0 ? ' · ${d!.pendingOverlay} thay đổi chưa gửi' : ''}',
      if (d == null && !_pulling) 'Chưa có dữ liệu lớp trên máy.',
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(AppSpace.radiusSm),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d == null || d.lop.ten.isEmpty ? 'Lớp $lop' : '${d.lop.ten} · $lop', style: t.titleMedium),
            for (final l in lines) Text(l, style: t.bodySmall),
          ]),
        ),
        _pulling
            ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5)))
            : IconButton(tooltip: 'Làm mới dữ liệu lớp', onPressed: () => _pull(lop, fresh: true), icon: const Icon(Icons.refresh_rounded)),
      ]),
    );
  }
}
