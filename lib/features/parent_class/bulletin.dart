// #36 Bảng tin giáo xứ (gia đình đọc). Ảnh chỉ tải khi chạm (tiết kiệm dữ liệu); bản web gặp lỗi CORS → nút "Mở ảnh".
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_state.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'family_common.dart';

/// Mở liên kết ngoài app (YouTube, ảnh, trang web). Đổi trong test.
class FamilyLauncher {
  FamilyLauncher._();
  static Future<bool> Function(Uri url) open = (u) => launchUrl(u, mode: LaunchMode.externalApplication);

  /// Chỉ mở http/https.
  static Future<bool> openSafe(BuildContext context, String raw) async {
    final u = Uri.tryParse(raw.trim());
    if (u == null || (u.scheme != 'https' && u.scheme != 'http')) {
      _snack(context, 'Liên kết không hợp lệ.');
      return false;
    }
    try {
      final ok = await open(u);
      if (!ok && context.mounted) _snack(context, 'Không mở được liên kết trên máy này.');
      return ok;
    } catch (_) {
      if (context.mounted) _snack(context, 'Không mở được liên kết trên máy này.');
      return false;
    }
  }

  static void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text)));
}

class BulletinScreen extends StatelessWidget {
  final String profileId;
  const BulletinScreen({super.key, required this.profileId});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Sync.i.links,
      builder: (context, _) {
        final v = viewOf(profileById(profileId));
        final items = v == null ? const <BulletinItem>[] : activeBulletins(v, AppState.i.today);
        final title = v?.pub?.tenXu.isNotEmpty == true ? 'Bảng tin · ${v!.pub!.tenXu}' : 'Bảng tin giáo xứ';
        return AppPage(
          title: title,
          children: [
            if (items.isEmpty)
              const EmptyHint(emoji: '📭', text: 'Chưa có tin mới của giáo xứ.')
            else
              ...staggered([
                for (final b in items) ...[
                  _BulletinCard(key: ValueKey('bulletin-${b.id}'), item: b),
                  const SizedBox(height: 12),
                ],
              ]),
          ],
        );
      },
    );
  }
}

class _BulletinCard extends StatelessWidget {
  final BulletinItem item;
  const _BulletinCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final b = item;
    final c = b.ghim ? AppColors.gold : Theme.of(context).colorScheme.primary;
    return FamilyPanel(
      color: c,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(b.ghim ? '📌' : '📰', style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b.tieuDe.isEmpty ? 'Tin giáo xứ' : b.tieuDe, style: t.titleMedium),
              if (b.ngay.isNotEmpty) Text(ymdShort(b.ngay), style: softText(context)),
            ]),
          ),
        ]),
        if (b.noiDung.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          SelectableText(b.noiDung.trim(), style: t.bodyLarge),
        ],
        if (b.anh.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          TapToLoadImage(url: b.anh.trim()),
        ],
        if (b.link.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => FamilyLauncher.openSafe(context, b.link),
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Mở liên kết'),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Ảnh của bảng tin: chỉ tải khi chạm. Lỗi tải (mất mạng, CORS trên web) → nút "Mở ảnh" trong trình duyệt/ứng dụng ngoài.
class TapToLoadImage extends StatefulWidget {
  final String url;
  const TapToLoadImage({super.key, required this.url});
  @override
  State<TapToLoadImage> createState() => _TapToLoadImageState();
}

class _TapToLoadImageState extends State<TapToLoadImage> {
  bool _load = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (!_load) {
      return OutlinedButton.icon(
        key: const ValueKey('bulletin-load-image'),
        onPressed: () => setState(() => _load = true),
        icon: const Icon(Icons.image_outlined),
        label: const Text('Chạm để xem ảnh'),
      );
    }
    final openBtn = FilledButton.tonalIcon(
      key: const ValueKey('bulletin-open-image'),
      onPressed: () => FamilyLauncher.openSafe(context, widget.url),
      icon: const Icon(Icons.open_in_new_rounded),
      label: const Text('Mở ảnh'),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpace.radiusSm),
      child: Image.network(
        widget.url,
        fit: BoxFit.cover,
        width: double.infinity,
        loadingBuilder: (context, child, progress) => progress == null
            ? child.animate().fadeIn(duration: familyMotionOff(context) ? 1.ms : 300.ms)
            : Container(
                height: 160,
                alignment: Alignment.center,
                color: scheme.surfaceContainerHighest,
                child: const CircularProgressIndicator(),
              ),
        errorBuilder: (context, _, __) => Container(
          padding: const EdgeInsets.all(14),
          color: scheme.surfaceContainerHighest,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(kIsWeb ? 'Trình duyệt chặn hiển thị ảnh này ngay tại đây.' : 'Chưa tải được ảnh.',
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            openBtn,
          ]),
        ),
      ),
    );
  }
}
