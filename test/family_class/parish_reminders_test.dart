import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/notifications.dart';
import 'package:hocgiaoly_v1/core/profile.dart';

/// Thứ Hai 12/10/2026, 05:00.
final monday = DateTime(2026, 10, 12, 5);

HabitReminder habit(String id, int h, int m, {String kind = 'custom'}) =>
    HabitReminder(id: id, label: 'Thói quen $id', hour: h, minute: m, kind: kind);

ChildProfile child(String id, String name, AgeGroup g, ReminderSettings r) =>
    ChildProfile(id: id, name: name, ageGroup: g, reminders: r);

ReminderSettings settings({
  List<HabitReminder>? habits,
  int max = 2,
  bool sundayPrep = true,
  bool massTimes = false,
  bool classPrep = false,
  bool holyDays = false,
  bool seasonal = false,
  bool schoolPrayer = false,
  bool school = true,
}) =>
    ReminderSettings(
      habits: habits ?? [habit('m', 6, 30), habit('e', 20, 0)],
      specialDays: false,
      sundayPrep: sundayPrep,
      maxPerDay: max,
      avoidSchoolHours: school,
      massTimes: massTimes,
      classPrep: classPrep,
      holyDays: holyDays,
      seasonal: seasonal,
      schoolPrayer: schoolPrayer,
    );

List<PlannedReminder> onDay(List<PlannedReminder> plan, DateTime d) =>
    plan.where((r) => r.when.year == d.year && r.when.month == d.month && r.when.day == d.day).toList();

const sundayMasses = [
  ParishMass(weekday: DateTime.sunday, hour: 5, minute: 30, name: 'Lễ sáng sớm'),
  ParishMass(weekday: DateTime.sunday, hour: 7, minute: 30, name: 'Lễ thiếu nhi', forKids: true),
  ParishMass(weekday: DateTime.sunday, hour: 17, minute: 30, name: 'Lễ chiều'),
];

ClassSession lesson6(DateTime d, {int? start = 9 * 60 + 30}) => ClassSession(
      date: d,
      startMinute: start,
      durationMinutes: 75,
      lessonId: 'cap2_b06',
      label: 'Bài 6',
      title: 'Bài 6 · Cuộc khổ nạn của Chúa Giêsu',
      review: const [
        'Việc Chúa Giê-su lên Giê-ru-sa-lem có ý nghĩa gì?',
        'Những ai chịu trách nhiệm về cái chết của Chúa Giê-su?'
      ],
    );

ParishContext parish(
        {String pid = 'a', List<ClassSession> sessions = const [], List<ParishMass> masses = sundayMasses}) =>
    ParishContext(
      signature: 'v1',
      masses: masses,
      holyDays: const {'12-25', '08-15', '11-01'},
      classes: {pid: ClassContext(className: 'Thêm Sức 2A', sessions: sessions)},
    );

void main() {
  group('#41 giờ lễ', () {
    test('ghép giờ lễ vào "Mai là Chúa Nhật" (lễ thiếu nhi được đánh dấu); tắt thì không có giờ', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(massTimes: true));
      final plan = planReminders(profiles: [p], now: monday, parish: parish());
      final sat = onDay(plan, DateTime(2026, 10, 17)).where((r) => r.kind == ReminderKind.sundayPrep).single;
      expect(sat.title, 'Mai là Chúa Nhật');
      expect(sat.body, contains('Giờ lễ mai: 05:30 · 07:30 (thiếu nhi) · 17:30'));
      expect(sat.when, DateTime(2026, 10, 17, 20), reason: 'thay nội dung khe tối, không thêm thông báo');

      p.reminders.massTimes = false;
      final off = onDay(planReminders(profiles: [p], now: monday, parish: parish()), DateTime(2026, 10, 17));
      expect(off.firstWhere((r) => r.kind == ReminderKind.sundayPrep).body, isNot(contains('05:30')));
    });

    test('tắt "Chuẩn bị lễ Chúa Nhật" nhưng bật giờ lễ: vẫn có "Mai là Chúa Nhật" kèm giờ', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(sundayPrep: false, massTimes: true));
      final sat = onDay(planReminders(profiles: [p], now: monday, parish: parish()), DateTime(2026, 10, 17));
      expect(sat.where((r) => r.kind == ReminderKind.sundayPrep).single.body, contains('07:30 (thiếu nhi)'));
    });

    test('không nhắc trong giờ lễ thiếu nhi (trước 15 phút → sau 75 phút): thói quen 07:30 Chúa Nhật được dời', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(habits: [habit('m', 7, 30)], massTimes: true));
      final sun = onDay(planReminders(profiles: [p], now: monday, parish: parish()), DateTime(2026, 10, 18));
      expect(sun, hasLength(1));
      final m = sun.single.when.hour * 60 + sun.single.when.minute;
      expect(m < 7 * 60 + 15 || m >= 8 * 60 + 45, isTrue, reason: '${sun.single.when}');
    });
  });

  group('#38/#42 học bài', () {
    test('buổi học Chúa Nhật: gộp vào "Mai là Chúa Nhật" (1 thông báo) + 2 câu ôn, chạm mở phần ôn', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(massTimes: true, classPrep: true));
      final plan =
          planReminders(profiles: [p], now: monday, parish: parish(sessions: [lesson6(DateTime(2026, 10, 18))]));
      final sat = onDay(plan, DateTime(2026, 10, 17));
      expect(sat, hasLength(2), reason: 'khe sáng + khe tối (đã gộp)');
      final eve = sat.last;
      expect(eve.kind, ReminderKind.sundayPrep);
      expect(eve.title, 'Mai là Chúa Nhật');
      expect(eve.body, contains('07:30 (thiếu nhi)'));
      expect(eve.body, contains('Mai con học Bài 6 · Cuộc khổ nạn'));
      expect(eve.body, contains('lúc 09:30'));
      expect(eve.body, contains('① Việc Chúa Giê-su lên Giê-ru-sa-lem'));
      expect(eve.body, contains('② Những ai chịu trách nhiệm'));
      expect(eve.payload, startsWith('review:cap2_b06|'));
      expect(eve.open, 'review:cap2_b06');
    });

    test('buổi học ngày thường: tối hôm trước "Mai con học Bài 6" (thay khe tối)', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(classPrep: true));
      final plan = planReminders(
          profiles: [p], now: monday, parish: parish(sessions: [lesson6(DateTime(2026, 10, 14), start: 17 * 60)]));
      final tue = onDay(plan, DateTime(2026, 10, 13));
      final prep = tue.where((r) => r.kind == ReminderKind.classPrep).single;
      expect(prep.title, 'Mai con học Bài 6');
      expect(prep.when, DateTime(2026, 10, 13, 20));
      expect(prep.payload, 'review:cap2_b06|reminder:a');
      expect(tue, hasLength(2));
    });

    test('không có khe tối: thêm lời nhắc 19:00; 🐑 viết cho bố mẹ; 🔥 xưng "bạn", kênh yên lặng', () {
      final a = child(
          'a', 'Na', AgeGroup.chienCon, settings(habits: [habit('m', 6, 30)], classPrep: true, sundayPrep: false));
      final pa = planReminders(profiles: [a], now: monday, parish: parish(sessions: [lesson6(DateTime(2026, 10, 14))]));
      final r = onDay(pa, DateTime(2026, 10, 13)).where((r) => r.kind == ReminderKind.classPrep).single;
      expect(r.when, DateTime(2026, 10, 13, 19));
      expect(r.title, 'Mai bé Na học giáo lý');
      expect(r.body, contains('Bố mẹ cùng con ôn nhanh'));

      final c = child('a', 'Minh', AgeGroup.monDe, settings(habits: [], classPrep: true, sundayPrep: false));
      final pc = planReminders(profiles: [c], now: monday, parish: parish(sessions: [lesson6(DateTime(2026, 10, 14))]));
      final r2 = pc.where((r) => r.kind == ReminderKind.classPrep).single;
      expect(r2.title, 'Mai có giờ giáo lý');
      expect(r2.body, contains('Mai bạn học'));
      expect(r2.quiet, isTrue);
    });

    test('không nhắc trong giờ học giáo lý: thói quen 10:00 Chúa Nhật dời ra ngoài 09:15–11:00', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(habits: [habit('x', 10, 0)], classPrep: true));
      final plan =
          planReminders(profiles: [p], now: monday, parish: parish(sessions: [lesson6(DateTime(2026, 10, 18))]));
      final sun = onDay(plan, DateTime(2026, 10, 18)).single;
      final m = sun.when.hour * 60 + sun.when.minute;
      expect(m < 9 * 60 + 15 || m >= 11 * 60, isTrue, reason: '${sun.when}');
    });

    test('tắt "Học bài" hoặc không có lịch lớp: không có lời nhắc học bài', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(classPrep: false));
      final plan =
          planReminders(profiles: [p], now: monday, parish: parish(sessions: [lesson6(DateTime(2026, 10, 14))]));
      expect(plan.where((r) => r.kind == ReminderKind.classPrep || (r.open ?? '').startsWith('review:')), isEmpty);
      p.reminders.classPrep = true;
      expect(planReminders(profiles: [p], now: monday).where((r) => r.kind == ReminderKind.classPrep), isEmpty);
    });
  });

  group('#43 lễ buộc', () {
    final dec21 = DateTime(2026, 12, 21, 5);
    final masses = [
      ...sundayMasses,
      ParishMass(date: DateTime(2026, 12, 25), hour: 8, minute: 0, name: 'Lễ Giáng Sinh'),
      const ParishMass(weekday: DateTime.friday, hour: 5, minute: 0, name: 'Lễ ngày thường'),
    ];

    test('Giáng Sinh (thứ Sáu): tối hôm trước + sáng, kèm giờ lễ riêng của ngày lễ', () {
      expect(isHolyDayOfObligation(DateTime(2026, 12, 25)), isTrue);
      expect(isHolyDayOfObligation(DateTime(2026, 12, 8)), isFalse, reason: 'lễ trọng nhưng không phải lễ buộc');
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(holyDays: true, massTimes: true));
      final plan = planReminders(profiles: [p], now: dec21, parish: parish(masses: masses));
      final eve = onDay(plan, DateTime(2026, 12, 24)).where((r) => r.kind == ReminderKind.holyDay).single;
      expect(eve.title, 'Mai là lễ buộc');
      expect(eve.body, contains('Chúa Giáng Sinh'));
      expect(eve.body, contains('Giờ lễ: 08:00'));
      expect(eve.body, isNot(contains('05:00')), reason: 'ưu tiên lễ riêng của ngày lễ');
      expect(eve.when.hour, 20);
      final morning = onDay(plan, DateTime(2026, 12, 25)).where((r) => r.kind == ReminderKind.holyDay).single;
      expect(morning.title, 'Hôm nay mừng Chúa Giáng Sinh');
      expect(morning.when, DateTime(2026, 12, 25, 6, 30));
    });

    test('chưa liên kết lớp: vẫn nhắc lễ buộc (danh sách mặc định), không có giờ lễ', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(holyDays: true, massTimes: true));
      final plan = planReminders(profiles: [p], now: dec21);
      final eve = onDay(plan, DateTime(2026, 12, 24)).where((r) => r.kind == ReminderKind.holyDay).single;
      expect(eve.body, isNot(contains('Giờ lễ')));
      p.reminders
        ..holyDays = false
        ..massTimes = false;
      expect(planReminders(profiles: [p], now: dec21).where((r) => r.kind == ReminderKind.holyDay), isEmpty);
    });
  });

  group('#45 mùa phụng vụ', () {
    test('Thứ Tư Lễ Tro theo tuổi: 🔥 giữ chay/kiêng thịt, 🕊️ một hy sinh nhỏ', () {
      final now = DateTime(2027, 2, 8, 5); // Lễ Tro 2027: 10/2
      final teen = child('t', 'Minh', AgeGroup.monDe, settings(seasonal: true));
      final kid = child('k', 'Tín', AgeGroup.chungNhan, settings(seasonal: true));
      final plan = planReminders(profiles: [teen, kid], now: now);
      final ash = onDay(plan, DateTime(2027, 2, 10)).where((r) => r.kind == ReminderKind.season).toList();
      expect(ash, hasLength(2));
      final t = ash.firstWhere((r) => r.profileIds.single == 't');
      expect(t.title, 'Thứ Tư Lễ Tro');
      expect(t.body, contains('kiêng thịt'));
      expect(t.body, contains('giữ chay'));
      expect(ash.firstWhere((r) => r.profileIds.single == 'k').body, contains('hy sinh nhỏ'));
    });

    test('Thứ Sáu Tuần Thánh và mỗi Chúa Nhật Mùa Vọng "Thắp nến tuần Vọng thứ N"', () {
      final gf = planReminders(
          profiles: [child('k', 'Tín', AgeGroup.chungNhan, settings(seasonal: true))], now: DateTime(2027, 3, 22, 5));
      expect(onDay(gf, DateTime(2027, 3, 26)).where((r) => r.kind == ReminderKind.season).single.title,
          'Thứ Sáu Tuần Thánh');

      final p = child('k', 'Na', AgeGroup.chienCon, settings(seasonal: true));
      final plan = planReminders(profiles: [p], now: DateTime(2026, 11, 27, 5), days: 16);
      final candles = plan.where((r) => r.kind == ReminderKind.season).toList();
      expect(candles.map((r) => r.title), ['Thắp nến tuần Vọng thứ 1', 'Thắp nến tuần Vọng thứ 2']);
      expect(candles.first.when, DateTime(2026, 11, 29, 20));
      expect(candles.first.body, contains('bé Na'));
      p.reminders.seasonal = false;
      expect(
          planReminders(profiles: [p], now: DateTime(2026, 11, 27, 5), days: 16)
              .where((r) => r.kind == ReminderKind.season),
          isEmpty);
    });
  });

  group('#87 kinh trước giờ học, #39 kinh gia đình', () {
    test('kinh trước giờ học thay khe sáng ngày đi học; cuối tuần / nghỉ hè thì không', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan, settings(schoolPrayer: true));
      final plan = planReminders(profiles: [p], now: monday);
      final mon = onDay(plan, DateTime(2026, 10, 12));
      expect(mon.first.kind, ReminderKind.schoolPrayer);
      expect(mon.first.when, DateTime(2026, 10, 12, 6, 30));
      expect(mon.first.payload, startsWith('open:schoolPrayer|'));
      expect(onDay(plan, DateTime(2026, 10, 17)).where((r) => r.kind == ReminderKind.schoolPrayer), isEmpty);

      p.reminders.avoidSchoolHours = false;
      expect(planReminders(profiles: [p], now: monday).where((r) => r.kind == ReminderKind.schoolPrayer), isEmpty);
    });

    test('mẫu "Kinh gia đình 20:30" mở Giờ kinh gia đình', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan,
          settings(habits: [habit('family', 20, 30, kind: 'family')], sundayPrep: false));
      final plan = planReminders(profiles: [p], now: monday);
      expect(plan, hasLength(7));
      for (final r in plan) {
        expect(r.payload, startsWith('open:family|'));
        expect(r.title, contains('kinh gia đình'));
      }
    });
  });

  group('Luật chung vẫn đúng khi có giáo xứ', () {
    test('tối đa N/ngày, không giờ yên lặng, không trùng mã — dù bật mọi loại nhắc', () {
      final p = child('a', 'Tín', AgeGroup.chungNhan,
          settings(max: 1, massTimes: true, classPrep: true, holyDays: true, seasonal: true, schoolPrayer: true));
      final ctx = parish(sessions: [lesson6(DateTime(2026, 10, 14)), lesson6(DateTime(2026, 10, 18))]);
      for (final now in [monday, DateTime(2026, 12, 21, 5), DateTime(2027, 2, 8, 5)]) {
        final plan = planReminders(profiles: [p], now: now, parish: ctx, days: 14);
        for (var k = 0; k < 14; k++) {
          final d = DateTime(now.year, now.month, now.day + k);
          expect(onDay(plan, d).length, lessThanOrEqualTo(1), reason: '$d');
        }
        for (final r in plan) {
          expect(isQuietTime(p.reminders, r.when), isFalse);
        }
        expect(plan.map((r) => r.id).toSet(), hasLength(plan.length));
      }
    });

    test('hai con 🐑/🕊️ cùng lớp, cùng giờ nhắc học bài → gộp một thông báo, vẫn mở phần ôn', () {
      final a = child('a', 'Na', AgeGroup.chienCon, settings(classPrep: true, habits: [habit('e', 20, 0)]));
      final b = child('b', 'Tín', AgeGroup.chungNhan, settings(classPrep: true, habits: [habit('e', 20, 0)]));
      final ctx = ParishContext(classes: {
        'a': ClassContext(sessions: [lesson6(DateTime(2026, 10, 14))]),
        'b': ClassContext(sessions: [lesson6(DateTime(2026, 10, 14))]),
      });
      final tue = onDay(planReminders(profiles: [a, b], now: monday, parish: ctx), DateTime(2026, 10, 13));
      expect(tue, hasLength(1));
      expect(tue.single.profileIds, containsAll(['a', 'b']));
      expect(tue.single.title, contains('cả nhà'));
      expect(tue.single.open, 'review:cap2_b06');
    });

    test('ParishContext.massesOn: lễ riêng của ngày trước, không có thì lịch hằng tuần', () {
      final ctx = ParishContext(masses: [
        const ParishMass(weekday: DateTime.sunday, hour: 7, minute: 30),
        ParishMass(date: DateTime(2026, 11, 1), hour: 6, minute: 0),
      ]);
      expect(ctx.massesOn(DateTime(2026, 11, 1)).map((m) => m.time), ['06:00']);
      expect(ctx.massesOn(DateTime(2026, 11, 8)).map((m) => m.time), ['07:30']);
      expect(ctx.massesOn(DateTime(2026, 11, 8), oneOffOnly: true), isEmpty);
    });
  });

  group('Chạm thông báo', () {
    test('review:/open: được chuyển cho module gia đình, reminder: vẫn đọc được', () {
      final s = ReminderService.i;
      s.pendingOpen.value = null;
      s.handlePayload('review:cap2_b06|reminder:x');
      expect(s.pendingOpen.value, 'review:cap2_b06');
      s.pendingOpen.value = null;
      s.handlePayload('reminder:x');
      expect(s.pendingOpen.value, isNull);
      s.handlePayload('open:family|reminder:x,y');
      expect(s.pendingOpen.value, 'open:family');
      s.pendingOpen.value = null;
    });
  });
}
