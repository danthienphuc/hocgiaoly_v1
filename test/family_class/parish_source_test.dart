import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/notifications.dart';
import 'package:hocgiaoly_v1/features/parent_class/parish_source.dart';

import 'family_env.dart';

void main() {
  test('parseLichHoc: "CN 09:30-10:45", "T7 17h00", rác', () {
    final a = parseLichHoc('CN 09:30-10:45')!;
    expect((a.weekday, a.start, a.duration), (7, 9 * 60 + 30, 75));
    final b = parseLichHoc('T7 17h00')!;
    expect((b.weekday, b.start, b.duration), (6, 17 * 60, 75));
    expect(parseLichHoc('Chúa Nhật sau lễ'), isNull);
  });

  test('FamilyParishSource dựng từ snapshot ĐÃ ĐỆM (không gọi mạng): lớp, giờ lễ, lễ buộc, chữ ký theo ver', () async {
    final env = await setUpFamily(register: false);
    final p = AppState.i.active!;
    final calls = env.api.calls.length;
    const src = FamilyParishSource();
    final ctx = src.build(AppState.i.profiles, tuesday)!;
    expect(env.api.calls.length, calls, reason: 'chỉ đọc bản đệm');

    final cls = ctx.classOf(p.id)!;
    expect(cls.className, 'Thêm Sức 2A');
    final s = cls.sessionOn(DateTime(2026, 10, 18))!;
    expect(s.lessonId, 'cap2_b06');
    expect(s.label, 'Bài 6');
    expect(s.startMinute, 9 * 60 + 30, reason: 'lich_hoc CN 09:30-10:45');
    expect(s.review, hasLength(2));
    expect(ctx.holyDays, containsAll(['12-25', '08-15', '11-01']));
    final sunday = ctx.massesOn(DateTime(2026, 10, 18));
    expect(sunday.map((m) => m.time), ['05:30', '07:30', '17:30']);
    expect(sunday.firstWhere((m) => m.time == '07:30').forKids, isTrue);
    expect(src.signature(AppState.i.profiles), contains('ad2bc39674d4'));

    // Lịch nhắc thật của hồ sơ mặc định (đã bật lời nhắc giáo xứ): tối thứ Bảy gộp giờ lễ + học bài 6.
    final plan = planReminders(profiles: [p], now: DateTime(2026, 10, 13, 5), parish: ctx);
    final sat = plan.where((r) => r.when.day == 17 && r.kind == ReminderKind.sundayPrep).single;
    expect(sat.body, contains('07:30 (thiếu nhi)'));
    expect(sat.body, contains('Bài 6'));
    expect(sat.open, 'review:cap2_b06');

    // Chưa liên kết → không có bối cảnh giáo xứ.
    await env.sync.links.unlink(p);
    expect(src.build(AppState.i.profiles, tuesday), isNull);
    expect(src.signature(AppState.i.profiles), isEmpty);
  });
}
