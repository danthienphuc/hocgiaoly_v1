// 🕊️ Mỗi tuần một nhiệm vụ làm chứng / phục vụ (chuẩn bị Thêm Sức): chọn 1/tuần, đánh dấu xong → một bông hoa
// "Việc lành" (AppState.addFlower(FlowerKind.deed)). Danh sách nhiệm vụ: bản nháp trong kids_extras.json.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/age_group.dart';
import '../../../core/app_state.dart';
import '../../../core/content.dart';
import '../../../core/profile.dart';
import '../../../ui/anim/effects.dart';
import '../../../ui/theme.dart';
import '../../../ui/widgets.dart';
import '../kx_common.dart';
import '../kx_data.dart';

const _key = 'kx_mission';
const _countKey = 'kx_missions_count';

/// Nhiệm vụ đã chọn của tuần này (null nếu chưa chọn).
({KxMission mission, bool done})? currentWitnessMission() {
  final m = AppState.i.extraGet<Map>(_key);
  if (m == null || m['w'] != kxWeekKey()) return null;
  for (final x in KidsExtras.data.witnessMissions) {
    if (x.id == m['id']) return (mission: x, done: m['done'] == true);
  }
  return null;
}

void _choose(KxMission m) {
  HapticFeedback.selectionClick();
  AppState.i.extraSet(_key, {'w': kxWeekKey(), 'id': m.id, 'done': false});
}

void _complete(KxMission m) {
  HapticFeedback.mediumImpact();
  AppState.i.extraSet(_key, {'w': kxWeekKey(), 'id': m.id, 'done': true});
  AppState.i.extraSet(_countKey, (AppState.i.extraGet<num>(_countKey) ?? 0).toInt() + 1);
  AppState.i.addFlower(FlowerKind.deed, note: m.text, celebrate: true);
}

/// Ba gợi ý xoay vòng theo tuần.
List<KxMission> weeklySuggestions() {
  final all = KidsExtras.data.witnessMissions;
  if (all.isEmpty) return const [];
  final week = AppState.i.weekStart(AppState.i.today).difference(DateTime(2020, 1, 6)).inDays ~/ 7;
  return [for (var k = 0; k < 3 && k < all.length; k++) all[(week * 3 + k) % all.length]];
}

class WitnessMissionScreen extends StatefulWidget {
  const WitnessMissionScreen({super.key});
  @override
  State<WitnessMissionScreen> createState() => _WitnessMissionScreenState();
}

class _WitnessMissionScreenState extends State<WitnessMissionScreen> {
  bool _all = false;

  @override
  Widget build(BuildContext context) => KxLoader(
        builder: (context) => ListenableBuilder(
          listenable: AppState.i,
          builder: (context, _) {
            final g = AppState.i.group;
            final cur = currentWitnessMission();
            final count = (AppState.i.extraGet<num>(_countKey) ?? 0).toInt();
            final list = _all ? KidsExtras.data.witnessMissions : weeklySuggestions();
            final t = Theme.of(context).textTheme;
            return AppPage(
              title: 'Nhiệm vụ của tuần',
              children: [
                FeatureBanner(
                  emoji: '🌼',
                  title: byGroup('Mỗi tuần một việc tốt', 'Chứng nhân nhỏ mỗi tuần', 'Làm chứng mỗi tuần'),
                  subtitle: g == AgeGroup.monDe
                      ? 'Đã hoàn thành $count nhiệm vụ.'
                      : 'Con đã làm $count nhiệm vụ. Mỗi nhiệm vụ là một bông hoa thiêng!',
                  color: AppColors.leaf,
                ),
                const SizedBox(height: 12),
                if (cur != null) ...[
                  const WitnessMissionCard(big: true),
                  const SizedBox(height: 12),
                ] else
                  KxGuide(byGroup('Con chọn một việc để làm trong tuần này nhé!', 'Chọn một nhiệm vụ cho tuần này.', '')),
                SectionTitle(cur == null ? 'Chọn nhiệm vụ' : 'Các nhiệm vụ khác', emoji: '🎯'),
                ...staggered([
                  for (final m in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TapCard(
                        key: ValueKey('mission-${m.id}'),
                        emoji: m.emoji,
                        title: m.text,
                        subtitle: m.tag.isEmpty ? null : '#${m.tag}',
                        color: AppColors.leaf,
                        compact: true,
                        trailing: cur?.mission.id == m.id ? const Text('📌', style: TextStyle(fontSize: 20)) : null,
                        onTap: cur != null && cur.done
                            ? null
                            : () {
                                _choose(m);
                                setState(() {});
                              },
                      ),
                    ),
                ]),
                if (!_all)
                  TextButton.icon(
                    key: const ValueKey('mission-all'),
                    onPressed: () => setState(() => _all = true),
                    icon: const Icon(Icons.expand_more_rounded),
                    label: Text('Xem tất cả ${KidsExtras.data.witnessMissions.length} nhiệm vụ'),
                  ),
                const SizedBox(height: 8),
                Text('Mỗi tuần chỉ một nhiệm vụ — vừa sức, làm thật.', style: t.bodySmall, textAlign: TextAlign.center),
                const SizedBox(height: 6),
                const Center(child: DraftTag(compact: true)),
              ],
            );
          },
        ),
      );
}

/// Thẻ nhiệm vụ tuần này (dùng ở hub Thêm Sức và màn nhiệm vụ).
class WitnessMissionCard extends StatelessWidget {
  final bool big;
  const WitnessMissionCard({super.key, this.big = false});
  @override
  Widget build(BuildContext context) {
    final cur = currentWitnessMission();
    final t = Theme.of(context).textTheme;
    final g = AppState.i.group;
    if (cur == null) {
      return TapCard(
        key: const ValueKey('mission-card-empty'),
        emoji: '🎯',
        title: g == AgeGroup.monDe ? 'Chưa chọn nhiệm vụ tuần này' : 'Tuần này con chưa chọn nhiệm vụ',
        subtitle: 'Chạm để chọn',
        color: AppColors.leaf,
        compact: true,
        onTap: () => pushPage(context, const WitnessMissionScreen()),
      );
    }
    final m = cur.mission;
    return KxPanel(
      key: const ValueKey('mission-card'),
      color: AppColors.leaf,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SizedBox(
            width: big ? 64 : 48,
            height: big ? 64 : 48,
            child: cur.done
                ? AnimatedAsset('bloom', fallback: const Text('🌼', style: TextStyle(fontSize: 36)))
                : Floaty(child: Text(m.emoji, style: TextStyle(fontSize: big ? 40 : 30))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Nhiệm vụ tuần này', style: t.labelLarge),
              Text(m.text, style: t.titleMedium),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: kxDur(context, const Duration(milliseconds: 350)),
          child: cur.done
              ? Text(g == AgeGroup.monDe ? '✅ Đã hoàn thành. Cảm ơn bạn!' : '✅ Con đã làm xong — một bông hoa đã nở!',
                  key: const ValueKey('done'), style: t.titleSmall)
              : BigButton(
                  g == AgeGroup.monDe ? 'Đã làm xong' : 'Con đã làm xong',
                  key: const ValueKey('mission-done'),
                  emoji: '🌼',
                  onPressed: () => _complete(m),
                ),
        ),
      ]),
    ).animate().fadeIn(duration: kxDur(context, 350.ms));
  }
}

/// Dùng ở test.
String witnessWeekKey() => ymd(AppState.i.weekStart(AppState.i.today));
