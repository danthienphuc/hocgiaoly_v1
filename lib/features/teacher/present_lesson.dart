// #25 Trình chiếu bài học: 1 ý / slide (tựa → Lời Chúa → câu hỏi → chạm hiện đáp → quyết tâm → kinh),
// xoay ngang, phím ←/→ hoặc chạm hai bên, chữ tự co. Chiếu thêm giỏ hoa lớp (#99, chỉ khi `hien`) và ý cầu nguyện của lớp (#46).
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/profile.dart' show FlowerKind, FlowerKindX;
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart' show cleanText;
import 'teacher_common.dart';
import 'teacher_store.dart';

enum SlideKind { title, verse, question, practice, classPrayer, basket, prayer }

class PresentSlide {
  final SlideKind kind;
  final String label;
  final String body;
  final String? answer;
  final String? footer;
  const PresentSlide(this.kind, this.label, this.body, {this.answer, this.footer});
}

/// Ý cầu nguyện còn hạn (hết hạn trống = còn).
List<ClassIntention> activeIntentions(List<ClassIntention> xs, DateTime today) {
  final t = ymd(today);
  return xs.where((x) => x.noiDung.trim().isNotEmpty && (x.hetHan.isEmpty || x.hetHan.compareTo(t) >= 0)).toList();
}

/// Dàn slide cho một bài. Giỏ hoa chỉ chiếu khi `hien == true` (≥ 5 gia đình góp) và không so sánh ai.
List<PresentSlide> buildSlides(Lesson lesson, {Prayer? prayer, BasketSummary? basket, List<ClassIntention> classIntentions = const []}) {
  final lv = Content.i.level(lesson.levelId);
  final out = <PresentSlide>[
    PresentSlide(SlideKind.title, [if (lv != null) lv.short, if (lesson.num > 0) 'Bài ${lesson.num}'].join(' · '), lesson.title),
  ];
  final v = lesson.verse;
  if (v != null && v.text.isNotEmpty) {
    out.add(PresentSlide(SlideKind.verse, 'Lời Chúa', '“${v.text}”', footer: v.ref));
  } else if (lesson.scriptureRef.isNotEmpty) {
    out.add(PresentSlide(SlideKind.verse, 'Lời Chúa', 'Cùng đọc đoạn Kinh Thánh', footer: lesson.scriptureRef));
  }
  for (final (i, q) in lesson.qa.indexed) {
    out.add(PresentSlide(SlideKind.question, 'Câu hỏi ${i + 1}/${lesson.qa.length}', cleanText(q.q), answer: cleanText(q.a)));
  }
  final practice = (lesson.practice ?? '').trim();
  final homework = (lesson.homework ?? '').trim();
  if (practice.isNotEmpty || homework.isNotEmpty) {
    out.add(PresentSlide(SlideKind.practice, 'Quyết tâm sống', practice.isNotEmpty ? practice : homework,
        footer: practice.isNotEmpty && homework.isNotEmpty ? 'Bài tập: $homework' : null));
  }
  if (classIntentions.isNotEmpty) {
    out.add(PresentSlide(SlideKind.classPrayer, 'Ý cầu nguyện của lớp', classIntentions.map((x) => '• ${x.noiDung.trim()}').join('\n')));
  }
  if (basket != null && basket.hien && basket.tong > 0) {
    final parts = [
      for (final k in FlowerKind.values)
        if ((basket.theoLoai[k.name] ?? 0) > 0) '${k.emoji} ${k.label}: ${basket.theoLoai[k.name]}',
    ];
    out.add(PresentSlide(SlideKind.basket, 'Giỏ hoa của lớp', 'Cả lớp đã dâng Chúa ${basket.tong} bông hoa thiêng liêng 💐',
        footer: parts.join('   ')));
  }
  final pr = lesson.prayer;
  if (pr != null && pr.trim().isNotEmpty) {
    out.add(PresentSlide(SlideKind.prayer, 'Cùng cầu nguyện', pr.trim()));
  } else if (prayer != null) {
    out.add(PresentSlide(SlideKind.prayer, prayer.title, prayer.text.trim()));
  }
  return out;
}

/// Cỡ chữ lớn nhất (≤ [maxSize]) để [text] vừa khung — tìm nhị phân bằng TextPainter.
double fitFontSize(String text, TextStyle style, Size box,
    {double maxSize = 64, double minSize = 12, TextAlign align = TextAlign.center, TextScaler textScaler = TextScaler.noScaling}) {
  if (box.width <= 0 || box.height <= 0) return minSize;
  var lo = minSize, hi = maxSize;
  bool fits(double s) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style.copyWith(fontSize: s)),
      textDirection: TextDirection.ltr,
      textAlign: align,
      textScaler: textScaler,
    )..layout(maxWidth: box.width);
    final ok = tp.height <= box.height && tp.width <= box.width + .5;
    tp.dispose();
    return ok;
  }

  if (fits(hi)) return hi;
  for (var i = 0; i < 14; i++) {
    final mid = (lo + hi) / 2;
    if (fits(mid)) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return lo;
}

/// Chữ tự co cho vừa khung (trình chiếu).
class FitText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final double maxSize;
  final double minSize;
  final TextAlign align;
  const FitText(this.text, {super.key, required this.style, this.maxSize = 64, this.minSize = 12, this.align = TextAlign.center});

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(builder: (context, c) {
      final size = fitFontSize(text, style, Size(c.maxWidth, c.maxHeight), maxSize: maxSize, minSize: minSize, align: align, textScaler: scaler);
      return Center(child: Text(text, textAlign: align, style: style.copyWith(fontSize: size)));
    });
  }
}

class PresentLessonScreen extends StatefulWidget {
  final String lessonId;
  final String? prayerId;
  final BasketSummary? basket;
  final List<ClassIntention> classIntentions;

  /// Xin xoay ngang khi mở (tắt trong test kích thước dọc).
  final bool landscape;
  const PresentLessonScreen({super.key, required this.lessonId, this.prayerId, this.basket, this.classIntentions = const [], this.landscape = true});

  @override
  State<PresentLessonScreen> createState() => _PresentLessonScreenState();
}

class _PresentLessonScreenState extends State<PresentLessonScreen> {
  late final List<PresentSlide> _slides;
  int _i = 0;
  bool _revealed = false;
  bool _forward = true;
  late bool _landscape = widget.landscape;
  final _focus = FocusNode(debugLabel: 'present');

  @override
  void initState() {
    super.initState();
    final les = Content.i.lesson(widget.lessonId);
    _slides = les == null
        ? const [PresentSlide(SlideKind.title, 'Trình chiếu', 'Không tìm thấy bài học')]
        : buildSlides(les,
            prayer: widget.prayerId == null ? null : Content.i.prayer(widget.prayerId!),
            basket: widget.basket,
            classIntentions: widget.classIntentions);
    _applyOrientation();
  }

  /// Lệnh hệ thống (xoay màn, ẩn thanh trạng thái) — bỏ qua lỗi trên nền tảng không hỗ trợ.
  static void _quiet(Future<void> f) => f.catchError((Object _) {});

  void _applyOrientation() {
    _quiet(SystemChrome.setPreferredOrientations(
        _landscape ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight] : const <DeviceOrientation>[]));
    _quiet(SystemChrome.setEnabledSystemUIMode(_landscape ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge));
  }

  @override
  void dispose() {
    _quiet(SystemChrome.setPreferredOrientations(const <DeviceOrientation>[]));
    _quiet(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    _focus.dispose();
    super.dispose();
  }

  PresentSlide get _cur => _slides[_i];

  void _next() {
    if (_cur.kind == SlideKind.question && !_revealed) {
      HapticFeedback.selectionClick();
      setState(() => _revealed = true);
      return;
    }
    if (_i + 1 >= _slides.length) return;
    setState(() {
      _forward = true;
      _i++;
      _revealed = false;
    });
  }

  void _prev() {
    if (_cur.kind == SlideKind.question && _revealed) {
      setState(() => _revealed = false);
      return;
    }
    if (_i == 0) return;
    setState(() {
      _forward = false;
      _i--;
      _revealed = false;
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.pageDown || k == LogicalKeyboardKey.enter) {
      _next();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.pageUp || k == LogicalKeyboardKey.backspace) {
      _prev();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF15121F);
    final reduce = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      backgroundColor: bg,
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: SafeArea(
          child: Column(children: [
            SizedBox(
              height: 48,
              child: Row(children: [
                IconButton(
                  tooltip: 'Đóng trình chiếu',
                  color: Colors.white70,
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_rounded),
                ),
                Expanded(
                  child: Text('${_i + 1}/${_slides.length} · ${_cur.label}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 15)),
                ),
                IconButton(
                  tooltip: _landscape ? 'Cho phép xoay dọc' : 'Xoay ngang',
                  color: Colors.white70,
                  onPressed: () => setState(() {
                    _landscape = !_landscape;
                    _applyOrientation();
                  }),
                  icon: const Icon(Icons.screen_rotation_rounded),
                ),
              ]),
            ),
            LinearProgressIndicator(
              value: (_i + 1) / _slides.length,
              minHeight: 3,
              backgroundColor: Colors.white10,
              color: AppColors.gold,
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                return GestureDetector(
                  key: const ValueKey('present-area'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => d.localPosition.dx < c.maxWidth * .3 ? _prev() : _next(),
                  child: AnimatedSwitcher(
                    duration: Duration(milliseconds: reduce ? 1 : 380),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (w, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: Offset(_forward ? .06 : -.06, 0), end: Offset.zero).animate(a),
                        child: w,
                      ),
                    ),
                    child: KeyedSubtree(key: ValueKey('slide-$_i'), child: _slide(context, _cur, c.biggest)),
                  ),
                );
              }),
            ),
            SizedBox(
              height: 52,
              child: Row(children: [
                IconButton(tooltip: 'Slide trước', color: Colors.white, onPressed: _i == 0 && !_revealed ? null : _prev, icon: const Icon(Icons.arrow_back_rounded)),
                Expanded(
                  child: Text(
                    _cur.kind == SlideKind.question && !_revealed ? 'Chạm để hiện đáp án' : 'Chạm bên phải: tiếp · bên trái: lùi',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ),
                IconButton(
                    tooltip: 'Slide sau',
                    color: Colors.white,
                    onPressed: _i + 1 >= _slides.length && (_cur.kind != SlideKind.question || _revealed) ? null : _next,
                    icon: const Icon(Icons.arrow_forward_rounded)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _slide(BuildContext context, PresentSlide s, Size area) {
    final landscape = area.width > area.height;
    final maxSize = min(area.height * (landscape ? .16 : .09), 72.0);
    const white = Colors.white;
    final base = TextStyle(color: white, fontWeight: FontWeight.w700, height: 1.25);
    final scripture = const TextStyle(color: white, fontFamily: scriptureFont, height: 1.35);
    final pad = EdgeInsets.symmetric(horizontal: landscape ? 48 : 20, vertical: 12);
    Widget label(String t, Color c) => Text(t,
        textAlign: TextAlign.center, style: TextStyle(color: c, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: .5));
    switch (s.kind) {
      case SlideKind.title:
        return Padding(
          padding: pad,
          child: Column(children: [
            label(s.label, AppColors.gold),
            const SizedBox(height: 8),
            Expanded(child: FitText(s.body, style: base, maxSize: maxSize * 1.2)),
          ]),
        );
      case SlideKind.verse:
        return Padding(
          padding: pad,
          child: Column(children: [
            label('📖 ${s.label}', AppColors.gold),
            const SizedBox(height: 8),
            Expanded(child: FitText(s.body, style: scripture, maxSize: maxSize)),
            if (s.footer != null) Text(s.footer!, style: const TextStyle(color: Colors.white70, fontSize: 20, fontWeight: FontWeight.w700)),
          ]),
        );
      case SlideKind.question:
        return Padding(
          padding: pad,
          child: Column(children: [
            label('💬 ${s.label}', AppColors.sky),
            const SizedBox(height: 8),
            Expanded(flex: 2, child: FitText(s.body, style: base, maxSize: maxSize)),
            const SizedBox(height: 8),
            Expanded(
              flex: _revealed ? 3 : 1,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _revealed
                    ? Container(
                        key: const ValueKey('answer'),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.leaf.withValues(alpha: .18),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.leaf.withValues(alpha: .6)),
                        ),
                        child: FitText(s.answer ?? '', style: base.copyWith(fontWeight: FontWeight.w600), maxSize: maxSize * .85),
                      )
                    : const Center(
                        key: ValueKey('hidden'),
                        child: Text('👆 Chạm để xem đáp án', style: TextStyle(color: Colors.white54, fontSize: 18)),
                      ),
              ),
            ),
          ]),
        );
      case SlideKind.practice:
      case SlideKind.classPrayer:
      case SlideKind.basket:
      case SlideKind.prayer:
        final (emoji, color) = switch (s.kind) {
          SlideKind.practice => ('🌱', AppColors.leaf),
          SlideKind.classPrayer => ('🕯️', AppColors.gold),
          SlideKind.basket => ('💐', AppColors.rose),
          _ => ('🙏', AppColors.sky),
        };
        return Padding(
          padding: pad,
          child: Column(children: [
            label('$emoji ${s.label}', color),
            const SizedBox(height: 8),
            Expanded(
              child: FitText(s.body,
                  style: s.kind == SlideKind.prayer ? scripture : base,
                  align: s.kind == SlideKind.classPrayer || s.kind == SlideKind.prayer ? TextAlign.left : TextAlign.center,
                  maxSize: maxSize),
            ),
            if (s.footer != null && s.footer!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(s.footer!, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 17)),
              ),
          ]),
        );
    }
  }
}

/// Chuẩn bị trình chiếu: chọn bài, kinh kết thúc, có chiếu ý cầu nguyện / giỏ hoa của lớp không.
class PresentSetupScreen extends StatefulWidget {
  const PresentSetupScreen({super.key});
  @override
  State<PresentSetupScreen> createState() => _PresentSetupScreenState();
}

class _PresentSetupScreenState extends State<PresentSetupScreen> {
  Lesson? _lesson;
  String _prayer = 'kinh_sang_danh';
  bool _showIntentions = true;
  bool _basket = true;

  TeacherClassData? get _data {
    final lop = TeacherStore.i.currentClass;
    return lop == null ? null : TeacherStore.i.data(lop);
  }

  @override
  void initState() {
    super.initState();
    final d = _data;
    _lesson = upcomingLesson(d);
    if (_lesson == null) {
      final lv = Content.i.level(defaultLevelId(d));
      if (lv != null && lv.lessons.isNotEmpty) _lesson = lv.lessons.firstWhere((l) => l.hasQa, orElse: () => lv.lessons.first);
    }
  }

  Future<void> _pick() async {
    final l = await pickLesson(context, levelId: _lesson?.levelId ?? defaultLevelId(_data));
    if (l != null) setState(() => _lesson = l);
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final intents = d == null ? const <ClassIntention>[] : activeIntentions(d.yNguyen, teacherToday());
    final basket = d?.gioHoa;
    final canBasket = basket != null && basket.hien && basket.tong > 0;
    final prayers = Content.i.prayers;
    final les = _lesson;
    return AppPage(
      title: 'Trình chiếu bài học',
      bottom: BigButton(
        'Bắt đầu trình chiếu',
        emoji: '📽️',
        onPressed: les == null
            ? null
            : () => pushPage(
                context,
                PresentLessonScreen(
                  lessonId: les.id,
                  prayerId: _prayer,
                  basket: canBasket && _basket ? basket : null,
                  classIntentions: _showIntentions ? intents : const [],
                )),
      ),
      children: [
        Text('Chiếu lên TV / máy chiếu: mỗi slide một ý, chữ lớn tự co. Chạm bên phải hoặc phím → để sang slide sau; câu hỏi chạm lần đầu để hiện đáp án.',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        TapCard(
          emoji: '📖',
          compact: true,
          title: les == null ? 'Chọn bài' : les.label,
          subtitle: les == null ? null : '${Content.i.level(les.levelId)?.short ?? ''} · ${les.qa.length} câu hỏi · chạm để đổi bài',
          onTap: _pick,
        ),
        const SectionTitle('Kinh kết thúc', emoji: '🙏'),
        DropdownButtonFormField<String>(
          initialValue: prayers.any((p) => p.id == _prayer) ? _prayer : (prayers.isEmpty ? null : prayers.first.id),
          isExpanded: true,
          items: [for (final p in prayers) DropdownMenuItem(value: p.id, child: Text(p.title))],
          onChanged: (v) => setState(() => _prayer = v ?? _prayer),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _showIntentions && intents.isNotEmpty,
          onChanged: intents.isEmpty ? null : (v) => setState(() => _showIntentions = v),
          title: const Text('Chiếu ý cầu nguyện của lớp'),
          subtitle: Text(intents.isEmpty ? 'Lớp chưa có ý cầu nguyện còn hạn' : '${intents.length} ý cầu nguyện'),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _basket && canBasket,
          onChanged: canBasket ? (v) => setState(() => _basket = v) : null,
          title: const Text('Chiếu giỏ hoa của lớp'),
          subtitle: Text(canBasket
              ? 'Tổng ${basket.tong} bông — không so sánh từng em'
              : 'Giỏ hoa chỉ hiện khi đủ 5 gia đình cùng góp trong 4 tuần'),
        ),
        if (Sync.i.auth.state != TeacherAuthState.unlocked)
          const InfoBox(emoji: 'ℹ️', text: 'Đăng nhập GLV để chiếu kèm ý cầu nguyện và giỏ hoa của lớp.'),
      ],
    );
  }
}
