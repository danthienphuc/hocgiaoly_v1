import 'package:flutter/material.dart';

import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';

/// Kiểm link ảnh / bài viết: rỗng hoặc http(s)://…
String? checkLink(String v) {
  final s = v.trim();
  if (s.isEmpty) return null;
  final u = Uri.tryParse(s);
  if (u == null || !(u.scheme == 'https' || u.scheme == 'http') || u.host.isEmpty) return 'Dán đường dẫn bắt đầu bằng https://';
  return null;
}

/// #36 — Danh sách bảng tin xứ đoàn (ghim trước, mới trước; tin hết hạn mờ đi).
class BulletinsScreen extends StatefulWidget {
  const BulletinsScreen({super.key});
  @override
  State<BulletinsScreen> createState() => _BulletinsScreenState();
}

class _BulletinsScreenState extends State<BulletinsScreen> with AdminBusy {
  Future<void> _delete(Map<String, dynamic> r) async {
    final ok = await confirmAdmin(context, title: 'Gỡ tin "${cellOf(r, 'tieu_de')}"?', message: 'Tin sẽ không còn hiện trong app gia đình.', ok: 'Gỡ tin', danger: true);
    if (!ok || !mounted) return;
    await attempt(() async {
      await Sync.i.admin.delete('BangTin', [cellOf(r, 'id')]);
      await refreshOrgQuietly();
    }, done: 'Đã gỡ tin.');
  }

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'Bảng tin',
        builder: (context, org) {
          final today = ymdOf(adminToday());
          final rows = [...org.bangTin]..sort((a, b) {
              final ga = truthy(a['ghim']), gb = truthy(b['ghim']);
              if (ga != gb) return ga ? -1 : 1;
              return cellOf(b, 'ngay').compareTo(cellOf(a, 'ngay'));
            });
          return AppPage(
            title: 'Bảng tin',
            bottom: BigButton('Soạn tin mới', key: const ValueKey('bulletin-new'), emoji: '✍️',
                onPressed: busy ? null : () => pushPage(context, const BulletinEditorScreen())),
            children: [
              BusyBar(busy),
              const NoticeCard(
                emoji: '📣',
                text: 'Tin hiện trong "Lớp của con" của các gia đình theo phạm vi (toàn xứ / khối / lớp) đến ngày hết hạn. '
                    'Ảnh để trên Drive / Facebook của xứ — app chỉ lưu đường dẫn.',
              ),
              const SizedBox(height: 8),
              if (rows.isEmpty) const EmptyHint(emoji: '📣', text: 'Chưa có tin nào.'),
              ...staggered([
                for (final r in rows)
                  () {
                    final expired = cellOf(r, 'het_han').isNotEmpty && cellOf(r, 'het_han').compareTo(today) < 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Opacity(
                        opacity: expired ? .55 : 1,
                        child: TapCard(
                          key: ValueKey('bulletin-${cellOf(r, 'id')}'),
                          emoji: truthy(r['ghim']) ? '📌' : '📰',
                          title: cellOf(r, 'tieu_de'),
                          subtitle: [
                            org.scopeLabel(cellOf(r, 'pham_vi')),
                            dmy(cellOf(r, 'ngay')),
                            if (cellOf(r, 'het_han').isNotEmpty) expired ? 'đã hết hạn' : 'đến ${dmy(cellOf(r, 'het_han'))}',
                          ].join(' · '),
                          compact: true,
                          color: truthy(r['ghim']) ? AppColors.rose : null,
                          onTap: () => pushPage(context, BulletinEditorScreen(initial: r)),
                          trailing: IconButton(tooltip: 'Gỡ tin', icon: const Icon(Icons.delete_outline_rounded), onPressed: busy ? null : () => _delete(r)),
                        ),
                      ),
                    );
                  }(),
              ]),
            ],
          );
        },
      );
}

/// #36 — Soạn / sửa một tin: tiêu đề, nội dung, phạm vi, hết hạn, ghim, link, link ảnh → admin.upsert('BangTin').
class BulletinEditorScreen extends StatefulWidget {
  final Map<String, dynamic>? initial;
  const BulletinEditorScreen({super.key, this.initial});
  @override
  State<BulletinEditorScreen> createState() => _BulletinEditorScreenState();
}

class _BulletinEditorScreenState extends State<BulletinEditorScreen> with AdminBusy {
  final _form = GlobalKey<FormState>();
  late final _tieuDe = TextEditingController(text: cellOf(widget.initial, 'tieu_de'));
  late final _noiDung = TextEditingController(text: cellOf(widget.initial, 'noi_dung'));
  late final _link = TextEditingController(text: cellOf(widget.initial, 'link'));
  late final _anh = TextEditingController(text: cellOf(widget.initial, 'anh'));
  late String _phamVi = cellOf(widget.initial, 'pham_vi').isEmpty ? 'all' : cellOf(widget.initial, 'pham_vi');
  late String _ngay = cellOf(widget.initial, 'ngay').isEmpty ? ymdOf(adminToday()) : cellOf(widget.initial, 'ngay');
  late String _hetHan = widget.initial == null ? ymdOf(adminToday().add(const Duration(days: 14))) : cellOf(widget.initial, 'het_han');
  late bool _ghim = truthy(widget.initial?['ghim']);

  @override
  void dispose() {
    for (final c in [_tieuDe, _noiDung, _link, _anh]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_hetHan.isNotEmpty && _hetHan.compareTo(_ngay) < 0) {
      showAdminSnack(context, 'Ngày hết hạn phải sau ngày đăng.');
      return;
    }
    final row = <String, dynamic>{
      if (widget.initial != null) 'id': cellOf(widget.initial, 'id'),
      'ngay': _ngay,
      'het_han': _hetHan,
      'pham_vi': _phamVi,
      'tieu_de': _tieuDe.text.trim(),
      'noi_dung': _noiDung.text.trim(),
      'link': _link.text.trim(),
      'anh': _anh.text.trim(),
      'ghim': _ghim,
      'tac_gia': Sync.i.auth.me?.ma ?? '',
    };
    final ok = await attempt(() async {
      await Sync.i.admin.upsert('BangTin', [row]);
      await refreshOrgQuietly();
    });
    if (ok && mounted) {
      showAdminSnack(context, 'Đã đăng tin. Gia đình thấy sau khi snapshot được dựng lại (≤ 15 phút).');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final org = Sync.i.admin.org;
    final t = Theme.of(context).textTheme;
    return AppPage(
      title: widget.initial == null ? 'Soạn bảng tin' : 'Sửa tin',
      bottom: BigButton(widget.initial == null ? 'Đăng tin' : 'Lưu tin', key: const ValueKey('bulletin-save'), emoji: '📣', onPressed: busy ? null : _save),
      children: [
        BusyBar(busy),
        Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              key: const ValueKey('bulletin-title'),
              controller: _tieuDe,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Tiêu đề *', hintText: 'Vd. Họp phụ huynh khối Thêm Sức'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Nhập tiêu đề' : null,
              onChanged: (_) => setState(() {}),
            ),
            formGap,
            TextFormField(
              key: const ValueKey('bulletin-body'),
              controller: _noiDung,
              minLines: 4,
              maxLines: 12,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              scrollPadding: const EdgeInsets.only(bottom: 120),
              decoration: const InputDecoration(labelText: 'Nội dung', alignLabelWithHint: true),
              onChanged: (_) => setState(() {}),
            ),
            formGap,
            if (org != null)
              PickerField<String>(
                key: const ValueKey('bulletin-scope'),
                label: 'Ai thấy tin này',
                value: _phamVi,
                options: org.scopeChoices,
                onChanged: (v) => setState(() => _phamVi = v),
              ),
            formGap,
            DateField(label: 'Ngày đăng', value: _ngay, onChanged: (v) => setState(() => _ngay = v)),
            formGap,
            DateField(
              label: 'Hết hạn',
              value: _hetHan,
              allowClear: true,
              helper: 'Sau ngày này tin tự ẩn',
              onChanged: (v) => setState(() => _hetHan = v),
            ),
            formGap,
            SwitchListTile(
              key: const ValueKey('bulletin-pin'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: const Text('Ghim lên đầu'),
              value: _ghim,
              onChanged: (v) => setState(() => _ghim = v),
            ),
            formGap,
            TextFormField(
              key: const ValueKey('bulletin-link'),
              controller: _link,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'Link bài viết (tuỳ chọn)', hintText: 'https://…'),
              validator: (v) => checkLink(v ?? ''),
            ),
            formGap,
            TextFormField(
              key: const ValueKey('bulletin-image'),
              controller: _anh,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Link ảnh (tuỳ chọn)',
                hintText: 'https://…',
                helperText: 'Chỉ lưu đường dẫn — ảnh để trên Drive / Facebook của xứ',
              ),
              validator: (v) => checkLink(v ?? ''),
            ),
            const SectionTitle('Gia đình sẽ thấy', emoji: '👀'),
            fadeIn(AdminCard(
              key: const ValueKey('bulletin-preview'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(_ghim ? '📌' : '📰', style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_tieuDe.text.trim().isEmpty ? 'Tiêu đề tin' : _tieuDe.text.trim(), style: t.titleMedium)),
                ]),
                const SizedBox(height: 4),
                Text('${dmy(_ngay)} · ${org?.scopeLabel(_phamVi) ?? _phamVi}', style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
                if (_noiDung.text.trim().isNotEmpty) ...[const SizedBox(height: 6), Text(_noiDung.text.trim(), style: t.bodyMedium)],
              ]),
            )),
          ]),
        ),
      ],
    );
  }
}
