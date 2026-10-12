// #15 Video bài học đã duyệt (Hooks.lessonExtras): nguồn assets/content/media.json (có thể cập nhật OTA) +
// `taiNguyen` trong snapshot công khai của giáo xứ đã liên kết. Mở ỨNG DỤNG YouTube ngoài (không nhúng, không quảng cáo
// trong app). 🐑🕊️ phải qua cổng phụ huynh (askParentPin).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/ota/content_updater.dart';
import '../../core/sync/sync.dart';
import '../../ui/widgets.dart';
import 'bulletin.dart';
import 'family_common.dart';

/// Danh mục video đã duyệt.
class VideoCatalog {
  VideoCatalog._();
  static List<MediaItem> _bundled = const [];
  static bool _loaded = false;

  /// Nạp media.json (bản OTA nếu có, không thì bản trong gói app). Lỗi → rỗng.
  static Future<void> load() async {
    String? raw;
    try {
      raw = await ContentUpdater.i.readOverride('media.json');
    } catch (_) {}
    try {
      raw ??= await rootBundle.loadString('assets/content/media.json');
      setItems(parseMedia(raw));
    } catch (_) {
      setItems(const []);
    }
  }

  static List<MediaItem> parseMedia(String raw) {
    final j = jsonDecode(raw);
    final list = j is Map ? j['items'] : null;
    return (list is List ? list : const [])
        .whereType<Map>()
        .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e)))
        .where((m) => m.bai.isNotEmpty && m.url != null)
        .toList();
  }

  @visibleForTesting
  static void setItems(List<MediaItem> items) {
    _bundled = items;
    _loaded = true;
  }

  static bool get loaded => _loaded;

  /// Video của một bài cho một lứa tuổi: media.json + tài nguyên đã duyệt của các giáo xứ đã liên kết (bỏ trùng).
  static List<MediaItem> forLesson(String lessonId, AgeGroup g) {
    final out = <MediaItem>[];
    final seen = <String>{};
    void add(MediaItem m) {
      if (m.bai != lessonId || m.url == null) return;
      final age = m.luaTuoi.trim();
      if (age.isNotEmpty && !age.split(RegExp(r'[,\s]+')).contains(g.name)) return;
      if (seen.add(m.ma)) out.add(m);
    }

    _bundled.forEach(add);
    final servers = <String>{};
    for (final p in AppState.i.profiles) {
      final s = p.classServer;
      if (s == null || !servers.add(s)) continue;
      try {
        Sync.i.snapshots.cachedPublic(s)?.taiNguyen.forEach(add);
      } catch (_) {}
    }
    return out;
  }
}

class LessonVideoTiles extends StatelessWidget {
  final Lesson lesson;
  const LessonVideoTiles({super.key, required this.lesson});

  Future<void> _open(BuildContext context, MediaItem m) async {
    final g = AppState.i.group;
    if (g != AgeGroup.monDe) {
      final ok = await askParentPin(context, reason: 'Mở video trên YouTube');
      if (!ok || !context.mounted) return;
    }
    await FamilyLauncher.openSafe(context, m.url.toString());
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final items = VideoCatalog.forLesson(lesson.id, g);
    if (items.isEmpty) return const SizedBox.shrink();
    final off = familyMotionOff(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle(g == AgeGroup.monDe ? 'Video' : 'Video bài học', emoji: '🎬'),
      for (var i = 0; i < items.length; i++) ...[
        TapCard(
          key: ValueKey('lesson-video-${items[i].ma}'),
          emoji: '▶️',
          title: items[i].tieuDe.isEmpty ? 'Video bài học' : items[i].tieuDe,
          subtitle: g == AgeGroup.monDe ? 'Mở bằng YouTube' : 'Mở bằng YouTube · cần bố mẹ cho phép',
          color: const Color(0xFFD64545),
          compact: true,
          onTap: () => _open(context, items[i]),
        ).animate(delay: (off ? 0 : 60 * i).ms).fadeIn(duration: off ? 1.ms : 280.ms),
        const SizedBox(height: 10),
      ],
    ]);
  }
}
