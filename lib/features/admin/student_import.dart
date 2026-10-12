import 'package:flutter/material.dart';

import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';
import 'link_slips_screen.dart';

/// Một dòng đọc từ bảng dán vào (Excel / Google Sheets → TSV).
class ImportRow {
  /// Số dòng trong ô dán (bắt đầu từ 1).
  final int line;
  final String tenThanh;
  final String hoTen;
  final String namSinh;
  final String phTen;
  final String phDt;
  final List<String> problems;
  const ImportRow({
    required this.line,
    this.tenThanh = '',
    required this.hoTen,
    this.namSinh = '',
    this.phTen = '',
    this.phDt = '',
    this.problems = const [],
  });
  bool get ok => problems.isEmpty;
  String get displayName => '$tenThanh $hoTen'.trim();

  /// Dạng gửi lên `admin.importStudents`.
  Map<String, dynamic> toJson() => {'tenThanh': tenThanh, 'hoTen': hoTen, 'namSinh': namSinh, 'phTen': phTen, 'phDt': phDt};
}

String _clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Đọc bảng dán: mỗi dòng "tên thánh ⇥ họ tên ⇥ năm sinh ⇥ tên phụ huynh ⇥ điện thoại".
/// Bỏ dòng trống và dòng tiêu đề; chấp nhận ngăn bằng tab (Excel), dấu chấm phẩy hoặc dấu phẩy.
/// Năm sinh lấy 4 chữ số năm (chấp nhận cả "12/05/2015"). Dòng 1 cột = chỉ có họ tên.
List<ImportRow> parseStudentTable(String raw) {
  final out = <ImportRow>[];
  final lines = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.trim().isEmpty) continue;
    List<String> cells;
    if (line.contains('\t')) {
      cells = line.split('\t');
    } else if (line.contains(';')) {
      cells = line.split(';');
    } else if (line.contains(',')) {
      cells = line.split(',');
    } else {
      cells = [line];
    }
    cells = cells.map(_clean).toList();
    final lower = cells.join(' ').toLowerCase();
    final looksHeader = !RegExp(r'\d{4}').hasMatch(lower) &&
        (lower.contains('họ tên') || lower.contains('ho ten') || lower.contains('tên thánh') || lower.contains('ten thanh') || lower.contains('họ và tên'));
    if (looksHeader) continue;
    String at(int k) => k < cells.length ? cells[k] : '';
    final single = cells.length == 1;
    final tenThanh = single ? '' : at(0);
    final hoTen = single ? at(0) : at(1);
    final rawYear = at(2);
    final year = RegExp(r'(19|20)\d\d').firstMatch(rawYear)?.group(0) ?? '';
    final phDt = at(4).replaceAll(RegExp(r'[^\d+]'), '');
    final problems = <String>[
      if (hoTen.isEmpty) 'Thiếu họ tên',
      if (rawYear.isNotEmpty && year.isEmpty) 'Năm sinh chưa đúng',
      if (hoTen.length > 80) 'Họ tên quá dài',
      if (phDt.length > 15) 'Số điện thoại chưa đúng',
    ];
    out.add(ImportRow(line: i + 1, tenThanh: tenThanh, hoTen: hoTen, namSinh: year, phTen: at(3), phDt: phDt, problems: problems));
  }
  return out;
}

/// #31 — Nhập học sinh (dán bảng từ Excel) + cấp lại mã cá nhân.
class StudentImportScreen extends StatefulWidget {
  final String? lop;
  const StudentImportScreen({super.key, this.lop});
  @override
  State<StudentImportScreen> createState() => _StudentImportScreenState();
}

class _StudentImportScreenState extends State<StudentImportScreen> with AdminBusy {
  late String? _lop = widget.lop;
  final _paste = TextEditingController();
  final _scroll = ScrollController();
  List<ImportRow>? _preview;
  Map<String, dynamic>? _result;
  final Set<String> _regen = {};

  @override
  void dispose() {
    _paste.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _doPreview() {
    FocusScope.of(context).unfocus();
    setState(() {
      _preview = parseStudentTable(_paste.text);
      _result = null;
    });
  }

  Set<String> _existingKeys(OrgData org) =>
      {for (final r in org.studentsIn(_lop ?? '')) '${cellOf(r, 'ho_ten').toLowerCase()}|${cellOf(r, 'nam_sinh')}'};

  Future<void> _import() async {
    final lop = _lop;
    final rows = (_preview ?? const <ImportRow>[]).where((r) => r.ok).toList();
    if (lop == null || rows.isEmpty) return;
    if (rows.length > 300) {
      showAdminSnack(context, 'Tối đa 300 em mỗi lần — hãy chia nhỏ bảng.');
      return;
    }
    final res = await guard(() async {
      final r = await Sync.i.admin.importStudents(lop, [for (final x in rows) x.toJson()]);
      await refreshOrgQuietly();
      return r;
    });
    if (res == null || !mounted) return;
    // Bỏ mã cá nhân khỏi kết quả ngay: chỉ giữ số lượng + dòng bị bỏ qua.
    final created = (res['created'] is List ? res['created'] as List : const []).length;
    setState(() {
      _result = {'created': created, 'skipped': res['skipped'] is List ? res['skipped'] : const []};
      _preview = null;
      _paste.clear();
    });
    // Đưa kết quả vào tầm mắt (danh sách xem trước vừa biến mất).
    if (_scroll.hasClients) await _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  }

  Future<void> _regenCodes() async {
    if (_regen.isEmpty) return;
    final ok = await confirmAdmin(
      context,
      title: 'Cấp lại mã cá nhân cho ${_regen.length} em?',
      message: 'Phiếu liên kết cũ của các em này hết hiệu lực; phụ huynh cần phiếu mới để liên kết lại. '
          'Chỉ làm khi phiếu bị mất hoặc lộ mã.',
      ok: 'Cấp lại mã',
      danger: true,
    );
    if (!ok || !mounted) return;
    final codes = await guard(() => Sync.i.admin.genCodes(_regen.toList()));
    if (codes == null || !mounted) return;
    setState(_regen.clear);
    showAdminSnack(context, 'Đã cấp lại mã cho ${codes.length} em. In phiếu liên kết mới cho các em này.');
  }

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'Nhập học sinh',
        builder: (context, org) {
          final t = Theme.of(context).textTheme;
          final preview = _preview;
          final valid = preview?.where((r) => r.ok).length ?? 0;
          final existing = _existingKeys(org);
          final students = _lop == null ? const <Map<String, dynamic>>[] : org.studentsIn(_lop!, activeOnly: true);
          return AppPage(
            title: 'Nhập học sinh',
            controller: _scroll,
            bottom: preview == null
                ? BigButton('Xem trước', key: const ValueKey('import-preview'), emoji: '👀', onPressed: busy || _lop == null ? null : _doPreview)
                : BigButton(
                    valid == 0 ? 'Không có dòng hợp lệ' : 'Nhập $valid em vào lớp $_lop',
                    key: const ValueKey('import-go'),
                    emoji: '📥',
                    onPressed: busy || valid == 0 ? null : _import,
                  ),
            children: [
              BusyBar(busy),
              PickerField<String>(
                key: const ValueKey('import-class'),
                label: 'Lớp',
                value: _lop,
                options: org.classChoices,
                onChanged: (v) => setState(() {
                  _lop = v;
                  _preview = null;
                  _result = null;
                  _regen.clear();
                }),
              ),
              formGap,
              const NoticeCard(
                emoji: '📋',
                text: 'Trong Excel / Google Sheets, chọn các cột theo thứ tự: tên thánh · họ tên · năm sinh · tên phụ huynh · '
                    'điện thoại, bấm Sao chép rồi dán vào ô dưới. Dòng tiêu đề tự bỏ qua.',
              ),
              formGap,
              TextField(
                key: const ValueKey('import-paste'),
                controller: _paste,
                minLines: 5,
                maxLines: 10,
                keyboardType: TextInputType.multiline,
                scrollPadding: const EdgeInsets.only(bottom: 120),
                decoration: const InputDecoration(
                  labelText: 'Dán bảng học sinh',
                  hintText: 'Maria\tNguyễn Thị An\t2015\tGiuse Nguyễn Văn Bình\t0912…',
                  alignLabelWithHint: true,
                ),
                onChanged: (_) {
                  if (_preview != null) setState(() => _preview = null);
                },
              ),
              if (_result != null) ...[
                formGap,
                fadeIn(NoticeCard(
                  key: const ValueKey('import-result'),
                  emoji: '✅',
                  color: AppColors.leaf,
                  title: 'Đã thêm ${_result!['created']} em vào lớp $_lop',
                  text: [
                    for (final s in (_result!['skipped'] as List).whereType<Map>()) 'Bỏ qua dòng ${s['dong']}: ${s['ly_do']}',
                    'Bước tiếp theo: in phiếu liên kết để phát cho phụ huynh.',
                  ].join('\n'),
                  action: OutlinedButton(
                    onPressed: () => pushPage(context, LinkSlipsScreen(classes: [_lop!])),
                    child: const Text('In phiếu liên kết'),
                  ),
                )),
              ],
              if (preview != null) ...[
                SectionTitle('Xem trước: ${preview.length} dòng · $valid hợp lệ', emoji: '👀'),
                if (preview.isEmpty) const Text('Chưa có dòng nào — hãy dán bảng vào ô trên.'),
                ...staggered([
                  for (final r in preview.take(300))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AdminCard(
                        key: ValueKey('preview-${r.line}'),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.ok ? '✅' : '⚠️', style: const TextStyle(fontSize: 18)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(r.displayName.isEmpty ? '(dòng ${r.line})' : r.displayName, style: t.titleSmall),
                              Text(
                                [
                                  if (r.namSinh.isNotEmpty) 'Sinh ${r.namSinh}',
                                  if (r.phTen.isNotEmpty) 'PH: ${r.phTen}',
                                  if (r.phDt.isNotEmpty) r.phDt,
                                ].join(' · '),
                                style: t.bodySmall,
                              ),
                              if (!r.ok) Text(r.problems.join(' · '), style: t.bodySmall?.copyWith(color: AppColors.rose)),
                              if (r.ok && existing.contains('${r.hoTen.toLowerCase()}|${r.namSinh}'))
                                Text('Có vẻ đã có trong lớp — máy chủ sẽ bỏ qua', style: t.bodySmall?.copyWith(color: const Color(0xFFB7791F))),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                ]),
              ],
              if (_lop != null) ...[
                SectionTitle('Cấp lại mã cá nhân', emoji: '🔑', trailing: Text('${students.length} em', style: t.bodySmall)),
                Text('Chọn em bị mất / lộ phiếu liên kết. Mã mới chỉ dùng để in phiếu, không lưu trên máy.', style: t.bodyMedium),
                const SizedBox(height: 8),
                if (students.isEmpty) const Text('Lớp chưa có học sinh.'),
                for (final s in students)
                  CheckboxListTile(
                    key: ValueKey('regen-${cellOf(s, 'ma_hs')}'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _regen.contains(cellOf(s, 'ma_hs')),
                    title: Text(personName(s)),
                    subtitle: Text('${cellOf(s, 'ma_hs')}${cellOf(s, 'nam_sinh').isEmpty ? '' : ' · ${cellOf(s, 'nam_sinh')}'}'),
                    onChanged: (v) => setState(() => v == true ? _regen.add(cellOf(s, 'ma_hs')) : _regen.remove(cellOf(s, 'ma_hs'))),
                  ),
                if (students.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  BigButton(
                    _regen.isEmpty ? 'Chọn em để cấp lại mã' : 'Cấp lại mã cho ${_regen.length} em',
                    key: const ValueKey('regen-go'),
                    outlined: true,
                    onPressed: busy || _regen.isEmpty ? null : _regenCodes,
                  ),
                ],
              ],
            ],
          );
        },
      );
}
