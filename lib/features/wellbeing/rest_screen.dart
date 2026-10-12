import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../encounter/encounter_screen.dart';

/// "Hôm nay đủ rồi" (#108, nguyên tắc 2): hiện khi hết giới hạn thời gian phụ huynh đặt.
/// Không trách móc; vẫn cho Phút Gặp Chúa buổi tối; phụ huynh nhập PIN để cho thêm phút.
class RestScreen extends StatelessWidget {
  const RestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final g = s.group;
    final t = Theme.of(context).textTheme;
    final evening = s.clock().hour >= 17;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: FloatingBackground(
          color: AppColors.leaf,
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(padding: const EdgeInsets.all(AppSpace.gutter), children: [
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 170,
                    child: AnimatedAsset('sunrise', fallback: const Text('🌳', style: TextStyle(fontSize: 110), textAlign: TextAlign.center)),
                  ).animate().fadeIn(duration: 600.ms).scale(begin: const Offset(.85, .85), curve: Curves.easeOutBack),
                  const SizedBox(height: 12),
                  Text('Hôm nay đủ rồi!', textAlign: TextAlign.center, style: t.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    g == AgeGroup.monDe
                        ? 'Bạn đã dùng app ${s.usedMinutesToday} phút hôm nay. Dành thời gian cho gia đình, bạn bè và việc học nhé — mai gặp lại!'
                        : '${g.youCap} đã học và cầu nguyện ${s.usedMinutesToday} phút rồi. Giỏi lắm! Giờ ra chơi, giúp bố mẹ hoặc đọc sách nhé. Mai mình gặp lại!',
                    textAlign: TextAlign.center,
                    style: t.bodyLarge,
                  ),
                  if (g.showMascot) ...[
                    const SizedBox(height: 18),
                    const AngelSays('Chúa luôn ở bên con cả khi con không mở app đâu. Làm một việc tốt cho ai đó nhé!'),
                  ],
                  const SizedBox(height: 24),
                  if (evening && !s.todayLog.evening)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: BigButton('Phút Gặp Chúa buổi tối', emoji: '🌙',
                          onPressed: () => pushPage(context, const EncounterScreen(morning: false))),
                    ),
                  BigButton('Phụ huynh cho thêm 15 phút', emoji: '🔑', outlined: true, onPressed: () async {
                    if (await askParentPin(context, reason: 'Cho thêm thời gian hôm nay') && context.mounted) {
                      s.grantBonusMinutes(15);
                      Navigator.of(context).pop();
                    }
                  }),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
