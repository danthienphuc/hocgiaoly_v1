import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/liturgy.dart';
import 'package:hocgiaoly_v1/core/srs.dart';

import 'helpers.dart';

void main() {
  test('Nội dung thủ bản được nạp đủ 3 cấp + Tuyên hứa', () async {
    await setUpApp();
    expect(Content.i.levels.map((l) => l.id), containsAll(['cap1', 'cap2', 'cap3', 'tuyenhua']));
    expect(Content.i.level('cap1')!.lessons.length, greaterThanOrEqualTo(36));
    expect(Content.i.prayer('kinh_lay_cha')!.text, startsWith('Lạy Cha chúng con ở trên trời'));
    expect(Content.i.rosary.length, 4);
  });

  group('Lịch phụng vụ', () {
    test('Ngày Phục Sinh', () {
      expect(Liturgy.easter(2024), DateTime(2024, 3, 31));
      expect(Liturgy.easter(2025), DateTime(2025, 4, 20));
      expect(Liturgy.easter(2026), DateTime(2026, 4, 5));
      expect(Liturgy.easter(2027), DateTime(2027, 3, 28));
    });
    test('Chúa Nhật I Mùa Vọng', () {
      expect(Liturgy.advent1(2025), DateTime(2025, 11, 30));
      expect(Liturgy.advent1(2026), DateTime(2026, 11, 29));
      expect(Liturgy.advent1(2022), DateTime(2022, 11, 27));
    });
    test('Năm A/B/C và I/II', () {
      expect(Liturgy.sundayCycle(DateTime(2026, 10, 12)), 'A');
      expect(Liturgy.sundayCycle(DateTime(2026, 12, 6)), 'B');
      expect(Liturgy.sundayCycle(DateTime(2025, 6, 1)), 'C');
      expect(Liturgy.weekdayCycle(DateTime(2026, 10, 12)), 'II');
    });
    test('Ngày thường Thường Niên màu xanh, tuần 28', () {
      final d = Liturgy.of(DateTime(2026, 10, 12));
      expect(d.season, Season.ordinary);
      expect(d.week, 28);
      expect(d.color, LitColor.green);
      expect(d.month?.month, 10);
    });
    test('Chúa Nhật trổi vượt lễ nhớ, nhưng nhường lễ kính Chúa', () {
      final sun = Liturgy.of(DateTime(2026, 10, 4)); // CN XXVII Thường Niên, trùng lễ nhớ Thánh Phanxicô
      expect(sun.feast, isNull);
      expect(sun.headline, 'Chúa Nhật XXVII Thường Niên');
      expect(Liturgy.of(DateTime(2025, 9, 14)).feast?.name, contains('Thánh Giá')); // CN trùng Suy tôn Thánh Giá
    });
    test('Mùa Chay, Phục Sinh, Vọng, Giáng Sinh', () {
      expect(Liturgy.of(DateTime(2026, 2, 18)).feast?.name, 'Thứ Tư Lễ Tro');
      expect(Liturgy.of(DateTime(2026, 3, 1)).season, Season.lent);
      expect(Liturgy.of(DateTime(2026, 4, 5)).season, Season.easter);
      expect(Liturgy.of(DateTime(2026, 5, 24)).color, LitColor.red); // Hiện Xuống
      expect(Liturgy.of(DateTime(2026, 12, 13)).color, LitColor.rose); // CN III Mùa Vọng
      expect(Liturgy.of(DateTime(2026, 12, 25)).season, Season.christmas);
      expect(Liturgy.of(DateTime(2026, 11, 24)).feast?.name, 'Các Thánh Tử Đạo Việt Nam');
      expect(Liturgy.of(DateTime(2026, 2, 18)).special, 'Mùng Hai Tết — Kính nhớ ông bà tổ tiên');
    });
  });

  test('Hộp Leitner: đúng lên ngăn, chưa nhớ lùi 1 ngăn', () {
    final today = DateTime(2026, 10, 12);
    var s = Leitner.review(null, true, today);
    expect(s.box, 2);
    s = Leitner.review(s, true, today);
    expect(s.box, 3);
    expect(s.due, '2026-10-16');
    s = Leitner.review(s, false, today);
    expect(s.box, 2);
    s = Leitner.review(s, false, today);
    s = Leitner.review(s, false, today);
    expect(s.box, 1);
  });

  test('Chuỗi tuần có "ngày ân sủng" và vườn nho chỉ lớn lên', () async {
    await setUpApp(group: AgeGroup.chungNhan, today: DateTime(2026, 10, 12));
    final s = AppState.i;
    // Tuần trước cầu nguyện 4/7 ngày → đạt mục tiêu 4.
    for (final d in [5, 6, 8, 10]) {
      s.clock = () => DateTime(2026, 10, d);
      s.completeEncounter(morning: true);
    }
    s.clock = () => DateTime(2026, 10, 12);
    expect(s.weekStreak(), 1);
    final before = s.garden.growth;
    s.completeEncounter(morning: false);
    expect(s.garden.growth, greaterThanOrEqualTo(before));
    expect(s.progress.badges.containsKey('first_encounter'), isTrue);
  });
}
