// Đăng ký module "Chuẩn bị bí tích & tính năng trẻ em bổ sung" vào app qua các điểm cắm lib/core/hooks.dart.
import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/hooks.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../explore/creative/card_maker.dart';
import 'angelus.dart';
import 'bible/bible_screens.dart';
import 'gestures.dart';
import 'glossary.dart';
import 'karaoke.dart';
import 'kx_common.dart';
import 'kx_data.dart';
import 'rhymes.dart';
import 'sacrament/sacrament_prep.dart';
import 'school_prayer.dart';
import 'sunday_prep.dart';

/// Đăng ký module chuẩn bị bí tích & tính năng trẻ em bổ sung vào app (điểm cắm trong lib/core/hooks.dart). Gọi một lần từ main.dart.
void registerKidsExtras() {
  // Nạp sẵn kids_extras.json (không chặn lúc mở app).
  KidsExtras.load();

  // ── Hôm nay ──
  Hooks.homeCards.add((context) {
    final s = AppState.i;
    final p = s.active;
    if (p == null) return const [];
    final out = <Widget>[];
    final days = s.daysUntilSacrament();
    if (days != null) {
      final track = trackFor(p);
      out.add(Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TapCard(
          key: const ValueKey('home-sacrament'),
          emoji: track.emoji,
          title: days == 0 ? 'Hôm nay: ${track.title}!' : 'Chuẩn bị ${track.title}',
          subtitle: days == 0 ? 'Mừng ngày lãnh bí tích 🎉' : 'Còn $days ngày · xem việc chuẩn bị tuần này',
          color: track.color,
          onTap: () => pushPage(context, SacramentPrepScreen(initial: track)),
        ),
      ));
    }
    final school = schoolPrayerHomeCard(context);
    if (school != null) out.add(school);
    final angelus = angelusCard(context);
    if (angelus != null) out.add(angelus);
    return out;
  });

  // ── Cầu nguyện ──
  Hooks.prayCards.add((context) {
    final g = AppState.i.group;
    final out = <Widget>[];
    final angelus = angelusCard(context, compact: true);
    if (angelus != null) out.add(angelus);
    final sunday = sundayPrepCard(context);
    if (sunday != null) out.add(sunday);
    out.add(Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TapCard(
        key: const ValueKey('pray-school'),
        emoji: '🎒',
        title: 'Kinh trước giờ học · trước khi thi',
        subtitle: g == AgeGroup.chienCon ? null : 'Lời nguyện ngắn + Kinh Sáng Soi',
        color: const Color(0xFF3E8ED0),
        compact: true,
        onTap: () => pushPage(context, const SchoolPrayerScreen()),
      ),
    ));
    if (angelus == null) {
      out.add(Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TapCard(
          key: const ValueKey('pray-angelus'),
          emoji: '🔔',
          title: 'Kinh Truyền Tin',
          subtitle: g == AgeGroup.chienCon ? null : 'Chuông 6 giờ · 12 giờ · 18 giờ',
          color: AppColors.gold,
          compact: true,
          onTap: () => pushPage(context, const AngelusScreen()),
        ),
      ));
    }
    return out;
  });

  // ── Học ──
  Hooks.learnTiles.add((context) {
    final g = AppState.i.group;
    final track = trackFor(AppState.i.active);
    return [
      SectionTitle(g == AgeGroup.monDe ? 'Thêm' : 'Thêm cách học', emoji: '✨'),
      TileGrid(tiles: [
        kxTile('learn-sacrament', track.emoji, 'Chuẩn bị bí tích', track.title, track.color,
            () => pushPage(context, SacramentPrepScreen(initial: track))),
        kxTile('learn-karaoke', '🎤', g == AgeGroup.monDe ? 'Đọc kinh theo nhịp' : 'Đọc kinh chữ chạy', 'Chữ sáng theo giọng đọc',
            AppColors.gold, () => pushPage(context, const KaraokeListScreen())),
        if (g != AgeGroup.monDe)
          kxTile('learn-rhymes', '🎵', 'Câu vè', '7 Bí tích · 10 Điều Răn', AppColors.rose, () => pushPage(context, const RhymeScreen())),
        if (g != AgeGroup.monDe)
          kxTile('learn-gestures', '✝️', 'Cử điệu', 'Làm dấu, bái gối, chắp tay', const Color(0xFF7A5CFA),
              () => pushPage(context, const GestureScreen())),
        kxTile('learn-glossary', '🧩', g == AgeGroup.monDe ? 'Thuật ngữ' : 'Từ khó', 'Giải thích theo tuổi', const Color(0xFF2BB3A6),
            () => pushPage(context, const GlossaryScreen())),
        kxTile('learn-bible', '📖', 'Ký hiệu Kinh Thánh', '73 sách · cách đọc', const Color(0xFF3E8ED0),
            () => pushPage(context, const BibleAbbrevScreen())),
      ]),
    ];
  });

  // ── Khám phá ── (🐑🕊️: lối vào làm thiệp; 🔥 vẫn có trong mục Sáng tạo)
  Hooks.exploreTiles.add((context) {
    if (AppState.i.group == AgeGroup.monDe) return const [];
    return [
      const SizedBox(height: 12),
      TapCard(
        key: const ValueKey('explore-cards'),
        emoji: '💌',
        title: 'Làm thiệp mừng',
        subtitle: AppState.i.group == AgeGroup.chienCon ? null : 'Tặng bố mẹ, thầy cô, mừng bổn mạng',
        color: AppColors.rose,
        compact: true,
        onTap: () => pushPage(context, const CardMakerScreen()),
      ),
    ];
  });

  // ── Màn bài học: từ khó + ký hiệu Kinh Thánh ──
  Hooks.lessonExtras.add((context, lesson) => LessonKidsExtras(key: ValueKey('kx-lesson-${lesson.id}'), lesson: lesson));

  // ── Bảng hồ sơ ──
  Hooks.menuEntries.add((context) {
    final track = trackFor(AppState.i.active);
    return [
      TapCard(
        key: const ValueKey('menu-sacrament'),
        emoji: track.emoji,
        title: 'Chuẩn bị bí tích',
        subtitle: track.title,
        color: track.color,
        compact: true,
        onTap: () => pushPage(context, SacramentPrepScreen(initial: track)),
      ),
    ];
  });
}
