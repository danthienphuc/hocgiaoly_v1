// Lời nhắc thánh thiện bằng thông báo cục bộ (#85–#90) — xem idea/05-loi-nhac-thanh-thien.md.
//
// - Mọi thứ tính trên máy, không server, không mạng (0 đồng).
// - `planReminders` là hàm thuần: nhận danh sách hồ sơ + thời điểm hiện tại, trả về lịch nhắc
//   7 ngày tới. Unit test được mà không cần plugin.
// - `ReminderService` chỉ lo phần plugin (Android/iOS). Web, Linux, test: không làm gì (an toàn).
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'age_group.dart';
import 'app_state.dart';
import 'content.dart';
import 'profile.dart';

// ───────────────────────────── Mô hình lịch nhắc ─────────────────────────────

/// Loại lời nhắc. Thứ tự ưu tiên (số nhỏ = quan trọng hơn) theo idea/05 §4.3.
enum ReminderKind { sacramentDay, countdown, baptism, patron, birthday, sundayPrep, habit, mercy, angelus, test }

extension ReminderKindX on ReminderKind {
  int get priority => switch (this) {
        ReminderKind.sacramentDay => 1,
        ReminderKind.countdown => 2,
        ReminderKind.baptism => 3,
        ReminderKind.patron => 3,
        ReminderKind.birthday => 3,
        ReminderKind.sundayPrep => 4,
        ReminderKind.habit => 6,
        ReminderKind.mercy => 7,
        ReminderKind.angelus => 8,
        ReminderKind.test => 0,
      };

  /// Lời nhắc linh hoạt được dời (≤ 2 tiếng) khi rơi vào giờ yên lặng/giờ học.
  /// Chuông theo giờ cố định (Truyền Tin, 15h) thì bỏ, không dời.
  bool get flexible => this != ReminderKind.angelus && this != ReminderKind.mercy;

  /// Dịp đặc biệt: thay nội dung khe nhắc thường ngày (không thêm thông báo nếu có khe).
  bool get isOccasion => priority <= 4 && this != ReminderKind.test;

  String get emoji => switch (this) {
        ReminderKind.sacramentDay => '🕊️',
        ReminderKind.countdown => '⏳',
        ReminderKind.baptism => '💧',
        ReminderKind.patron => '😇',
        ReminderKind.birthday => '🎂',
        ReminderKind.sundayPrep => '⛪',
        ReminderKind.habit => '🙏',
        ReminderKind.mercy => '❤️',
        ReminderKind.angelus => '🔔',
        ReminderKind.test => '🔔',
      };

  String get label => switch (this) {
        ReminderKind.sacramentDay => 'Ngày lãnh bí tích',
        ReminderKind.countdown => 'Đếm ngược bí tích',
        ReminderKind.baptism => 'Kỷ niệm Rửa Tội',
        ReminderKind.patron => 'Lễ thánh bổn mạng',
        ReminderKind.birthday => 'Sinh nhật',
        ReminderKind.sundayPrep => 'Chuẩn bị lễ Chúa Nhật',
        ReminderKind.habit => 'Phút Gặp Chúa',
        ReminderKind.mercy => 'Giờ Lòng Thương Xót',
        ReminderKind.angelus => 'Kinh Truyền Tin',
        ReminderKind.test => 'Lời nhắc thử',
      };
}

/// Một thông báo sẽ được hẹn giờ.
class PlannedReminder {
  /// Mã thông báo (duy nhất trong một lần lập lịch).
  final int id;

  /// Giờ địa phương trên máy.
  final DateTime when;
  final ReminderKind kind;
  final String title;
  final String body;

  /// Các hồ sơ được nhắc (≥ 2 khi gộp nhiều con cùng giờ).
  final List<String> profileIds;

  /// 🔥: kênh im lặng, ẩn nội dung trên màn hình khoá.
  final bool quiet;

  const PlannedReminder({
    required this.id,
    required this.when,
    required this.kind,
    required this.title,
    required this.body,
    required this.profileIds,
    this.quiet = false,
  });

  String get payload => 'reminder:${profileIds.join(',')}';

  @override
  String toString() => 'PlannedReminder(${ymd(when)} ${hhmm(when.hour, when.minute)} ${kind.name} $profileIds "$title")';
}

String hhmm(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

// ───────────────────────────── Giờ yên lặng, giờ học ─────────────────────────────

/// Giờ học ở trường (Thứ 2–6, 7:00–16:00).
const int schoolStartMinute = 7 * 60;
const int schoolEndMinute = 16 * 60;

/// Dời tối đa 2 tiếng; quá thì bỏ (idea/05 §4.1).
const int maxShiftMinutes = 120;

int _minuteOfDay(DateTime t) => t.hour * 60 + t.minute;

/// Có nằm trong giờ yên lặng ban đêm không (mặc định 21:00 → 06:00, 06:00 được phép).
bool isQuietTime(ReminderSettings s, DateTime t) {
  final qs = s.quietStartHour * 60;
  final qe = s.quietEndHour * 60;
  if (qs == qe) return false;
  final m = _minuteOfDay(t);
  return qs > qe ? (m >= qs || m < qe) : (m >= qs && m < qe);
}

/// Có nằm trong giờ học (T2–T6, 7:00–16:00) khi đã bật "tránh giờ học" không.
bool isSchoolTime(ReminderSettings s, DateTime t) {
  if (!s.avoidSchoolHours) return false;
  if (t.weekday > DateTime.friday) return false;
  final m = _minuteOfDay(t);
  return m >= schoolStartMinute && m < schoolEndMinute;
}

bool isAllowedTime(ReminderSettings s, DateTime t) => !isQuietTime(s, t) && !isSchoolTime(s, t);

/// Trả về giờ gửi thật sự: giữ nguyên nếu được phép; lời nhắc linh hoạt thì dời tới giờ được phép
/// gần nhất trong cùng ngày (≤ 2 tiếng); không dời được hoặc là chuông cố định thì trả về null (bỏ).
DateTime? adjustReminderTime(ReminderSettings s, DateTime t, {required bool flexible}) {
  if (isAllowedTime(s, t)) return t;
  if (!flexible) return null;
  final day = DateTime(t.year, t.month, t.day);
  final m = _minuteOfDay(t);
  for (var d = 5; d <= maxShiftMinutes; d += 5) {
    for (final cand in [m - d, m + d]) {
      if (cand < 0 || cand >= 24 * 60) continue;
      final ct = day.add(Duration(minutes: cand));
      if (isAllowedTime(s, ct)) return ct;
    }
  }
  return null;
}

// ───────────────────────────── Câu nhắc ─────────────────────────────

/// Bộ câu mặc định khi assets/content/daily.json chưa có câu nhắc.
/// ✍️ Bản nháp — cần GLV / cha xứ duyệt. Câu trung tính về giờ (dùng được cả sáng lẫn tối).
const Map<AgeGroup, List<String>> defaultReminderMessages = {
  AgeGroup.chienCon: [
    'Bố mẹ cùng {name} làm dấu thánh giá và thưa chuyện với Chúa nhé. Chỉ 2–3 phút thôi.',
    '{name} đang chờ bố mẹ cùng cầu nguyện đó. Cả nhà mình gặp Chúa một chút nhé.',
    'Mời bố mẹ hỏi {name}: hôm nay con muốn cảm ơn Chúa vì điều gì?',
    'Cùng {name} chọn một việc lành nhỏ và dâng lên Chúa nhé.',
    'Một lời kinh ngắn bên nhau là món quà đẹp cho {name}. Mình bắt đầu nhé.',
    'Bố mẹ cùng {name} ôn 3 thẻ kinh và thưa chuyện với Chúa nhé.',
    'Cây nho của {name} đang chờ được tưới bằng một lời cầu nguyện.',
    'Bố mẹ vẽ dấu thánh giá trên trán {name} và chúc lành cho con nhé.',
  ],
  AgeGroup.chungNhan: [
    'Phút Gặp Chúa đã sẵn sàng: vài phút và một nhiệm vụ nhỏ cho con.',
    'Câu Lời Chúa tuần này đang chờ con. Mở ra xem nhé!',
    'Con thử kể với Chúa một điều vui hôm nay nhé.',
    'Cảm ơn · Xin lỗi · Xin giúp: con muốn thưa với Chúa điều nào trước?',
    'Vườn nho của con đang chờ được tưới bằng một lời cầu nguyện.',
    'Một việc lành nhỏ hôm nay, con chọn việc gì?',
    'Chúa luôn lắng nghe con. Mình dành vài phút bên Chúa nhé.',
    'Ôn 3 thẻ kinh thôi, con sẽ nhớ lâu hơn đó!',
  ],
  AgeGroup.monDe: [
    'Khi bạn sẵn sàng, vài phút lặng yên với Chúa đang chờ bạn.',
    'Một câu Lời Chúa cho hôm nay, nếu bạn muốn đọc.',
    'Hôm nay có điều gì bạn muốn cảm ơn Chúa không?',
    'Dừng lại một chút. Chúa ở đây, không vội vàng.',
    'Nếu hôm nay mệt, chỉ cần thầm thưa: “Lạy Chúa, con đây.”',
    'Nhìn lại một ngày cùng Chúa: điều gì đã làm bạn bình an?',
    'Vài phút cho Chúa, vài phút cho chính bạn.',
    'Bạn không cần làm gì to tát. Chỉ cần có mặt với Chúa.',
  ],
};

List<String> _poolFor(AgeGroup g, Map<AgeGroup, List<String>> messages) {
  final fromContent = (messages[g] ?? const <String>[]).where((m) => m.trim().isNotEmpty).toList();
  return fromContent.isNotEmpty ? fromContent : defaultReminderMessages[g]!;
}

String _childName(ChildProfile p) {
  final n = p.name.trim();
  return n.isEmpty ? (p.ageGroup == AgeGroup.monDe ? 'bạn' : 'con') : n;
}

/// Điền biến trong câu nhắc: {name}/{ten} tên con, {saint}/{ten_thanh} tên thánh, {bo_me}, {you}.
String fillReminderText(String text, ChildProfile p) {
  final name = _childName(p);
  final saint = p.saintName.trim().isEmpty ? name : p.saintName.trim();
  return text
      .replaceAll('{name}', name)
      .replaceAll('{ten}', name)
      .replaceAll('{saint}', saint)
      .replaceAll('{ten_thanh}', saint)
      .replaceAll('{bo_me}', 'bố mẹ')
      .replaceAll('{You}', p.ageGroup.youCap)
      .replaceAll('{you}', p.ageGroup.you);
}

/// Tiêu đề lời nhắc thói quen (#85). 🐑 viết cho phụ huynh: "Đến giờ cả nhà cùng bé Na đọc kinh tối".
String habitTitle(ChildProfile p, DateTime when) {
  final name = _childName(p);
  final m = _minuteOfDay(when);
  switch (p.ageGroup) {
    case AgeGroup.chienCon:
      final what = m < 12 * 60
          ? 'dâng ngày mới cho Chúa'
          : m < 17 * 60
              ? 'cầu nguyện'
              : 'đọc kinh tối';
      return 'Đến giờ cả nhà cùng bé $name $what';
    case AgeGroup.chungNhan:
      return '$name ơi, đến giờ Phút Gặp Chúa';
    case AgeGroup.monDe:
      return m < 12 * 60 ? 'Một ngày mới với Chúa' : 'Phút Gặp Chúa';
  }
}

String _bellBody(ChildProfile p, ReminderKind k) {
  final name = _childName(p);
  if (k == ReminderKind.angelus) {
    return switch (p.ageGroup) {
      AgeGroup.chienCon => 'Cả nhà cùng bé $name dừng lại một phút, nhớ lúc Đức Mẹ thưa “xin vâng”.',
      AgeGroup.chungNhan => 'Con dừng lại một phút đọc Kinh Truyền Tin cùng Đức Mẹ nhé.',
      AgeGroup.monDe => 'Nếu bạn muốn, dừng lại một phút với Kinh Truyền Tin.',
    };
  }
  return switch (p.ageGroup) {
    AgeGroup.chienCon => 'Ba giờ chiều. Cả nhà cùng bé $name dừng một phút, nhớ Chúa Giêsu yêu thương chúng ta.',
    AgeGroup.chungNhan => 'Ba giờ chiều, giờ Lòng Chúa Thương Xót. Con dừng lại một phút, cảm ơn Chúa Giêsu đã yêu thương con.',
    AgeGroup.monDe => 'Giờ Lòng Chúa Thương Xót. Một phút lặng yên với Chúa, khi bạn sẵn sàng.',
  };
}

/// Ngày tháng (bỏ năm) từ chuỗi "YYYY-MM-DD" hoặc "MM-DD". Trả về (tháng, ngày, năm?).
(int, int, int?)? _parseMonthDay(String? s) {
  if (s == null || s.trim().isEmpty) return null;
  final parts = s.trim().split('-').map(int.tryParse).toList();
  if (parts.any((e) => e == null)) return null;
  if (parts.length == 3) return (parts[1]!, parts[2]!, parts[0]!);
  if (parts.length == 2) return (parts[0]!, parts[1]!, null);
  return null;
}

bool _sameMonthDay((int, int, int?)? md, DateTime d) => md != null && md.$1 == d.month && md.$2 == d.day;

class _Slot {
  DateTime when;
  ReminderKind kind;
  String title;
  String body;
  final bool isHabit;
  final String? habitLabel;
  _Slot(this.when, this.kind, {this.title = '', this.body = '', this.isHabit = false, this.habitLabel});
}

class _Occasion {
  final ReminderKind kind;
  final bool morning;
  final int defaultMinute;
  final String title;
  final String body;
  const _Occasion(this.kind, this.morning, this.defaultMinute, this.title, this.body);
}

List<_Occasion> _occasionsFor(ChildProfile p, DateTime day, String? Function(String id)? saintName) {
  final s = p.reminders;
  final g = p.ageGroup;
  final name = _childName(p);
  final out = <_Occasion>[];

  if (s.specialDays) {
    // Ngày lãnh bí tích & đếm ngược (#44, #89).
    final sac = p.sacramentDate;
    if (sac != null && sac.isNotEmpty) {
      DateTime? sd;
      try {
        sd = parseYmd(sac);
      } catch (_) {
        sd = null;
      }
      if (sd != null) {
        final left = dateOnly(sd).difference(day).inDays;
        final goal = g.sacramentGoal;
        if (left == 0) {
          out.add(_Occasion(
            ReminderKind.sacramentDay,
            true,
            6 * 60 + 30,
            'Hôm nay là ngày trọng đại',
            switch (g) {
              AgeGroup.chienCon => 'Hôm nay là ngày $goal của bé $name. Cả nhà cùng tạ ơn Chúa!',
              AgeGroup.chungNhan => 'Hôm nay là ngày $goal của con. Chúa ở với con!',
              AgeGroup.monDe => 'Hôm nay là ngày $goal của bạn. Chúa ở cùng bạn.',
            },
          ));
        } else if (left == 30 || left == 7 || left == 1) {
          out.add(_Occasion(
            ReminderKind.countdown,
            false,
            19 * 60 + 30,
            left == 1 ? 'Ngày mai là ngày trọng đại' : 'Còn $left ngày',
            switch (g) {
              AgeGroup.chienCon => left == 1
                  ? 'Ngày mai là ngày $goal của bé $name. Tối nay cả nhà cùng cầu nguyện cho con nhé.'
                  : 'Còn $left ngày nữa là ngày $goal của bé $name. Mỗi tối cả nhà cùng con dọn lòng một chút nhé.',
              AgeGroup.chungNhan => left == 1
                  ? 'Ngày mai là ngày $goal của con. Tối nay con dọn lòng thật đẹp đón Chúa nhé!'
                  : 'Còn $left ngày nữa là ngày $goal của con. Mỗi ngày con dọn lòng một chút nhé!',
              AgeGroup.monDe => left == 1
                  ? 'Ngày mai là ngày $goal của bạn. Một chút lặng yên tối nay để chuẩn bị nhé.'
                  : 'Còn $left ngày nữa là ngày $goal của bạn. Chúa đang chờ bạn.',
            },
          ));
        }
      }
    }

    // Kỷ niệm ngày Rửa Tội.
    final bap = _parseMonthDay(p.baptismDate);
    if (_sameMonthDay(bap, day)) {
      final years = bap!.$3 == null ? null : day.year - bap.$3!;
      final n = years != null && years > 0 ? 'tròn $years năm ' : '';
      out.add(_Occasion(
        ReminderKind.baptism,
        true,
        6 * 60 + 30,
        g == AgeGroup.monDe ? 'Kỷ niệm ngày Rửa Tội' : 'Kỷ niệm ngày Rửa Tội của $name',
        switch (g) {
          AgeGroup.chienCon => 'Hôm nay ${n}bé $name được làm con Chúa. Cả nhà cùng cảm ơn Chúa nhé.',
          AgeGroup.chungNhan => 'Hôm nay ${n}con được Rửa Tội, trở thành con Chúa. Con cảm ơn Chúa nhé!',
          AgeGroup.monDe => 'Hôm nay ${n}bạn được Rửa Tội. Một lời tạ ơn nhỏ cho ngày bạn trở thành con Chúa.',
        },
      ));
    }

    // Lễ thánh bổn mạng.
    final patron = _parseMonthDay(p.patronFeast);
    if (_sameMonthDay(patron, day)) {
      final sn = (p.patronSaintId == null ? null : saintName?.call(p.patronSaintId!)) ?? p.saintName.trim();
      final saint = sn.isEmpty ? '' : sn.toLowerCase().startsWith('thánh') ? sn : 'thánh $sn';
      out.add(_Occasion(
        ReminderKind.patron,
        true,
        6 * 60 + 30,
        saint.isEmpty ? 'Mừng lễ thánh bổn mạng' : 'Mừng lễ $saint',
        switch (g) {
          AgeGroup.chienCon => 'Hôm nay mừng thánh bổn mạng của bé $name. Bố mẹ kể cho con nghe một chuyện về thánh nhé.',
          AgeGroup.chungNhan => saint.isEmpty
              ? 'Hôm nay mừng thánh bổn mạng của con! Con xin thánh cầu bầu cho con nhé.'
              : 'Hôm nay mừng thánh bổn mạng của con! Con xin $saint cầu bầu cho con nhé.',
          AgeGroup.monDe => saint.isEmpty
              ? 'Hôm nay mừng thánh bổn mạng của bạn. Thánh nhân đồng hành với bạn.'
              : 'Hôm nay mừng thánh bổn mạng của bạn. ${saint[0].toUpperCase()}${saint.substring(1)} đồng hành với bạn.',
        },
      ));
    }

    // Sinh nhật.
    final bd = _parseMonthDay(p.birthday);
    if (_sameMonthDay(bd, day)) {
      out.add(_Occasion(
        ReminderKind.birthday,
        false,
        19 * 60,
        'Sinh nhật $name 🎂',
        switch (g) {
          AgeGroup.chienCon => 'Cảm ơn Chúa đã ban bé $name cho gia đình. Tối nay cả nhà cùng đọc một kinh Sáng Danh tạ ơn nhé.',
          AgeGroup.chungNhan => 'Chúc mừng sinh nhật con! Con cùng cả nhà cảm ơn Chúa vì món quà sự sống nhé.',
          AgeGroup.monDe => 'Chúc mừng sinh nhật bạn! Một lời cảm ơn Chúa cho năm vừa qua nhé.',
        },
      ));
    }
  }

  // Chuẩn bị lễ Chúa Nhật (#88): tối thứ Bảy.
  if (s.sundayPrep && day.weekday == DateTime.saturday) {
    out.add(_Occasion(
      ReminderKind.sundayPrep,
      false,
      19 * 60,
      'Mai là Chúa Nhật',
      switch (g) {
        AgeGroup.chienCon => 'Tối nay bố mẹ cùng bé $name xem trước Tin Mừng ngày mai nhé. Mai con sẽ dễ nghe hơn trong Thánh lễ.',
        AgeGroup.chungNhan => 'Mai là Chúa Nhật! Con đọc trước Tin Mừng ngày mai để vào lễ hiểu hơn nhé.',
        AgeGroup.monDe => 'Mai là Chúa Nhật. Nếu có vài phút, bạn đọc trước Tin Mừng ngày mai nhé.',
      },
    ));
  }

  out.sort((a, b) => a.kind.priority.compareTo(b.kind.priority));
  return out;
}

/// Lập lịch nhắc cho [days] ngày kể từ hôm nay (theo [now]) cho MỌI hồ sơ — hàm thuần, không gọi plugin.
///
/// Quy tắc (idea/05 §4):
/// 1. Khe chính là các lời nhắc gắn thói quen (#85); chuông Truyền Tin 6–12–18h, 15h (#86) nếu bật.
/// 2. Dịp đặc biệt (#88, #89) thay nội dung khe thói quen cùng buổi; không có khe thì thêm một lời nhắc.
/// 3. Giờ yên lặng & giờ học: lời nhắc linh hoạt dời ≤ 2 tiếng, chuông cố định thì bỏ.
/// 4. Tối đa `maxPerDay` lời nhắc/ngày/hồ sơ, ưu tiên dịp đặc biệt → thói quen → chuông.
/// 5. Mỗi thông báo một câu khác nhau, xoay vòng từ [messages] (daily.json), thay {name} bằng tên con.
/// 6. Nhiều hồ sơ 🐑/🕊️ cùng giờ được gộp thành một thông báo.
/// 7. [alreadyDone]: bỏ khe hôm nay nếu con đã cầu nguyện buổi đó (không nhắc việc đã làm).
List<PlannedReminder> planReminders({
  required List<ChildProfile> profiles,
  required DateTime now,
  int days = 7,
  Map<AgeGroup, List<String>> messages = const {},
  bool Function(ChildProfile profile, DateTime slot)? alreadyDone,
  String? Function(String saintId)? saintName,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final items = <(ChildProfile, _Slot)>[];

  for (var pi = 0; pi < profiles.length; pi++) {
    final p = profiles[pi];
    final s = p.reminders;
    if (!s.enabled || s.maxPerDay <= 0) continue;
    final pool = _poolFor(p.ageGroup, messages);
    var cursor = (today.difference(DateTime(2020)).inDays * 3 + pi * 5) % pool.length;

    for (var k = 0; k < days; k++) {
      final day = DateTime(today.year, today.month, today.day + k);
      final slots = <_Slot>[];

      // 1. Khe thói quen.
      final habits = s.habits.where((h) => h.enabled).toList()
        ..sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
      for (final h in habits) {
        final at = DateTime(day.year, day.month, day.day, h.hour.clamp(0, 23), h.minute.clamp(0, 59));
        slots.add(_Slot(at, ReminderKind.habit, isHabit: true, habitLabel: h.label.trim()));
      }

      // 2. Dịp đặc biệt thay nội dung khe cùng buổi (sáng < 12h ≤ chiều/tối).
      for (final o in _occasionsFor(p, day, saintName)) {
        _Slot? host;
        for (final sl in slots) {
          if (sl.kind == ReminderKind.habit && (_minuteOfDay(sl.when) < 12 * 60) == o.morning) {
            host = sl;
            break;
          }
        }
        if (host != null) {
          host
            ..kind = o.kind
            ..title = o.title
            ..body = o.body;
        } else {
          slots.add(_Slot(day.add(Duration(minutes: o.defaultMinute)), o.kind, title: o.title, body: o.body));
        }
      }

      // 3. Chuông cầu nguyện (giờ cố định).
      if (s.mercyHour) {
        slots.add(_Slot(DateTime(day.year, day.month, day.day, 15), ReminderKind.mercy,
            title: 'Giờ Lòng Chúa Thương Xót', body: _bellBody(p, ReminderKind.mercy)));
      }
      if (s.angelus) {
        for (final h in const [6, 12, 18]) {
          slots.add(_Slot(DateTime(day.year, day.month, day.day, h), ReminderKind.angelus,
              title: 'Chuông Kinh Truyền Tin', body: _bellBody(p, ReminderKind.angelus)));
        }
      }

      // 4. Giờ yên lặng, giờ học.
      final allowed = <_Slot>[];
      for (final sl in slots) {
        final t = adjustReminderTime(s, sl.when, flexible: sl.kind.flexible);
        if (t == null) continue;
        sl.when = t;
        allowed.add(sl);
      }

      // 5. Ngân sách N lời nhắc/ngày (tính cả khe đã qua hôm nay để không "bù" thêm).
      allowed.sort((a, b) {
        final c = a.kind.priority.compareTo(b.kind.priority);
        return c != 0 ? c : a.when.compareTo(b.when);
      });
      final chosen = <_Slot>[];
      for (final sl in allowed) {
        if (chosen.length >= s.maxPerDay) break;
        if (chosen.any((c) => c.when == sl.when)) continue;
        chosen.add(sl);
      }
      chosen.sort((a, b) => a.when.compareTo(b.when));

      // 6. Nội dung + bỏ khe đã qua / việc đã làm.
      for (final sl in chosen) {
        if (sl.kind == ReminderKind.habit) {
          final msg = fillReminderText(pool[cursor % pool.length], p);
          cursor++;
          sl.title = habitTitle(p, sl.when);
          final label = sl.habitLabel ?? '';
          sl.body = label.isEmpty ? msg : '$label · $msg';
        }
        if (!sl.when.isAfter(now)) continue;
        if (sl.isHabit && sl.kind == ReminderKind.habit && (alreadyDone?.call(p, sl.when) ?? false)) continue;
        items.add((p, sl));
      }
    }
  }

  // 7. Gộp nhiều hồ sơ 🐑/🕊️ cùng giờ (máy dùng chung). 🔥 giữ riêng (kênh im lặng, riêng tư).
  final merged = <PlannedReminder>[];
  final byTime = <DateTime, List<(ChildProfile, _Slot)>>{};
  for (final it in items) {
    if (it.$1.ageGroup == AgeGroup.monDe) {
      merged.add(PlannedReminder(
        id: 0,
        when: it.$2.when,
        kind: it.$2.kind,
        title: it.$2.title,
        body: it.$2.body,
        profileIds: [it.$1.id],
        quiet: true,
      ));
    } else {
      byTime.putIfAbsent(it.$2.when, () => []).add(it);
    }
  }
  for (final e in byTime.entries) {
    final list = e.value..sort((a, b) => a.$2.kind.priority.compareTo(b.$2.kind.priority));
    final best = list.first;
    final ids = <String>[];
    final names = <String>[];
    for (final it in list) {
      if (!ids.contains(it.$1.id)) {
        ids.add(it.$1.id);
        names.add(_childName(it.$1));
      }
    }
    if (ids.length == 1) {
      merged.add(PlannedReminder(
          id: 0, when: e.key, kind: best.$2.kind, title: best.$2.title, body: best.$2.body, profileIds: ids));
    } else {
      final who = names.join(', ');
      merged.add(PlannedReminder(
        id: 0,
        when: e.key,
        kind: best.$2.kind,
        title: best.$2.kind.isOccasion ? '${best.$2.title} · cả nhà' : 'Đến giờ cả nhà cầu nguyện: $who',
        body: best.$2.kind.isOccasion ? '${best.$2.body} (Cùng $who.)' : best.$2.body,
        profileIds: ids,
      ));
    }
  }

  merged.sort((a, b) {
    final c = a.when.compareTo(b.when);
    return c != 0 ? c : a.profileIds.join().compareTo(b.profileIds.join());
  });
  return [
    for (var i = 0; i < merged.length; i++)
      PlannedReminder(
        id: 1000 + i,
        when: merged[i].when,
        kind: merged[i].kind,
        title: merged[i].title,
        body: merged[i].body,
        profileIds: merged[i].profileIds,
        quiet: merged[i].quiet,
      ),
  ];
}

/// Câu nhắc mẫu để "Gửi thử" / xem trước.
PlannedReminder sampleReminder(ChildProfile p, {DateTime? at, Map<AgeGroup, List<String>> messages = const {}}) {
  final when = at ?? DateTime.now();
  final pool = _poolFor(p.ageGroup, messages);
  final msg = fillReminderText(pool[Random().nextInt(pool.length)], p);
  final habit = p.reminders.habits.isEmpty ? '' : p.reminders.habits.first.label.trim();
  return PlannedReminder(
    id: 1,
    when: when,
    kind: ReminderKind.test,
    title: habitTitle(p, when),
    body: habit.isEmpty ? msg : '$habit · $msg',
    profileIds: [p.id],
    quiet: p.ageGroup == AgeGroup.monDe,
  );
}

// ───────────────────────────── Dịch vụ thông báo (plugin) ─────────────────────────────

enum TestSendResult { sent, unsupported, denied }

class ReminderService {
  ReminderService._();
  static final ReminderService i = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initStarted = false;
  bool _ready = false;
  bool _tzReady = false;
  bool _permissionAsked = false;
  Future<void> _queue = Future.value();
  Timer? _debounce;
  String? _signature;

  static const _channel = AndroidNotificationChannel(
    'loi_nhac_thanh_thien',
    'Lời nhắc thánh thiện',
    description: 'Lời nhắc cầu nguyện nhẹ nhàng theo thói quen của từng hồ sơ (tối đa vài lần mỗi ngày).',
  );

  static const _quietChannel = AndroidNotificationChannel(
    'loi_nhac_yen_lang',
    'Lời nhắc yên lặng',
    description: 'Lời nhắc không chuông, không rung cho hồ sơ Môn Đệ.',
    importance: Importance.low,
    playSound: false,
    enableVibration: false,
  );

  static bool get _isTest {
    if (kIsWeb) return false;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  /// Thông báo chỉ chạy trên Android/iOS thật (web, Linux, test: không làm gì).
  bool get supported =>
      !kIsWeb &&
      !_isTest &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  /// Gọi một lần khi mở app.
  Future<void> init() async {
    if (_initStarted || !supported) return;
    _initStarted = true;
    try {
      _setupTimeZone();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: _onTap,
      );
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_channel);
      await android?.createNotificationChannel(_quietChannel);
      _ready = true;

      final launch = await _plugin.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if ((launch?.didNotificationLaunchApp ?? false) && response != null) _onTap(response);

      // Tự lập lại lịch khi hồ sơ/cài đặt đổi hoặc con vừa cầu nguyện xong (không nhắc việc đã làm).
      _signature = _currentSignature();
      AppState.i.addListener(_onStateChanged);
    } catch (e) {
      debugPrint('Không khởi tạo được thông báo: $e');
    }
  }

  /// Lập lại lịch nhắc 7 ngày tới cho mọi hồ sơ (gọi khi mở app / khi đổi cài đặt).
  Future<void> reschedule() {
    if (!_ready) return Future.value();
    _debounce?.cancel();
    _signature = _currentSignature();
    return _queue = _queue.then((_) => _reschedule()).catchError((Object e) {
      debugPrint('Không lập được lịch nhắc: $e');
    });
  }

  /// Lịch sẽ được gửi (dùng cho màn hình xem trước).
  List<PlannedReminder> preview({List<ChildProfile>? profiles, DateTime? now}) => planReminders(
        profiles: profiles ?? AppState.i.profiles,
        now: now ?? DateTime.now(),
        messages: Content.i.daily.reminders,
        saintName: _saintName,
      );

  /// Gửi ngay một lời nhắc thử cho hồ sơ [p].
  Future<TestSendResult> sendTest(ChildProfile p) async {
    if (!supported) return TestSendResult.unsupported;
    if (!_ready) await init();
    if (!_ready) return TestSendResult.unsupported;
    try {
      final granted = await _ensurePermission(force: true);
      if (!granted) return TestSendResult.denied;
      final r = sampleReminder(p, messages: Content.i.daily.reminders);
      await _plugin.show(
        id: r.id,
        title: r.title,
        body: r.body,
        notificationDetails: _details(r),
        payload: r.payload,
      );
      return TestSendResult.sent;
    } catch (e) {
      debugPrint('Không gửi được lời nhắc thử: $e');
      return TestSendResult.unsupported;
    }
  }

  // ───────── nội bộ ─────────

  Future<void> _reschedule() async {
    _setupTimeZone();
    await _plugin.cancelAllPendingNotifications();
    final state = AppState.i;
    final today = dateOnly(DateTime.now());
    final plan = planReminders(
      profiles: List.of(state.profiles),
      now: DateTime.now(),
      messages: Content.i.daily.reminders,
      saintName: _saintName,
      alreadyDone: (p, slot) {
        if (dateOnly(slot) != today) return false;
        final log = state.progressOf(p.id).days[ymd(today)];
        if (log == null) return false;
        return slot.hour < 12 ? log.morning : log.evening;
      },
    );
    if (plan.isEmpty) return;
    if (!await _ensurePermission()) return;
    for (final r in plan) {
      await _plugin.zonedSchedule(
        id: r.id,
        scheduledDate: tz.TZDateTime.from(r.when, tz.local),
        notificationDetails: _details(r),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: r.title,
        body: r.body,
        payload: r.payload,
      );
    }
  }

  static String? _saintName(String id) => Content.i.saint(id)?.name;

  NotificationDetails _details(PlannedReminder r) {
    final ch = r.quiet ? _quietChannel : _channel;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        ch.id,
        ch.name,
        channelDescription: ch.description,
        importance: ch.importance,
        priority: r.quiet ? Priority.low : Priority.defaultPriority,
        playSound: ch.playSound,
        enableVibration: ch.enableVibration,
        styleInformation: BigTextStyleInformation(r.body),
        category: AndroidNotificationCategory.reminder,
        visibility: r.quiet ? NotificationVisibility.private : NotificationVisibility.public,
        color: const Color(0xFF7A4FB5),
        ticker: r.title,
      ),
      iOS: DarwinNotificationDetails(presentSound: !r.quiet),
    );
  }

  Future<bool> _ensurePermission({bool force = false}) async {
    if (_permissionAsked && !force) return true;
    _permissionAsked = true;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        final enabled = await android?.areNotificationsEnabled();
        if (enabled == true) return true;
        return await android?.requestNotificationsPermission() ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        return await ios?.requestPermissions(alert: true, sound: true) ?? true;
      }
    } catch (e) {
      debugPrint('Không xin được quyền thông báo: $e');
    }
    return true;
  }

  void _onTap(NotificationResponse r) {
    final payload = r.payload ?? '';
    if (!payload.startsWith('reminder:')) return;
    final ids = payload.substring('reminder:'.length).split(',').where((e) => e.isNotEmpty).toList();
    // Thông báo của một con → mở đúng hồ sơ của con đó (anh chị em dùng chung máy).
    if (ids.length == 1 && AppState.i.profiles.any((p) => p.id == ids.first) && AppState.i.active?.id != ids.first) {
      AppState.i.switchProfile(ids.first);
    }
  }

  String _currentSignature() {
    final state = AppState.i;
    final today = ymd(DateTime.now());
    return jsonEncode([
      for (final p in state.profiles)
        [
          p.id,
          p.name,
          p.saintName,
          p.ageGroup.name,
          p.birthday,
          p.baptismDate,
          p.patronFeast,
          p.patronSaintId,
          p.sacramentDate,
          p.reminders.toJson(),
          state.progressOf(p.id).days[today]?.morning ?? false,
          state.progressOf(p.id).days[today]?.evening ?? false,
        ],
    ]);
  }

  void _onStateChanged() {
    if (!_ready) return;
    final sig = _currentSignature();
    if (sig == _signature) return;
    _signature = sig;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => unawaited(reschedule()));
  }

  void _setupTimeZone() {
    try {
      if (!_tzReady) {
        tzdata.initializeTimeZones();
        _tzReady = true;
      }
      final now = DateTime.now();
      final offset = now.timeZoneOffset;
      if (offset == const Duration(hours: 7)) {
        tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
        return;
      }
      tz.Location? best;
      for (final loc in tz.timeZoneDatabase.locations.values) {
        final z = loc.currentTimeZone;
        if (z.offset != offset) continue;
        if (z.abbreviation == now.timeZoneName) {
          best = loc;
          break;
        }
        best ??= loc;
      }
      tz.setLocalLocation(best ?? tz.UTC);
    } catch (e) {
      debugPrint('Không đặt được múi giờ: $e');
    }
  }
}
