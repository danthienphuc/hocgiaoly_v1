import 'package:flutter/material.dart';

import 'content.dart';
import 'models.dart';

/// Lịch phụng vụ tính hoàn toàn trên máy (#12) — không phụ thuộc API nào.
/// Theo lịch Rôma, với các lễ được dời về Chúa Nhật tại Việt Nam
/// (Hiển Linh, Thăng Thiên, Mình Máu Thánh Chúa). Cần GLV đối chiếu lịch HĐGMVN hằng năm.
enum Season { advent, christmas, ordinary, lent, triduum, easter }

enum LitColor { white, red, green, purple, rose }

extension SeasonX on Season {
  String get label => switch (this) {
        Season.advent => 'Mùa Vọng',
        Season.christmas => 'Mùa Giáng Sinh',
        Season.ordinary => 'Mùa Thường Niên',
        Season.lent => 'Mùa Chay',
        Season.triduum => 'Tam Nhật Vượt Qua',
        Season.easter => 'Mùa Phục Sinh',
      };
  String get emoji => switch (this) {
        Season.advent => '🕯️',
        Season.christmas => '⭐',
        Season.ordinary => '🌿',
        Season.lent => '🌵',
        Season.triduum => '✝️',
        Season.easter => '🌅',
      };
}

extension LitColorX on LitColor {
  String get label => switch (this) {
        LitColor.white => 'Trắng',
        LitColor.red => 'Đỏ',
        LitColor.green => 'Xanh',
        LitColor.purple => 'Tím',
        LitColor.rose => 'Hồng',
      };

  /// Màu giao diện theo màu áo lễ (#97).
  Color get color => switch (this) {
        LitColor.white => const Color(0xFFE9B949),
        LitColor.red => const Color(0xFFD64545),
        LitColor.green => const Color(0xFF3BA776),
        LitColor.purple => const Color(0xFF7B5EA7),
        LitColor.rose => const Color(0xFFE57FA8),
      };

  static LitColor parse(String s) => switch (s) {
        'red' => LitColor.red,
        'green' => LitColor.green,
        'purple' => LitColor.purple,
        'rose' => LitColor.rose,
        _ => LitColor.white,
      };
}

class LiturgicalDay {
  final DateTime date;
  final Season season;
  final LitColor color;

  /// Tuần trong mùa (Thường Niên: 1..34; Vọng: 1..4; Chay: 1..5; Phục Sinh: 1..7).
  final int week;

  /// Năm Chúa Nhật A/B/C.
  final String sundayCycle;

  /// Năm ngày thường I/II.
  final String weekdayCycle;
  final String title;
  final Feast? feast;

  /// Dịp đặc biệt của người Việt (Tết…).
  final String? special;
  final MonthDevotion? month;

  const LiturgicalDay({
    required this.date,
    required this.season,
    required this.color,
    required this.week,
    required this.sundayCycle,
    required this.weekdayCycle,
    required this.title,
    this.feast,
    this.special,
    this.month,
  });

  bool get isSunday => date.weekday == DateTime.sunday;

  /// Tên hiển thị đẹp nhất của ngày.
  String get headline => feast?.name ?? special ?? title;
}

const _weekdayNames = ['', 'Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chúa Nhật'];

String weekdayName(DateTime d) => _weekdayNames[d.weekday];

String roman(int n) {
  const vals = [10, 9, 5, 4, 1];
  const syms = ['X', 'IX', 'V', 'IV', 'I'];
  var out = '';
  var x = n;
  for (var i = 0; i < vals.length; i++) {
    while (x >= vals[i]) {
      out += syms[i];
      x -= vals[i];
    }
  }
  return out;
}

/// Tết Nguyên Đán (dương lịch). Bảng tra — cập nhật khi cần.
const Map<int, String> tetDates = {
  2024: '2024-02-10',
  2025: '2025-01-29',
  2026: '2026-02-17',
  2027: '2027-02-06',
  2028: '2028-01-26',
  2029: '2029-02-13',
  2030: '2030-02-03',
  2031: '2031-01-23',
  2032: '2032-02-11',
  2033: '2033-01-31',
  2034: '2034-02-19',
  2035: '2035-02-08',
};

/// Lễ cố định quan trọng (dự phòng khi seasons.json chưa có).
const List<Feast> builtinFeasts = [
  Feast('01-01', 'Thánh Maria, Mẹ Thiên Chúa', 'solemnity', 'white'),
  Feast('02-02', 'Dâng Chúa Giê-su trong Đền Thánh', 'feast', 'white'),
  Feast('03-19', 'Thánh Giu-se, Bạn Trăm Năm Đức Maria', 'solemnity', 'white'),
  Feast('03-25', 'Truyền Tin', 'solemnity', 'white'),
  Feast('06-29', 'Thánh Phê-rô và Thánh Phao-lô, Tông đồ', 'solemnity', 'red'),
  Feast('07-26', 'Chân phước Anrê Phú Yên, tử đạo', 'memorial', 'red'),
  Feast('08-06', 'Chúa Hiển Dung', 'feast', 'white'),
  Feast('08-15', 'Đức Mẹ Hồn Xác Lên Trời', 'solemnity', 'white'),
  Feast('09-08', 'Sinh nhật Đức Trinh Nữ Maria', 'feast', 'white'),
  Feast('09-14', 'Suy tôn Thánh Giá', 'feast', 'red'),
  Feast('10-02', 'Các Thiên Thần Hộ Thủ', 'memorial', 'white'),
  Feast('10-07', 'Đức Mẹ Mân Côi', 'memorial', 'white'),
  Feast('11-01', 'Các Thánh Nam Nữ', 'solemnity', 'white'),
  Feast('11-02', 'Cầu cho các tín hữu đã qua đời', 'solemnity', 'purple'),
  Feast('11-24', 'Các Thánh Tử Đạo Việt Nam', 'solemnity', 'red'),
  Feast('12-08', 'Đức Maria Vô Nhiễm Nguyên Tội', 'solemnity', 'white'),
  Feast('12-25', 'Chúa Giáng Sinh', 'solemnity', 'white'),
];

const List<MonthDevotion> builtinMonths = [
  MonthDevotion(3, 'Tháng kính Thánh Giu-se', '🪚', 'Mỗi ngày cầu xin Thánh Giu-se gìn giữ gia đình.'),
  MonthDevotion(5, 'Tháng Hoa kính Đức Mẹ', '🌸', 'Dâng hoa thiêng lên Đức Mẹ mỗi ngày.'),
  MonthDevotion(6, 'Tháng kính Thánh Tâm Chúa Giê-su', '❤️', 'Dâng trái tim mình cho Chúa Giê-su.'),
  MonthDevotion(10, 'Tháng Mân Côi', '📿', 'Mỗi ngày lần một chục kinh Mân Côi.'),
  MonthDevotion(11, 'Tháng cầu cho các linh hồn', '🕯️', 'Cầu nguyện cho ông bà tổ tiên đã qua đời.'),
];

/// Lễ kính Chúa có thể thay Chúa Nhật Thường Niên (Dâng Chúa vào Đền Thánh, Hiển Dung, Suy tôn Thánh Giá,
/// Cung hiến Đền thờ Latêranô).
const _feastsOfTheLord = {'02-02', '08-06', '09-14', '11-09'};

class Liturgy {
  /// Ngày Phục Sinh (thuật toán Gregorian vô danh / Meeus).
  static DateTime easter(int y) {
    final a = y % 19, b = y ~/ 100, c = y % 100, d = b ~/ 4, e = b % 4;
    final f = (b + 8) ~/ 25, g = (b - f + 1) ~/ 3, h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31, day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime(y, month, day);
  }

  /// Chúa Nhật I Mùa Vọng của năm dương lịch [y] (Chúa Nhật thứ tư trước lễ Giáng Sinh).
  static DateTime advent1(int y) {
    final christmas = DateTime(y, 12, 25);
    final sundayBefore = christmas.subtract(Duration(days: christmas.weekday % 7 == 0 ? 7 : christmas.weekday % 7));
    return sundayBefore.subtract(const Duration(days: 21));
  }

  /// Lễ Hiển Linh tại Việt Nam: Chúa Nhật từ 2 đến 8 tháng 1.
  static DateTime epiphany(int y) {
    for (var d = 2; d <= 8; d++) {
      final x = DateTime(y, 1, d);
      if (x.weekday == DateTime.sunday) return x;
    }
    return DateTime(y, 1, 6);
  }

  /// Lễ Chúa Giê-su chịu phép Rửa (kết thúc Mùa Giáng Sinh).
  static DateTime baptism(int y) {
    final e = epiphany(y);
    return e.day >= 7 ? e.add(const Duration(days: 1)) : e.add(const Duration(days: 7));
  }

  static DateTime? tet(int y) {
    final s = tetDates[y];
    return s == null ? null : parseYmd(s);
  }

  /// Năm phụng vụ (năm dương lịch mà phần lớn năm phụng vụ rơi vào).
  static int liturgicalYear(DateTime d) => !d.isBefore(advent1(d.year)) ? d.year + 1 : d.year;

  static String sundayCycle(DateTime d) => const ['C', 'A', 'B'][liturgicalYear(d) % 3];
  static String weekdayCycle(DateTime d) => liturgicalYear(d).isOdd ? 'I' : 'II';

  static Feast? _movableFeast(DateTime d) {
    final y = d.year;
    final e = easter(y);
    int off(DateTime x) => dateOnly(d).difference(x).inDays;
    final fromEaster = off(e);
    final named = <int, Feast>{
      -46: const Feast('', 'Thứ Tư Lễ Tro', 'solemnity', 'purple'),
      -7: const Feast('', 'Chúa Nhật Lễ Lá', 'solemnity', 'red'),
      -3: const Feast('', 'Thứ Năm Tuần Thánh', 'solemnity', 'white'),
      -2: const Feast('', 'Thứ Sáu Tuần Thánh', 'solemnity', 'red'),
      -1: const Feast('', 'Thứ Bảy Tuần Thánh', 'solemnity', 'white'),
      0: const Feast('', 'Đại Lễ Phục Sinh', 'solemnity', 'white'),
      7: const Feast('', 'Chúa Nhật Lòng Thương Xót', 'solemnity', 'white'),
      42: const Feast('', 'Chúa Giê-su Lên Trời', 'solemnity', 'white'),
      49: const Feast('', 'Chúa Thánh Thần Hiện Xuống', 'solemnity', 'red'),
      56: const Feast('', 'Chúa Ba Ngôi', 'solemnity', 'white'),
      63: const Feast('', 'Mình Máu Thánh Chúa Ki-tô', 'solemnity', 'white'),
      68: const Feast('', 'Thánh Tâm Chúa Giê-su', 'solemnity', 'white'),
    };
    if (named.containsKey(fromEaster)) return named[fromEaster];
    if (off(advent1(y)) == -7) return const Feast('', 'Chúa Giê-su Ki-tô Vua Vũ Trụ', 'solemnity', 'white');
    if (dateOnly(d) == epiphany(y)) return const Feast('', 'Chúa Hiển Linh', 'solemnity', 'white');
    if (dateOnly(d) == baptism(y)) return const Feast('', 'Chúa Giê-su chịu Phép Rửa', 'feast', 'white');
    // Lễ Thánh Gia: Chúa Nhật trong tuần bát nhật Giáng Sinh, hoặc 30/12 nếu không có.
    final christmas = DateTime(y, 12, 25);
    var holyFamily = DateTime(y, 12, 30);
    for (var k = 26; k <= 31; k++) {
      if (DateTime(y, 12, k).weekday == DateTime.sunday) holyFamily = DateTime(y, 12, k);
    }
    if (christmas.weekday == DateTime.sunday) holyFamily = DateTime(y, 12, 30);
    if (dateOnly(d) == holyFamily) return const Feast('', 'Thánh Gia Thất', 'feast', 'white');
    return null;
  }

  static String? _tetSpecial(DateTime d) {
    final t = tet(d.year);
    if (t == null) return null;
    final diff = dateOnly(d).difference(t).inDays;
    return switch (diff) {
      -1 => 'Giao thừa — Tạ ơn năm cũ',
      0 => 'Mùng Một Tết — Cầu bình an năm mới',
      1 => 'Mùng Hai Tết — Kính nhớ ông bà tổ tiên',
      2 => 'Mùng Ba Tết — Thánh hoá công ăn việc làm',
      _ => null,
    };
  }

  static bool isTetPeriod(DateTime d) {
    final t = tet(d.year);
    if (t == null) return false;
    final diff = dateOnly(d).difference(t).inDays;
    return diff >= -1 && diff <= 6;
  }

  static LiturgicalDay of(DateTime date) {
    final d = dateOnly(date);
    final y = d.year;
    final e = easter(y);
    final ash = e.subtract(const Duration(days: 46));
    final pentecost = e.add(const Duration(days: 49));
    final adv = advent1(y);
    final christmas = DateTime(y, 12, 25);
    final bapt = baptism(y);
    final isSunday = d.weekday == DateTime.sunday;
    final sundayOnOrBefore = d.subtract(Duration(days: d.weekday % 7));

    late Season season;
    late int week;
    LitColor color = LitColor.green;
    String title;

    if (!d.isBefore(adv) && d.isBefore(christmas)) {
      season = Season.advent;
      week = d.difference(adv).inDays ~/ 7 + 1;
      color = (isSunday && week == 3) ? LitColor.rose : LitColor.purple;
      title = isSunday ? 'Chúa Nhật ${roman(week)} Mùa Vọng' : '${weekdayName(d)} tuần ${roman(week)} Mùa Vọng';
    } else if (!d.isBefore(christmas) || !d.isAfter(bapt)) {
      season = Season.christmas;
      week = 0;
      color = LitColor.white;
      title = isSunday ? 'Chúa Nhật Mùa Giáng Sinh' : '${weekdayName(d)} Mùa Giáng Sinh';
    } else if (!d.isBefore(ash) && d.isBefore(e.subtract(const Duration(days: 3)))) {
      season = Season.lent;
      final firstSunday = ash.add(const Duration(days: 4));
      week = d.isBefore(firstSunday) ? 0 : d.difference(firstSunday).inDays ~/ 7 + 1;
      color = (isSunday && week == 4) ? LitColor.rose : LitColor.purple;
      if (week == 6) {
        title = isSunday ? 'Chúa Nhật Lễ Lá' : '${weekdayName(d)} Tuần Thánh';
      } else if (week == 0) {
        title = '${weekdayName(d)} sau Lễ Tro';
      } else {
        title = isSunday ? 'Chúa Nhật ${roman(week)} Mùa Chay' : '${weekdayName(d)} tuần ${roman(week)} Mùa Chay';
      }
    } else if (!d.isBefore(e.subtract(const Duration(days: 3))) && d.isBefore(e)) {
      season = Season.triduum;
      week = 0;
      color = d == e.subtract(const Duration(days: 2)) ? LitColor.red : LitColor.white;
      title = '${weekdayName(d)} Tuần Thánh';
    } else if (!d.isBefore(e) && !d.isAfter(pentecost)) {
      season = Season.easter;
      week = d.difference(e).inDays ~/ 7 + 1;
      color = d == pentecost ? LitColor.red : LitColor.white;
      title = isSunday ? 'Chúa Nhật ${roman(week)} Phục Sinh' : '${weekdayName(d)} tuần ${roman(week)} Phục Sinh';
    } else {
      season = Season.ordinary;
      if (d.isBefore(ash)) {
        final start = bapt.weekday == DateTime.sunday ? bapt : bapt.subtract(const Duration(days: 1));
        week = sundayOnOrBefore.difference(start).inDays ~/ 7 + 1;
      } else {
        week = 34 - adv.difference(sundayOnOrBefore).inDays ~/ 7 + 1;
      }
      week = week.clamp(1, 34);
      title = isSunday ? 'Chúa Nhật ${roman(week)} Thường Niên' : '${weekdayName(d)} tuần ${roman(week)} Thường Niên';
    }

    Feast? feast = _movableFeast(d);
    if (feast == null) {
      final key = mmdd(d);
      final all = [...Content.i.seasons.feasts, ...builtinFeasts];
      for (final f in all) {
        if (f.date == key) {
          // Chúa Nhật trổi vượt: chỉ nhường cho lễ trọng; riêng Mùa Thường Niên/Giáng Sinh còn nhường cho lễ kính Chúa.
          final strongSeason = season == Season.advent || season == Season.lent || season == Season.triduum;
          final yields = f.rank == 'solemnity' || (!strongSeason && _feastsOfTheLord.contains(f.date));
          if (isSunday && !yields) break;
          feast = f;
          break;
        }
      }
    }
    if (feast != null) {
      final strong = season == Season.advent || season == Season.lent || season == Season.triduum;
      if (!strong || feast.rank == 'solemnity') color = LitColorX.parse(feast.color);
    }

    MonthDevotion? month;
    final months = Content.i.seasons.months.isEmpty ? builtinMonths : Content.i.seasons.months;
    for (final m in months) {
      if (m.month == d.month) month = m;
    }

    return LiturgicalDay(
      date: d,
      season: season,
      color: color,
      week: week,
      sundayCycle: sundayCycle(d),
      weekdayCycle: weekdayCycle(d),
      title: title,
      feast: feast,
      special: _tetSpecial(d),
      month: month,
    );
  }
}
