import 'package:flutter/material.dart';

import '../core/sync/sync.dart';
import '../features/sync_setup/queue_screen.dart';
import 'theme.dart';
import 'widgets.dart';

/// Huy hiệu trạng thái đồng bộ: "✓ Đã đồng bộ 08:42", "⏳ 3 thay đổi chờ gửi", "📴 Ngoại tuyến — sẽ tự gửi",
/// "⚠️ 1 lỗi — chạm để xem", "🔑 Cần đăng nhập lại". Ẩn khi máy chưa kết nối máy chủ giáo xứ.
///
/// Không truyền [status] thì tự lắng nghe `Sync.i`. Chạm mặc định mở màn "Thay đổi chờ gửi".
class SyncBadge extends StatelessWidget {
  final SyncStatus? status;
  final VoidCallback? onTap;
  const SyncBadge({super.key, this.status, this.onTap});

  static Color colorOf(SyncState s) => switch (s) {
        SyncState.synced => AppColors.leaf,
        SyncState.syncing || SyncState.pending => const Color(0xFFB7791F),
        SyncState.offline => AppColors.inkSoft,
        SyncState.error => AppColors.rose,
        SyncState.needLogin => AppColors.grape,
        SyncState.unconfigured => AppColors.inkSoft,
      };

  @override
  Widget build(BuildContext context) {
    final s = status;
    if (s != null) return _chip(context, s);
    return ListenableBuilder(listenable: Sync.i, builder: (context, _) => _chip(context, Sync.i.status));
  }

  Widget _chip(BuildContext context, SyncStatus s) {
    if (s.state == SyncState.unconfigured) return const SizedBox.shrink();
    final c = colorOf(s.state);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: 'Trạng thái đồng bộ: ${s.label}',
      child: Material(
        color: c.withValues(alpha: dark ? .28 : .14),
        shape: StadiumBorder(side: BorderSide(color: c.withValues(alpha: .45))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap ?? () => pushPage(context, const QueueScreen()),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: Text(
                    s.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: dark ? Colors.white : Color.lerp(c, Colors.black, .35)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
