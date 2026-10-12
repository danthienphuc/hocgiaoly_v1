// #73 "Kinh nguyện năm ngón tay" — cách cầu nguyện ĐTC Phanxicô gợi ý: chạm từng ngón trên bàn tay vẽ bằng code,
// ngón tay nảy lên và hiện những người con cầu cho. Đây là một cách cầu nguyện, không phải kinh có lời cố định.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/profile.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart';
import '../learn/learn_widgets.dart';

/// 5 mục mặc định (thứ tự ngón cái → ngón út), dùng khi daily.json chưa có `fiveFingers`.
List<FingerPrayer> defaultFingers(AgeGroup g) {
  final you = g.you;
  return [
    FingerPrayer('Ngón cái', '👍', 'Những người thân yêu nhất',
        'Ngón cái ở gần mình nhất. $you cầu cho bố mẹ, ông bà, anh chị em và bạn thân của $you.'),
    FingerPrayer('Ngón trỏ', '☝️', 'Những người dạy dỗ $you',
        'Ngón trỏ dùng để chỉ đường. $you cầu cho thầy cô, giáo lý viên, các cha và những ai chỉ dẫn $you.'),
    FingerPrayer('Ngón giữa', '🖐️', 'Những người lãnh đạo',
        'Ngón giữa cao nhất. $you cầu cho Đức Giáo Hoàng, các giám mục và những người có trách nhiệm trong xã hội.'),
    FingerPrayer('Ngón áp út', '💍', 'Những người yếu đau',
        'Ngón áp út yếu nhất. $you cầu cho người bệnh, người nghèo và những ai đang gặp khó khăn.'),
    FingerPrayer('Ngón út', '🤙', 'Chính $you',
        'Ngón út nhỏ nhất, đứng cuối. Sau cùng, $you cầu cho chính mình: xin Chúa giúp $you sống tốt hơn mỗi ngày.'),
  ].map((f) => FingerPrayer(f.finger, f.emoji, _cap(f.who), _cap(f.prompt))).toList();
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class FiveFingerScreen extends StatefulWidget {
  const FiveFingerScreen({super.key});
  @override
  State<FiveFingerScreen> createState() => _FiveFingerScreenState();
}

class _FiveFingerScreenState extends State<FiveFingerScreen> {
  static const _dayKey = 'fiveFingerDay';
  late final List<FingerPrayer> _items = () {
    final fromContent = Content.i.daily.fiveFingers;
    return fromContent.length >= 5 ? fromContent.take(5).toList() : defaultFingers(AppState.i.group);
  }();
  int? _active;
  final Set<int> _done = {};
  final List<int> _taps = List.filled(5, 0);
  bool _amen = false;

  void _tap(int i) {
    HapticFeedback.lightImpact();
    setState(() {
      _active = i;
      _done.add(i);
      _taps[i]++;
    });
  }

  void _finish() {
    HapticFeedback.mediumImpact();
    final today = ymd(AppState.i.today);
    if (AppState.i.extraGet<String>(_dayKey) != today) {
      AppState.i.extraSet(_dayKey, today);
      AppState.i.addFlower(FlowerKind.prayer, note: 'Kinh nguyện năm ngón tay', celebrate: true);
    } else {
      AppState.i.celebrate('🙏', 'Amen!', 'Chúa lắng nghe lời ${AppState.i.group.you} cầu nguyện.');
    }
    setState(() => _amen = true);
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final active = _active;
    return AppPage(
      title: 'Kinh 5 ngón tay',
      bottom: AnimatedSwitcher(
        duration: motion(context, const Duration(milliseconds: 300)),
        child: _done.length >= 5
            ? BigButton(_amen ? 'Xong' : 'Amen',
                key: ValueKey(_amen), emoji: '🙏', onPressed: _amen ? () => Navigator.of(context).maybePop() : _finish)
            : BigButton(
                active == null ? 'Chạm vào ngón cái để bắt đầu' : 'Ngón tiếp theo',
                key: const ValueKey('next'),
                emoji: '✋',
                outlined: true,
                onPressed: () => _tap(_nextFinger()),
              ),
      ),
      children: [
        GuideSays(g.isTeen
            ? 'Cách cầu nguyện ĐTC Phanxicô gợi ý: mỗi ngón tay nhắc bạn cầu cho một nhóm người.'
            : 'Mỗi ngón tay nhắc ${g.you} cầu cho một nhóm người. Chạm từng ngón nhé!'),
        const SizedBox(height: 12),
        Center(child: _hand(context)),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: motion(context, const Duration(milliseconds: 350)),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween(begin: const Offset(0, .2), end: Offset.zero).animate(a), child: c),
          ),
          child: active == null ? const SizedBox(height: 8, key: ValueKey('none')) : _card(context, active),
        ),
      ],
    );
  }

  int _nextFinger() {
    for (var i = 0; i < 5; i++) {
      if (!_done.contains(i)) return i;
    }
    return 0;
  }

  Widget _card(BuildContext context, int i) {
    final f = _items[i];
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: ValueKey('card$i'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _fingerColor(i).withValues(alpha: .14),
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(color: _fingerColor(i).withValues(alpha: .4)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(f.emoji, style: const TextStyle(fontSize: 34))
              .animate(key: ValueKey('e$i${_taps[i]}'))
              .scale(begin: const Offset(.3, .3), duration: motion(context, 500.ms), curve: Curves.elasticOut),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.finger, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: scheme.primary)),
              Text(f.who, style: Theme.of(context).textTheme.titleLarge),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        ReadAloudText(f.prompt, style: Theme.of(context).textTheme.bodyLarge, speak: true),
      ]),
    );
  }

  static const _colors = [
    Color(0xFFF2A65A),
    Color(0xFF3E8ED0),
    Color(0xFF7A5CFA),
    Color(0xFFE76F8A),
    Color(0xFF59B36B)
  ];
  Color _fingerColor(int i) => _colors[i % _colors.length];

  Widget _hand(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // Bàn tay vừa màn hình: không quá 34% chiều cao để thẻ lời cầu nguyện hiện ngay bên dưới.
      final maxByHeight = MediaQuery.sizeOf(context).height * .34 / 1.02;
      final w = min(c.maxWidth, min(340.0, maxByHeight)).clamp(200.0, 340.0);
      final h = w * 1.02;
      const skin = Color(0xFFFFD9B8);
      const skinDark = Color(0xFFF2B98E);
      // (left, bottom of finger, width, height, rotation) — tỉ lệ theo bề ngang bàn tay.
      final specs = <(double, double, double, double, double)>[
        (.02, .38, .19, .30, -.62), // ngón cái
        (.22, .52, .155, .40, -.08), // ngón trỏ
        (.40, .52, .16, .45, 0), // ngón giữa
        (.58, .52, .155, .41, .07), // ngón áp út
        (.75, .50, .14, .32, .16), // ngón út
      ];
      Widget finger(int i) {
        final (l, b, fw, fh, rot) = specs[i];
        final done = _done.contains(i);
        final active = _active == i;
        final color = _fingerColor(i);
        Widget body = Transform.rotate(
          angle: rot,
          alignment: Alignment.bottomCenter,
          child: Semantics(
            button: true,
            label: _items[i].finger,
            child: GestureDetector(
              onTap: () => _tap(i),
              child: AnimatedContainer(
                duration: motion(context, const Duration(milliseconds: 300)),
                width: w * fw,
                height: h * fh,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [skin, Color.lerp(skin, skinDark, .6)!],
                  ),
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(w * fw / 2), bottom: Radius.circular(w * .03)),
                  border: Border.all(color: active ? color : skinDark, width: active ? 3 : 1.2),
                  boxShadow: active ? [BoxShadow(color: color.withValues(alpha: .5), blurRadius: 18)] : null,
                ),
                child: Column(children: [
                  const SizedBox(height: 6),
                  // Móng tay; hiện biểu tượng khi đã cầu.
                  AnimatedContainer(
                    duration: motion(context, const Duration(milliseconds: 300)),
                    width: w * fw * .62,
                    height: w * fw * .62,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: done ? color.withValues(alpha: .85) : Colors.white.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(w * fw * .3),
                    ),
                    child: FittedBox(
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Text(done ? '✓' : '${i + 1}',
                            style:
                                TextStyle(fontWeight: FontWeight.w900, color: done ? Colors.white : AppColors.inkSoft)),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
        body = body
            .animate(
                key: ValueKey('f$i-${_taps[i]}'),
                delay: _taps[i] == 0 ? motion(context, Duration(milliseconds: 90 * i)) : Duration.zero)
            .moveY(begin: 0, end: _taps[i] == 0 ? -10 : -26, duration: motion(context, 170.ms), curve: Curves.easeOut)
            .then()
            .moveY(begin: 0, end: _taps[i] == 0 ? 10 : 26, duration: motion(context, 520.ms), curve: Curves.bounceOut);
        return Positioned(left: w * l, bottom: h * b, child: body);
      }

      return SizedBox(
        width: w,
        height: h,
        child: Stack(clipBehavior: Clip.none, children: [
          // Lòng bàn tay.
          Positioned(
            left: w * .16,
            right: w * .06,
            bottom: 0,
            height: h * .56,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [skin, skinDark]),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(w * .08),
                  topRight: Radius.circular(w * .1),
                  bottomLeft: Radius.circular(w * .22),
                  bottomRight: Radius.circular(w * .18),
                ),
                border: Border.all(color: skinDark),
              ),
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: motion(context, const Duration(milliseconds: 400)),
                child: Text(_amen ? '🙏' : '❤️', key: ValueKey(_amen), style: TextStyle(fontSize: w * .16))
                    .animate(onPlay: (c) => reduceMotionOf(context) ? null : c.repeat(reverse: true))
                    .scaleXY(begin: .92, end: 1.08, duration: 900.ms, curve: Curves.easeInOut),
              ),
            ),
          ),
          for (var i = 0; i < 5; i++) finger(i),
          // Tiến độ: số ngón đã cầu.
          Positioned(
            left: 0,
            top: 0,
            child: Semantics(
              label: 'Đã cầu cho ${_done.length}/5 ngón',
              child: AnimatedSwitcher(
                duration: motion(context, const Duration(milliseconds: 300)),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: Container(
                  key: ValueKey(_done.length),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _done.length >= 5 ? AppColors.gold : Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${_done.length}/5', style: Theme.of(context).textTheme.labelLarge),
                ),
              ),
            ),
          ),
        ]),
      );
    });
  }
}
