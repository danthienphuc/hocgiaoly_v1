import 'package:flutter/material.dart';

import '../../ui/theme.dart';

/// Khối cài đặt bo góc (nhóm nhiều dòng), dùng chung cho khu phụ huynh và lời nhắc.
class SettingsCard extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets padding;
  const SettingsCard({super.key, required this.children, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(Divider(height: 1, indent: 16, endIndent: 16, color: scheme.outlineVariant.withValues(alpha: .5)));
      rows.add(children[i]);
    }
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF221D30) : Colors.white,
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
      ),
    );
  }
}

/// Dòng bật/tắt: tiêu đề + mô tả + công tắc. Cả dòng là vùng chạm (≥ 56dp).
class SettingsSwitch extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? emoji;
  final bool value;
  final ValueChanged<bool>? onChanged;
  const SettingsSwitch({super.key, required this.title, this.subtitle, this.emoji, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      secondary: emoji == null ? null : Text(emoji!, style: const TextStyle(fontSize: 24)),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: subtitle == null ? null : Text(subtitle!, style: _soft(context)),
    );
  }
}

/// Dòng chạm để mở/chọn: tiêu đề + giá trị hiện tại + mũi tên (hoặc nút phụ).
class SettingsTile extends StatelessWidget {
  final String title;
  final String? value;
  final String? emoji;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? valueColor;
  const SettingsTile({super.key, required this.title, this.value, this.emoji, this.onTap, this.trailing, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(children: [
            if (emoji != null) ...[Text(emoji!, style: const TextStyle(fontSize: 24)), const SizedBox(width: 14)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                if (value != null && value!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(value!, style: _soft(context)?.copyWith(color: valueColor)),
                ],
              ]),
            ),
            trailing ??
                (onTap == null
                    ? const SizedBox(width: 8)
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.primary),
                      )),
          ]),
        ),
      ),
    );
  }
}

/// Lựa chọn một trong nhiều (kiểu radio), chữ xuống dòng thoải mái trên màn hẹp.
class SelectTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? emoji;
  final bool selected;
  final VoidCallback onTap;
  const SelectTile({super.key, required this.title, this.subtitle, this.emoji, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
            child: Row(children: [
              if (emoji != null) ...[Text(emoji!, style: const TextStyle(fontSize: 26)), const SizedBox(width: 14)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  if (subtitle != null && subtitle!.isNotEmpty) Text(subtitle!, style: _soft(context)),
                ]),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  key: ValueKey(selected),
                  color: selected ? scheme.primary : scheme.outline,
                  size: 28,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Ghi chú nhẹ nhàng (giải thích, quyền riêng tư…).
class InfoNote extends StatelessWidget {
  final String emoji;
  final String text;
  final Color? color;
  const InfoNote({super.key, required this.emoji, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(AppSpace.radiusSm),
        border: Border.all(color: c.withValues(alpha: .18)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ]),
    );
  }
}

TextStyle? _soft(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return Theme.of(context).textTheme.bodyMedium?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft);
}

/// Hộp thoại xác nhận chuẩn (nút chính có thể tô đỏ khi là thao tác xoá).
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirm = 'Đồng ý',
  String cancel = 'Huỷ',
  bool destructive = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(message, style: Theme.of(ctx).textTheme.bodyLarge)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancel)),
        FilledButton(
          style: destructive ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error, minimumSize: const Size(64, 48)) : FilledButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return r ?? false;
}

void showSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
