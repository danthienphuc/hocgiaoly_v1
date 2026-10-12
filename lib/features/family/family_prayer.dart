import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../core/models.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../explore/common/explore_common.dart';

const familyPrayerDaysKey = 'familyPrayerDays';

/// Kế hoạch mặc định khi family.json chưa có: Dấu Thánh Giá → Lạy Cha → Kính Mừng → Sáng Danh.
const defaultFamilyPlan = FamilyPrayerPlan('mac_dinh', 'Giờ kinh tối đơn giản', '🕯️', [
  FamilyPrayerItem('Con xướng', 'dau_thanh_gia', null),
  FamilyPrayerItem('Bố mẹ xướng', 'kinh_lay_cha', null),
  FamilyPrayerItem('Con xướng', 'kinh_kinh_mung', null),
  FamilyPrayerItem('Cả nhà', 'kinh_sang_danh', null),
]);

List<FamilyPrayerPlan> familyPlans() {
  final plans = Content.i.family.prayerPlans;
  return plans.isEmpty ? const [defaultFamilyPlan] : plans;
}

/// Số tối trong tuần này cả nhà có giờ kinh chung (chỉ để mừng, không chấm điểm).
int familyPrayerNightsThisWeek() {
  final s = AppState.i;
  final start = s.weekStart(s.today);
  final days = extraIds(familyPrayerDaysKey);
  var n = 0;
  for (var k = 0; k < 7; k++) {
    if (days.contains(ymd(start.add(Duration(days: k))))) n++;
  }
  return n;
}

/// Tách văn bản kinh thành từng màn (1–2 câu), giữ NGUYÊN VĂN: ghép lại đúng bằng bản gốc (trừ khoảng trắng).
List<String> chunkPrayer(String text, {int max = 150}) {
  final out = <String>[];
  for (final para in text.split(RegExp(r'\n+'))) {
    final p = para.trim();
    if (p.isEmpty) continue;
    final sentences = RegExp(r'[^.!?;]+[.!?;]*').allMatches(p).map((m) => m.group(0)!.trim()).where((s) => s.isNotEmpty);
    var buf = '';
    for (final s in sentences) {
      if (buf.isEmpty) {
        buf = s;
      } else if (buf.length + 1 + s.length <= max) {
        buf = '$buf $s';
      } else {
        out.add(buf);
        buf = s;
      }
    }
    if (buf.isNotEmpty) out.add(buf);
  }
  final split = <String>[];
  for (final c in out) {
    if (c.length <= max * 1.4) {
      split.add(c);
      continue;
    }
    var buf = '';
    for (final part in c.split(', ')) {
      final piece = part;
      if (buf.isEmpty) {
        buf = piece;
      } else if (buf.length + 2 + piece.length <= max) {
        buf = '$buf, $piece';
      } else {
        split.add('$buf,');
        buf = piece;
      }
    }
    if (buf.isNotEmpty) split.add(buf);
  }
  String squash(String s) => s.replaceAll(RegExp(r'\s'), '');
  if (squash(split.join()) != squash(text)) return [text.trim()];
  return split;
}

class _Slide {
  final String role;
  final String title;
  final String text;
  final int part;
  final int parts;
  final bool missing;
  const _Slide(this.role, this.title, this.text, this.part, this.parts, {this.missing = false});
}

List<_Slide> _slidesFor(FamilyPrayerPlan plan) {
  final out = <_Slide>[];
  for (final item in plan.items) {
    final p = item.prayerId == null ? null : Content.i.prayer(item.prayerId!);
    final body = p?.text ?? item.text ?? '';
    final title = p?.title ?? (item.prayerId == null ? '' : item.prayerId!);
    if (body.trim().isEmpty) {
      out.add(_Slide(item.role, title, 'Văn bản kinh đang được soạn.', 1, 1, missing: true));
      continue;
    }
    final chunks = chunkPrayer(body);
    for (var i = 0; i < chunks.length; i++) {
      // Dòng bắt đầu bằng "+" trong thủ bản là phần cả nhà thưa.
      final role = chunks[i].startsWith('+') ? 'Cả nhà thưa' : item.role;
      out.add(_Slide(role, title, chunks[i], i + 1, chunks.length));
    }
  }
  return out;
}

(String, Color) roleStyle(String role) {
  final r = ' ${foldVi(role)} ';
  bool has(List<String> words) => words.any((w) => r.contains(' $w '));
  if (has(['ca nha', 'thua', 'moi nguoi'])) return ('👨‍👩‍👧', const Color(0xFF59B36B));
  if (has(['con', 'chau', 'em'])) return ('🧒', const Color(0xFFF2A65A));
  if (has(['bo', 'me', 'ba', 'ong', 'cha', 'nguoi lon'])) return ('🧑', const Color(0xFF3E8ED0));
  return ('🙏', const Color(0xFF8E6CC4));
}

/// #106 Giờ kinh gia đình — chọn chương trình kinh.
class FamilyPrayerScreen extends StatelessWidget {
  const FamilyPrayerScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final plans = familyPlans();
    final nights = familyPrayerNightsThisWeek();
    final usingDefault = Content.i.family.prayerPlans.isEmpty;
    return AppPage(
      title: 'Giờ kinh gia đình',
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpace.radius),
            gradient: const LinearGradient(colors: [Color(0xFF2B2440), Color(0xFF4A3B6B)]),
          ),
          child: Row(children: [
            const SizedBox(width: 56, height: 96, child: Candle(height: 96, wax: Color(0xFFF6EFE3))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Cả nhà mình cùng ngồi lại bên Chúa',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)),
                const SizedBox(height: 6),
                Text(
                  nights == 0
                      ? 'Tối nay cả nhà mình cầu nguyện cùng nhau nhé.'
                      : 'Tuần này cả nhà đã cầu nguyện chung $nights tối. Tạ ơn Chúa!',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                ),
              ]),
            ),
          ]),
        ).animate().fadeIn(duration: 400.ms).slideY(begin: -.05),
        const SizedBox(height: 12),
        Text('Mẹo: tắt TV, đặt điện thoại xuống, thắp một ngọn nến. Có thể chiếu lên TV để cả nhà cùng đọc.',
            style: Theme.of(context).textTheme.bodyMedium),
        const SectionTitle('Chọn chương trình kinh', emoji: '📜'),
        ...staggered([
          for (final p in plans)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TapCard(
                key: ValueKey('plan-${p.id}'),
                emoji: p.emoji,
                title: p.title,
                subtitle: p.items
                    .map((i) => i.prayerId == null ? (i.text ?? '') : (Content.i.prayer(i.prayerId!)?.title ?? i.prayerId!))
                    .where((t) => t.isNotEmpty)
                    .join(' → '),
                color: const Color(0xFF8E6CC4),
                onTap: () => pushPage(context, FamilyPrayerPresenter(plan: p)),
              ),
            ),
        ]),
        if (usingDefault)
          const ComingSoon(
            emoji: '✍️',
            compact: true,
            title: 'Thêm chương trình kinh theo mùa đang được soạn',
            detail: 'Tạm thời cả nhà dùng chương trình kinh tối đơn giản ở trên.',
          ),
      ],
    );
  }
}

/// Trình chiếu chữ rất to, từng màn có vai (Cả nhà / Con xướng / Bố mẹ xướng). Hỗ trợ xoay ngang chiếu TV.
class FamilyPrayerPresenter extends StatefulWidget {
  final FamilyPrayerPlan plan;
  const FamilyPrayerPresenter({super.key, required this.plan});
  @override
  State<FamilyPrayerPresenter> createState() => _FamilyPrayerPresenterState();
}

class _FamilyPrayerPresenterState extends State<FamilyPrayerPresenter> {
  late final List<_Slide> _slides = _slidesFor(widget.plan);

  /// 0: mở đầu · 1..n: các màn kinh · n+1: kết.
  int _i = 0;
  bool _forward = true;
  bool _tv = false;
  bool _lit = false;
  final FocusNode _focus = FocusNode();

  int get _last => _slides.length + 1;

  @override
  void dispose() {
    _focus.dispose();
    if (_tv) _setTv(false);
    super.dispose();
  }

  void _go(int to) {
    if (to < 0 || to > _last) return;
    HapticFeedback.selectionClick();
    setState(() {
      _forward = to > _i;
      _i = to;
      if (_i > 0) _lit = true;
    });
  }

  void _setTv(bool on) {
    _tv = on;
    Future<void> run() async {
      try {
        if (on) {
          await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
          await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        } else {
          await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
          await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        }
      } catch (_) {}
    }

    unawaited(run());
  }

  void _finish() {
    for (final id in {
      for (final it in widget.plan.items)
        if (it.prayerId != null && Content.i.prayer(it.prayerId!) != null) it.prayerId!
    }) {
      AppState.i.logPrayer(id);
    }
    extraAddId(familyPrayerDaysKey, ymd(AppState.i.today));
    AppState.i.celebrate('🏠', 'Giờ kinh gia đình thật đẹp!', 'Cảm ơn cả nhà đã cùng cầu nguyện.');
    Navigator.of(context).maybePop();
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowRight ||
        k == LogicalKeyboardKey.space ||
        k == LogicalKeyboardKey.enter ||
        k == LogicalKeyboardKey.pageDown) {
      _i == _last ? _finish() : _go(_i + 1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.pageUp) {
      _go(_i - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final lit = Liturgy.of(AppState.i.today).color.color;
    final bgTop = Color.lerp(const Color(0xFF15121F), lit, .35)!;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _key,
      child: Scaffold(
        backgroundColor: const Color(0xFF15121F),
        body: Container(
          decoration: BoxDecoration(
            gradient:
                LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [bgTop, const Color(0xFF15121F)]),
          ),
          child: SafeArea(
            child: OrientationBuilder(builder: (context, o) {
              final landscape = o == Orientation.landscape;
              return Column(children: [
                _topBar(context, landscape),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragEnd: (d) {
                      final v = d.primaryVelocity ?? 0;
                      if (v < -250) _go(_i + 1);
                      if (v > 250) _go(_i - 1);
                    },
                    onTapUp: (d) {
                      final w = context.size?.width ?? 400;
                      if (d.localPosition.dx > w * .6 && _i < _last) _go(_i + 1);
                      if (d.localPosition.dx < w * .25) _go(_i - 1);
                    },
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 420),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, a) {
                        final incoming = child.key == ValueKey('slide-$_i');
                        final dx = (_forward ? 1 : -1) * (incoming ? .12 : -.12);
                        return FadeTransition(
                          opacity: a,
                          child:
                              SlideTransition(position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(a), child: child),
                        );
                      },
                      child: KeyedSubtree(key: ValueKey('slide-$_i'), child: _slide(context, landscape)),
                    ),
                  ),
                ),
                _bottomBar(context, landscape),
              ]);
            }),
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, bool landscape) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Row(children: [
        IconButton(
          tooltip: 'Đóng',
          color: Colors.white,
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Text('${widget.plan.emoji} ${widget.plan.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white70)),
        ),
        if (_i > 0 && _i <= _slides.length)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text('$_i/${_slides.length}', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white70)),
          ),
        IconButton(
          tooltip: _tv ? 'Thoát chế độ TV' : 'Xoay ngang để chiếu TV',
          color: Colors.white,
          icon: Icon(_tv ? Icons.stay_current_portrait_rounded : Icons.tv_rounded),
          onPressed: () => setState(() => _setTv(!_tv)),
        ),
      ]),
    );
  }

  Widget _bottomBar(BuildContext context, bool landscape) {
    final isEnd = _i == _last;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 6, 16, landscape ? 6 : 14),
      child: Row(children: [
        SizedBox(
          width: 64,
          height: AppSpace.button,
          child: OutlinedButton(
            onPressed: _i == 0 ? null : () => _go(_i - 1),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white38),
            ),
            child: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: isEnd
              ? BigButton('Amen · Xong', emoji: '🙏', onPressed: _finish)
              : BigButton(_i == 0 ? 'Bắt đầu' : 'Tiếp', emoji: _i == 0 ? '🕯️' : '👉', onPressed: () => _go(_i + 1)),
        ),
      ]),
    );
  }

  Widget _slide(BuildContext context, bool landscape) {
    if (_i == 0) return _intro(context);
    if (_i == _last) return _end(context);
    final s = _slides[_i - 1];
    final (emoji, color) = roleStyle(s.role);
    final pill = AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
          color: color.withValues(alpha: .25), borderRadius: BorderRadius.circular(40), border: Border.all(color: color)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 8),
        Flexible(
            child:
                Text(s.role, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: landscape ? 22 : 18))),
      ]),
    ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(.85, .85), curve: Curves.easeOutBack);
    final header = Column(
        crossAxisAlignment: landscape ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          pill,
          const SizedBox(height: 10),
          if (s.title.isNotEmpty)
            Text(s.parts > 1 ? '${s.title} (${s.part}/${s.parts})' : s.title,
                textAlign: landscape ? TextAlign.start : TextAlign.center,
                style: TextStyle(color: color, fontSize: landscape ? 22 : 18, fontWeight: FontWeight.w700)),
        ]);
    final body = LayoutBuilder(builder: (context, box) {
      final size = _fitFont(s.text, box.maxWidth, box.maxHeight, max: landscape ? 56 : 40, min: 18);
      return Center(
        child: SingleChildScrollView(
          child: Text(
            s.text,
            key: const ValueKey('prayer-text'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: s.missing ? Colors.white54 : Colors.white,
              fontSize: size,
              height: 1.35,
              fontWeight: s.role.contains('thưa') || s.role.contains('Cả nhà') ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      );
    });
    // Phần vai + tên kinh tự thu nhỏ khi màn thấp (TV ngang, chữ phóng to) — không bao giờ tràn.
    Widget fitHeader(double w, double maxH) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: w, child: header)),
        );
    if (landscape) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: LayoutBuilder(
          builder: (context, box) => Row(children: [
            SizedBox(width: 220, child: Center(child: fitHeader(220, box.maxHeight))),
            const SizedBox(width: 24),
            Expanded(child: body),
          ]),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: LayoutBuilder(
        builder: (context, box) => Column(children: [
          fitHeader(box.maxWidth, box.maxHeight * .4),
          const SizedBox(height: 16),
          Expanded(child: body),
        ]),
      ),
    );
  }

  double _fitFont(String text, double maxW, double maxH, {required double max, required double min}) {
    if (!maxW.isFinite || !maxH.isFinite || maxW <= 0 || maxH <= 0) return min;
    var size = max;
    while (size > min) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: TextStyle(fontSize: size, height: 1.35, fontWeight: FontWeight.w800)),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: maxW);
      if (tp.height <= maxH) break;
      size -= 2;
    }
    return size;
  }

  Widget _intro(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          GestureDetector(
            onTap: () => setState(() => _lit = !_lit),
            child: SizedBox(height: 150, child: Candle(lit: _lit, height: 150, wax: const Color(0xFFF6EFE3))),
          ),
          const SizedBox(height: 8),
          Text(_lit ? '' : 'Chạm vào nến để thắp sáng', style: const TextStyle(color: Colors.white54, fontSize: 15)),
          const SizedBox(height: 12),
          const Text('Cả nhà mình cùng ngồi lại bên Chúa nhé.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.3)),
          const SizedBox(height: 18),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            for (final it in widget.plan.items)
              Builder(builder: (context) {
                final (e, c) = roleStyle(it.role);
                final name = it.prayerId == null ? (it.text ?? '') : (Content.i.prayer(it.prayerId!)?.title ?? it.prayerId!);
                return Chip(
                  backgroundColor: c.withValues(alpha: .2),
                  side: BorderSide(color: c.withValues(alpha: .6)),
                  label: Text('$e ${it.role}: ${name.length > 28 ? '${name.substring(0, 28)}…' : name}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                );
              }),
          ]),
        ]),
      );

  Widget _end(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Stack(alignment: Alignment.center, children: [
            AnimatedAsset('heart',
                width: 140,
                height: 140,
                fallback: const SizedBox(height: 140, child: Candle(height: 140, wax: Color(0xFFF6EFE3)))),
            const Positioned(top: 6, left: 30, child: Twinkle(size: 20)),
            const Positioned(bottom: 18, right: 26, child: Twinkle(size: 16)),
          ]),
          const SizedBox(height: 14),
          const Text('Cảm ơn cả nhà.\nChúc cả nhà ngủ ngon trong bình an của Chúa.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.35))
              .animate()
              .fadeIn(duration: 600.ms)
              .slideY(begin: .15),
        ]),
      );
}

/// Dùng trong test.
@visibleForTesting
int slideCountFor(FamilyPrayerPlan plan) => _slidesFor(plan).length;
