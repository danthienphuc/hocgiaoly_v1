import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../core/models.dart';

/// Các trải nghiệm theo mùa / tháng / dịp (#91–#96). Mỗi ngày có thể thuộc nhiều trải nghiệm
/// (vd. tháng 5 vừa là Tháng Hoa vừa là Mùa Phục Sinh) — màn Mùa cho chọn qua lại.
enum SeasonMode { advent, christmas, lent, easter, ordinary, tet, joseph, may, sacredHeart, rosary, souls }

extension SeasonModeX on SeasonMode {
  String get label => switch (this) {
        SeasonMode.advent => 'Mùa Vọng',
        SeasonMode.christmas => 'Giáng Sinh',
        SeasonMode.lent => 'Mùa Chay',
        SeasonMode.easter => 'Phục Sinh',
        SeasonMode.ordinary => 'Thường Niên',
        SeasonMode.tet => 'Tết',
        SeasonMode.joseph => 'Tháng Thánh Giuse',
        SeasonMode.may => 'Tháng Hoa',
        SeasonMode.sacredHeart => 'Tháng Thánh Tâm',
        SeasonMode.rosary => 'Tháng Mân Côi',
        SeasonMode.souls => 'Tháng Các Linh Hồn',
      };

  String get emoji => switch (this) {
        SeasonMode.advent => '🕯️',
        SeasonMode.christmas => '⭐',
        SeasonMode.lent => '🌵',
        SeasonMode.easter => '🌅',
        SeasonMode.ordinary => '🌿',
        SeasonMode.tet => '🧧',
        SeasonMode.joseph => '🪚',
        SeasonMode.may => '🌸',
        SeasonMode.sacredHeart => '❤️',
        SeasonMode.rosary => '📿',
        SeasonMode.souls => '🕯️',
      };

  Color get color => switch (this) {
        SeasonMode.advent => const Color(0xFF7B5EA7),
        SeasonMode.christmas => const Color(0xFFE0A526),
        SeasonMode.lent => const Color(0xFF8A63B8),
        SeasonMode.easter => const Color(0xFFF0B429),
        SeasonMode.ordinary => const Color(0xFF3BA776),
        SeasonMode.tet => const Color(0xFFD64545),
        SeasonMode.joseph => const Color(0xFFB07A44),
        SeasonMode.may => const Color(0xFF4F8FD9),
        SeasonMode.sacredHeart => const Color(0xFFD64545),
        SeasonMode.rosary => const Color(0xFF3E7CC0),
        SeasonMode.souls => const Color(0xFF6C5A99),
      };

  /// Tháng kính (để lấy MonthDevotion từ seasons.json / dự phòng).
  int? get month => switch (this) {
        SeasonMode.joseph => 3,
        SeasonMode.may => 5,
        SeasonMode.sacredHeart => 6,
        SeasonMode.rosary => 10,
        SeasonMode.souls => 11,
        _ => null,
      };
}

/// Các trải nghiệm áp dụng cho ngày [d], theo thứ tự ưu tiên (phần tử đầu là trải nghiệm chính).
List<SeasonMode> activeModes(DateTime d) {
  final lit = Liturgy.of(d);
  final out = <SeasonMode>[];
  if (lit.special != null) out.add(SeasonMode.tet);
  switch (lit.season) {
    case Season.advent:
      out.add(SeasonMode.advent);
    case Season.christmas:
      out.add(SeasonMode.christmas);
    case Season.lent:
    case Season.triduum:
      out.add(SeasonMode.lent);
    case Season.easter:
    case Season.ordinary:
      break;
  }
  if (d.month == 5) out.add(SeasonMode.may);
  if (lit.season == Season.easter) out.add(SeasonMode.easter);
  final byMonth = switch (d.month) {
    3 => SeasonMode.joseph,
    6 => SeasonMode.sacredHeart,
    10 => SeasonMode.rosary,
    11 => SeasonMode.souls,
    _ => null,
  };
  if (byMonth != null) out.add(byMonth);
  if (lit.special == null && Liturgy.isTetPeriod(d)) out.add(SeasonMode.tet);
  if (lit.season == Season.ordinary) out.add(SeasonMode.ordinary);
  return out;
}

SeasonMode primaryMode(DateTime d) => activeModes(d).first;

/// Thứ tự hiển thị trên thanh chọn: theo vòng năm phụng vụ.
const seasonModeOrder = [
  SeasonMode.advent,
  SeasonMode.christmas,
  SeasonMode.tet,
  SeasonMode.lent,
  SeasonMode.easter,
  SeasonMode.ordinary,
  SeasonMode.joseph,
  SeasonMode.may,
  SeasonMode.sacredHeart,
  SeasonMode.rosary,
  SeasonMode.souls,
];

/// Lòng sùng kính của tháng (từ seasons.json, dự phòng bằng bảng có sẵn).
MonthDevotion? devotionFor(int month) {
  final list = Content.i.seasons.months.isEmpty ? builtinMonths : Content.i.seasons.months;
  for (final m in list) {
    if (m.month == month) return m;
  }
  for (final m in builtinMonths) {
    if (m.month == month) return m;
  }
  return null;
}

/// 40 ngày Mùa Chay của năm [year]: từ Thứ Tư Lễ Tro tới Thứ Bảy Tuần Thánh, bỏ các Chúa Nhật.
List<DateTime> lentDays(int year) {
  final e = Liturgy.easter(year);
  final ash = e.subtract(const Duration(days: 46));
  return [
    for (var k = 0; k < 46; k++)
      if (ash.add(Duration(days: k)).weekday != DateTime.sunday) ash.add(Duration(days: k)),
  ];
}

/// Năm có Mùa Chay "gần nhất" để hiển thị: năm nay nếu chưa qua Phục Sinh, nếu không thì năm sau.
int lentYearFor(DateTime today) {
  final e = Liturgy.easter(today.year);
  return today.isAfter(e.add(const Duration(days: 49))) ? today.year + 1 : today.year;
}

/// Số hạt hy sinh bỏ vào lọ trong Mùa Chay của năm [year].
int beansInLent(int year) {
  final e = Liturgy.easter(year);
  final ash = e.subtract(const Duration(days: 46));
  var n = 0;
  AppState.i.progress.lentBeans.forEach((k, v) {
    try {
      final d = parseYmd(k);
      if (!d.isBefore(ash) && d.isBefore(e)) n += v;
    } catch (_) {}
  });
  return n;
}

/// Lời xưng hô theo hồ sơ: "con" / "bạn".
String you([AgeGroup? g]) => (g ?? AppState.i.group).you;
