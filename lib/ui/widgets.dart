import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/speech.dart';
import 'theme.dart';

/// Mở trang mới (chuyển cảnh mềm theo theme).
Future<T?> pushPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

/// Khung trang chuẩn cho điện thoại: SafeArea, lề 16, giới hạn bề ngang 600 trên máy tính bảng/web.
class AppPage extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  final List<Widget>? actions;
  final Widget? bottom;
  final Widget? background;
  final EdgeInsets padding;
  final ScrollController? controller;
  final bool showBack;

  /// Trang gốc của tab: tiêu đề lớn trong nội dung thay cho thanh AppBar nhỏ.
  final bool largeTitle;
  const AppPage({
    super.key,
    this.title,
    required this.children,
    this.actions,
    this.bottom,
    this.background,
    this.padding = const EdgeInsets.fromLTRB(AppSpace.gutter, 8, AppSpace.gutter, 32),
    this.controller,
    this.showBack = true,
    this.largeTitle = false,
  });

  @override
  Widget build(BuildContext context) {
    // Trang gốc của tab (không có nút quay lại) luôn dùng tiêu đề lớn.
    final big = (largeTitle || !showBack) && title != null;
    final items = big
        ? <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 6),
              child: Row(children: [
                Expanded(child: Text(title!, style: Theme.of(context).textTheme.headlineMedium)),
                ...?actions,
              ]),
            ),
            ...children,
          ]
        : children;
    return Scaffold(
      appBar: title == null || big
          ? null
          : AppBar(title: Text(title!), actions: actions, automaticallyImplyLeading: showBack),
      body: Stack(children: [
        if (background != null) Positioned.fill(child: background!),
        SafeArea(
          top: title == null || big,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(controller: controller, padding: padding, children: items),
            ),
          ),
        ),
      ]),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child: Padding(padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 8, AppSpace.gutter, 12), child: bottom),
            ),
    );
  }
}

/// Nhún nhẹ khi bấm + rung nhẹ — cảm giác "chạm được" cho trẻ.
class Bouncy extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const Bouncy({super.key, required this.child, this.onTap, this.scale = .95});
  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _down = false);
              HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Thẻ chạm lớn: biểu tượng + tiêu đề + mô tả. Vùng chạm ≥ 64dp.
class TapCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String? subtitle;
  final Color? color;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool compact;
  const TapCard({
    super.key,
    required this.emoji,
    required this.title,
    this.subtitle,
    this.color,
    this.onTap,
    this.trailing,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Bouncy(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 64 : 76),
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 10 : 14),
        decoration: BoxDecoration(
          color: dark ? Color.lerp(const Color(0xFF221D30), c, .12) : Color.lerp(Colors.white, c, .08),
          borderRadius: BorderRadius.circular(AppSpace.radius),
          border: Border.all(color: c.withValues(alpha: .18)),
          boxShadow: dark ? null : [BoxShadow(color: c.withValues(alpha: .10), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Row(children: [
          Container(
            width: compact ? 44 : 52,
            height: compact ? 44 : 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.withValues(alpha: .16), borderRadius: BorderRadius.circular(16)),
            child: Text(emoji, style: TextStyle(fontSize: compact ? 22 : 26)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis),
              ],
            ]),
          ),
          trailing ?? (onTap == null ? const SizedBox() : Icon(Icons.chevron_right_rounded, color: c)),
        ]),
      ),
    );
  }
}

/// Lưới ô lớn (2 cột trên điện thoại, 3 cột trên màn rộng). Các ô cùng hàng cao bằng nhau,
/// ô tự cao thêm khi chữ dài / cỡ chữ lớn (không bao giờ bị cắt).
class TileGrid extends StatelessWidget {
  final List<Widget> tiles;
  const TileGrid({super.key, required this.tiles});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth > 520 ? 3 : 2;
      const gap = 12.0;
      final rows = <Widget>[];
      for (var r = 0; r * cols < tiles.length; r++) {
        final cells = <Widget>[];
        for (var k = 0; k < cols; k++) {
          final i = r * cols + k;
          if (k > 0) cells.add(const SizedBox(width: gap));
          cells.add(Expanded(
            child: i < tiles.length
                ? tiles[i].animate(delay: (40 * i).ms).fadeIn(duration: 300.ms).slideY(begin: .15, curve: Curves.easeOutCubic)
                : const SizedBox(),
          ));
        }
        if (r > 0) rows.add(const SizedBox(height: gap));
        rows.add(IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells)));
      }
      return Column(children: rows);
    });
  }
}

class SquareTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String? subtitle;
  final Color color;
  final VoidCallback? onTap;
  final String? badge;
  const SquareTile({
    super.key,
    required this.emoji,
    required this.title,
    this.subtitle,
    required this.color,
    this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Bouncy(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 148),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpace.radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? [Color.lerp(const Color(0xFF221D30), color, .3)!, Color.lerp(const Color(0xFF221D30), color, .12)!]
                  : [Color.lerp(Colors.white, color, .28)!, Color.lerp(Colors.white, color, .1)!],
            ),
            boxShadow: dark ? null : [BoxShadow(color: color.withValues(alpha: .18), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: Stack(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(emoji, style: const TextStyle(fontSize: 34)),
              const SizedBox(height: 18),
              Text(title, style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (subtitle != null)
                Text(subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
            ]),
            if (badge != null)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
                  child: Text(badge!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Nút loa đọc to — sóng âm nhấp nháy khi đang đọc.
class SpeakButton extends StatelessWidget {
  final String text;
  final double size;
  const SpeakButton(this.text, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<String?>(
      valueListenable: Speech.i.speaking,
      builder: (context, current, _) {
        final on = current == text;
        final icon = Icon(on ? Icons.stop_rounded : Icons.volume_up_rounded, color: on ? Colors.white : scheme.primary);
        return Semantics(
          button: true,
          label: on ? 'Dừng đọc' : 'Đọc to',
          child: Bouncy(
            onTap: () => Speech.i.speak(text),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: max(size, 44),
              height: max(size, 44),
              decoration: BoxDecoration(color: on ? scheme.primary : scheme.primaryContainer, shape: BoxShape.circle),
              child: on
                  ? icon.animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: .85, end: 1.1, duration: 500.ms)
                  : icon,
            ),
          ),
        );
      },
    );
  }
}

/// Câu Lời Chúa — phông chữ Kinh Thánh, ký hiệu, nút đọc to.
class ScriptureCard extends StatelessWidget {
  final String text;
  final String reference;
  final String? label;
  final Color? color;
  final Widget? footer;
  const ScriptureCard({super.key, required this.text, required this.reference, this.label, this.color, this.footer});

  factory ScriptureCard.verse(Verse v, {String? label, Color? color, Widget? footer}) =>
      ScriptureCard(text: v.text, reference: v.ref, label: label, color: color, footer: footer);

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.tertiary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [Color.lerp(const Color(0xFF221D30), c, .25)!, const Color(0xFF221D30)]
              : [Color.lerp(AppColors.cream, c, .14)!, AppColors.cream],
        ),
        border: Border.all(color: c.withValues(alpha: .3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('📖', style: TextStyle(fontSize: 18, color: c)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(label ?? 'Lời Chúa',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Color.lerp(c, Colors.black, dark ? 0 : .25))),
          ),
          SpeakButton('$text. $reference', size: 40),
        ]),
        const SizedBox(height: 8),
        Text('“$text”',
            style: TextStyle(fontFamily: scriptureFont, fontSize: 20, height: 1.4, color: dark ? Colors.white : AppColors.ink)),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: Text(reference,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Color.lerp(c, Colors.black, dark ? 0 : .3))),
        ),
        if (footer != null) ...[const SizedBox(height: 6), footer!],
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final String? emoji;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.emoji, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Row(children: [
          if (emoji != null) ...[Text(emoji!, style: const TextStyle(fontSize: 20)), const SizedBox(width: 8)],
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Nút chính rộng hết bề ngang, cao 56dp.
class BigButton extends StatelessWidget {
  final String label;
  final String? emoji;
  final VoidCallback? onPressed;
  final bool outlined;
  final Color? color;
  const BigButton(this.label, {super.key, this.emoji, this.onPressed, this.outlined = false, this.color});
  @override
  Widget build(BuildContext context) {
    final child = Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
      if (emoji != null) ...[Text(emoji!, style: const TextStyle(fontSize: 20)), const SizedBox(width: 10)],
      Flexible(child: Text(label, textAlign: TextAlign.center)),
    ]);
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton(onPressed: onPressed, child: child)
          : FilledButton(
              onPressed: onPressed,
              style: color == null ? null : FilledButton.styleFrom(backgroundColor: color),
              child: child,
            ),
    );
  }
}

class StatPill extends StatelessWidget {
  final String emoji;
  final String value;
  final String label;
  final Color color;
  const StatPill({super.key, required this.emoji, required this.value, required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(18)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 8),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(height: 1),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            Text(label, style: Theme.of(context).textTheme.labelSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ]),
    );
  }
}

/// Vòng tiến độ có số ở giữa (animate khi giá trị đổi).
class ProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final Color color;
  final Widget? center;
  final double stroke;
  const ProgressRing({super.key, required this.value, this.size = 64, required this.color, this.center, this.stroke = 7});
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: v,
              strokeWidth: stroke,
              strokeCap: StrokeCap.round,
              backgroundColor: color.withValues(alpha: .15),
              color: color,
            ),
          ),
          if (center != null) center!,
        ]),
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  final String emoji;
  final String text;
  const EmptyHint({super.key, required this.emoji, required this.text});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(children: [
          Text(emoji, style: const TextStyle(fontSize: 48))
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(begin: 0, end: -6, duration: 1200.ms, curve: Curves.easeInOut),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
        ]),
      );
}

/// Bảng trượt từ dưới lên, chuẩn cho điện thoại.
Future<T?> showAppSheet<T>(BuildContext context, {required Widget child}) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, 24),
          child: child,
        ),
      ),
    );

/// Ô nhập văn bản ngắn trong bảng dưới — trả về chuỗi hoặc null.
Future<String?> askText(BuildContext context,
    {required String title, String hint = '', String initial = '', String action = 'Lưu', int maxLines = 3}) {
  final ctrl = TextEditingController(text: initial);
  return showAppSheet<String>(
    context,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 14),
      TextField(
        controller: ctrl,
        autofocus: true,
        minLines: 1,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: hint),
      ),
      const SizedBox(height: 16),
      Builder(
        builder: (ctx) => BigButton(action, onPressed: () {
          final v = ctrl.text.trim();
          Navigator.pop(ctx, v.isEmpty ? null : v);
        }),
      ),
    ]),
  );
}

/// Bàn phím mã PIN (khu phụ huynh #108, khoá nhật ký 🔥).
class PinPad extends StatefulWidget {
  final String title;
  final String? subtitle;
  final bool Function(String pin) check;
  final int length;
  const PinPad({super.key, required this.title, this.subtitle, required this.check, this.length = 4});
  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';
  int _shake = 0;

  void _tap(String d) {
    if (_pin.length >= widget.length) return;
    HapticFeedback.selectionClick();
    setState(() => _pin += d);
    if (_pin.length == widget.length) {
      if (widget.check(_pin)) {
        Navigator.pop(context, _pin);
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _shake++;
          _pin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget key(String label, {VoidCallback? onTap, IconData? icon}) => Bouncy(
          onTap: onTap,
          child: Container(
            width: 72,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(18)),
            child: icon != null ? Icon(icon) : Text(label, style: Theme.of(context).textTheme.headlineSmall),
          ),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(widget.title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
      if (widget.subtitle != null) ...[
        const SizedBox(height: 6),
        Text(widget.subtitle!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
      ],
      const SizedBox(height: 18),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < widget.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < _pin.length ? scheme.primary : scheme.outlineVariant,
              ),
            ),
        ],
      ).animate(key: ValueKey(_shake)).shakeX(hz: _shake == 0 ? 0 : 6, amount: 8, duration: 400.ms),
      const SizedBox(height: 18),
      for (final row in const [
        ['1', '2', '3'],
        ['4', '5', '6'],
        ['7', '8', '9'],
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final d in row) Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: key(d, onTap: () => _tap(d))),
          ]),
        ),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const SizedBox(width: 84),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: key('0', onTap: () => _tap('0'))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: key('',
              icon: Icons.backspace_outlined,
              onTap: () => setState(() => _pin = _pin.isEmpty ? '' : _pin.substring(0, _pin.length - 1))),
        ),
      ]),
    ]);
  }
}

/// Hỏi mã PIN phụ huynh. Trả về true nếu đúng (hoặc chưa đặt PIN).
Future<bool> askParentPin(BuildContext context, {String reason = 'Khu dành cho phụ huynh'}) async {
  if (!AppState.i.hasParentPin) return true;
  final r = await showAppSheet<String>(
    context,
    child: PinPad(title: reason, subtitle: 'Nhập mã PIN phụ huynh', check: AppState.i.checkParentPin),
  );
  return r != null;
}

/// Hiệu ứng xuất hiện lần lượt cho danh sách con (dùng trong ListView).
List<Widget> staggered(List<Widget> children, {int stepMs = 45}) => [
      for (var i = 0; i < children.length; i++)
        children[i]
            .animate(delay: (stepMs * min(i, 12)).ms)
            .fadeIn(duration: 320.ms)
            .slideY(begin: .12, curve: Curves.easeOutCubic),
    ];
