import 'package:flutter/material.dart';

import '../../core/sync/sync.dart';
import '../../ui/sync_badge.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// Màn "Thay đổi chờ gửi" (#18): xem, gửi ngay, thử lại, xoá các thay đổi chưa lên máy chủ.
class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});

  static String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  static String _dm(DateTime d) => '${d.day}/${d.month}';

  Future<void> _flush(BuildContext context) async {
    final r = await Sync.i.writer.flush(force: true);
    if (!context.mounted) return;
    final msg = r.error != null
        ? r.error!.message
        : r.sent > 0
            ? 'Đã gửi ${r.sent} thay đổi.'
            : 'Không có gì cần gửi.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _remove(BuildContext context, PendingOp op) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá thay đổi này?'),
        content: Text('"${op.describe()}" chưa được gửi lên máy chủ. Xoá rồi sẽ không khôi phục được.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Giữ lại')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (ok == true) await Sync.i.writer.remove(op.cid);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Sync.i,
      builder: (context, _) {
        final s = Sync.i;
        final w = s.writer;
        final st = s.status;
        final ops = w.ops;
        return AppPage(
          title: 'Thay đổi chờ gửi',
          children: [
            if (st.state != SyncState.unconfigured) Align(alignment: Alignment.centerLeft, child: SyncBadge(status: st, onTap: () {})),
            const SizedBox(height: 12),
            if (st.state == SyncState.needLogin)
              const _Note(
                emoji: '🔑',
                text: 'Phiên đăng nhập đã hết hạn hoặc bị thu hồi. Hãy đăng nhập lại để gửi tiếp — các thay đổi vẫn được giữ trên máy.',
              ),
            if (st.state == SyncState.offline)
              const _Note(emoji: '📴', text: 'Đang ngoại tuyến. App sẽ tự gửi khi có mạng, bạn không cần làm gì thêm.'),
            if (w.lastError != null && st.state != SyncState.offline && st.state != SyncState.needLogin && w.pendingCount > 0)
              _Note(emoji: 'ℹ️', text: 'Lần gửi gần nhất: ${w.lastError!.message}'),
            Text(
              'Mọi thay đổi (điểm danh, điểm, ý nguyện…) được lưu trên máy trước, rồi tự gửi lên máy chủ giáo xứ khi có mạng. '
              'Nhật ký, xét mình và ý nguyện riêng của các em không bao giờ được gửi đi.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            BigButton(w.flushing ? 'Đang gửi…' : 'Gửi ngay', emoji: '📤', onPressed: w.flushing || ops.isEmpty ? null : () => _flush(context)),
            if (w.failedCount > 0) ...[
              const SizedBox(height: 10),
              BigButton('Thử lại tất cả lỗi (${w.failedCount})', emoji: '🔁', outlined: true, onPressed: () => w.retryAll()),
            ],
            const SizedBox(height: 8),
            if (ops.isEmpty)
              const EmptyHint(emoji: '🎉', text: 'Không có thay đổi nào chờ gửi.')
            else
              for (final op in ops) _OpTile(op: op, onRetry: () => w.retry(op.cid), onRemove: () => _remove(context, op)),
          ],
        );
      },
    );
  }
}

class _Note extends StatelessWidget {
  final String emoji;
  final String text;
  const _Note({required this.emoji, required this.text});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ]),
      );
}

class _OpTile extends StatelessWidget {
  final PendingOp op;
  final VoidCallback onRetry;
  final VoidCallback onRemove;
  const _OpTile({required this.op, required this.onRetry, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final created = DateTime.fromMillisecondsSinceEpoch(op.ts);
    final String status;
    if (op.failed) {
      status = '⚠️ ${op.error?.message ?? 'Máy chủ từ chối thay đổi này.'}';
    } else if (op.attempts > 0 && op.nextAt > 0) {
      status = '⏳ Sẽ thử lại lúc ${QueueScreen._hm(DateTime.fromMillisecondsSinceEpoch(op.nextAt))} (đã thử ${op.attempts} lần)';
    } else {
      status = '⏳ Chờ gửi';
    }
    final c = op.failed ? AppColors.rose : Theme.of(context).colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        border: Border.all(color: c.withValues(alpha: .35)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(op.describe(), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(status, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 2),
            Text('Tạo lúc ${QueueScreen._hm(created)} · ${QueueScreen._dm(created)}', style: Theme.of(context).textTheme.labelSmall),
            if (op.failed) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: onRetry, child: const Text('Thử lại'))),
          ]),
        ),
        IconButton(tooltip: 'Xoá thay đổi này', onPressed: onRemove, icon: const Icon(Icons.delete_outline_rounded)),
      ]),
    );
  }
}
