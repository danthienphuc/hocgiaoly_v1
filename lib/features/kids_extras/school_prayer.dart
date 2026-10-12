// #87 Kinh trước giờ học / trước khi thi: lời nguyện ngắn theo hồ sơ (bản nháp, xưng "con" khi thưa với Chúa)
// + Kinh Sáng Soi NGUYÊN VĂN (prayers.json). Thẻ buổi sáng ngày thường qua Hooks.homeCards; mục trong tab Cầu nguyện.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/profile.dart';
import '../../ui/anim/effects.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'kx_common.dart';
import 'kx_data.dart';

const _lastKey = 'kx_school_last';

/// Sáng ngày thường (thứ Hai–thứ Sáu, 5:00–10:59).
bool isSchoolMorning(DateTime now) => now.weekday <= DateTime.friday && now.hour >= 5 && now.hour < 11;

Widget? schoolPrayerHomeCard(BuildContext context) {
  if (!isSchoolMorning(AppState.i.clock())) return null;
  if (AppState.i.extraGet<String>(_lastKey) == ymd(AppState.i.today)) return null;
  final g = AppState.i.group;
  return Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TapCard(
      key: const ValueKey('school-card'),
      emoji: '🎒',
      title: g == AgeGroup.monDe ? 'Một lời nguyện trước giờ học' : 'Kinh trước giờ học',
      subtitle: g == AgeGroup.chienCon ? 'Con xin Chúa giúp con học ngoan nhé!' : 'Dâng ngày học cho Chúa — 30 giây.',
      color: const Color(0xFF3E8ED0),
      onTap: () => pushPage(context, const SchoolPrayerScreen()),
    ),
  );
}

class SchoolPrayerScreen extends StatefulWidget {
  final bool exam;
  const SchoolPrayerScreen({super.key, this.exam = false});
  @override
  State<SchoolPrayerScreen> createState() => _SchoolPrayerScreenState();
}

class _SchoolPrayerScreenState extends State<SchoolPrayerScreen> {
  late bool _exam = widget.exam;

  void _prayed() {
    final today = ymd(AppState.i.today);
    if (AppState.i.extraGet<String>(_lastKey) == today) return;
    AppState.i.extraSet(_lastKey, today);
    AppState.i.addFlower(FlowerKind.prayer, note: _exam ? 'Kinh trước khi thi' : 'Kinh trước giờ học', celebrate: true);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => KxLoader(builder: (context) {
        final d = KidsExtras.data;
        final g = AppState.i.group;
        final t = Theme.of(context).textTheme;
        final text = (_exam ? d.beforeExam[g] : d.beforeClass[g]) ?? '';
        final sangSoi = Content.i.prayer(d.sangSoiId);
        final done = AppState.i.extraGet<String>(_lastKey) == ymd(AppState.i.today);
        return AppPage(
          title: _exam ? 'Kinh trước khi thi' : 'Kinh trước giờ học',
          bottom: BigButton(
            done ? 'Đã cầu nguyện hôm nay 🌸' : (g == AgeGroup.monDe ? 'Amen' : 'Con đã cầu nguyện'),
            key: const ValueKey('school-done'),
            emoji: done ? null : '🙏',
            outlined: done,
            onPressed: done ? null : _prayed,
          ),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Trước giờ học'), icon: Text('🎒')),
                ButtonSegment(value: true, label: Text('Trước khi thi'), icon: Text('📝')),
              ],
              selected: {_exam},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _exam = v.first),
            ),
            const SizedBox(height: 14),
            Center(
              child: SizedBox(
                width: 120,
                height: 120,
                child: AnimatedAsset(_exam ? 'star' : 'sunrise',
                    fallback: Floaty(child: Text(_exam ? '📝' : '🎒', style: const TextStyle(fontSize: 64)))),
              ),
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: kxDur(context, const Duration(milliseconds: 350)),
              child: KxPanel(
                key: ValueKey('prayer$_exam'),
                color: const Color(0xFF3E8ED0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(g == AgeGroup.monDe ? 'Lời nguyện' : 'Con thưa với Chúa', style: t.labelLarge)),
                    SpeakButton(text, size: 44),
                  ]),
                  const SizedBox(height: 6),
                  Text(text, style: (g == AgeGroup.chienCon ? t.titleLarge : t.titleMedium)?.copyWith(height: 1.5)),
                  const SizedBox(height: 8),
                  const DraftTag(compact: true),
                ]),
              ),
            ),
            if (sangSoi != null) ...[
              const SizedBox(height: 14),
              Text('Kinh truyền thống', style: t.labelLarge),
              const SizedBox(height: 6),
              KxQuote(sangSoi.text, source: sangSoi.title, big: g == AgeGroup.chienCon),
            ],
            if (_exam) ...[
              const SizedBox(height: 14),
              TapCard(
                key: const ValueKey('school-intention'),
                emoji: '💌',
                title: g == AgeGroup.monDe ? 'Thêm kỳ thi vào ý cầu nguyện' : 'Nhờ cả nhà cầu nguyện cho kỳ thi',
                subtitle: 'Ghi vào “Ý cầu nguyện” (chỉ lưu trong máy).',
                compact: true,
                color: AppColors.rose,
                onTap: () async {
                  final txt = await askText(context, title: 'Kỳ thi nào?', hint: 'vd. Kiểm tra Toán thứ Năm', action: 'Thêm');
                  if (txt != null) {
                    AppState.i.addIntention('Kỳ thi: $txt');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã thêm vào Ý cầu nguyện 💌')));
                    }
                  }
                },
              ),
            ],
            const SizedBox(height: 10),
            Text(
              g == AgeGroup.monDe
                  ? 'Cầu nguyện không thay cho việc học — nhưng giúp bạn học với lòng bình an.'
                  : 'Cầu nguyện xong, con chăm chỉ học bài nhé!',
              textAlign: TextAlign.center,
              style: t.bodySmall,
            ).animate().fadeIn(delay: kxDur(context, 400.ms)),
          ],
        );
      });
}
