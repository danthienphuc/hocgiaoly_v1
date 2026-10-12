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

  /// Nạp nội dung từ gói app.
  ///
  /// [override] (cập nhật nội dung OTA #49, lib/core/ota/): trả về nội dung thay thế cho một file
  /// (vd. 'lessons.json') hoặc null để dùng bản trong gói app. Bản thay thế không đọc được thì tự quay về bản gốc.
  /// Có [override] thì nạp lại kể cả khi đã nạp (dùng lúc mở app, trước khi giao diện hiện).
  Future<void> load({AssetBundle? bundle, Future<String?> Function(String file)? override}) async {
    if (_loaded && override == null) return;
    final b = bundle ?? rootBundle;
    Future<Map<String, dynamic>> read(String name) async {
      if (override != null) {
        try {
          final o = await override(name);
          if (o != null) return Map<String, dynamic>.from(jsonDecode(o) as Map);
        } catch (_) {
          // Bản cập nhật hỏng → dùng bản trong gói app.
        }
      }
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
      read('lesson_extras.json'),
    ]);
    final extras = Map<String, dynamic>.from(results[7]['lessons'] as Map? ?? const {});
    levels = (results[0]['levels'] as List? ?? const [])
        .map((e) => Level.fromJson(mergeLessonExtras(Map<String, dynamic>.from(e as Map), extras)))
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

  /// Các cấp của một chương trình ('hongAn' | 'hiepThong' | 'honNhan' | 'tuyenhua'), theo thứ tự trong lessons.json.
  /// 'hongAn' gồm cả ngân hàng hỏi–đáp Tuyên hứa (cùng bộ Hồng Ân).
  List<Level> levelsFor(String program) => [
        for (final l in levels)
          if (l.program == program || (program == 'hongAn' && l.program == 'tuyenhua')) l,
      ];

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
  /// Không gồm Giáo lý Hôn Nhân (nội dung dành cho người lớn).
  List<(Verse, Lesson)> get allVerses => [
        for (final l in levels)
          if (l.program != 'honNhan') ...versesFor(l.id),
      ];

  List<Mission> missionsFor(AgeGroup g) => daily.missions.where((m) => m.groups.contains(g)).toList();

  bool hasAsset(String path) => bundledAssets.contains(path);
}

/// Gộp "Quyết tâm sống" tự soạn (assets/content/lesson_extras.json — bản nháp, cần GLV duyệt) vào bài
/// khi trường gốc trống; giữ nguyên dữ liệu thủ bản nếu đã có.
Map<String, dynamic> mergeLessonExtras(Map<String, dynamic> level, Map<String, dynamic> extras) {
  if (extras.isEmpty) return level;
  final lessons = level['lessons'];
  if (lessons is! List) return level;
  level['lessons'] = [
    for (final raw in lessons)
      () {
        final les = Map<String, dynamic>.from(raw as Map);
        final add = extras[les['id']];
        if (add is Map) {
          for (final key in const ['practice', 'homework']) {
            final cur = les[key];
            final v = add[key];
            if ((cur == null || (cur is String && cur.trim().isEmpty)) && v is String && v.trim().isNotEmpty) {
              les[key] = v;
            }
          }
        }
        return les;
      }(),
  ];
  return level;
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
