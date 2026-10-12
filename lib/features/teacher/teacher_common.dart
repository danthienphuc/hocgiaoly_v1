import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart' show levelSortKey, levelEmoji;
import 'teacher_store.dart';

// ───────────────────────── Ngày ─────────────────────────

const _weekdays = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chúa Nhật'];

/// Hôm nay theo đồng hồ của lõi đồng bộ (đổi được trong test).
DateTime teacherToday() => dateOnly(Sync.i.now());

/// "Chúa Nhật 18/10/2026".
String dayLabel(DateTime d) => '${_weekdays[d.weekday - 1]} ${d.day}/${d.month}/${d.year}';

/// "18/10" từ "2026-10-18".
String shortDay(String ngay) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(ngay);
  return m == null ? ngay : '${int.parse(m[3]!)}/${int.parse(m[2]!)}';
}

String hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Chúa Nhật gần nhất (hôm nay nếu là Chúa Nhật).
DateTime lastSunday(DateTime d) => dateOnly(d).subtract(Duration(days: d.weekday % 7));

// ───────────────────────── Thông báo ─────────────────────────

/// Nội dung lỗi tiếng Việt cho người dùng (SyncError có sẵn `message`).
String errorText(Object e) {
  if (e is SyncError) return e.message;
  if (e is PrivacyViolation) return 'Thao tác bị chặn để bảo vệ dữ liệu riêng tư.';
  if (e is ArgumentError) return '${e.message}';
  if (e is FormatException) return e.message;
  return 'Có lỗi xảy ra: $e';
}

void showMsg(BuildContext context, String msg) {
  final m = ScaffoldMessenger.maybeOf(context);
  m?.hideCurrentSnackBar();
  m?.showSnackBar(SnackBar(content: Text(msg)));
}

void showErr(BuildContext context, Object e) => showMsg(context, errorText(e));

// ───────────────────────── Trạng thái điểm danh ─────────────────────────

const attStates = ['C', 'V', 'P', 'T'];

String attLabel(String tt) => switch (tt) {
      'C' => 'Có mặt',
      'V' => 'Vắng',
      'P' => 'Vắng có phép',
      'T' => 'Đi trễ',
      _ => 'Chưa ghi',
    };

Color attColor(String tt) => switch (tt) {
      'C' => AppColors.leaf,
      'V' => AppColors.rose,
      'P' => const Color(0xFFD99A1E),
      'T' => const Color(0xFF3E8ED0),
      _ => AppColors.inkSoft,
    };

// ───────────────────────── Khung nhỏ dùng chung ─────────────────────────

/// Hộp ghi chú (thông tin / cảnh báo) — gọn, không trang trí.
class InfoBox extends StatelessWidget {
  final String emoji;
  final String text;
  final Color? color;
  final Widget? action;
  const InfoBox({super.key, required this.emoji, required this.text, this.color, this.action});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        border: Border.all(color: c.withValues(alpha: .30)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        if (action != null) action!,
      ]),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: .08, curve: Curves.easeOutCubic);
  }
}

/// Chọn lớp (chỉ hiện khi GLV phụ trách nhiều lớp).
class ClassChooser extends StatelessWidget {
  final String? value;
  final ValueChanged<String> onChanged;
  const ClassChooser({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final mine = Sync.i.teacher.myClasses;
    if (mine.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final l in mine)
          ChoiceChip(
            label: Text(Sync.i.teacher.classData(l)?.lop.ten.isNotEmpty == true ? '${Sync.i.teacher.classData(l)!.lop.ten} · $l' : l),
            selected: l == value,
            onSelected: (_) => onChanged(l),
          ),
      ]),
    );
  }
}

/// Dựng màn cần dữ liệu lớp: tự tải lần đầu, hiện lỗi tiếng Việt + nút thử lại.
class ClassDataGate extends StatefulWidget {
  final String? lop;
  final Widget Function(BuildContext context, TeacherClassData data) builder;
  const ClassDataGate({super.key, required this.lop, required this.builder});

  @override
  State<ClassDataGate> createState() => _ClassDataGateState();
}

class _ClassDataGateState extends State<ClassDataGate> {
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _maybePull();
  }

  @override
  void didUpdateWidget(ClassDataGate old) {
    super.didUpdateWidget(old);
    if (old.lop != widget.lop) _maybePull();
  }

  void _maybePull() {
    final lop = widget.lop;
    if (lop == null || Sync.i.teacher.classData(lop) != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _pull());
  }

  Future<void> _pull() async {
    final lop = widget.lop;
    if (lop == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Sync.i.teacher.pull(lop);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lop = widget.lop;
    if (lop == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 24),
        child: InfoBox(emoji: '📭', text: 'Bạn chưa được phân lớp nào. Hãy liên hệ admin xứ đoàn để được thêm vào lớp.'),
      );
    }
    final d = TeacherStore.i.data(lop);
    if (d != null) return widget.builder(context, d);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(children: [
        if (_busy) ...[
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text('Đang tải dữ liệu lớp $lop…', style: Theme.of(context).textTheme.bodyLarge),
        ] else ...[
          InfoBox(emoji: '⚠️', color: AppColors.rose, text: _error ?? 'Chưa có dữ liệu lớp $lop trên máy.'),
          const SizedBox(height: 12),
          BigButton('Tải dữ liệu lớp', emoji: '🔄', onPressed: _pull),
        ],
      ]),
    );
  }
}

/// Lắng nghe Sync.i + TeacherStore (dữ liệu lớp, hàng đợi, giáo án…).
class TeacherListen extends StatelessWidget {
  final WidgetBuilder builder;
  const TeacherListen({super.key, required this.builder});
  @override
  Widget build(BuildContext context) {
    TeacherStore.i.attach();
    return ListenableBuilder(listenable: Listenable.merge([Sync.i, TeacherStore.i]), builder: (context, _) => builder(context));
  }
}

// ───────────────────────── Chọn cấp & bài ─────────────────────────

/// Mọi cấp (Hồng Ân, Tuyên hứa, Hiệp Thông, Hôn Nhân) theo thứ tự chung.
List<Level> get teacherLevels {
  final all = [...Content.i.levels]..sort((a, b) => levelSortKey(a).compareTo(levelSortKey(b)));
  return all;
}

/// Cấp mặc định cho lớp đang chọn (level_id của lớp), rồi Cấp II.
String defaultLevelId([TeacherClassData? d]) {
  final id = d?.lop.levelId ?? '';
  if (id.isNotEmpty && Content.i.level(id) != null) return id;
  if (Content.i.level('cap2') != null) return 'cap2';
  return Content.i.levels.isEmpty ? '' : Content.i.levels.first.id;
}

/// Bài của lớp sắp học theo lịch (sự kiện có `bai` từ hôm nay trở đi), nếu có.
Lesson? upcomingLesson(TeacherClassData? d) {
  if (d == null) return null;
  final today = ymd(teacherToday());
  final events = [...d.lich]..sort((a, b) => a.ngay.compareTo(b.ngay));
  for (final e in events) {
    if (e.ngay.compareTo(today) >= 0 && e.bai.isNotEmpty) {
      final l = Content.i.lesson(e.bai);
      if (l != null) return l;
    }
  }
  return null;
}

/// Bảng chọn một bài (cấp → bài). [onlyWithQa]: chỉ bài có hỏi–đáp.
Future<Lesson?> pickLesson(BuildContext context, {String? levelId, bool onlyWithQa = false}) =>
    showAppSheet<Lesson>(context, child: _LessonPicker(levelId: levelId, onlyWithQa: onlyWithQa));

class _LessonPicker extends StatefulWidget {
  final String? levelId;
  final bool onlyWithQa;
  const _LessonPicker({this.levelId, this.onlyWithQa = false});
  @override
  State<_LessonPicker> createState() => _LessonPickerState();
}

class _LessonPickerState extends State<_LessonPicker> {
  late String _level = widget.levelId ?? defaultLevelId();

  @override
  Widget build(BuildContext context) {
    final levels = teacherLevels.where((l) => !widget.onlyWithQa || l.hasQa).toList();
    final lv = Content.i.level(_level) ?? (levels.isEmpty ? null : levels.first);
    final lessons = (lv?.lessons ?? const <Lesson>[]).where((l) => !widget.onlyWithQa || l.hasQa).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Chọn bài', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 10),
      SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final l in levels)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${levelEmoji(l)} ${l.short}'),
                selected: l.id == lv?.id,
                onSelected: (_) => setState(() => _level = l.id),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      for (final l in lessons)
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          minTileHeight: 52,
          title: Text(l.label, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text([
            if (l.qa.isNotEmpty) '${l.qa.length} hỏi–đáp',
            if (l.scriptureRef.isNotEmpty) l.scriptureRef,
          ].join(' · ')),
          onTap: () => Navigator.pop(context, l),
        ),
    ]);
  }
}
