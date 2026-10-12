import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';
import 'link_slips_pdf.dart';

/// #48 — In phiếu liên kết gia đình cho một lớp (GLV: lớp mình; admin: mọi lớp).
///
/// Mã cá nhân tải trực tuyến (`Sync.i.teacher.linkSlips`), CHỈ giữ trong bộ nhớ của màn này;
/// in / chia sẻ xong là bỏ (và bỏ khi rời màn). Không ghi xuống máy.
class LinkSlipsScreen extends StatefulWidget {
  /// Các lớp được chọn; null = lớp của GLV (admin: mọi lớp nếu đã tải dữ liệu xứ đoàn).
  final List<String>? classes;
  const LinkSlipsScreen({super.key, this.classes});
  @override
  State<LinkSlipsScreen> createState() => _LinkSlipsScreenState();
}

class _LinkSlipsScreenState extends State<LinkSlipsScreen> with AdminBusy {
  String? _lop;

  /// Mã của lớp đang chọn — chỉ trong bộ nhớ.
  LinkSlips? _slips;
  bool _cleared = false;

  List<String> get _classes {
    if (widget.classes != null) return widget.classes!;
    final org = Sync.i.admin.org;
    if (Sync.i.auth.isAdmin && org != null) return [for (final r in org.lopSorted) cellOf(r, 'ma_lop')];
    return Sync.i.teacher.myClasses;
  }

  String _className(String lop) {
    final org = Sync.i.admin.org;
    if (org != null && org.lopRow(lop) != null) return org.classLabel(lop);
    final ten = Sync.i.teacher.classData(lop)?.lop.ten ?? '';
    return ten.isEmpty ? lop : '$ten ($lop)';
  }

  @override
  void initState() {
    super.initState();
    final c = _classes;
    if (c.length == 1) _lop = c.first;
  }

  @override
  void dispose() {
    _slips = null;
    super.dispose();
  }

  Future<void> _load() async {
    final lop = _lop;
    if (lop == null) return;
    final r = await guard(() => Sync.i.teacher.linkSlips(lop));
    if (r != null && mounted) {
      setState(() {
        _slips = r;
        _cleared = false;
      });
    }
  }

  Future<void> _export({required bool print}) async {
    final s = _slips;
    final server = Sync.i.config?.server;
    if (s == null) return;
    if (server == null) {
      showAdminSnack(context, SyncError.notConfigured.message);
      return;
    }
    final ok = await confirmChildDataExport(context, what: 'Phiếu liên kết có tên các em và MÃ CÁ NHÂN bí mật. Phiếu này');
    if (!ok || !mounted) return;
    final namHoc = Sync.i.admin.org?.namHoc ?? Sync.i.config?.namHoc ?? '';
    final done = await attempt(() async {
      final Uint8List bytes = await buildLinkSlipsPdf(s, server, namHoc: namHoc);
      final name = 'phieu-lien-ket-${s.lop}.pdf';
      if (print) {
        await AdminIO.printPdf(bytes, name);
      } else {
        await AdminIO.sharePdf(bytes, name);
      }
    });
    if (done && mounted) {
      // In xong là bỏ: mã cá nhân không còn trong bộ nhớ của màn này.
      setState(() {
        _slips = null;
        _cleared = true;
      });
      showAdminSnack(context, 'Đã tạo phiếu. Mã cá nhân đã được xoá khỏi bộ nhớ của app.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final classes = _classes;
    final s = _slips;
    return AppPage(
      title: 'Phiếu liên kết gia đình',
      bottom: s == null
          ? BigButton(
              'Tải mã của lớp',
              emoji: '🔗',
              onPressed: busy || _lop == null ? null : _load,
            )
          : Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('slips-share'),
                  onPressed: busy ? null : () => _export(print: false),
                  icon: const Icon(Icons.ios_share_rounded),
                  label: const Text('Chia sẻ'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('slips-print'),
                  onPressed: busy ? null : () => _export(print: true),
                  icon: const Icon(Icons.print_rounded),
                  label: const Text('In phiếu'),
                ),
              ),
            ]),
      children: [
        BusyBar(busy),
        const NoticeCard(
          emoji: '👨‍👩‍👧',
          text: 'Mỗi em một phiếu: mã QR + mã lớp + mã cá nhân để phụ huynh mở "Lớp của con", kèm lời đồng ý của cha mẹ '
              '(phần dưới, nộp lại cho giáo lý viên). Cần kết nối mạng để tải mã.',
        ),
        formGap,
        if (classes.isEmpty)
          const NoticeCard(emoji: 'ℹ️', text: 'Bạn chưa phụ trách lớp nào. Admin xứ đoàn mở "Quản trị xứ đoàn" để in cho mọi lớp.')
        else
          PickerField<String>(
            key: const ValueKey('slips-class'),
            label: 'Lớp',
            value: _lop,
            options: [for (final c in classes) Choice(c, _className(c))],
            onChanged: (v) => setState(() {
              _lop = v;
              _slips = null;
            }),
          ),
        formGap,
        if (s != null)
          fadeIn(AdminCard(
            key: const ValueKey('slips-ready'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Sẵn sàng in ${s.slips.length} phiếu', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('Lớp ${s.tenLop.isEmpty ? s.lop : s.tenLop} · mã lớp ${s.code}', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              Text(
                s.slips.map((e) => e.ten).take(40).join(' · ') + (s.slips.length > 40 ? ' …' : ''),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
              ),
              const SizedBox(height: 8),
              Text('Mã cá nhân chỉ nằm trong bộ nhớ để in — không lưu xuống máy; in xong sẽ tự xoá.',
                  style: Theme.of(context).textTheme.bodySmall),
            ]),
          ))
        else if (_cleared)
          const NoticeCard(
            key: ValueKey('slips-cleared'),
            emoji: '✅',
            text: 'Đã tạo phiếu và xoá mã khỏi bộ nhớ. Cần in lại thì bấm "Tải mã của lớp".',
            color: AppColors.leaf,
          ),
        formGap,
        const NoticeCard(
          emoji: '🔒',
          title: 'Giữ kín mã cá nhân',
          text: 'Trao phiếu tận tay phụ huynh. Nếu lộ mã của một em, admin cấp lại mã cá nhân cho em đó; '
              'nếu lộ mã lớp, admin đổi mã đọc của lớp (phải in lại phiếu cả lớp).',
          color: AppColors.grape,
        ),
      ],
    );
  }
}
