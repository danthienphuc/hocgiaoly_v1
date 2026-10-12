import 'dart:convert';

import 'package:flutter/services.dart';

import 'age_group.dart';
import 'models.dart';

/// Kho nội dung tĩnh, nạp một lần lúc mở app (offline 100%).
class Content {
  Content._();
  static final Content i = Content._();

  List<Level> levels = const [];
  List<Prayer> prayers = const [];
  List<RosarySet> rosary = const [];
  List<Saint> saints = const [];
  DailyContent daily = DailyContent.empty;
  SeasonsContent seasons = SeasonsContent.empty;
  ExploreContent explore = ExploreContent.empty;
  FamilyContent family = FamilyContent.empty;

  /// Tên các file Lottie / Rive có trong gói app (để chọn animation phù hợp, có dự phòng).
  Set<String> bundledAssets = const {};

  bool _loaded = false;

  Future<void> load({AssetBundle? bundle}) async {
    if (_loaded) return;
    final b = bundle ?? rootBundle;
    Future<Map<String, dynamic>> read(String name) async {
      try {
        final raw = await b.loadString('assets/content/$name');
        return Map<String, dynamic>.from(jsonDecode(raw) as Map);
      } catch (_) {
        return <String, dynamic>{};
      }
    }

    final results = await Future.wait([
      read('lessons.json'),
      read('prayers.json'),
      read('saints.json'),
      read('daily.json'),
      read('seasons.json'),
      read('explore.json'),
      read('family.json'),
    ]);
    levels = (results[0]['levels'] as List? ?? const [])
        .map((e) => Level.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    prayers = (results[1]['prayers'] as List? ?? const [])
        .map((e) => Prayer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    rosary = (results[1]['rosary'] as List? ?? const [])
        .map((e) => RosarySet.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    saints = (results[2]['saints'] as List? ?? const [])
        .map((e) => Saint.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    daily = DailyContent.fromJson(results[3]);
    seasons = SeasonsContent.fromJson(results[4]);
    explore = ExploreContent.fromJson(results[5]);
    family = FamilyContent.fromJson(results[6]);

    try {
      final manifest = await AssetManifest.loadFromAssetBundle(b);
      bundledAssets = manifest.listAssets().toSet();
    } catch (_) {
      bundledAssets = const {};
    }
    _loaded = true;
  }

  Level? level(String id) {
    for (final l in levels) {
      if (l.id == id) return l;
    }
    return null;
  }

  Lesson? lesson(String id) {
    for (final l in levels) {
      for (final les in l.lessons) {
        if (les.id == id) return les;
      }
    }
    return null;
  }

  Prayer? prayer(String id) {
    for (final p in prayers) {
      if (p.id == id) return p;
    }
    return null;
  }

  QA? qa(String id) {
    for (final l in levels) {
      for (final les in l.lessons) {
        for (final q in les.qa) {
          if (q.id == id) return q;
        }
      }
    }
    return null;
  }

  Saint? saint(String id) {
    for (final s in saints) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Các thánh mừng kính vào ngày này ("MM-DD").
  List<Saint> saintsOn(DateTime d) {
    final key = mmdd(d);
    return saints.where((s) => s.feast == key).toList();
  }

  /// Câu Lời Chúa nguyên văn từ thủ bản (mỗi bài một câu) cho một cấp.
  List<(Verse, Lesson)> versesFor(String levelId) {
    final lv = level(levelId);
    if (lv == null) return const [];
    return [
      for (final les in lv.lessons)
        if (les.verse != null && les.verse!.text.isNotEmpty) (les.verse!, les),
    ];
  }

  /// Toàn bộ câu Lời Chúa trong các thủ bản (dùng cho "hái lộc", widget…).
  List<(Verse, Lesson)> get allVerses => [for (final l in levels) ...versesFor(l.id)];

  List<Mission> missionsFor(AgeGroup g) => daily.missions.where((m) => m.groups.contains(g)).toList();

  bool hasAsset(String path) => bundledAssets.contains(path);
}

String mmdd(DateTime d) => '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseYmd(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Chọn phần tử "ổn định theo ngày" — cùng ngày luôn ra cùng một mục, khác ngày thì đổi.
T pickForDay<T>(List<T> items, DateTime day, {int salt = 0}) {
  final d = dateOnly(day);
  final n = d.difference(DateTime(2020, 1, 1)).inDays + salt * 7919;
  return items[(n % items.length + items.length) % items.length];
}
