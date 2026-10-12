import 'content.dart';
import 'profile.dart';

/// Ngữ cảnh để xét huy hiệu cột mốc (#103). Huy hiệu mừng một cột mốc, không phải để so sánh.
class BadgeContext {
  final Progress p;
  final int weekStreak;
  final int bestWeekStreak;
  final int prayerDays;
  final int massDays;
  final int deeds;
  final int versesMemorized;
  const BadgeContext({
    required this.p,
    required this.weekStreak,
    required this.bestWeekStreak,
    required this.prayerDays,
    required this.massDays,
    required this.deeds,
    required this.versesMemorized,
  });
}

class BadgeDef {
  final String id;
  final String emoji;
  final String title;
  final String description;
  final bool Function(BadgeContext c) earned;
  const BadgeDef(this.id, this.emoji, this.title, this.description, this.earned);
}

int _vnSaints(Progress p) => p.saints.where((id) => Content.i.saint(id)?.vietnamese ?? false).length;

final List<BadgeDef> badgeDefs = [
  BadgeDef('first_encounter', '🌱', 'Hạt giống đầu tiên', 'Lần đầu dành Phút Gặp Chúa', (c) => c.prayerDays >= 1),
  BadgeDef('week_1', '⭐', 'Một tuần bên Chúa', 'Hoàn thành mục tiêu cầu nguyện của một tuần', (c) => c.bestWeekStreak >= 1),
  BadgeDef('week_4', '🌟', 'Bốn tuần trung thành', '4 tuần liền giữ thói quen cầu nguyện', (c) => c.bestWeekStreak >= 4),
  BadgeDef('week_12', '🏅', 'Mùa trung tín', '12 tuần liền giữ thói quen cầu nguyện', (c) => c.bestWeekStreak >= 12),
  BadgeDef('days_30', '☀️', '30 ngày cầu nguyện', 'Đã cầu nguyện 30 ngày (không cần liên tiếp)', (c) => c.prayerDays >= 30),
  BadgeDef('mass_4', '⛪', 'Bạn của Thánh Lễ', 'Ghi nhận 4 lần tham dự Thánh Lễ', (c) => c.massDays >= 4),
  BadgeDef('mass_12', '🍞', 'Đói khát Thánh Thể', 'Ghi nhận 12 lần tham dự Thánh Lễ', (c) => c.massDays >= 12),
  BadgeDef('memorize_1', '🧠', 'Thuộc lòng', 'Thuộc kinh hoặc câu Lời Chúa đầu tiên', (c) => c.p.memorized.isNotEmpty),
  BadgeDef('sign_cross', '✝️', 'Dấu Thánh Giá', 'Thuộc Dấu Thánh Giá', (c) => c.p.memorized.contains('dau_thanh_gia')),
  BadgeDef('our_father', '🙏', 'Lời kinh Chúa dạy', 'Thuộc Kinh Lạy Cha', (c) => c.p.memorized.contains('kinh_lay_cha')),
  BadgeDef('hail_mary', '🌹', 'Con của Mẹ', 'Thuộc Kinh Kính Mừng', (c) => c.p.memorized.contains('kinh_kinh_mung')),
  BadgeDef('creed', '📜', 'Tuyên xưng đức tin', 'Thuộc Kinh Tin Kính', (c) => c.p.memorized.contains('kinh_tin_kinh')),
  BadgeDef('commandments', '🪨', 'Hai bảng đá', 'Thuộc Kinh Mười Điều Răn', (c) => c.p.memorized.contains('kinh_muoi_dieu_ran')),
  BadgeDef('beatitudes', '⛰️', 'Bài giảng trên núi', 'Thuộc Kinh Tám Mối Phúc Thật', (c) => c.p.memorized.contains('kinh_tam_moi_phuc_that')),
  BadgeDef('verses_10', '📖', 'Mười câu Lời Chúa', 'Thuộc 10 câu Lời Chúa', (c) => c.versesMemorized >= 10),
  BadgeDef('verses_40', '📚', 'Kho tàng Lời Chúa', 'Thuộc 40 câu Lời Chúa', (c) => c.versesMemorized >= 40),
  BadgeDef('lessons_5', '🎒', 'Chăm học giáo lý', 'Học xong 5 bài giáo lý', (c) => c.p.lessonsDone.length >= 5),
  BadgeDef('lessons_20', '🎓', 'Môn đệ chăm chỉ', 'Học xong 20 bài giáo lý', (c) => c.p.lessonsDone.length >= 20),
  BadgeDef('deeds_10', '🤝', 'Bàn tay yêu thương', 'Làm 10 việc lành', (c) => c.deeds >= 10),
  BadgeDef('deeds_50', '💪', 'Chứng nhân bác ái', 'Làm 50 việc lành', (c) => c.deeds >= 50),
  BadgeDef('flowers_50', '💐', 'Giỏ hoa đầy', 'Góp 50 bông hoa thiêng', (c) => c.p.flowers.length >= 50),
  BadgeDef('offering_1', '🎁', 'Dâng hoa', 'Lần đầu dâng giỏ hoa thiêng', (c) => c.p.offerings.isNotEmpty),
  BadgeDef('saints_10', '👼', 'Bạn của các thánh', 'Mở 10 thẻ các thánh', (c) => c.p.saints.length >= 10),
  BadgeDef('saints_vn_5', '🇻🇳', 'Hậu duệ tử đạo', 'Mở 5 thẻ Thánh Tử Đạo Việt Nam', (c) => _vnSaints(c.p) >= 5),
  BadgeDef('gratitude_7', '🫙', 'Lọ biết ơn', 'Ghi 7 điều biết ơn', (c) => c.p.journal.where((e) => e.kind == 'gratitude').length >= 7),
  BadgeDef('answered', '💌', 'Chúa đã nhận lời', 'Đánh dấu một ý nguyện được nhận lời', (c) => c.p.intentions.any((i) => i.answered != null)),
  BadgeDef('stations', '🪵', 'Đàng Thánh Giá', 'Đi hết 14 chặng Đàng Thánh Giá', (c) => c.p.extra['stationsDone'] == true),
  BadgeDef('rosary_7', '📿', 'Tràng hoa dâng Mẹ', 'Lần hạt Mân Côi 7 ngày', (c) => c.p.flowers.where((f) => f.kind == FlowerKind.rosary).length >= 7),
  BadgeDef('lent_40', '🫘', 'Lọ hạt hy sinh', 'Bỏ 40 hạt hy sinh vào lọ Mùa Chay', (c) => c.p.lentBeans.values.fold(0, (a, b) => a + b) >= 40),
  BadgeDef('advent_4', '🕯️', 'Vòng nến Mùa Vọng', 'Thắp đủ 4 nến Mùa Vọng', (c) => (c.p.extra['adventCandles'] as num? ?? 0) >= 4),
];

BadgeDef? badgeById(String id) {
  for (final b in badgeDefs) {
    if (b.id == id) return b;
  }
  return null;
}
