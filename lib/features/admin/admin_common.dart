// Tiện ích dùng chung của module quản trị xứ đoàn (#31–#36, #48).
//
// Nguyên tắc: dữ liệu tổng của xứ (OrgData) CHỈ nằm trong bộ nhớ (`Sync.i.admin.org`), không ghi xuống máy;
// PIN tạm và mã cá nhân chỉ hiện một lần; mọi xuất tệp đều hỏi xác nhận.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/pdf_kit.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

// ───────────────────────── Xuất tệp (thay được trong test) ─────────────────────────

/// Đường xuất tệp của module quản trị. Test thay các hàm này để không gọi hộp thoại in / chia sẻ của hệ điều hành.
class AdminIO {
  AdminIO._();

  static Future<void> _share(Uint8List b, String n) => PdfKit.sharePdf(b, name: n);
  static Future<void> _print(Uint8List b, String n) => PdfKit.printPdf(b, name: n);

  /// Chia sẻ PDF (Zalo, Drive, email…).
  static Future<void> Function(Uint8List bytes, String name) sharePdf = _share;

  /// Mở hộp thoại in.
  static Future<void> Function(Uint8List bytes, String name) printPdf = _print;

  /// Chia sẻ tệp bất kỳ (CSV).
  static Future<void> Function(Uint8List bytes, String name, String mime) shareFile = PdfKit.shareFile;

  @visibleForTesting
  static void reset() {
    sharePdf = _share;
    printPdf = _print;
    shareFile = PdfKit.shareFile;
  }
}

// ───────────────────────── Đọc dòng Sheet ─────────────────────────

/// Giá trị một ô (chuỗi đã cắt khoảng trắng).
String cellOf(Map<String, dynamic>? r, String k) => (r?[k] ?? '').toString().trim();

/// TRUE / 1 / x / có / yes.
bool truthy(Object? v) =>
    v == true || (v is num && v != 0) || (v is String && RegExp(r'^(true|1|x|có|co|yes|y)$', caseSensitive: false).hasMatch(v.trim()));

String _two(int n) => n.toString().padLeft(2, '0');

/// yyyy-mm-dd.
String ymdOf(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

DateTime? ymdToDate(String s) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s.trim());
  return m == null ? null : DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
}

/// "2026-10-18" → "18/10/2026" (giữ nguyên nếu không phải ngày).
String dmy(String ymd) {
  final d = ymdToDate(ymd);
  return d == null ? ymd : '${_two(d.day)}/${_two(d.month)}/${d.year}';
}

/// "13/10 08:42".
String shortStamp(DateTime d) => '${_two(d.day)}/${_two(d.month)} ${_two(d.hour)}:${_two(d.minute)}';

/// Hôm nay theo đồng hồ của lõi đồng bộ (test đổi được).
DateTime adminToday() {
  final n = Sync.i.now();
  return DateTime(n.year, n.month, n.day);
}

/// Tên thánh + họ tên.
String personName(Map<String, dynamic> r) => '${cellOf(r, 'ten_thanh')} ${cellOf(r, 'ho_ten')}'.trim();

/// "TS2A, TS2B" → [TS2A, TS2B].
List<String> splitCodes(String s) => s.toUpperCase().split(RegExp(r'[,;\s]+')).where((e) => e.isNotEmpty).toList();

/// Khoá sắp xếp tên kiểu Việt: tên gọi (từ cuối) trước, rồi cả họ tên.
String nameSortKey(String hoTen) {
  final parts = hoTen.trim().split(RegExp(r'\s+'));
  return '${parts.isEmpty ? '' : parts.last} $hoTen'.toLowerCase();
}

/// Trạng thái học sinh dễ đọc.
String studentStatusLabel(String t) => switch (t.toLowerCase()) {
      '' || 'hoc' => 'Đang học',
      'chuyen' => 'Đã chuyển',
      'nghi' => 'Nghỉ học',
      _ => t,
    };

/// T/K/TB/Y → chữ.
String conductLabel(String? hk) => switch ((hk ?? '').toUpperCase()) {
      'T' => 'Tốt',
      'K' => 'Khá',
      'TB' => 'Trung bình',
      'Y' => 'Yếu',
      '' => '',
      final x => x,
    };

/// Truy vấn tiện dụng trên dữ liệu xứ đoàn (chỉ đọc, trong bộ nhớ).
extension OrgDataAdmin on OrgData {
  String get tenXu => cauHinh['ten_xu'] ?? '';
  String get namHoc => cauHinh['nam_hoc'] ?? '';
  String get chaXu => cauHinh['cha_xu'] ?? '';
  String get truongBan => cauHinh['truong_ban'] ?? '';
  bool get churchDoorEnabled => truthy(cauHinh['qr_cua_nha_tho']);

  List<Map<String, dynamic>> get khoiSorted => [...khoi]..sort((a, b) {
      final x = num.tryParse(cellOf(a, 'thu_tu')) ?? 999, y = num.tryParse(cellOf(b, 'thu_tu')) ?? 999;
      return x != y ? x.compareTo(y) : cellOf(a, 'ma_khoi').compareTo(cellOf(b, 'ma_khoi'));
    });

  List<Map<String, dynamic>> get lopSorted => [...lop]..sort((a, b) => cellOf(a, 'ma_lop').compareTo(cellOf(b, 'ma_lop')));

  Map<String, dynamic>? khoiRow(String ma) => _find(khoi, 'ma_khoi', ma);
  Map<String, dynamic>? lopRow(String ma) => _find(lop, 'ma_lop', ma);
  Map<String, dynamic>? glvRow(String ma) => _find(glv, 'ma_glv', ma);

  List<Map<String, dynamic>> classesOfKhoi(String maKhoi) =>
      lopSorted.where((r) => cellOf(r, 'ma_khoi').toUpperCase() == maKhoi.toUpperCase()).toList();

  /// Lớp có mã khối không có trong tab Khoi.
  List<Map<String, dynamic>> get orphanClasses => lopSorted.where((r) => khoiRow(cellOf(r, 'ma_khoi')) == null).toList();

  /// Học sinh của lớp (mọi trạng thái, trừ đã xoá), sắp theo tên.
  List<Map<String, dynamic>> studentsIn(String maLop, {bool activeOnly = false}) => hocSinh
      .where((r) => cellOf(r, 'ma_lop').toUpperCase() == maLop.toUpperCase())
      .where((r) => !activeOnly || const {'', 'hoc'}.contains(cellOf(r, 'trang_thai').toLowerCase()))
      .toList()
    ..sort((a, b) => nameSortKey(cellOf(a, 'ho_ten')).compareTo(nameSortKey(cellOf(b, 'ho_ten'))));

  int get activeStudentCount => hocSinh.where((r) => const {'', 'hoc'}.contains(cellOf(r, 'trang_thai').toLowerCase())).length;

  /// GLV phụ trách lớp.
  List<Map<String, dynamic>> teachersOf(String maLop) =>
      glv.where((r) => splitCodes(cellOf(r, 'lop')).contains(maLop.toUpperCase())).toList();

  String classLabel(String maLop) {
    final r = lopRow(maLop);
    final ten = cellOf(r, 'ten_lop');
    return ten.isEmpty ? maLop : '$ten ($maLop)';
  }

  /// Mã lớp cho phụ huynh `MALOP-MADOC` (rỗng nếu lớp chưa có mã đọc).
  String classCode(String maLop) {
    final doc = cellOf(lopRow(maLop), 'ma_doc');
    return doc.isEmpty ? '' : '$maLop-$doc';
  }

  /// level_id của lớp (hoặc của khối chứa lớp).
  String levelOfClass(String maLop) {
    final r = lopRow(maLop);
    final l = cellOf(r, 'level_id');
    return l.isNotEmpty ? l : cellOf(khoiRow(cellOf(r, 'ma_khoi')), 'level_id');
  }

  /// "all" → Toàn xứ, mã khối → "Khối …", mã lớp → "Lớp …".
  String scopeLabel(String phamVi) {
    final p = phamVi.trim();
    if (p.isEmpty || p.toLowerCase() == 'all') return 'Toàn xứ';
    final k = khoiRow(p);
    if (k != null) return 'Khối ${cellOf(k, 'ten_khoi')}';
    final l = lopRow(p);
    if (l != null) return 'Lớp ${cellOf(l, 'ten_lop')}';
    return p;
  }

  /// level_id theo phạm vi (khối / lớp); rỗng với toàn xứ.
  String levelOfScope(String phamVi) {
    final k = khoiRow(phamVi);
    if (k != null) return cellOf(k, 'level_id');
    return lopRow(phamVi) == null ? '' : levelOfClass(phamVi);
  }

  List<Choice<String>> get scopeChoices => [
        const Choice('all', 'Toàn xứ', sub: 'Mọi gia đình đều thấy'),
        for (final k in khoiSorted) Choice(cellOf(k, 'ma_khoi'), 'Khối ${cellOf(k, 'ten_khoi')}', sub: 'Mã ${cellOf(k, 'ma_khoi')}'),
        for (final l in lopSorted) Choice(cellOf(l, 'ma_lop'), 'Lớp ${cellOf(l, 'ten_lop')}', sub: 'Mã ${cellOf(l, 'ma_lop')}'),
      ];

  List<Choice<String>> get classChoices => [
        for (final l in lopSorted)
          Choice(cellOf(l, 'ma_lop'), cellOf(l, 'ten_lop').isEmpty ? cellOf(l, 'ma_lop') : cellOf(l, 'ten_lop'),
              sub: '${cellOf(l, 'ma_lop')} · ${studentsIn(cellOf(l, 'ma_lop'), activeOnly: true).length} em'),
      ];

  static Map<String, dynamic>? _find(List<Map<String, dynamic>> rows, String key, String ma) {
    final m = ma.trim().toUpperCase();
    if (m.isEmpty) return null;
    for (final r in rows) {
      if (cellOf(r, key).toUpperCase() == m) return r;
    }
    return null;
  }
}

/// Tải lại dữ liệu xứ đoàn sau khi sửa — "cố gắng hết sức": lỗi mạng ở bước này không che kết quả của thao tác vừa xong
/// (vd. PIN tạm / mã lớp mới vẫn được hiện). Người dùng có thể bấm làm mới sau.
Future<void> refreshOrgQuietly() async {
  try {
    await Sync.i.admin.pull();
  } catch (e) {
    debugPrint('Không tải lại được dữ liệu xứ đoàn: $e');
  }
}

/// Số từ JSON (num hoặc chuỗi số); null nếu không đọc được.
num? numOf(Object? v) => v is num ? v : num.tryParse('${v ?? ''}'.trim());

// ───────────────────────── Lỗi & thông báo ─────────────────────────

/// Câu báo lỗi tiếng Việt cho người dùng (SyncError → message; mất mạng → "Cần kết nối mạng").
String adminErrorText(Object e) {
  if (e is SyncError) {
    if (e.isNetwork) return 'Cần kết nối mạng — quản trị xứ đoàn làm việc trực tiếp với máy chủ giáo xứ. Kiểm tra Wi-Fi/4G rồi thử lại.';
    return e.message;
  }
  if (e is FormatException) return e.message;
  return 'Có lỗi: $e';
}

void showAdminSnack(BuildContext context, String msg) {
  final m = ScaffoldMessenger.maybeOf(context);
  m?.hideCurrentSnackBar();
  m?.showSnackBar(SnackBar(content: Text(msg)));
}

/// Trạng thái "đang làm" + bắt lỗi chung cho các màn quản trị.
mixin AdminBusy<T extends StatefulWidget> on State<T> {
  bool busy = false;

  /// Chạy [task]; lỗi → báo bằng snackbar và trả null. [done] = câu báo khi xong.
  Future<R?> guard<R>(Future<R> Function() task, {String? done}) async {
    if (busy) return null;
    setState(() => busy = true);
    try {
      final r = await task();
      if (mounted && done != null) showAdminSnack(context, done);
      return r;
    } catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e));
      return null;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Như [guard] nhưng trả true/false.
  Future<bool> attempt(Future<void> Function() task, {String? done}) async =>
      (await guard<bool>(() async {
        await task();
        return true;
      }, done: done)) ??
      false;

  /// Dựng PDF rồi in / chia sẻ. [childDataWhat] != null → hỏi xác nhận "tệp chứa dữ liệu trẻ em" trước.
  Future<bool> exportPdf({
    required Future<Uint8List> Function() build,
    required String name,
    required bool print,
    String? childDataWhat,
    String? done,
  }) async {
    if (childDataWhat != null) {
      final ok = await confirmChildDataExport(context, what: childDataWhat);
      if (!ok || !mounted) return false;
    }
    return attempt(() async {
      final bytes = await build();
      if (print) {
        await AdminIO.printPdf(bytes, name);
      } else {
        await AdminIO.sharePdf(bytes, name);
      }
    }, done: done);
  }
}

/// Hai nút ở đáy: In · Chia sẻ PDF (cao 56dp).
class ExportBar extends StatelessWidget {
  final VoidCallback? onPrint;
  final VoidCallback? onShare;
  final String printLabel;
  final String shareLabel;
  const ExportBar({super.key, this.onPrint, this.onShare, this.printLabel = 'In', this.shareLabel = 'Chia sẻ PDF'});
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const ValueKey('export-print'),
            onPressed: onPrint,
            icon: const Icon(Icons.print_rounded),
            label: Text(printLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            key: const ValueKey('export-share'),
            onPressed: onShare,
            icon: const Icon(Icons.ios_share_rounded),
            label: Text(shareLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      ]);
}

/// Thanh tiến độ mảnh ở đầu trang khi đang gọi máy chủ.
class BusyBar extends StatelessWidget {
  final bool busy;
  const BusyBar(this.busy, {super.key});
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: busy
            ? const Padding(
                key: ValueKey('busy'),
                padding: EdgeInsets.only(bottom: 8),
                child: ClipRRect(borderRadius: BorderRadius.all(Radius.circular(4)), child: LinearProgressIndicator(minHeight: 4)),
              )
            : const SizedBox(key: ValueKey('idle'), height: 12),
      );
}

/// Khung thông báo (mẹo / cảnh báo / lỗi).
class NoticeCard extends StatelessWidget {
  final String emoji;
  final String text;
  final String? title;
  final Color? color;
  final Widget? action;
  const NoticeCard({super.key, required this.emoji, required this.text, this.title, this.color, this.action});
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: dark ? .18 : .08),
        borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        border: Border.all(color: c.withValues(alpha: .25)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (title != null) ...[Text(title!, style: Theme.of(context).textTheme.titleSmall), const SizedBox(height: 2)],
            Text(text, style: Theme.of(context).textTheme.bodyMedium),
            if (action != null) ...[const SizedBox(height: 8), action!],
          ]),
        ),
      ]),
    );
  }
}

/// Thẻ nền trắng bo góc cho nhóm nội dung.
class AdminCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const AdminCard({super.key, required this.child, this.padding = const EdgeInsets.all(14)});
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: padding, child: child));
}

// ───────────────────────── Xác nhận ─────────────────────────

/// Hỏi trước khi xuất / chia sẻ tệp có dữ liệu trẻ em. true = đồng ý.
Future<bool> confirmChildDataExport(BuildContext context, {String what = 'Tệp này'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const ValueKey('confirm-child-data'),
      icon: const Text('🔒', style: TextStyle(fontSize: 30)),
      title: const Text('Tệp chứa dữ liệu trẻ em'),
      content: SingleChildScrollView(
        child: Text('$what có họ tên và thông tin của các em. Chỉ gửi cho văn phòng giáo xứ / người có trách nhiệm, '
            'không đăng lên nhóm chung, và xoá khỏi máy sau khi dùng xong.'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
        FilledButton(key: const ValueKey('confirm-export'), onPressed: () => Navigator.pop(ctx, true), child: const Text('Tôi hiểu, tiếp tục')),
      ],
    ),
  );
  return r == true;
}

/// Hộp xác nhận chung. [danger] = nút đỏ.
Future<bool> confirmAdmin(BuildContext context, {required String title, required String message, String ok = 'Đồng ý', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(message)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
        FilledButton(
          key: const ValueKey('confirm-ok'),
          style: danger ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r == true;
}

/// Hiện một thông tin bí mật đúng MỘT lần (mã lớp mới…). Không lưu ở đâu cả.
Future<void> showOnce(BuildContext context, {required String title, required String value, required String note}) => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('show-once'),
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SelectableText(value,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(letterSpacing: 1.5, fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(height: 12),
            Text(note, style: Theme.of(ctx).textTheme.bodyMedium),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              showAdminSnack(ctx, 'Đã chép');
            },
            child: const Text('Chép'),
          ),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tôi đã ghi lại')),
        ],
      ),
    );

// ───────────────────────── Chọn giá trị ─────────────────────────

class Choice<T> {
  final T value;
  final String label;
  final String? sub;
  const Choice(this.value, this.label, {this.sub});
}

/// Bảng chọn một mục (chạm lớn, cuộn được) — thay cho dropdown nhỏ.
Future<T?> pickOne<T>(BuildContext context, {required String title, required List<Choice<T>> options, T? selected}) =>
    showAppSheet<T>(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final o in options)
          Builder(
            builder: (ctx) => ListTile(
              key: ValueKey('pick-${o.value}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              minVerticalPadding: 10,
              title: Text(o.label),
              subtitle: o.sub == null ? null : Text(o.sub!),
              trailing: o.value == selected ? Icon(Icons.check_circle_rounded, color: Theme.of(ctx).colorScheme.primary) : null,
              onTap: () => Navigator.pop(ctx, o.value),
            ),
          ),
      ]),
    );

/// Ô chọn: hiện nhãn + giá trị, chạm mở bảng chọn.
class PickerField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<Choice<T>> options;
  final ValueChanged<T> onChanged;
  final String hint;
  final String? helper;
  final bool enabled;
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hint = 'Chạm để chọn',
    this.helper,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    String? shown;
    for (final o in options) {
      if (o.value == value) shown = o.label;
    }
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: !enabled || options.isEmpty
          ? null
          : () async {
              final v = await pickOne<T>(context, title: label, options: options, selected: value);
              if (v != null) onChanged(v);
            },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          helperMaxLines: 3,
          enabled: enabled,
          suffixIcon: const Icon(Icons.expand_more_rounded),
        ),
        isEmpty: shown == null,
        child: Text(shown ?? (options.isEmpty ? 'Chưa có lựa chọn' : hint),
            maxLines: 2, overflow: TextOverflow.ellipsis, style: shown == null ? TextStyle(color: Theme.of(context).hintColor) : null),
      ),
    );
  }
}

/// Ô chọn ngày (yyyy-mm-dd), hiện dd/mm/yyyy.
class DateField extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final bool allowClear;
  final String? helper;
  const DateField({super.key, required this.label, required this.value, required this.onChanged, this.allowClear = false, this.helper});

  @override
  Widget build(BuildContext context) {
    final d = ymdToDate(value);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final today = adminToday();
        final picked = await showDatePicker(
          context: context,
          initialDate: d ?? today,
          firstDate: DateTime(today.year - 3),
          lastDate: DateTime(today.year + 3, 12, 31),
          helpText: label,
        );
        if (picked != null) onChanged(ymdOf(picked));
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          helperMaxLines: 2,
          suffixIcon: allowClear && d != null
              ? IconButton(tooltip: 'Bỏ ngày', icon: const Icon(Icons.close_rounded), onPressed: () => onChanged(''))
              : const Icon(Icons.calendar_month_rounded),
        ),
        isEmpty: d == null,
        child: Text(d == null ? 'Chạm để chọn ngày' : dmy(value), style: d == null ? TextStyle(color: Theme.of(context).hintColor) : null),
      ),
    );
  }
}

/// Khoảng cách giữa các ô của form.
const formGap = SizedBox(height: 14);

/// Danh sách con xuất hiện nhẹ nhàng (tiết chế).
Widget fadeIn(Widget w, {int delayMs = 0}) =>
    w.animate(delay: delayMs.ms).fadeIn(duration: 260.ms).slideY(begin: .06, curve: Curves.easeOutCubic);

// ───────────────────────── Khi chưa có dữ liệu xứ đoàn ─────────────────────────

/// Trang thay thế khi `Sync.i.admin.org` chưa có: tự tải, báo lỗi rõ ràng, nút thử lại.
class OrgMissingPage extends StatefulWidget {
  final String title;
  const OrgMissingPage({super.key, required this.title});
  @override
  State<OrgMissingPage> createState() => _OrgMissingPageState();
}

class _OrgMissingPageState extends State<OrgMissingPage> {
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  Future<void> _load({bool first = false}) async {
    if (!first) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      await Sync.i.admin.pull();
    } catch (e) {
      if (mounted) setState(() => _error = adminErrorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(title: widget.title, children: [
        BusyBar(_loading),
        if (_error != null)
          NoticeCard(
            emoji: '⚠️',
            title: 'Chưa tải được dữ liệu xứ đoàn',
            text: _error!,
            color: AppColors.rose,
            action: OutlinedButton(onPressed: _loading ? null : _load, child: const Text('Thử lại')),
          )
        else
          const NoticeCard(emoji: '⏳', text: 'Đang tải dữ liệu xứ đoàn từ máy chủ giáo xứ…'),
      ]);
}

/// Dựng trang theo dữ liệu xứ đoàn (tự cập nhật khi tải lại); chưa có thì hiện [OrgMissingPage].
class OrgListen extends StatelessWidget {
  final String title;
  final Widget Function(BuildContext context, OrgData org) builder;
  const OrgListen({super.key, required this.title, required this.builder});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Sync.i.admin,
        builder: (context, _) {
          final org = Sync.i.admin.org;
          return org == null ? OrgMissingPage(title: title) : builder(context, org);
        },
      );
}
