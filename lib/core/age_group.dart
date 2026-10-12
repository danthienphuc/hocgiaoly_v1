import 'package:flutter/material.dart';

/// Ba hồ sơ lứa tuổi dùng chung cho cả bộ Hồng Ân và bộ Hiệp Thông
/// (xem idea/01-ho-so-lua-tuoi.md).
enum AgeGroup { chienCon, chungNhan, monDe }

extension AgeGroupX on AgeGroup {
  String get label => switch (this) {
        AgeGroup.chienCon => 'Chiên Con',
        AgeGroup.chungNhan => 'Chứng Nhân Nhỏ',
        AgeGroup.monDe => 'Môn Đệ',
      };

  String get emoji => switch (this) {
        AgeGroup.chienCon => '🐑',
        AgeGroup.chungNhan => '🕊️',
        AgeGroup.monDe => '🔥',
      };

  String get ages => switch (this) {
        AgeGroup.chienCon => '6–8 tuổi',
        AgeGroup.chungNhan => '9–11 tuổi',
        AgeGroup.monDe => '12–18 tuổi',
      };

  /// Cấp Hồng Ân tương ứng (id trong assets/content/lessons.json).
  String get defaultLevelId => switch (this) {
        AgeGroup.chienCon => 'cap1',
        AgeGroup.chungNhan => 'cap2',
        AgeGroup.monDe => 'cap3',
      };

  String get hiepThongStage => switch (this) {
        AgeGroup.chienCon => 'Thiếu nhi I (7–9)',
        AgeGroup.chungNhan => 'Thiếu nhi II (10–12)',
        AgeGroup.monDe => 'Thiếu niên I–II (13–18)',
      };

  String get sacramentGoal => switch (this) {
        AgeGroup.chienCon => 'Xưng tội & Rước Lễ Lần Đầu',
        AgeGroup.chungNhan => 'Thêm Sức',
        AgeGroup.monDe => 'Tuyên hứa Vào Đời',
      };

  /// Cách app xưng hô với trẻ.
  String get you => this == AgeGroup.monDe ? 'bạn' : 'con';
  String get youCap => this == AgeGroup.monDe ? 'Bạn' : 'Con';

  /// Độ dài gợi ý của "Phút Gặp Chúa" (phút).
  int get encounterMinutes => switch (this) {
        AgeGroup.chienCon => 3,
        AgeGroup.chungNhan => 5,
        AgeGroup.monDe => 8,
      };

  /// Nhân vật Thiên Thần Hộ Thủ chỉ xuất hiện với 2 hồ sơ nhỏ.
  bool get showMascot => this != AgeGroup.monDe;

  /// Với 🐑, mọi chữ đều có nút đọc to và chữ lớn hơn.
  bool get readAloudEverywhere => this == AgeGroup.chienCon;

  double get textScale => switch (this) {
        AgeGroup.chienCon => 1.15,
        AgeGroup.chungNhan => 1.05,
        AgeGroup.monDe => 1.0,
      };

  /// Tốc độ đọc TTS (0..1) — chậm hơn cho trẻ nhỏ.
  double get speechRate => switch (this) {
        AgeGroup.chienCon => 0.38,
        AgeGroup.chungNhan => 0.45,
        AgeGroup.monDe => 0.5,
      };

  /// Lời nhắc của 🐑 gửi tới phụ huynh (máy dùng chung).
  bool get remindersToParent => this == AgeGroup.chienCon;

  /// Phụ huynh chỉ xem được nội dung riêng tư nếu không phải 🔥.
  bool get parentCanReadJournal => this != AgeGroup.monDe;

  Color get seed => switch (this) {
        AgeGroup.chienCon => const Color(0xFFF2A65A),
        AgeGroup.chungNhan => const Color(0xFF3E8ED0),
        AgeGroup.monDe => const Color(0xFF7A5CFA),
      };

  /// Tên tab "Vườn" đổi theo tuổi.
  String get gardenTabLabel => this == AgeGroup.monDe ? 'Hành trình' : 'Vườn nho';

  static AgeGroup fromName(String? name) =>
      AgeGroup.values.firstWhere((g) => g.name == name, orElse: () => AgeGroup.chungNhan);
}
