import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/profile.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../home/daily_picks.dart';
import '../kids_extras/journal_media.dart';

String _niceDate(String ymdStr) {
  try {
    return DateFormat('d/M/y', 'vi').format(parseYmd(ymdStr));
  } catch (_) {
    return ymdStr;
  }
}

// ───────────────────────────── Cổng riêng tư 🔥 ─────────────────────────────

/// Không gian riêng của 🔥 (nhật ký, lọ biết ơn, ý nguyện, thư gửi Chúa): khi bạn trẻ đã đặt mã khoá,
/// phải mở khoá mỗi lần mở app — kể cả khi ai đó chuyển sang hồ sơ này từ máy dùng chung.
class TeenPrivateGate extends StatefulWidget {
  final Widget child;
  final String title;
  const TeenPrivateGate({super.key, required this.child, this.title = 'Không gian riêng của bạn'});

  /// Có cần khoá với hồ sơ đang dùng không.
  static bool get locked {
    final p = AppState.i.active;
    if (p == null || p.ageGroup != AgeGroup.monDe || (p.journalPin ?? '').isEmpty) return false;
    return !AppState.i.privateUnlocked.contains(p.id);
  }

  @override
  State<TeenPrivateGate> createState() => _TeenPrivateGateState();
}

/// Hỏi mã khoá của bạn trẻ; trả về true nếu đã mở (hoặc không cần khoá).
Future<bool> unlockTeenPrivate(BuildContext context, {String title = 'Không gian riêng của bạn'}) async {
  if (!TeenPrivateGate.locked) return true;
  final p = AppState.i.active!;
  final r = await showAppSheet<String>(
    context,
    child: PinPad(title: title, subtitle: 'Nhập mã khoá của bạn', check: (pin) => pin == p.journalPin),
  );
  if (r == null) return false;
  AppState.i.privateUnlocked.add(p.id);
  return true;
}

class _TeenPrivateGateState extends State<TeenPrivateGate> {
  Future<void> _unlock() async {
    if (await unlockTeenPrivate(context, title: widget.title) && mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    if (TeenPrivateGate.locked) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  @override
  Widget build(BuildContext context) {
    if (!TeenPrivateGate.locked) return widget.child;
    return AppPage(title: widget.title, children: [
      const SizedBox(height: 40),
      const Center(child: Text('🔒', style: TextStyle(fontSize: 72))),
      const SizedBox(height: 12),
      Text('Phần này đã được khoá. Chỉ bạn mở được.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height: 20),
      BigButton('Mở khoá', emoji: '🔑', onPressed: _unlock),
    ]);
  }
}

// ───────────────────────────── Ý cầu nguyện (#83) ─────────────────────────────

class IntentionsScreen extends StatefulWidget {
  const IntentionsScreen({super.key});
  @override
  State<IntentionsScreen> createState() => _IntentionsScreenState();
}

class _IntentionsScreenState extends State<IntentionsScreen> {
  bool _answeredTab = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final list = s.progress.intentions.where((i) => (i.answered != null) == _answeredTab).toList();
        if (TeenPrivateGate.locked) return const TeenPrivateGate(title: 'Ý cầu nguyện', child: IntentionsScreen());
        return AppPage(
          title: 'Ý cầu nguyện',
          bottom: BigButton('Thêm người ${g.you} muốn cầu cho', emoji: '💌', onPressed: () async {
            final txt = await askText(context, title: '${g.youCap} muốn cầu nguyện cho ai, cho điều gì?', hint: 'vd. Ông ngoại đang ốm');
            if (txt != null) s.addIntention(txt);
          }),
          children: [
            Text(
              g == AgeGroup.monDe
                  ? 'Ghi lại những điều bạn đang xin. Vài tháng sau nhìn lại, bạn sẽ thấy Chúa đã đồng hành thế nào.'
                  : 'Con ghi tên người con thương và cầu nguyện cho họ. Khi Chúa nhận lời, con đánh dấu 💌 nhé!',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text('Đang cầu (${s.progress.intentions.where((i) => i.answered == null).length})')),
                ButtonSegment(value: true, label: Text('Đã nhận lời (${s.progress.intentions.where((i) => i.answered != null).length})')),
              ],
              selected: {_answeredTab},
              onSelectionChanged: (v) => setState(() => _answeredTab = v.first),
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              EmptyHint(emoji: _answeredTab ? '💌' : '🕊️', text: _answeredTab ? 'Chưa có ý nào được đánh dấu.' : 'Chưa có ý cầu nguyện nào.'),
            ...staggered([for (final it in list) _IntentionTile(it: it)]),
          ],
        );
      },
    );
  }
}

class _IntentionTile extends StatelessWidget {
  final Intention it;
  const _IntentionTile({required this.it});
  @override
  Widget build(BuildContext context) {
    final answered = it.answered != null;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey(it.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(color: Colors.red.withValues(alpha: .15), borderRadius: BorderRadius.circular(AppSpace.radius)),
          child: const Icon(Icons.delete_outline_rounded),
        ),
        onDismissed: (_) => AppState.i.deleteIntention(it.id),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          decoration: BoxDecoration(
            color: answered ? AppColors.gold.withValues(alpha: .18) : Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(AppSpace.radius),
            border: Border.all(color: (answered ? AppColors.gold : AppColors.grape).withValues(alpha: .3)),
          ),
          child: Row(children: [
            Text(answered ? '💌' : '🙏', style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(it.text, style: t.titleMedium),
                Text(answered ? 'Nhận lời ngày ${_niceDate(it.answered!)}' : 'Bắt đầu cầu từ ${_niceDate(it.created)}', style: t.bodySmall),
              ]),
            ),
            IconButton(
              tooltip: answered ? 'Bỏ đánh dấu' : 'Chúa đã nhận lời',
              onPressed: () => AppState.i.answerIntention(it.id, !answered),
              icon: Icon(answered ? Icons.undo_rounded : Icons.mark_email_read_rounded, color: AppColors.grape),
            ),
          ]),
        ),
      ),
    );
  }
}

// ───────────────────────────── Lọ biết ơn (#84) ─────────────────────────────

class GratitudeJarScreen extends StatefulWidget {
  const GratitudeJarScreen({super.key});
  @override
  State<GratitudeJarScreen> createState() => _GratitudeJarScreenState();
}

class _GratitudeJarScreenState extends State<GratitudeJarScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _drop = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void dispose() {
    _drop.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final txt = await askText(context, title: DailyPicks.gratitudePrompt(), hint: 'vd. Mẹ nấu món con thích', action: 'Bỏ vào lọ');
    if (txt == null) return;
    AppState.i.addJournal('gratitude', txt, emoji: '💛');
    _drop.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final notes = AppState.i.progress.journal.where((e) => e.kind == 'gratitude').toList();
        final t = Theme.of(context).textTheme;
        if (TeenPrivateGate.locked) return const TeenPrivateGate(title: 'Lọ biết ơn', child: GratitudeJarScreen());
        return AppPage(
          title: 'Lọ biết ơn',
          bottom: BigButton('Thêm một điều biết ơn', emoji: '💛', onPressed: _add),
          children: [
            Center(
              child: SizedBox(
                width: 240,
                height: 280,
                child: AnimatedBuilder(
                  animation: _drop,
                  builder: (_, __) => CustomPaint(painter: _JarPainter(notes.length, _drop.value)),
                ),
              ),
            ).animate().fadeIn().scale(begin: const Offset(.9, .9), curve: Curves.easeOutBack),
            Center(child: Text('${notes.length} điều biết ơn', style: t.titleLarge)),
            const SizedBox(height: 4),
            Center(child: Text('Mỗi mẩu giấy là một món quà Chúa tặng.', style: t.bodyMedium)),
            const SizedBox(height: 16),
            if (notes.isEmpty) const EmptyHint(emoji: '🫙', text: 'Lọ còn trống — hãy bỏ vào điều biết ơn đầu tiên!'),
            ...staggered([
              for (final n in notes.take(60))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TapCard(emoji: n.emoji, title: n.text, subtitle: _niceDate(n.date), compact: true, color: AppColors.gold),
                ),
            ]),
          ],
        );
      },
    );
  }
}

class _JarPainter extends CustomPainter {
  final int count;
  final double drop;
  _JarPainter(this.count, this.drop);

  static const _colors = [Color(0xFFFFC94D), Color(0xFFFF9EC4), Color(0xFF8FD3FF), Color(0xFF9BE39B), Color(0xFFC9B6FF)];

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * .12, h * .2, w * .76, h * .76),
      topLeft: const Radius.circular(30),
      topRight: const Radius.circular(30),
      bottomLeft: const Radius.circular(40),
      bottomRight: const Radius.circular(40),
    );
    // Giấy trong lọ: xếp từ đáy lên, tối đa ~60 mẩu nhìn thấy.
    canvas.save();
    canvas.clipRRect(body);
    final visible = min(count, 60);
    final r = Random(9);
    for (var i = 0; i < visible; i++) {
      final isNew = i == visible - 1 && drop > 0 && drop < 1;
      final row = i ~/ 6, col = i % 6;
      final target = Offset(w * (.2 + col * .12 + (row.isOdd ? .05 : 0)), h * .9 - row * 15.0);
      var p = target;
      if (isNew) {
        final k = Curves.bounceOut.transform(drop);
        p = Offset.lerp(Offset(w * .5, -20), target, k)!;
      }
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate((r.nextDouble() - .5) * 1.2 + (isNew ? drop * 3 : 0));
      final paper = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 26, height: 16), const Radius.circular(4));
      canvas.drawRRect(paper, Paint()..color = _colors[i % _colors.length]);
      canvas.drawLine(const Offset(-8, -2), const Offset(8, -2), Paint()
        ..color = Colors.white.withValues(alpha: .6)
        ..strokeWidth = 1.5);
      canvas.restore();
    }
    canvas.restore();
    // Thân lọ thuỷ tinh.
    canvas.drawRRect(body, Paint()..color = const Color(0xFF8FD3FF).withValues(alpha: .12));
    canvas.drawRRect(
        body,
        Paint()
          ..color = const Color(0xFF6BAED6).withValues(alpha: .7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
    // Ánh phản chiếu.
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * .2, h * .3, w * .06, h * .45), const Radius.circular(10)),
        Paint()..color = Colors.white.withValues(alpha: .45));
    // Nắp lọ + nơ.
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .22, h * .12, w * .56, h * .1), const Radius.circular(10)),
        Paint()..color = const Color(0xFFB07A4F));
    canvas.drawCircle(Offset(w * .5, h * .17), 9, Paint()..color = const Color(0xFFE76F8A));
  }

  @override
  bool shouldRepaint(_JarPainter old) => old.count != count || old.drop != drop;
}

// ───────────────────────────── Nhật ký với Chúa (#84) ─────────────────────────────

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});
  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  Future<void> _setPin() async {
    final p = AppState.i.active!;
    String? first;
    final a = await showAppSheet<String>(context, child: PinPad(title: 'Đặt mã khoá nhật ký', subtitle: '4 số, chỉ bạn biết', check: (pin) {
      first = pin;
      return true;
    }));
    if (a == null || !mounted) return;
    final b = await showAppSheet<String>(context, child: PinPad(title: 'Nhập lại mã', check: (pin) => pin == first));
    if (b == null) return;
    p.journalPin = b;
    AppState.i.updateProfile(p);
    AppState.i.privateUnlocked.add(p.id);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã khoá — nhật ký, lọ biết ơn, ý nguyện và thư 🔒')));
  }

  static const _kinds = {
    'journal': ('📔', 'Nhật ký'),
    'letter': ('💌', 'Thư gửi Chúa Giê-su'),
    'gratitude': ('💛', 'Biết ơn'),
    'afterMass': ('⛪', 'Sau Thánh Lễ'),
    'examen': ('🌙', 'Xét mình'),
    'drawing': ('🎨', 'Tranh vẽ'),
    'voice': ('🎙️', 'Ghi âm'),
  };

  @override
  Widget build(BuildContext context) {
    if (TeenPrivateGate.locked) return const TeenPrivateGate(title: 'Nhật ký với Chúa', child: JournalScreen());
    return ListenableBuilder(
      listenable: AppState.i,
      builder: (context, _) {
        final s = AppState.i;
        final g = s.group;
        final entries = s.progress.journal;
        return AppPage(
          title: 'Nhật ký với Chúa',
          actions: [
            if (g == AgeGroup.monDe)
              IconButton(
                tooltip: (s.active!.journalPin ?? '').isEmpty ? 'Khoá nhật ký' : 'Đổi mã khoá',
                onPressed: _setPin,
                icon: Icon((s.active!.journalPin ?? '').isEmpty ? Icons.lock_open_rounded : Icons.lock_rounded),
              ),
          ],
          bottom: Row(children: [
            Expanded(
              child: BigButton('Viết', emoji: '✏️', onPressed: () async {
                final txt = await askText(context, title: 'Hôm nay ${g.you} muốn kể gì với Chúa?', maxLines: 8);
                if (txt != null) s.addJournal('journal', txt, emoji: '📔');
              }),
            ),
            const SizedBox(width: 8),
            _MiniAction(key: const ValueKey('journal-letter'), emoji: '💌', label: 'Thư', onTap: () async {
              final txt = await askText(context, title: 'Thư gửi Chúa Giê-su', hint: 'Lạy Chúa Giê-su, …', maxLines: 10);
              if (txt != null) s.addJournal('letter', txt, emoji: '💌');
            }),
            const SizedBox(width: 8),
            // #84: vẽ và ghi âm — lưu riêng trong nhật ký (🔥 nằm sau khoá).
            _MiniAction(key: const ValueKey('journal-draw'), emoji: '🎨', label: 'Vẽ', onTap: () => addJournalDrawing(context)),
            const SizedBox(width: 8),
            _MiniAction(key: const ValueKey('journal-voice'), emoji: '🎙️', label: 'Ghi âm', onTap: () => addJournalVoice(context)),
          ]),
          children: [
            Text(
              g == AgeGroup.monDe
                  ? 'Không gian riêng của bạn. Nội dung chỉ lưu trong máy, phụ huynh không đọc được.'
                  : 'Con viết hoặc kể cho bố mẹ ghi lại những điều con muốn nói với Chúa.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            if (entries.isEmpty) const EmptyHint(emoji: '📔', text: 'Trang nhật ký đầu tiên đang chờ.'),
            ...staggered([
              for (final e in entries.take(100))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Dismissible(
                    key: ValueKey(e.id),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) {
                      if (isJournalMedia(e)) deleteJournalMedia(e.id);
                      s.deleteJournal(e.id);
                    },
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete_outline_rounded),
                    ),
                    child: TapCard(
                      emoji: _kinds[e.kind]?.$1 ?? e.emoji,
                      title: e.text,
                      subtitle: '${_kinds[e.kind]?.$2 ?? ''} · ${_niceDate(e.date)}',
                      color: g.seed,
                      trailing: isJournalMedia(e) ? journalThumb(e) : null,
                      onTap: isJournalMedia(e) ? () => openJournalMedia(context, e) : null,
                    ),
                  ),
                ),
            ]),
          ],
        );
      },
    );
  }
}

/// Nút phụ nhỏ (56dp) ở thanh dưới của Nhật ký.
class _MiniAction extends StatelessWidget {
  final String emoji;
  final String label;
  final VoidCallback onTap;
  const _MiniAction({super.key, required this.emoji, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Bouncy(
        onTap: onTap,
        child: Container(
          width: 60,
          height: AppSpace.button,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.outline),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            FittedBox(child: Text(label, style: Theme.of(context).textTheme.labelSmall)),
          ]),
        ),
      ),
    );
  }
}

/// Đếm số mục nhật ký (dùng cho tab Cầu nguyện).
int journalCount() => AppState.i.progress.journal.length;

/// Tên cấp hiện tại.
String levelShort() => Content.i.level(AppState.i.active?.levelId ?? '')?.short ?? '';
