import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/age_group.dart';
import '../../../core/content.dart';
import '../../../core/models.dart';

/// Khoá phụ trong explore.json mà model lõi chưa đọc (vd. `imaginative[].groups`).
/// Đọc lại JSON thô một lần, không sửa lib/core.
class ExploreExtras {
  ExploreExtras._();

  /// id bài cầu nguyện tưởng tượng → các hồ sơ được dùng. null = chưa nạp.
  static Map<String, Set<AgeGroup>>? imaginativeGroups;
  static Future<void>? _loading;

  static Future<void> load({AssetBundle? bundle}) => _loading ??= _load(bundle ?? rootBundle);

  static Future<void> _load(AssetBundle b) async {
    try {
      final j = jsonDecode(await b.loadString('assets/content/explore.json')) as Map;
      final m = <String, Set<AgeGroup>>{};
      for (final g in (j['imaginative'] as List? ?? const [])) {
        if (g is! Map || g['id'] == null || g['groups'] is! List) continue;
        final names = (g['groups'] as List).map((e) => '$e').toList();
        m['${g['id']}'] = names.contains('all')
            ? AgeGroup.values.toSet()
            : {for (final n in names) ...AgeGroup.values.where((a) => a.name == n)};
      }
      imaginativeGroups = m;
    } catch (_) {
      imaginativeGroups = const {};
    }
  }

  /// Bài dành cho hồ sơ [g]; bài không ghi groups thì dùng chung. Không còn bài nào thì trả tất cả.
  static List<GuidedPrayer> imaginativeFor(AgeGroup g) {
    final all = Content.i.explore.imaginative;
    final m = imaginativeGroups;
    if (m == null || m.isEmpty) return all;
    final mine = all.where((p) => m[p.id]?.contains(g) ?? true).toList();
    return mine.isEmpty ? all : mine;
  }
}
