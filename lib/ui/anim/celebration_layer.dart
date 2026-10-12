import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/app_state.dart';
import 'confetti.dart';
import 'effects.dart';

/// Lớp phủ toàn app: mỗi khi AppState báo một [Celebration] (huy hiệu, hoa thiêng, thuộc kinh…)
/// thì bắn pháo giấy + hiện thẻ chúc mừng. Có hàng đợi để không chồng lên nhau.
class CelebrationLayer extends StatefulWidget {
  final Widget child;
  const CelebrationLayer({super.key, required this.child});
  @override
  State<CelebrationLayer> createState() => _CelebrationLayerState();
}

class _CelebrationLayerState extends State<CelebrationLayer> {
  final Queue<Celebration> _queue = Queue();
  Celebration? _current;
  Timer? _timer;
  int _key = 0;

  @override
  void initState() {
    super.initState();
    AppState.i.celebration.addListener(_onCelebration);
  }

  @override
  void dispose() {
    AppState.i.celebration.removeListener(_onCelebration);
    _timer?.cancel();
    super.dispose();
  }

  void _onCelebration() {
    final c = AppState.i.celebration.value;
    if (c == null) return;
    _queue.add(c);
    if (_current == null) _next();
  }

  void _next() {
    _timer?.cancel();
    if (_queue.isEmpty) {
      setState(() => _current = null);
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _current = _queue.removeFirst();
      _key++;
    });
    _timer = Timer(const Duration(milliseconds: 2900), _next);
  }

  @override
  Widget build(BuildContext context) {
    final c = _current;
    final reduce = AppState.i.reduceMotion || MediaQuery.of(context).disableAnimations;
    return Stack(children: [
      widget.child,
      if (c != null && !reduce)
        Positioned.fill(
          child: ConfettiBurst(key: ValueKey('confetti$_key'), emojis: [c.emoji, '✨']),
        ),
      if (c != null)
        Positioned(
          left: 16,
          right: 16,
          top: MediaQuery.of(context).padding.top + 12,
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: GestureDetector(
                  onTap: _next,
                  child: Material(
                    key: ValueKey('card$_key'),
                    elevation: 10,
                    shadowColor: Colors.black26,
                    borderRadius: BorderRadius.circular(24),
                    color: Theme.of(context).colorScheme.surface,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
                      child: Row(children: [
                        Stack(alignment: Alignment.center, children: [
                          Text(c.emoji, style: const TextStyle(fontSize: 40))
                              .animate()
                              .scale(begin: const Offset(.2, .2), duration: 600.ms, curve: Curves.elasticOut)
                              .then()
                              .shake(hz: 3, rotation: .08, duration: 600.ms),
                          const Positioned(right: -2, top: -2, child: Twinkle(size: 16)),
                        ]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            Text(c.title, style: Theme.of(context).textTheme.titleMedium),
                            if (c.subtitle != null && c.subtitle!.isNotEmpty)
                              Text(c.subtitle!, style: Theme.of(context).textTheme.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          )
              .animate(key: ValueKey('anim$_key'))
              .slideY(begin: -1.2, duration: 450.ms, curve: Curves.easeOutBack)
              .fadeIn(duration: 250.ms)
              .then(delay: 2000.ms)
              .fadeOut(duration: 350.ms),
        ),
    ]);
  }
}
