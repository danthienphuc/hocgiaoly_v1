import 'package:flutter/foundation.dart';

import 'age_group.dart';
import 'app_state.dart';
import 'content.dart';
import 'profile.dart';

/// Chế độ xem thử (chỉ bản web, mở bằng `?demo=1|2|3`): tạo hồ sơ mẫu có vài tuần tiến độ
/// để giới thiệu app cho phụ huynh/GLV và để chụp màn hình kiểm tra giao diện.
class Demo {
  static int initialTab = 0;

  /// Màn mở sẵn khi vào app (chỉ dùng cho xem thử): encounter | evening.
  static String? openScreen;

  static Future<void> applyFromUrl() async {
    if (!kIsWeb) return;
    final q = Uri.base.queryParameters;
    initialTab = int.tryParse(q['tab'] ?? '') ?? 0;
    openScreen = q['open'];
    final d = q['demo'];
    if (d == null) return;
    final group = switch (d) {
      '1' => AgeGroup.chienCon,
      '3' => AgeGroup.monDe,
      _ => AgeGroup.chungNhan,
    };
    final s = AppState.i;
    for (final existing in s.profiles) {
      if (s.progressOf(existing.id).extra['demo'] == true && existing.ageGroup == group) {
        s.switchProfile(existing.id);
        return;
      }
    }
    final name = switch (group) { AgeGroup.chienCon => 'Bin', AgeGroup.chungNhan => 'An', AgeGroup.monDe => 'Minh' };
    final saint = switch (group) { AgeGroup.chienCon => 'Phêrô', AgeGroup.chungNhan => 'Maria', AgeGroup.monDe => 'Giuse' };
    final p = s.addProfile(name: name, group: group, saintName: saint);
    final pr = s.progress;
    pr.extra['demo'] = true;
    final today = s.today;
    // 3 tuần gần đây: cầu nguyện 5/7 ngày, vài việc lành, đi lễ Chúa Nhật.
    for (var k = 1; k <= 21; k++) {
      final d = today.subtract(Duration(days: k));
      if (k % 7 == 3 || k % 7 == 5) continue;
      final log = s.dayLog(d);
      log.morning = true;
      log.evening = k.isEven;
      log.deeds = k % 3 == 0 ? 1 : 0;
      if (d.weekday == DateTime.sunday) log.mass = true;
      pr.flowers.add(FlowerEvent(ymd(d), FlowerKind.prayer, 'Phút Gặp Chúa'));
      if (log.mass) pr.flowers.add(FlowerEvent(ymd(d), FlowerKind.mass, 'Thánh Lễ'));
    }
    final lv = s.level;
    if (lv != null) {
      for (final les in lv.lessons.take(6)) {
        pr.lessonsDone.add(les.id);
      }
      if (lv.lessons.length > 6) p.currentLessonId = lv.lessons[6].id;
    }
    pr.memorized.addAll(['dau_thanh_gia', 'kinh_lay_cha', 'kinh_kinh_mung']);
    for (final saintItem in Content.i.saints.take(5)) {
      pr.saints.add(saintItem.id);
    }
    pr.intentions.add(Intention(id: 'i1', text: 'Bà nội mau khỏi bệnh', created: ymd(today.subtract(const Duration(days: 9)))));
    pr.journal.add(JournalEntry(id: 'j1', date: ymd(today.subtract(const Duration(days: 1))), kind: 'gratitude', text: 'Mẹ nấu canh chua'));
    s.updateProfile(p);
    s.completeEncounter(morning: true);
  }
}
