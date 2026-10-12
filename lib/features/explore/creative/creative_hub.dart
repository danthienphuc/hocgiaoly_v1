import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../ui/anim/effects.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../../pray/journal_screens.dart' show TeenPrivateGate, unlockTeenPrivate;
import '../common/explore_common.dart';
import 'card_maker.dart';
import 'drawing.dart';
import 'drawing_board.dart';
import 'letter_screen.dart';

/// #65 Sáng tạo: tô màu tranh mẫu, vẽ tự do, viết thư gửi Chúa Giê-su, thư viện tranh của con.
class CreativeHubScreen extends StatefulWidget {
  const CreativeHubScreen({super.key});
  @override
  State<CreativeHubScreen> createState() => _CreativeHubScreenState();
}

class _CreativeHubScreenState extends State<CreativeHubScreen> {
  Future<void> _open(Widget page) async {
    await pushPage(context, page);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final drawings = loadDrawings();
    final letters = AppState.i.progress.journal.where((e) => e.kind == 'letter').length;
    return AppPage(
      title: 'Sáng tạo',
      children: [
        FeatureBanner(
          emoji: '🎨',
          title: byGroup('Tô màu và vẽ', 'Vẽ, tô và viết', 'Vẽ và viết'),
          subtitle: byGroup('Chọn một bức tranh để tô, hoặc vẽ điều con thích!',
              'Tô tranh, vẽ quyết tâm, viết thư cho Chúa Giê-su.', 'Một cách khác để thưa chuyện với Chúa.'),
          color: AppColors.rose,
        ),
        if (g.showMascot) ...[
          const SizedBox(height: 12),
          AngelSays(byGroup('Con tô bức tranh nào trước?', 'Hôm nay con muốn tạo gì?', '')),
        ],
        SectionTitle(byGroup('Tô màu', 'Tranh để tô', 'Tranh để tô'), emoji: '🖍️'),
        TileGrid(tiles: [
          for (final t in coloringTemplates)
            _TemplateTile(
              key: ValueKey('tpl-${t.id}'),
              template: t,
              onTap: () => _open(DrawingBoardScreen(template: t.id)),
            ),
          _TemplateTile(
            key: const ValueKey('tpl-blank'),
            template: blankTemplate,
            onTap: () => _open(const DrawingBoardScreen()),
          ),
        ]),
        const SizedBox(height: 16),
        // #65 Làm thiệp mừng (bổn mạng, Giáng Sinh, Phục Sinh, sinh nhật bố/mẹ…).
        TapCard(
          key: const ValueKey('open-cards'),
          emoji: '💌',
          title: byGroup('Làm thiệp tặng', 'Làm thiệp mừng', 'Làm thiệp'),
          subtitle: 'Bổn mạng · Giáng Sinh · Phục Sinh · sinh nhật bố mẹ',
          color: AppColors.gold,
          onTap: () => _open(const CardMakerScreen()),
        ),
        const SizedBox(height: 12),
        TapCard(
          key: const ValueKey('open-letter'),
          emoji: '💌',
          title: g == AgeGroup.monDe ? 'Viết lời cầu nguyện' : 'Viết thư gửi Chúa Giê-su',
          subtitle: 'Cảm ơn · Xin lỗi · Xin giúp',
          color: AppColors.rose,
          onTap: () => _open(const LetterScreen()),
        ),
        const SizedBox(height: 12),
        TapCard(
          key: const ValueKey('open-gallery'),
          emoji: '🖼️',
          title: byGroup('Tranh của con', 'Thư viện của con', 'Thư viện của bạn'),
          subtitle: '${drawings.length} bức tranh · $letters lá thư',
          color: AppColors.grape,
          onTap: () => _open(const MyCreationsScreen()),
        ),
        const SizedBox(height: 14),
        Text('🔒 Tranh và thư chỉ lưu trong máy này.',
            textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _TemplateTile extends StatelessWidget {
  final ColoringTemplate template;
  final VoidCallback onTap;
  const _TemplateTile({super.key, required this.template, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = colorFor(template.id);
    return Bouncy(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: .92,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpace.radius),
            color: dark ? Color.lerp(const Color(0xFF221D30), c, .2) : Color.lerp(Colors.white, c, .14),
          ),
          child: Column(children: [
            Expanded(child: TemplatePreview(template)),
            const SizedBox(height: 8),
            Text('${template.emoji} ${template.name}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}

/// Thư viện tranh + thư của con.
class MyCreationsScreen extends StatefulWidget {
  const MyCreationsScreen({super.key});
  @override
  State<MyCreationsScreen> createState() => _MyCreationsScreenState();
}

class _MyCreationsScreenState extends State<MyCreationsScreen> {
  Future<void> _confirmDelete(String what, VoidCallback onYes) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Xoá $what?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Thôi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (ok == true) setState(onYes);
  }

  @override
  Widget build(BuildContext context) {
    final drawings = loadDrawings();
    final letters = AppState.i.progress.journal.where((e) => e.kind == 'letter').toList();
    return AppPage(
      title: byGroup('Tranh của con', 'Thư viện của con', 'Thư viện của bạn'),
      children: [
        SectionTitle('Tranh',
            emoji: '🖼️', trailing: Text('${drawings.length}/$maxDrawings', style: Theme.of(context).textTheme.labelLarge)),
        if (drawings.isEmpty)
          const EmptyHint(emoji: '🖍️', text: 'Chưa có bức tranh nào. Mình cùng tô một bức nhé!')
        else
          TileGrid(tiles: [
            for (final d in drawings)
              Bouncy(
                onTap: () async {
                  await pushPage(context, DrawingBoardScreen(existing: d));
                  if (mounted) setState(() {});
                },
                child: Column(children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: .1), blurRadius: 10, offset: const Offset(0, 4))
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Hero(
                            tag: 'drawing-${d.id}',
                            child: CustomPaint(painter: DrawingPainter(d), child: const SizedBox.expand())),
                      ),
                    ),
                  ),
                  Row(children: [
                    Expanded(child: Text(d.date, style: Theme.of(context).textTheme.labelMedium)),
                    IconButton(
                      tooltip: 'Xoá tranh',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => _confirmDelete('bức tranh này', () => deleteDrawing(d.id)),
                    ),
                  ]),
                ]),
              ),
          ]),
        SectionTitle('Thư gửi Chúa', emoji: '💌'),
        if (TeenPrivateGate.locked)
          TapCard(
            emoji: '🔒',
            title: 'Thư gửi Chúa đang được khoá',
            subtitle: 'Chạm để mở bằng mã khoá của bạn',
            onTap: () async {
              if (await unlockTeenPrivate(context, title: 'Thư gửi Chúa') && mounted) setState(() {});
            },
          )
        else if (letters.isEmpty)
          const EmptyHint(emoji: '💌', text: 'Chưa có lá thư nào.')
        else
          ...staggered([
            for (final e in letters)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LetterCard(
                  text: e.text,
                  date: e.date,
                  onDelete: () => _confirmDelete('lá thư này', () => AppState.i.deleteJournal(e.id)),
                ),
              ),
          ]),
        const SizedBox(height: 10),
        const Center(child: Twinkle()).animate().fadeIn(),
      ],
    );
  }
}
