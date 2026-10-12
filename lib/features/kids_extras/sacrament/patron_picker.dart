// Chọn thánh bổn mạng Thêm Sức: duyệt Content.i.saints, đọc hạnh, chọn → lưu profile.patronSaintId
// (AppState.updateProfile tự mở thẻ thánh bổn mạng trong Album #100). Luôn nhắc "hỏi ý bố mẹ".
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../core/models.dart';
import '../../../ui/anim/effects.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../../rewards/saints_album.dart' show SaintDetailScreen;
import '../kx_common.dart';
import '../kx_data.dart';

class PatronPickerScreen extends StatefulWidget {
  const PatronPickerScreen({super.key});
  @override
  State<PatronPickerScreen> createState() => _PatronPickerScreenState();
}

class _PatronPickerScreenState extends State<PatronPickerScreen> {
  String _q = '';
  bool _vnOnly = false;

  List<Saint> _list() {
    final ex = KidsExtras.data.patronExclude.toSet();
    final k = foldVi(_q.trim());
    return Content.i.saints.where((s) {
      if (ex.contains(s.id)) return false;
      if (_vnOnly && !s.vietnamese) return false;
      if (k.isEmpty) return true;
      return foldVi('${s.name} ${s.title} ${s.virtue}').contains(k);
    }).toList();
  }

  Future<void> _choose(Saint s) async {
    final p = AppState.i.active;
    if (p == null) return;
    final g = AppState.i.group;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Chọn ${s.name}?'),
        content: Text(
          g == AgeGroup.monDe
              ? 'Bạn đã trao đổi với bố mẹ và giáo lý viên chưa? ${KidsExtras.data.patron['askParents'] ?? ''}'
              : 'Con đã hỏi ý bố mẹ chưa? ${KidsExtras.data.patron['askParents'] ?? ''}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Để hỏi đã')),
          FilledButton(key: const ValueKey('patron-confirm'), onPressed: () => Navigator.pop(ctx, true), child: const Text('Đã hỏi, chọn')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    p.patronSaintId = s.id;
    AppState.i.updateProfile(p);
    AppState.i.celebrate(s.emoji, g == AgeGroup.monDe ? 'Thánh bổn mạng: ${s.name}' : 'Con đã có bạn trên trời!', s.invocation);
    Navigator.of(context).popUntil((r) => r is! PopupRoute);
    setState(() {});
  }

  void _show(Saint s) {
    final g = AppState.i.group;
    final t = Theme.of(context).textTheme;
    showAppSheet<void>(
      context,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Text(s.emoji, style: const TextStyle(fontSize: 44))
              .animate()
              .scale(begin: const Offset(.4, .4), duration: kxDur(context, 500.ms), curve: Curves.elasticOut),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.name, style: t.titleLarge),
              if (s.title.isNotEmpty) Text(s.title, style: t.bodyMedium),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        KxSpeakText(s.textFor(g), style: t.bodyLarge?.copyWith(height: 1.5)),
        if (s.virtue.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('🌟 Nhân đức: ${s.virtue}', style: t.titleSmall),
        ],
        if (s.invocation.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('🙏 ${s.invocation}', style: t.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
        ],
        const SizedBox(height: 16),
        BigButton('Chọn làm thánh bổn mạng', key: const ValueKey('patron-choose'), emoji: '😇', onPressed: () => _choose(s)),
        const SizedBox(height: 8),
        BigButton('Đọc hạnh đầy đủ', emoji: '📖', outlined: true, onPressed: () {
          Navigator.pop(context);
          pushPage(context, SaintDetailScreen(saint: s));
        }),
        const SizedBox(height: 8),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final g = AppState.i.group;
        final list = _list();
        final patronId = AppState.i.active?.patronSaintId;
        final patron = patronId == null ? null : Content.i.saint(patronId);
        final qa = kxQa(KidsExtras.data.patron['qaId'] as String?);
        final t = Theme.of(context).textTheme;
        return AppPage(
          title: 'Thánh bổn mạng',
          children: [
            if (patron != null)
              Container(
                key: const ValueKey('patron-current'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpace.radius),
                  gradient: const LinearGradient(colors: [Color(0xFFFFE8A3), Color(0xFFFFF7E0)]),
                ),
                child: Row(children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(alignment: Alignment.center, children: [
                      if (!motionOff(context)) const Positioned.fill(child: AnimatedAsset('star', fallback: SizedBox())),
                      Floaty(child: Text(patron.emoji, style: const TextStyle(fontSize: 40))),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(g == AgeGroup.monDe ? 'Thánh bổn mạng của bạn' : 'Bạn trên trời của con',
                          style: t.labelLarge?.copyWith(color: AppColors.ink)),
                      Text(patron.name, style: t.titleLarge?.copyWith(color: AppColors.ink)),
                      if (patron.invocation.isNotEmpty)
                        Text(patron.invocation, style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
                    ]),
                  ),
                ]),
              ).animate().fadeIn(duration: kxDur(context, 400.ms)).scale(begin: const Offset(.95, .95)),
            if (patron != null) const SizedBox(height: 12),
            KxGuide(_s(KidsExtras.data.patron['intro'])),
            const SizedBox(height: 8),
            KxPanel(
              color: AppColors.rose,
              child: Row(children: [
                const Text('👨‍👩‍👧', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Expanded(child: Text(_s(KidsExtras.data.patron['askParents']), style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
              ]),
            ),
            if (qa != null) ...[const SizedBox(height: 10), KxQaCard(qa, color: AppColors.gold)],
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('patron-search'),
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(hintText: 'Tìm thánh (tên, nhân đức…)', prefixIcon: Icon(Icons.search_rounded)),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('🇻🇳 Các thánh Việt Nam'),
                selected: _vnOnly,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (v) => setState(() => _vnOnly = v),
              ),
            ),
            const SizedBox(height: 8),
            if (list.isEmpty) const EmptyHint(emoji: '🔎', text: 'Không thấy vị thánh nào.'),
            ...staggered([
              for (final s in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TapCard(
                    key: ValueKey('saint-${s.id}'),
                    emoji: s.emoji,
                    title: s.name,
                    subtitle: g == AgeGroup.chienCon ? null : (s.virtue.isNotEmpty ? s.virtue : s.title),
                    color: s.id == patronId ? AppColors.gold : (s.vietnamese ? AppColors.rose : const Color(0xFF3E8ED0)),
                    compact: true,
                    trailing: s.id == patronId ? const Text('⭐', style: TextStyle(fontSize: 22)) : null,
                    onTap: () => _show(s),
                  ),
                ),
            ], stepMs: 25),
          ],
        );
      });
}

String _s(Object? v) => v == null ? '' : '$v';
