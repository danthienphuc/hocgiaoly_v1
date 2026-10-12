// #46 Ý cầu nguyện của lớp (phía GLV): đăng / xoá qua intention.put / intention.del.
// Đây là ý chung của lớp do GLV đăng — KHÔNG phải ý nguyện riêng của các em (ý riêng không bao giờ rời máy của trẻ).
import 'package:flutter/material.dart';

import '../../core/content.dart';
import '../../core/sync/sync.dart';
import '../../ui/sync_badge.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'present_lesson.dart' show activeIntentions;
import 'teacher_common.dart';
import 'teacher_store.dart';

class ClassIntentionsScreen extends StatefulWidget {
  final String? lop;
  const ClassIntentionsScreen({super.key, this.lop});
  @override
  State<ClassIntentionsScreen> createState() => _ClassIntentionsScreenState();
}

class _ClassIntentionsScreenState extends State<ClassIntentionsScreen> {
  late String? _lop = widget.lop ?? TeacherStore.i.currentClass;

  Future<void> _add(String lop) async {
    final r = await showAppSheet<(String, String?)>(context, child: _NewIntentionSheet(today: teacherToday()));
    if (r == null || !mounted) return;
    try {
      await Sync.i.teacher.putIntention(lop, noiDung: r.$1, ngay: ymd(teacherToday()), hetHan: r.$2);
      if (mounted) showMsg(context, 'Đã đăng ý cầu nguyện — các gia đình sẽ thấy sau lần cập nhật tới.');
    } catch (e) {
      if (mounted) showErr(context, e);
    }
  }

  Future<void> _delete(String lop, ClassIntention x) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gỡ ý cầu nguyện?'),
        content: Text('“${x.noiDung}”'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Giữ lại')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Gỡ')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Sync.i.teacher.deleteIntention(lop, x.id);
    } catch (e) {
      if (mounted) showErr(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TeacherListen(builder: (context) {
      final lop = _lop;
      return AppPage(
        title: 'Ý cầu nguyện của lớp',
        bottom: lop == null ? null : BigButton('Đăng ý cầu nguyện', emoji: '🕯️', onPressed: () => _add(lop)),
        children: [
          ClassChooser(value: _lop, onChanged: (l) => setState(() => _lop = l)),
          const Align(alignment: Alignment.centerLeft, child: SyncBadge()),
          const SizedBox(height: 8),
          Text('Ý cầu nguyện chung cho cả lớp (vd. cầu cho bạn đang ốm). Các em và gia đình thấy trong "Lớp của con" và cùng cầu nguyện.',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          ClassDataGate(
            lop: lop,
            builder: (context, d) {
              final today = teacherToday();
              final active = activeIntentions(d.yNguyen, today);
              final expired = d.yNguyen.where((x) => !active.contains(x)).toList();
              if (d.yNguyen.isEmpty) return const InfoBox(emoji: '🕯️', text: 'Lớp chưa có ý cầu nguyện nào.');
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ...staggered([
                  for (final x in [...active, ...expired])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TapCard(
                        key: ValueKey('yn-${x.id}'),
                        emoji: active.contains(x) ? '🕯️' : '⌛',
                        compact: true,
                        color: active.contains(x) ? AppColors.gold : AppColors.inkSoft,
                        title: x.noiDung,
                        subtitle: [
                          if (x.ngay.isNotEmpty) 'Đăng ${shortDay(x.ngay)}',
                          x.hetHan.isEmpty ? 'không hạn' : (active.contains(x) ? 'đến ${shortDay(x.hetHan)}' : 'đã hết hạn'),
                        ].join(' · '),
                        trailing: IconButton(tooltip: 'Gỡ ý cầu nguyện', onPressed: () => _delete(d.lop.ma, x), icon: const Icon(Icons.delete_outline_rounded)),
                      ),
                    ),
                ]),
              ]);
            },
          ),
        ],
      );
    });
  }
}

class _NewIntentionSheet extends StatefulWidget {
  final DateTime today;
  const _NewIntentionSheet({required this.today});
  @override
  State<_NewIntentionSheet> createState() => _NewIntentionSheetState();
}

class _NewIntentionSheetState extends State<_NewIntentionSheet> {
  final _text = TextEditingController();
  int _days = 14;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Ý cầu nguyện mới', style: t.titleLarge),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('intention-text'),
        controller: _text,
        autofocus: true,
        minLines: 2,
        maxLines: 5,
        maxLength: 300,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Cầu cho…'),
      ),
      Text('Hiện trong', style: t.titleSmall),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (d, label) in const [(7, '1 tuần'), (14, '2 tuần'), (30, '1 tháng'), (0, 'Không hạn')])
          ChoiceChip(label: Text(label), selected: _days == d, onSelected: (_) => setState(() => _days = d)),
      ]),
      Text('Không ghi tên đầy đủ hay bệnh tình chi tiết của người khác.', style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
      if (_error != null) Text(_error!, style: t.bodyMedium?.copyWith(color: AppColors.rose)),
      const SizedBox(height: 12),
      BigButton('Đăng', emoji: '🕯️', onPressed: () {
        final v = _text.text.trim();
        if (v.isEmpty) {
          setState(() => _error = 'Hãy nhập nội dung ý cầu nguyện.');
          return;
        }
        Navigator.pop(context, (v, _days == 0 ? null : ymd(widget.today.add(Duration(days: _days)))));
      }),
    ]);
  }
}
