import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/notifications.dart';
import 'package:hocgiaoly_v1/core/profile.dart';

/// Thứ Hai 12/10/2026, 05:00 sáng (trước mọi khe nhắc trong ngày).
final monday = DateTime(2026, 10, 12, 5);
final saturday = DateTime(2026, 10, 17);

HabitReminder habit(String id, int h, int m, {String? label}) =>
    HabitReminder(id: id, label: label ?? 'Thói quen $id', hour: h, minute: m);

ChildProfile child(
  String id,
  String name,
  AgeGroup g,
  ReminderSettings r, {
  String saintName = '',
  String? birthday,
  String? baptismDate,
  String? patronFeast,
  String? sacramentDate,
}) =>
    ChildProfile(
      id: id,
      name: name,
      saintName: saintName,
      ageGroup: g,
      reminders: r,
      birthday: birthday,
      baptismDate: baptismDate,
      patronFeast: patronFeast,
      sacramentDate: sacramentDate,
    );

/// Lời nhắc chỉ gồm thói quen (tắt các dịp đặc biệt) để kiểm tra từng quy tắc riêng.
ReminderSettings habitsOnly(List<HabitReminder> hs, {int max = 3, bool school = true, bool angelus = false, bool mercy = false}) =>
    ReminderSettings(
      habits: hs,
      sundayPrep: false,
      specialDays: false,
      maxPerDay: max,
      avoidSchoolHours: school,
      angelus: angelus,
      mercyHour: mercy,
    );

List<PlannedReminder> onDay(List<PlannedReminder> plan, DateTime d) =>
    plan.where((r) => r.when.year == d.year && r.when.month == d.month && r.when.day == d.day).toList();

void main() {
  group('Giờ yên lặng', () {
    test('Không gửi trong 21:00–06:00; lời nhắc linh hoạt dời sớm hơn (≤ 2 tiếng), quá thì bỏ', () {
      final p = child('a', 'Na', AgeGroup.chungNhan, habitsOnly([habit('late', 22, 0), habit('tooLate', 23, 30)]));
      final plan = planReminders(profiles: [p], now: monday);
      expect(plan, hasLength(7), reason: 'mỗi ngày chỉ còn lời nhắc 22:00 đã dời; 23:30 bị bỏ');
      for (final r in plan) {
        expect(r.when.hour * 60 + r.when.minute, 20 * 60 + 55);
        expect(isQuietTime(p.reminders, r.when), isFalse);
      }
    });

    test('Ranh giới: 21:00 là giờ yên lặng, 06:00 được phép', () {
      final s = ReminderSettings();
      expect(isQuietTime(s, DateTime(2026, 10, 12, 21)), isTrue);
      expect(isQuietTime(s, DateTime(2026, 10, 12, 5, 59)), isTrue);
      expect(isQuietTime(s, DateTime(2026, 10, 12, 6)), isFalse);
      expect(isQuietTime(s, DateTime(2026, 10, 12, 20, 59)), isFalse);
    });

    test('Chuông cố định (Truyền Tin) rơi vào giờ yên lặng thì bỏ, không dời', () {
      final s = habitsOnly([], angelus: true, school: false)..quietEndHour = 7;
      final p = child('a', 'Na', AgeGroup.chungNhan, s);
      final plan = planReminders(profiles: [p], now: monday);
      expect(plan.where((r) => r.when.hour == 6), isEmpty);
      expect(plan.where((r) => r.kind == ReminderKind.angelus), isNotEmpty);
      expect(plan.every((r) => r.when.minute == 0 && (r.when.hour == 12 || r.when.hour == 18)), isTrue);
    });
  });

  group('Ngân sách nhắc', () {
    test('Tối đa N lời nhắc/ngày/hồ sơ, ưu tiên thói quen hơn chuông', () {
      final p = child(
        'a',
        'Na',
        AgeGroup.chungNhan,
        habitsOnly([habit('1', 6, 30), habit('2', 12, 0), habit('3', 17, 0), habit('4', 20, 0)],
            max: 2, school: false, angelus: true, mercy: true),
      );
      final plan = planReminders(profiles: [p], now: monday);
      for (var k = 0; k < 7; k++) {
        final day = onDay(plan, DateTime(2026, 10, 12 + k));
        expect(day, hasLength(2));
        expect(day.every((r) => r.kind == ReminderKind.habit), isTrue);
      }
    });

    test('Khe đã qua hôm nay vẫn tính vào ngân sách (không "bù" thêm chuông)', () {
      final p = child('a', 'Na', AgeGroup.chungNhan,
          habitsOnly([habit('1', 6, 30), habit('2', 20, 0)], max: 2, school: false, angelus: true));
      final plan = planReminders(profiles: [p], now: DateTime(2026, 10, 12, 10));
      final today = onDay(plan, DateTime(2026, 10, 12));
      expect(today.map((r) => r.when.hour), [20]);
    });

    test('Tắt lời nhắc thì không có gì; giờ đã qua không lập lịch', () {
      final off = child('a', 'Na', AgeGroup.chungNhan, habitsOnly([habit('1', 20, 0)])..enabled = false);
      expect(planReminders(profiles: [off], now: monday), isEmpty);

      final on = child('b', 'Tín', AgeGroup.chungNhan, habitsOnly([habit('1', 20, 0)]));
      final late = planReminders(profiles: [on], now: DateTime(2026, 10, 12, 21));
      expect(onDay(late, DateTime(2026, 10, 12)), isEmpty);
      expect(late, hasLength(6));
    });

    test('Không nhắc việc đã làm: con đã cầu nguyện tối nay thì bỏ khe tối hôm nay', () {
      final p = child('a', 'Na', AgeGroup.chungNhan, habitsOnly([habit('m', 6, 30), habit('e', 20, 0)]));
      final plan = planReminders(
        profiles: [p],
        now: monday,
        alreadyDone: (prof, slot) => slot.day == 12 && slot.hour >= 12,
      );
      expect(onDay(plan, DateTime(2026, 10, 12)).map((r) => r.when.hour), [6]);
      expect(onDay(plan, DateTime(2026, 10, 13)).map((r) => r.when.hour), [6, 20]);
    });
  });

  group('Tránh giờ học', () {
    test('Thứ 2–6, 7:00–16:00: thói quen dời ra ngoài giờ học hoặc bỏ; cuối tuần giữ nguyên', () {
      final p = child('a', 'Na', AgeGroup.chungNhan, habitsOnly([habit('1', 7, 30), habit('2', 10, 0)], mercy: true));
      final plan = planReminders(profiles: [p], now: monday);
      final mon = onDay(plan, DateTime(2026, 10, 12));
      expect(mon.map((r) => hhmm(r.when.hour, r.when.minute)), ['06:55']);
      for (final r in plan) {
        if (r.when.weekday <= DateTime.friday) expect(isSchoolTime(p.reminders, r.when), isFalse);
      }
      final sat = onDay(plan, saturday);
      expect(sat.map((r) => hhmm(r.when.hour, r.when.minute)), ['07:30', '10:00', '15:00']);
      expect(sat.last.kind, ReminderKind.mercy);
    });

    test('Tắt "tránh giờ học" thì nhắc cả trong tuần', () {
      final p = child('a', 'Na', AgeGroup.chungNhan, habitsOnly([habit('2', 10, 0)], school: false));
      expect(onDay(planReminders(profiles: [p], now: monday), DateTime(2026, 10, 12)), hasLength(1));
    });
  });

  group('Nhiều hồ sơ trên một máy', () {
    test('🐑 + 🕊️ cùng giờ được gộp; 🔥 giữ riêng (kênh yên lặng)', () {
      final a = child('a', 'Na', AgeGroup.chienCon, habitsOnly([habit('e', 20, 0)]));
      final b = child('b', 'Tín', AgeGroup.chungNhan, habitsOnly([habit('e', 20, 0)]));
      final c = child('c', 'Minh', AgeGroup.monDe, habitsOnly([habit('e', 20, 0)]));
      final plan = planReminders(profiles: [a, b, c], now: monday);
      final mon = onDay(plan, DateTime(2026, 10, 12));
      expect(mon, hasLength(2));
      final family = mon.firstWhere((r) => r.profileIds.length == 2);
      expect(family.profileIds, containsAll(['a', 'b']));
      expect(family.title, contains('Na'));
      expect(family.title, contains('Tín'));
      expect(family.quiet, isFalse);
      final teen = mon.firstWhere((r) => r.profileIds.length == 1);
      expect(teen.profileIds, ['c']);
      expect(teen.quiet, isTrue);
      expect(plan.map((r) => r.id).toSet(), hasLength(plan.length), reason: 'mã thông báo không trùng');
    });

    test('Khác giờ thì không gộp; mỗi hồ sơ có ngân sách riêng', () {
      final a = child('a', 'Na', AgeGroup.chienCon, habitsOnly([habit('e', 19, 30)], max: 1));
      final b = child('b', 'Tín', AgeGroup.chungNhan, habitsOnly([habit('e', 20, 0)], max: 1));
      final mon = onDay(planReminders(profiles: [a, b], now: monday), DateTime(2026, 10, 12));
      expect(mon.map((r) => r.profileIds.single), ['a', 'b']);
    });
  });

  group('Chuẩn bị lễ Chúa Nhật', () {
    test('Không có khe tối: thêm lời nhắc tối thứ Bảy 19:00', () {
      final p = child('a', 'Na', AgeGroup.chungNhan,
          ReminderSettings(habits: [habit('m', 6, 30)], specialDays: false, sundayPrep: true));
      final plan = planReminders(profiles: [p], now: monday);
      final prep = plan.where((r) => r.kind == ReminderKind.sundayPrep).toList();
      expect(prep, hasLength(1));
      expect(prep.single.when, DateTime(2026, 10, 17, 19));
      expect(prep.single.title, 'Mai là Chúa Nhật');
    });

    test('Có khe tối: thay nội dung khe tối thứ Bảy (không thêm thông báo)', () {
      final p = child('a', 'Na', AgeGroup.chienCon,
          ReminderSettings(habits: [habit('e', 19, 45)], specialDays: false, sundayPrep: true));
      final sat = onDay(planReminders(profiles: [p], now: monday), saturday);
      expect(sat, hasLength(1));
      expect(sat.single.kind, ReminderKind.sundayPrep);
      expect(sat.single.when, DateTime(2026, 10, 17, 19, 45));
      expect(sat.single.body, contains('bé Na'));
    });
  });

  group('Ngày đặc biệt của con', () {
    test('Đếm ngược bí tích 7/1 ngày, Rửa Tội, bổn mạng, sinh nhật', () {
      final p = child(
        'a',
        'Na',
        AgeGroup.chungNhan,
        ReminderSettings(habits: [habit('m', 6, 30), habit('e', 20, 0)], maxPerDay: 2),
        saintName: 'Giuse',
        sacramentDate: ymd(DateTime(2026, 10, 19)),
        baptismDate: '2015-10-13',
        birthday: '2015-10-14',
        patronFeast: '10-15',
      );
      final plan = planReminders(profiles: [p], now: monday);
      PlannedReminder kindOn(int day, ReminderKind k) =>
          onDay(plan, DateTime(2026, 10, day)).firstWhere((r) => r.kind == k);

      final c7 = kindOn(12, ReminderKind.countdown);
      expect(c7.title, 'Còn 7 ngày');
      expect(c7.when.hour, 20);
      expect(c7.body, contains('Thêm Sức'));

      final bap = kindOn(13, ReminderKind.baptism);
      expect(bap.when, DateTime(2026, 10, 13, 6, 30));
      expect(bap.body, contains('tròn 11 năm'));

      expect(kindOn(14, ReminderKind.birthday).title, contains('Na'));
      expect(kindOn(15, ReminderKind.patron).title, contains('Giuse'));
      expect(kindOn(17, ReminderKind.sundayPrep).when.hour, 20);
      expect(kindOn(18, ReminderKind.countdown).title, 'Ngày mai là ngày trọng đại');

      // Dịp đặc biệt thay nội dung khe, không vượt ngân sách.
      for (var k = 0; k < 7; k++) {
        expect(onDay(plan, DateTime(2026, 10, 12 + k)).length, lessThanOrEqualTo(2));
      }
    });

    test('Ngày lãnh bí tích: lời nhắc buổi sáng; tắt "ngày đặc biệt" thì không nhắc', () {
      final p = child('a', 'Na', AgeGroup.chienCon, ReminderSettings(habits: [], sundayPrep: false),
          sacramentDate: ymd(DateTime(2026, 10, 14)));
      final plan = planReminders(profiles: [p], now: monday);
      final day = plan.where((r) => r.kind == ReminderKind.sacramentDay).single;
      expect(day.when, DateTime(2026, 10, 14, 6, 30));
      expect(day.body, contains('Rước Lễ Lần Đầu'));

      p.reminders.specialDays = false;
      expect(planReminders(profiles: [p], now: monday), isEmpty);
    });
  });

  group('Nội dung câu nhắc', () {
    test('🐑 viết cho phụ huynh, có tên con; mỗi thông báo một câu khác nhau', () {
      final p = child('a', 'Na', AgeGroup.chienCon,
          habitsOnly([habit('e', 19, 45, label: 'Sau khi đánh răng buổi tối')], max: 2));
      final plan = planReminders(profiles: [p], now: monday);
      expect(plan, hasLength(7));
      for (final r in plan) {
        expect(r.title, 'Đến giờ cả nhà cùng bé Na đọc kinh tối');
        expect(r.body, startsWith('Sau khi đánh răng buổi tối · '));
        expect(r.body, isNot(contains('{')));
      }
      expect(plan.map((r) => r.body).toSet(), hasLength(7));
    });

    test('Câu từ daily.json được xoay vòng và thay {name}', () {
      final p = child('a', 'Bình', AgeGroup.chungNhan, habitsOnly([habit('m', 6, 30), habit('e', 20, 0)]));
      final plan = planReminders(
        profiles: [p],
        now: monday,
        messages: {
          AgeGroup.chungNhan: [for (var i = 0; i < 20; i++) 'Câu $i cho {name}'],
        },
      );
      expect(plan, hasLength(14));
      expect(plan.every((r) => r.body.contains('cho Bình')), isTrue);
      expect(plan.map((r) => r.body).toSet(), hasLength(14));
    });

    test('🔥 giọng tôn trọng, kênh yên lặng', () {
      final p = child('a', 'Minh', AgeGroup.monDe, habitsOnly([habit('e', 20, 30)]));
      final plan = planReminders(profiles: [p], now: monday);
      expect(plan.every((r) => r.quiet), isTrue);
      expect(plan.first.title, 'Phút Gặp Chúa');
    });
  });
}
