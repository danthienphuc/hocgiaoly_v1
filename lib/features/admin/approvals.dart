import 'package:flutter/material.dart';

import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';

/// Các mục chờ admin duyệt (giáo án chia sẻ, sinh hoạt, tài nguyên).
class PendingApprovals {
  final List<Map<String, dynamic>> plans;
  final List<Map<String, dynamic>> activities;
  final List<Map<String, dynamic>> media;
  const PendingApprovals(this.plans, this.activities, this.media);
  int get total => plans.length + activities.length + media.length;
}

bool _visible(Map<String, dynamic> r) => !const {'xoa', 'an', 'dong', 'ngung'}.contains(cellOf(r, 'trang_thai').toLowerCase());

/// Giáo án: chỉ bản GLV bật "chia sẻ" mới cần duyệt. Sinh hoạt / tài nguyên: mọi mục chưa duyệt.
PendingApprovals pendingApprovals(OrgData org) => PendingApprovals(
      org.giaoAn.where((r) => _visible(r) && truthy(r['chia_se']) && !truthy(r['duyet'])).toList(),
      org.sinhHoat.where((r) => _visible(r) && !truthy(r['duyet'])).toList(),
      org.taiNguyen.where((r) => _visible(r) && !truthy(r['duyet'])).toList(),
    );

/// Duyệt / từ chối bằng `admin.upsert`:
/// - Duyệt: `duyet = TRUE`.
/// - Từ chối giáo án: `chia_se = FALSE` (GLV vẫn giữ giáo án của mình, chỉ không vào kho chung).
/// - Từ chối sinh hoạt / tài nguyên: `trang_thai = an` (ẩn khỏi kho chung).
Map<String, dynamic> approvalPatch(String tab, String id, {required bool approve}) => {
      'id': id,
      if (approve) 'duyet': true,
      if (!approve) 'duyet': false,
      if (!approve && tab == 'GiaoAn') 'chia_se': false,
      if (!approve && tab != 'GiaoAn') 'trang_thai': 'an',
    };

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});
  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> with AdminBusy {
  Future<void> _decide(String tab, Map<String, dynamic> r, {required bool approve}) async {
    final title = cellOf(r, tab == 'SinhHoat' ? 'ten' : 'tieu_de');
    if (!approve) {
      final ok = await confirmAdmin(
        context,
        title: 'Từ chối "$title"?',
        message: tab == 'GiaoAn'
            ? 'Giáo án không vào kho chung; tác giả vẫn giữ bản của mình.'
            : 'Mục này sẽ bị ẩn khỏi kho chung (vẫn còn trong Google Sheet nếu cần khôi phục).',
        ok: 'Từ chối',
        danger: true,
      );
      if (!ok || !mounted) return;
    }
    await attempt(() async {
      await Sync.i.admin.upsert(tab, [approvalPatch(tab, cellOf(r, 'id'), approve: approve)]);
      await refreshOrgQuietly();
    }, done: approve ? 'Đã duyệt "$title".' : 'Đã từ chối "$title".');
  }

  @override
  Widget build(BuildContext context) => OrgListen(
        title: 'Chờ duyệt',
        builder: (context, org) {
          final p = pendingApprovals(org);
          return AppPage(title: 'Chờ duyệt', children: [
            BusyBar(busy),
            if (p.total == 0) const EmptyHint(emoji: '✅', text: 'Không còn mục nào chờ duyệt.'),
            if (p.plans.isNotEmpty) ...[
              const SectionTitle('Giáo án chia sẻ', emoji: '📘'),
              ...staggered([for (final r in p.plans) _item(context, 'GiaoAn', r, cellOf(r, 'tieu_de'), _planSub(r))]),
            ],
            if (p.activities.isNotEmpty) ...[
              const SectionTitle('Sinh hoạt', emoji: '🎲'),
              ...staggered([for (final r in p.activities) _item(context, 'SinhHoat', r, cellOf(r, 'ten'), _activitySub(r))]),
            ],
            if (p.media.isNotEmpty) ...[
              const SectionTitle('Tài nguyên (video)', emoji: '🎬'),
              ...staggered([for (final r in p.media) _item(context, 'TaiNguyen', r, cellOf(r, 'tieu_de'), _mediaSub(r))]),
            ],
          ]);
        },
      );

  String _planSub(Map<String, dynamic> r) =>
      [cellOf(r, 'bai'), if (cellOf(r, 'tac_gia').isNotEmpty) 'của ${cellOf(r, 'tac_gia')}', dmy(cellOf(r, 'ngay'))].where((e) => e.isNotEmpty).join(' · ');

  String _activitySub(Map<String, dynamic> r) => [
        cellOf(r, 'loai'),
        cellOf(r, 'chu_de'),
        if (cellOf(r, 'tac_gia').isNotEmpty) 'của ${cellOf(r, 'tac_gia')}',
        if (cellOf(r, 'mo_ta').isNotEmpty) '\n${cellOf(r, 'mo_ta')}',
      ].where((e) => e.isNotEmpty).join(' · ');

  String _mediaSub(Map<String, dynamic> r) =>
      [cellOf(r, 'loai'), cellOf(r, 'bai'), if (cellOf(r, 'ma').isNotEmpty) 'mã ${cellOf(r, 'ma')}'].where((e) => e.isNotEmpty).join(' · ');

  Widget _item(BuildContext context, String tab, Map<String, dynamic> r, String title, String sub) {
    final id = cellOf(r, 'id');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AdminCard(
        key: ValueKey('approve-$tab-$id'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title.isEmpty ? '(không tên)' : title, style: Theme.of(context).textTheme.titleMedium),
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(sub, maxLines: 4, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft)),
          ],
          if (cellOf(r, 'link').isNotEmpty) ...[
            const SizedBox(height: 4),
            SelectableText(cellOf(r, 'link'), style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                key: ValueKey('reject-$id'),
                onPressed: busy ? null : () => _decide(tab, r, approve: false),
                child: const Text('Từ chối'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                key: ValueKey('approve-$id'),
                onPressed: busy ? null : () => _decide(tab, r, approve: true),
                child: const Text('Duyệt'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
