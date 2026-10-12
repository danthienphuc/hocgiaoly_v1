import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/content.dart';
import '../../core/sync/sync.dart';
import '../../ui/qr_view.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';
import 'link_slips_screen.dart';
import 'student_import.dart';

/// #31 — Cây tổ chức: Khối → Lớp → GLV / số em. Thêm / sửa / xoá mềm bằng form (admin.upsert / admin.delete).
class OrgTreeScreen extends StatefulWidget {
  const OrgTreeScreen({super.key});
  @override
  State<OrgTreeScreen> createState() => _OrgTreeScreenState();
}

class _OrgTreeScreenState extends State<OrgTreeScreen> with AdminBusy {
  Future<void> _addMenu() async {
    final org = Sync.i.admin.org;
    final choice = await showAppSheet<String>(
      context,
      child: Builder(
        builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Thêm mới', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 12),
          TapCard(
              key: const ValueKey('add-khoi'),
              emoji: '🏫',
              title: 'Khối',
              subtitle: 'Vd. Thêm Sức, Xưng Tội – Rước Lễ',
              compact: true,
              onTap: () => Navigator.pop(ctx, 'khoi')),
          const SizedBox(height: 10),
          TapCard(
              key: const ValueKey('add-lop'),
              emoji: '📚',
              title: 'Lớp',
              subtitle: (org?.khoi.isEmpty ?? true) ? 'Nên tạo khối trước' : 'Hiện mã lớp cho phụ huynh sau khi lưu',
              compact: true,
              onTap: () => Navigator.pop(ctx, 'lop')),
          const SizedBox(height: 10),
          TapCard(
              key: const ValueKey('add-glv'),
              emoji: '🧑‍🏫',
              title: 'Giáo lý viên',
              subtitle: 'Hiện PIN tạm + QR cài máy (một lần)',
              compact: true,
              onTap: () => Navigator.pop(ctx, 'glv')),
        ]),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'khoi':
        await pushPage(context, const KhoiFormScreen());
      case 'lop':
        await pushPage(context, const LopFormScreen());
      case 'glv':
        await pushPage(context, const GlvFormScreen());
    }
  }

  Future<void> _softDelete(String tab, String ma, String what, {String extra = ''}) async {
    final ok = await confirmAdmin(
      context,
      title: 'Xoá $what?',
      message: 'Xoá mềm: dòng vẫn còn trong Google Sheet (cột trang_thai = xoa) để khôi phục khi cần.$extra',
      ok: 'Xoá',
      danger: true,
    );
    if (!ok || !mounted) return;
    await attempt(() async {
      await Sync.i.admin.delete(tab, [ma]);
      await refreshOrgQuietly();
    }, done: 'Đã xoá $what.');
  }

  Future<void> _rotate(String lop) async {
    final ok = await confirmAdmin(
      context,
      title: 'Đổi mã đọc của lớp $lop?',
      message: 'Mọi phiếu liên kết đã phát của lớp sẽ HẾT HIỆU LỰC. Phải in lại phiếu cho cả lớp và phụ huynh liên kết lại. '
          'Chỉ làm khi mã lớp bị lộ ra ngoài.',
      ok: 'Đổi mã',
      danger: true,
    );
    if (!ok || !mounted) return;
    final code = await guard(() async {
      final c = await Sync.i.admin.rotateClassKey(lop);
      await refreshOrgQuietly();
      return c;
    });
    if (code == null || !mounted) return;
    await showOnce(context,
        title: 'Mã lớp mới', value: code, note: 'Nhớ in lại phiếu liên kết cho cả lớp — phiếu cũ không dùng được nữa.');
  }

  Future<void> _resetPin(Map<String, dynamic> g) async {
    final ma = cellOf(g, 'ma_glv');
    final ok = await confirmAdmin(
      context,
      title: 'Đặt lại PIN cho $ma?',
      message: 'App tạo PIN tạm mới (chỉ hiện một lần). Các máy đang đăng nhập bằng mã này sẽ phải đăng nhập lại.',
      ok: 'Đặt lại PIN',
    );
    if (!ok || !mounted) return;
    final pin = await guard(() => Sync.i.admin.resetPin(ma));
    if (pin == null || !mounted) return;
    await pushPage(context, TeacherSetupScreen(maGlv: ma, tenGlv: personName(g), pin: pin));
  }

  void _classSheet(OrgData org, Map<String, dynamic> l) {
    final ma = cellOf(l, 'ma_lop');
    final hs = org.studentsIn(ma, activeOnly: true).length;
    final teachers = org.teachersOf(ma).map(personName).join(', ');
    final code = org.classCode(ma);
    showAppSheet<void>(
      context,
      child: Builder(builder: (ctx) {
        final t = Theme.of(ctx).textTheme;
        void go(Widget page) {
          Navigator.pop(ctx);
          pushPage(context, page);
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(org.classLabel(ma), style: t.titleLarge),
          const SizedBox(height: 6),
          Text(
            [
              if (cellOf(l, 'lich_hoc').isNotEmpty) 'Lịch: ${cellOf(l, 'lich_hoc')}',
              if (cellOf(l, 'phong').isNotEmpty) cellOf(l, 'phong'),
              '$hs em đang học',
              if (cellOf(l, 'ngay_bi_tich').isNotEmpty) 'Bí tích: ${dmy(cellOf(l, 'ngay_bi_tich'))}',
            ].join(' · '),
            style: t.bodyMedium,
          ),
          if (teachers.isNotEmpty) Text('GLV: $teachers', style: t.bodyMedium),
          if (code.isNotEmpty) ...[
            const SizedBox(height: 6),
            SelectableText('Mã lớp cho phụ huynh: $code', style: t.titleSmall),
          ],
          const SizedBox(height: 14),
          TapCard(
              key: const ValueKey('class-edit'),
              emoji: '✏️',
              title: 'Sửa thông tin lớp',
              compact: true,
              onTap: () => go(LopFormScreen(initial: l))),
          const SizedBox(height: 8),
          TapCard(
              key: const ValueKey('class-import'),
              emoji: '🧒',
              title: 'Nhập học sinh · cấp lại mã',
              compact: true,
              onTap: () => go(StudentImportScreen(lop: ma))),
          const SizedBox(height: 8),
          TapCard(
              key: const ValueKey('class-slips'),
              emoji: '🔗',
              title: 'In phiếu liên kết',
              compact: true,
              onTap: () => go(LinkSlipsScreen(classes: [ma]))),
          const SizedBox(height: 8),
          TapCard(
            key: const ValueKey('class-rotate'),
            emoji: '🔄',
            title: 'Đổi mã đọc của lớp',
            subtitle: 'Phải in lại phiếu liên kết cả lớp',
            compact: true,
            color: const Color(0xFFB7791F),
            onTap: () {
              Navigator.pop(ctx);
              _rotate(ma);
            },
          ),
          const SizedBox(height: 8),
          TapCard(
            key: const ValueKey('class-delete'),
            emoji: '🗑️',
            title: 'Xoá lớp (xoá mềm)',
            compact: true,
            color: AppColors.rose,
            onTap: () {
              Navigator.pop(ctx);
              _softDelete('Lop', ma, 'lớp $ma',
                  extra: hs > 0 ? '\n\nLớp còn $hs em đang học — hãy chuyển các em sang lớp khác trước (trong Sheet).' : '');
            },
          ),
        ]);
      }),
    );
  }

  void _khoiSheet(OrgData org, Map<String, dynamic> k) {
    final ma = cellOf(k, 'ma_khoi');
    final n = org.classesOfKhoi(ma).length;
    showAppSheet<void>(
      context,
      child: Builder(
        builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Khối ${cellOf(k, 'ten_khoi')}', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 14),
          TapCard(
            emoji: '✏️',
            title: 'Sửa khối',
            compact: true,
            onTap: () {
              Navigator.pop(ctx);
              pushPage(context, KhoiFormScreen(initial: k));
            },
          ),
          const SizedBox(height: 8),
          TapCard(
            emoji: '📚',
            title: 'Thêm lớp vào khối',
            compact: true,
            onTap: () {
              Navigator.pop(ctx);
              pushPage(context, LopFormScreen(khoi: ma));
            },
          ),
          const SizedBox(height: 8),
          TapCard(
            emoji: '🗑️',
            title: 'Xoá khối (xoá mềm)',
            compact: true,
            color: AppColors.rose,
            onTap: () {
              Navigator.pop(ctx);
              _softDelete('Khoi', ma, 'khối $ma', extra: n > 0 ? '\n\nKhối còn $n lớp — các lớp sẽ hiện ở mục "chưa thuộc khối".' : '');
            },
          ),
        ]),
      ),
    );
  }

  void _glvSheet(OrgData org, Map<String, dynamic> g) {
    final ma = cellOf(g, 'ma_glv');
    final self = Sync.i.auth.me?.ma.toUpperCase() == ma.toUpperCase();
    showAppSheet<void>(
      context,
      child: Builder(builder: (ctx) {
        final t = Theme.of(ctx).textTheme;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(personName(g).isEmpty ? ma : personName(g), style: t.titleLarge),
          Text(
            [
              ma,
              cellOf(g, 'vai_tro') == 'admin' ? 'Admin' : 'Giáo lý viên',
              if (cellOf(g, 'lop').isNotEmpty) 'Lớp ${splitCodes(cellOf(g, 'lop')).join(', ')}',
              if (cellOf(g, 'dien_thoai').isNotEmpty) cellOf(g, 'dien_thoai'),
            ].join(' · '),
            style: t.bodyMedium,
          ),
          if (truthy(g['khoa'])) Text('🔒 Đang bị khoá do nhập sai PIN nhiều lần — đặt lại PIN để mở.', style: t.bodySmall),
          const SizedBox(height: 14),
          TapCard(
            key: const ValueKey('glv-edit'),
            emoji: '✏️',
            title: 'Sửa thông tin / phân lớp',
            compact: true,
            onTap: () {
              Navigator.pop(ctx);
              pushPage(context, GlvFormScreen(initial: g));
            },
          ),
          const SizedBox(height: 8),
          TapCard(
            key: const ValueKey('glv-qr'),
            emoji: '📲',
            title: 'QR cài máy',
            subtitle: 'Không chứa PIN',
            compact: true,
            onTap: () {
              Navigator.pop(ctx);
              pushPage(context, TeacherSetupScreen(maGlv: ma, tenGlv: personName(g)));
            },
          ),
          const SizedBox(height: 8),
          TapCard(
            key: const ValueKey('glv-reset'),
            emoji: '🔑',
            title: 'Đặt lại PIN',
            subtitle: 'PIN tạm hiện một lần',
            compact: true,
            color: const Color(0xFFB7791F),
            onTap: () {
              Navigator.pop(ctx);
              _resetPin(g);
            },
          ),
          if (!self) ...[
            const SizedBox(height: 8),
            TapCard(
              key: const ValueKey('glv-delete'),
              emoji: '🗑️',
              title: 'Ngừng hoạt động (xoá mềm)',
              subtitle: 'Đăng xuất mọi máy của GLV này',
              compact: true,
              color: AppColors.rose,
              onTap: () {
                Navigator.pop(ctx);
                _softDelete('GLV', ma, 'giáo lý viên $ma');
              },
            ),
          ],
        ]);
      }),
    );
  }

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'Cây tổ chức',
        builder: (context, org) {
          final t = Theme.of(context).textTheme;
          final glv = [...org.glv]..sort((a, b) => cellOf(a, 'ma_glv').compareTo(cellOf(b, 'ma_glv')));
          return AppPage(
            title: 'Cây tổ chức',
            bottom: BigButton('Thêm khối · lớp · GLV', key: const ValueKey('org-add'), emoji: '➕', onPressed: busy ? null : _addMenu),
            children: [
              BusyBar(busy),
              Text(org.tenXu, style: t.titleMedium),
              Text('${org.khoi.length} khối · ${org.lop.length} lớp · ${org.glv.length} GLV · ${org.activeStudentCount} em',
                  style: t.bodyMedium?.copyWith(color: AppColors.inkSoft)),
              const SectionTitle('Khối & lớp', emoji: '🏫'),
              if (org.khoi.isEmpty && org.lop.isEmpty) const EmptyHint(emoji: '🏫', text: 'Chưa có khối / lớp nào. Bấm "Thêm" để bắt đầu.'),
              ...staggered([
                for (final k in org.khoiSorted) _khoiCard(context, org, k, org.classesOfKhoi(cellOf(k, 'ma_khoi'))),
                if (org.orphanClasses.isNotEmpty) _khoiCard(context, org, null, org.orphanClasses),
              ]),
              const SectionTitle('Giáo lý viên', emoji: '🧑‍🏫'),
              ...staggered([
                for (final g in glv)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TapCard(
                      key: ValueKey('glv-${cellOf(g, 'ma_glv')}'),
                      emoji: cellOf(g, 'vai_tro') == 'admin' ? '🛡️' : '🧑‍🏫',
                      title: personName(g).isEmpty ? cellOf(g, 'ma_glv') : personName(g),
                      subtitle: [
                        cellOf(g, 'ma_glv'),
                        if (cellOf(g, 'vai_tro') == 'admin') 'admin',
                        splitCodes(cellOf(g, 'lop')).isEmpty ? 'chưa phân lớp' : 'lớp ${splitCodes(cellOf(g, 'lop')).join(', ')}',
                      ].join(' · '),
                      compact: true,
                      color: cellOf(g, 'vai_tro') == 'admin' ? AppColors.grape : AppColors.leaf,
                      onTap: () => _glvSheet(org, g),
                    ),
                  ),
              ]),
              const SizedBox(height: 8),
              const NoticeCard(
                emoji: '💡',
                text: 'Sửa hàng loạt (đổi lớp cho nhiều em, sửa nhiều dòng) nên làm thẳng trong Google Sheet của xứ; '
                    'app cập nhật sau khi bấm làm mới.',
              ),
            ],
          );
        },
      );

  Widget _khoiCard(BuildContext context, OrgData org, Map<String, dynamic>? k, List<Map<String, dynamic>> classes) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final level = k == null ? null : Content.i.level(cellOf(k, 'level_id'));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: ValueKey('khoi-${k == null ? '_' : cellOf(k, 'ma_khoi')}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
            onTap: k == null ? null : () => _khoiSheet(org, k),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(k == null ? 'Lớp chưa thuộc khối' : 'Khối ${cellOf(k, 'ten_khoi')}', style: t.titleMedium),
                    if (k != null)
                      Text(
                        [
                          cellOf(k, 'ma_khoi'),
                          if (level != null) level.short else if (cellOf(k, 'level_id').isNotEmpty) cellOf(k, 'level_id'),
                          if (cellOf(k, 'bi_tich').isNotEmpty) 'Bí tích: ${cellOf(k, 'bi_tich')}',
                        ].join(' · '),
                        style: t.bodySmall,
                      ),
                  ]),
                ),
                if (k != null) Icon(Icons.more_horiz_rounded, color: scheme.primary),
              ]),
            ),
          ),
          if (classes.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Text('Chưa có lớp.', style: t.bodyMedium?.copyWith(color: AppColors.inkSoft)),
            ),
          for (final l in classes) _classRow(context, org, l),
        ]),
      ),
    );
  }

  Widget _classRow(BuildContext context, OrgData org, Map<String, dynamic> l) {
    final t = Theme.of(context).textTheme;
    final ma = cellOf(l, 'ma_lop');
    final n = org.studentsIn(ma, activeOnly: true).length;
    final teachers = org.teachersOf(ma).map((g) => cellOf(g, 'ho_ten').split(' ').last).join(', ');
    final closed = !const {'', 'mo'}.contains(cellOf(l, 'trang_thai').toLowerCase());
    return InkWell(
      key: ValueKey('lop-$ma'),
      onTap: () => _classSheet(org, l),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: .4)))),
        child: Row(children: [
          const Text('📚', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${cellOf(l, 'ten_lop')}${closed ? ' (${cellOf(l, 'trang_thai')})' : ''}', style: t.titleSmall),
              Text(
                [ma, '$n em', if (cellOf(l, 'lich_hoc').isNotEmpty) cellOf(l, 'lich_hoc'), if (teachers.isNotEmpty) 'GLV: $teachers'].join(' · '),
                style: t.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded),
        ]),
      ),
    );
  }
}

// ───────────────────────── Form khối ─────────────────────────

class KhoiFormScreen extends StatefulWidget {
  final Map<String, dynamic>? initial;
  const KhoiFormScreen({super.key, this.initial});
  @override
  State<KhoiFormScreen> createState() => _KhoiFormScreenState();
}

class _KhoiFormScreenState extends State<KhoiFormScreen> with AdminBusy {
  final _form = GlobalKey<FormState>();
  late final _ma = TextEditingController(text: cellOf(widget.initial, 'ma_khoi'));
  late final _ten = TextEditingController(text: cellOf(widget.initial, 'ten_khoi'));
  late final _biTich = TextEditingController(text: cellOf(widget.initial, 'bi_tich'));
  late final _thuTu = TextEditingController(text: cellOf(widget.initial, 'thu_tu'));
  late String _ct = cellOf(widget.initial, 'chuong_trinh').isEmpty ? 'hongAn' : cellOf(widget.initial, 'chuong_trinh');
  late String _level = cellOf(widget.initial, 'level_id');

  bool get _isNew => widget.initial == null;

  @override
  void dispose() {
    for (final c in [_ma, _ten, _biTich, _thuTu]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final row = <String, dynamic>{
      'ma_khoi': _ma.text.trim().toUpperCase(),
      'ten_khoi': _ten.text.trim(),
      'chuong_trinh': _ct,
      'level_id': _level,
      'bi_tich': _biTich.text.trim(),
      if (_thuTu.text.trim().isNotEmpty) 'thu_tu': int.tryParse(_thuTu.text.trim()) ?? _thuTu.text.trim(),
      if (_isNew) 'trang_thai': 'mo',
    };
    final ok = await attempt(() async {
      await Sync.i.admin.upsert('Khoi', [row]);
      await refreshOrgQuietly();
    });
    if (ok && mounted) {
      showAdminSnack(context, 'Đã lưu khối ${row['ma_khoi']}.');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final levels = Content.i.levelsFor(_ct);
    return AppPage(
      title: _isNew ? 'Thêm khối' : 'Sửa khối',
      bottom: BigButton('Lưu khối', key: const ValueKey('form-save'), emoji: '💾', onPressed: busy ? null : _save),
      children: [
        BusyBar(busy),
        Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              key: const ValueKey('f-ma_khoi'),
              controller: _ma,
              enabled: _isNew,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [_upper, FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), LengthLimitingTextInputFormatter(8)],
              decoration: const InputDecoration(labelText: 'Mã khối *', helperText: 'Chữ in hoa / số, vd. TS, XL'),
              validator: (v) => RegExp(r'^[A-Z0-9]{1,8}$').hasMatch((v ?? '').trim().toUpperCase()) ? null : 'Nhập mã 1–8 chữ/số',
            ),
            formGap,
            TextFormField(
              key: const ValueKey('f-ten_khoi'),
              controller: _ten,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Tên khối *', hintText: 'Vd. Thêm Sức'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Nhập tên khối' : null,
            ),
            formGap,
            PickerField<String>(
              label: 'Chương trình',
              value: _ct,
              options: const [Choice('hongAn', 'Hồng Ân (cấp 1–3)'), Choice('hiepThong', 'Hiệp Thông (HT1–HT12)')],
              onChanged: (v) => setState(() {
                _ct = v;
                _level = '';
              }),
            ),
            formGap,
            PickerField<String>(
              label: 'Cấp bài học',
              value: _level.isEmpty ? null : _level,
              options: [for (final l in levels) Choice(l.id, '${l.short} · ${l.title}', sub: l.ages)],
              helper: 'Dùng để chọn bài trong lịch năm học',
              onChanged: (v) => setState(() => _level = v),
            ),
            formGap,
            TextFormField(
              controller: _biTich,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Bí tích (nếu có)', hintText: 'Vd. Rước Lễ Lần Đầu'),
            ),
            formGap,
            TextFormField(
              controller: _thuTu,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Thứ tự hiển thị', hintText: '1, 2, 3…'),
            ),
          ]),
        ),
      ],
    );
  }
}

final _upper = TextInputFormatter.withFunction((o, n) => n.copyWith(text: n.text.toUpperCase()));

// ───────────────────────── Form lớp ─────────────────────────

class LopFormScreen extends StatefulWidget {
  final Map<String, dynamic>? initial;

  /// Khối mặc định khi thêm lớp mới.
  final String? khoi;
  const LopFormScreen({super.key, this.initial, this.khoi});
  @override
  State<LopFormScreen> createState() => _LopFormScreenState();
}

class _LopFormScreenState extends State<LopFormScreen> with AdminBusy {
  final _form = GlobalKey<FormState>();
  late final _ma = TextEditingController(text: cellOf(widget.initial, 'ma_lop'));
  late final _ten = TextEditingController(text: cellOf(widget.initial, 'ten_lop'));
  late final _lich = TextEditingController(text: cellOf(widget.initial, 'lich_hoc'));
  late final _phong = TextEditingController(text: cellOf(widget.initial, 'phong'));
  late String _khoi = widget.initial == null ? (widget.khoi ?? '') : cellOf(widget.initial, 'ma_khoi');
  late String _level = cellOf(widget.initial, 'level_id');
  late String _ngayBiTich = cellOf(widget.initial, 'ngay_bi_tich');
  late bool _hienTen = widget.initial == null ? true : truthy(widget.initial!['hien_ten_glv']);

  bool get _isNew => widget.initial == null;

  @override
  void dispose() {
    for (final c in [_ma, _ten, _lich, _phong]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_khoi.isEmpty) {
      showAdminSnack(context, 'Chọn khối cho lớp.');
      return;
    }
    final org = Sync.i.admin.org;
    final row = <String, dynamic>{
      'ma_lop': _ma.text.trim().toUpperCase(),
      'ten_lop': _ten.text.trim(),
      'ma_khoi': _khoi,
      'level_id': _level.isEmpty ? cellOf(org?.khoiRow(_khoi), 'level_id') : _level,
      'lich_hoc': _lich.text.trim(),
      'phong': _phong.text.trim(),
      'ngay_bi_tich': _ngayBiTich,
      'hien_ten_glv': _hienTen,
    };
    final res = await guard(() async {
      final r = await Sync.i.admin.upsert('Lop', [row]);
      await refreshOrgQuietly();
      return r;
    });
    if (res == null || !mounted) return;
    final created = (res['created'] is List ? res['created'] as List : const []).whereType<Map>().toList();
    final code = created.isEmpty ? '' : '${created.first['code'] ?? ''}';
    if (_isNew && code.isNotEmpty) {
      await showOnce(context,
          title: 'Đã tạo lớp ${row['ma_lop']}',
          value: code,
          note: 'Đây là mã lớp cho phụ huynh (MALOP-MADOC). Sau khi nhập học sinh, in phiếu liên kết để phát cho từng gia đình.');
    } else {
      showAdminSnack(context, 'Đã lưu lớp ${row['ma_lop']}.');
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final org = Sync.i.admin.org;
    final ct = cellOf(org?.khoiRow(_khoi), 'chuong_trinh');
    final levels = ct.isEmpty ? Content.i.levels : Content.i.levelsFor(ct);
    return AppPage(
      title: _isNew ? 'Thêm lớp' : 'Sửa lớp ${cellOf(widget.initial, 'ma_lop')}',
      bottom: BigButton('Lưu lớp', key: const ValueKey('form-save'), emoji: '💾', onPressed: busy ? null : _save),
      children: [
        BusyBar(busy),
        Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              key: const ValueKey('f-ma_lop'),
              controller: _ma,
              enabled: _isNew,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [_upper, FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), LengthLimitingTextInputFormatter(8)],
              decoration: const InputDecoration(labelText: 'Mã lớp *', helperText: '2–8 chữ in hoa / số, vd. TS2A — in trên phiếu, khó đổi'),
              validator: (v) => ClassCode.isLop((v ?? '').trim().toUpperCase()) ? null : 'Mã lớp gồm 2–8 chữ in hoa / số',
            ),
            formGap,
            TextFormField(
              key: const ValueKey('f-ten_lop'),
              controller: _ten,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Tên lớp *', hintText: 'Vd. Thêm Sức 2A'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Nhập tên lớp' : null,
            ),
            formGap,
            PickerField<String>(
              key: const ValueKey('f-ma_khoi'),
              label: 'Khối *',
              value: _khoi.isEmpty ? null : _khoi,
              options: [for (final k in org?.khoiSorted ?? const <Map<String, dynamic>>[]) Choice(cellOf(k, 'ma_khoi'), cellOf(k, 'ten_khoi'), sub: cellOf(k, 'ma_khoi'))],
              onChanged: (v) => setState(() {
                _khoi = v;
                _level = '';
              }),
            ),
            formGap,
            PickerField<String>(
              label: 'Cấp bài học',
              value: _level.isEmpty ? null : _level,
              hint: 'Theo khối',
              options: [for (final l in levels) Choice(l.id, '${l.short} · ${l.title}', sub: l.ages)],
              onChanged: (v) => setState(() => _level = v),
            ),
            formGap,
            TextFormField(
              controller: _lich,
              decoration: const InputDecoration(labelText: 'Lịch học', hintText: 'CN 08:00-09:15'),
            ),
            formGap,
            TextFormField(controller: _phong, decoration: const InputDecoration(labelText: 'Phòng', hintText: 'Phòng 5')),
            formGap,
            DateField(
              label: 'Ngày lãnh bí tích',
              value: _ngayBiTich,
              allowClear: true,
              onChanged: (v) => setState(() => _ngayBiTich = v),
            ),
            formGap,
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: const Text('Hiện tên GLV cho phụ huynh'),
              subtitle: const Text('Trong "Lớp của con"'),
              value: _hienTen,
              onChanged: (v) => setState(() => _hienTen = v),
            ),
          ]),
        ),
      ],
    );
  }
}

// ───────────────────────── Form giáo lý viên ─────────────────────────

class GlvFormScreen extends StatefulWidget {
  final Map<String, dynamic>? initial;
  const GlvFormScreen({super.key, this.initial});
  @override
  State<GlvFormScreen> createState() => _GlvFormScreenState();
}

class _GlvFormScreenState extends State<GlvFormScreen> with AdminBusy {
  final _form = GlobalKey<FormState>();
  late final _ma = TextEditingController(text: cellOf(widget.initial, 'ma_glv'));
  late final _tenThanh = TextEditingController(text: cellOf(widget.initial, 'ten_thanh'));
  late final _hoTen = TextEditingController(text: cellOf(widget.initial, 'ho_ten'));
  late final _dt = TextEditingController(text: cellOf(widget.initial, 'dien_thoai'));
  late String _vaiTro = cellOf(widget.initial, 'vai_tro') == 'admin' ? 'admin' : 'glv';
  late final Set<String> _lop = splitCodes(cellOf(widget.initial, 'lop')).toSet();

  bool get _isNew => widget.initial == null;

  @override
  void dispose() {
    for (final c in [_ma, _tenThanh, _hoTen, _dt]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final ma = _ma.text.trim().toUpperCase();
    final row = <String, dynamic>{
      'ma_glv': ma,
      'ten_thanh': _tenThanh.text.trim(),
      'ho_ten': _hoTen.text.trim(),
      'dien_thoai': _dt.text.trim(),
      'vai_tro': _vaiTro,
      'lop': (_lop.toList()..sort()).join(','),
    };
    final res = await guard(() async {
      final r = await Sync.i.admin.upsert('GLV', [row]);
      await refreshOrgQuietly();
      return r;
    });
    if (res == null || !mounted) return;
    final created = (res['created'] is List ? res['created'] as List : const []).whereType<Map>().toList();
    final pin = created.isEmpty ? '' : '${created.first['pin'] ?? ''}';
    if (_isNew && pin.isNotEmpty) {
      // PIN tạm chỉ truyền thẳng sang màn hiển thị (bộ nhớ) — không lưu ở đâu.
      await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => TeacherSetupScreen(maGlv: ma, tenGlv: '${row['ten_thanh']} ${row['ho_ten']}'.trim(), pin: pin),
      ));
    } else {
      showAdminSnack(context, 'Đã lưu giáo lý viên $ma.');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final org = Sync.i.admin.org;
    final changingRole = !_isNew && _vaiTro != (cellOf(widget.initial, 'vai_tro') == 'admin' ? 'admin' : 'glv');
    return AppPage(
      title: _isNew ? 'Thêm giáo lý viên' : 'Sửa ${cellOf(widget.initial, 'ma_glv')}',
      bottom: BigButton(_isNew ? 'Tạo & hiện PIN tạm' : 'Lưu', key: const ValueKey('form-save'), emoji: '💾', onPressed: busy ? null : _save),
      children: [
        BusyBar(busy),
        Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              key: const ValueKey('f-ma_glv'),
              controller: _ma,
              enabled: _isNew,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [_upper, FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9_-]')), LengthLimitingTextInputFormatter(20)],
              decoration: const InputDecoration(labelText: 'Mã GLV *', helperText: 'Dùng để đăng nhập, vd. GLV03'),
              validator: (v) {
                final s = (v ?? '').trim().toUpperCase();
                if (!RegExp(r'^[A-Z0-9_-]{2,20}$').hasMatch(s)) return 'Mã gồm 2–20 chữ in hoa / số';
                if (_isNew && org?.glvRow(s) != null) return 'Mã này đã có';
                return null;
              },
            ),
            formGap,
            TextFormField(
              key: const ValueKey('f-ten_thanh'),
              controller: _tenThanh,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Tên thánh', hintText: 'Maria'),
            ),
            formGap,
            TextFormField(
              key: const ValueKey('f-ho_ten'),
              controller: _hoTen,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Họ tên *', hintText: 'Nguyễn Thị Ngọc'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Nhập họ tên' : null,
            ),
            formGap,
            TextFormField(
              controller: _dt,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')), LengthLimitingTextInputFormatter(15)],
              decoration: const InputDecoration(labelText: 'Điện thoại', hintText: '09…'),
            ),
            formGap,
            Text('Vai trò', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(label: const Text('Giáo lý viên'), selected: _vaiTro == 'glv', onSelected: (_) => setState(() => _vaiTro = 'glv')),
              ChoiceChip(
                  key: const ValueKey('role-admin'),
                  label: const Text('Admin xứ đoàn'),
                  selected: _vaiTro == 'admin',
                  onSelected: (_) => setState(() => _vaiTro = 'admin')),
            ]),
            if (changingRole)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Đổi vai trò sẽ đăng xuất mọi máy của người này.', style: Theme.of(context).textTheme.bodySmall),
              ),
            formGap,
            Text('Lớp phụ trách', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            if (org == null || org.lop.isEmpty)
              const Text('Chưa có lớp nào.')
            else
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final l in org.lopSorted)
                  FilterChip(
                    key: ValueKey('glv-lop-${cellOf(l, 'ma_lop')}'),
                    label: Text(cellOf(l, 'ma_lop')),
                    tooltip: cellOf(l, 'ten_lop'),
                    selected: _lop.contains(cellOf(l, 'ma_lop')),
                    onSelected: (v) => setState(() => v ? _lop.add(cellOf(l, 'ma_lop')) : _lop.remove(cellOf(l, 'ma_lop'))),
                  ),
              ]),
            const SizedBox(height: 16),
            if (_isNew)
              const NoticeCard(
                emoji: '🔑',
                text: 'Sau khi tạo, app hiện PIN tạm MỘT lần và mã QR cài máy. GLV quét QR, nhập PIN tạm rồi tự đặt PIN mới.',
              ),
          ]),
        ),
      ],
    );
  }
}

// ───────────────────────── Cài máy GLV (PIN tạm + QR) ─────────────────────────

/// Hiện PIN tạm (nếu có — đúng một lần, chỉ trong bộ nhớ) và QR cài máy `HGL1|G|<url>|<ma_glv>` (không chứa PIN).
class TeacherSetupScreen extends StatelessWidget {
  final String maGlv;
  final String tenGlv;
  final String? pin;
  const TeacherSetupScreen({super.key, required this.maGlv, this.tenGlv = '', this.pin});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final server = Sync.i.config?.server;
    final w = MediaQuery.sizeOf(context).width;
    final p = pin;
    return AppPage(
      title: 'Cài máy cho $maGlv',
      bottom: BigButton(p == null ? 'Xong' : 'Tôi đã ghi lại PIN', key: const ValueKey('setup-done'), onPressed: () => Navigator.pop(context)),
      children: [
        if (tenGlv.isNotEmpty) Text(tenGlv, style: t.titleLarge),
        const SizedBox(height: 8),
        if (p != null)
          fadeIn(Container(
            key: const ValueKey('temp-pin'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(AppSpace.radius),
              border: Border.all(color: AppColors.gold.withValues(alpha: .5)),
            ),
            child: Column(children: [
              Text('PIN tạm — chỉ hiện một lần', style: t.titleSmall),
              const SizedBox(height: 6),
              FittedBox(
                child: SelectableText(
                  p.length == 6 ? '${p.substring(0, 3)} ${p.substring(3)}' : p,
                  style: t.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 4, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              const SizedBox(height: 6),
              Text('Đọc / ghi giấy trao tận tay GLV. App không lưu PIN này; rời màn là mất. GLV đổi PIN ngay sau lần đăng nhập đầu.',
                  textAlign: TextAlign.center, style: t.bodySmall),
            ]),
          )),
        const SizedBox(height: 16),
        if (server == null)
          NoticeCard(emoji: '⚠️', text: SyncError.notConfigured.message, color: AppColors.rose)
        else
          Center(
            child: QrView(
              data: LinkPayload.teacherSetup(server, maGlv).encode(),
              size: min(240, w - 96),
              label: 'Mã cài máy · $maGlv',
              semanticLabel: 'Mã QR cài máy cho giáo lý viên $maGlv',
            ),
          ),
        const SizedBox(height: 16),
        AdminCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Giáo lý viên làm 3 bước', style: t.titleMedium),
            const SizedBox(height: 6),
            const Text('1. Cài app Học Giáo Lý → màn chào mừng → "Tôi là giáo lý viên".'),
            const Text('2. Quét mã QR này — máy tự điền máy chủ giáo xứ và mã GLV.'),
            const Text('3. Nhập PIN tạm, rồi đặt PIN mới 6 số của riêng mình.'),
            const SizedBox(height: 8),
            Text('Mã QR không chứa PIN — có thể chụp gửi riêng; PIN nên trao trực tiếp.', style: t.bodySmall),
          ]),
        ),
      ],
    );
  }
}
