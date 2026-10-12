// Khối dùng chung cho module gia đình — "Lớp của con" (lib/features/parent_class).
//
// Riêng tư: module này chỉ ĐỌC snapshot lớp/giáo xứ đã đệm (Sync.i.links) và ghi vào hồ sơ trên máy.
// Không đưa nhật ký, ý nguyện riêng, tiến độ học… vào bất kỳ op nào (chỉ đếm hoa ẩn danh — basket_reporter.dart).
import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/liturgy.dart';
import '../../core/models.dart';
import '../../core/profile.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';

ChildProfile? profileById(String? id) {
  for (final p in AppState.i.profiles) {
    if (p.id == id) return p;
  }
  return null;
}

/// Hồ sơ đã liên kết lớp (có đủ mã lớp, mã cá nhân, máy chủ).
bool isLinked(ChildProfile? p) {
  if (p == null) return false;
  try {
    return Sync.i.links.isLinked(p);
  } catch (_) {
    return false;
  }
}

/// "Lớp của con" từ bản đệm (không gọi mạng); null nếu chưa liên kết / chưa tải.
MyClassView? viewOf(ChildProfile? p) {
  if (p == null) return null;
  try {
    return Sync.i.links.view(p);
  } catch (_) {
    return null;
  }
}

List<ChildProfile> linkedProfiles() => AppState.i.profiles.where(isLinked).toList();

/// Tắt hoạt cảnh khi máy bật "giảm chuyển động" hoặc phụ huynh tắt trong cài đặt.
bool familyMotionOff(BuildContext context) => MediaQuery.of(context).disableAnimations || AppState.i.reduceMotion;

/// Sự kiện áp dụng cho lớp: toàn xứ, khối của lớp, hoặc chính lớp.
bool eventApplies(CalEvent e, ClassInfo lop) {
  final s = e.phamVi.trim().toUpperCase();
  return s.isEmpty ||
      s == 'ALL' ||
      s == lop.ma.toUpperCase() ||
      (lop.maKhoi.isNotEmpty && s == lop.maKhoi.toUpperCase());
}

/// Lịch của lớp (xứ + khối + lớp), bỏ trùng, sắp theo ngày.
List<CalEvent> classCalendar(MyClassView v) {
  final seen = <String>{};
  return [
    for (final e in v.calendar)
      if (eventApplies(e, v.snap.lop) && seen.add('${e.ngay}|${e.loai}|${e.tieuDe}')) e,
  ];
}

/// Tin còn hạn (het_han trống hoặc ≥ hôm nay).
List<BulletinItem> activeBulletins(MyClassView v, DateTime today) {
  final t = ymd(today);
  return v.bulletins.where((b) => b.hetHan.isEmpty || b.hetHan.compareTo(t) >= 0).toList();
}

/// Ý cầu nguyện chung của lớp còn hạn (#46).
List<ClassIntention> activeIntentions(MyClassView v, DateTime today) {
  final t = ymd(today);
  return v.snap.yNguyen
      .where((y) => y.noiDung.trim().isNotEmpty && (y.hetHan.isEmpty || y.hetHan.compareTo(t) >= 0))
      .toList();
}

String dm(DateTime d) => '${d.day}/${d.month}';
String dmy(DateTime d) => '${d.day}/${d.month}/${d.year}';
String hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// "Chúa Nhật 18/10".
String dayLabel(DateTime d) => '${weekdayName(d)} ${dm(d)}';

/// "2026-10-18" → "18/10" (giữ nguyên nếu sai dạng).
String ymdShort(String s) {
  try {
    return dm(parseYmd(s));
  } catch (_) {
    return s;
  }
}

String eventEmoji(String loai) => switch (loai) {
      'hoc' => '📚',
      'nghi' => '🏖️',
      'thi' => '📝',
      'le_trong' => '✨',
      'trai' => '⛺',
      'bi_tich' => '🕊️',
      'han_nop' => '📮',
      _ => '📌',
    };

/// Hiển thị một trạng thái điểm danh: màu + ký hiệu chữ (không chỉ dựa vào màu).
class AttStyle {
  final String code;
  final String label;
  final Color color;
  const AttStyle(this.code, this.label, this.color);
}

AttStyle attStyle(String code) => switch (code.toUpperCase()) {
      'C' => const AttStyle('C', 'Có mặt', AppColors.leaf),
      'T' => const AttStyle('T', 'Đi trễ', Color(0xFFD08A1E)),
      'P' => const AttStyle('P', 'Vắng có phép', Color(0xFF3E8ED0)),
      'V' => const AttStyle('V', 'Vắng', AppColors.rose),
      _ => const AttStyle('–', 'Chưa ghi', Color(0xFF9A93AE)),
    };

String scoreKindLabel(String loai) => switch (loai) {
      'mieng' => 'Kiểm tra miệng',
      '15p' => 'Kiểm tra 15 phút',
      '1t' => 'Kiểm tra 1 tiết',
      'hk' => 'Thi học kỳ',
      'hanh_kiem' => 'Hạnh kiểm',
      _ => loai,
    };

String conductLabel(String hk) => switch (hk.toUpperCase()) {
      'T' => 'Tốt',
      'K' => 'Khá',
      'TB' => 'Trung bình',
      'Y' => 'Cần cố gắng',
      _ => hk,
    };

String fmtScore(num d) => d == d.roundToDouble() ? d.toInt().toString() : d.toString().replaceAll('.', ',');

/// Các máy chủ giáo xứ đã biết trên máy (từ hồ sơ anh/chị em đã liên kết + máy GLV) — cho ô nhập tay.
List<String> knownServers() {
  final out = <String>[];
  for (final p in AppState.i.profiles) {
    final s = p.classServer;
    if (s != null && s.isNotEmpty && !out.contains(s)) out.add(s);
  }
  final dev = Sync.i.config?.server;
  if (dev != null && dev.isNotEmpty && !out.contains(dev)) out.add(dev);
  return out;
}

/// Tên giáo xứ của một máy chủ (từ snapshot công khai đã đệm), hoặc rút gọn URL.
String serverLabel(String server) {
  try {
    final pub = Sync.i.snapshots.cachedPublic(server);
    if (pub != null && pub.tenXu.isNotEmpty) return pub.tenXu;
  } catch (_) {}
  if (Sync.i.config?.server == server && Sync.i.config!.tenXu.isNotEmpty) return Sync.i.config!.tenXu;
  final u = Uri.tryParse(server);
  if (u == null) return server;
  final path =
      u.pathSegments.length >= 3 ? '…${u.pathSegments[2].substring(0, u.pathSegments[2].length.clamp(0, 6))}…' : '';
  return '${u.host}$path';
}

/// Cách gọi trong câu chữ theo hồ sơ: 🐑 "bé Na", 🕊️ "con", 🔥 "bạn".
String childCall(ChildProfile p) => switch (p.ageGroup) {
      AgeGroup.chienCon => p.name.isEmpty ? 'bé' : 'bé ${p.name}',
      AgeGroup.chungNhan => 'con',
      AgeGroup.monDe => 'bạn',
    };

/// Bài trong lessons.json theo id ở lịch lớp; null nếu không có.
Lesson? lessonOf(String bai) => bai.trim().isEmpty ? null : Content.i.lesson(bai.trim());

/// Khung thẻ mềm (giống phong cách TapCard) cho nội dung nhiều dòng.
class FamilyPanel extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  const FamilyPanel({super.key, required this.child, required this.color, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        color: dark ? Color.lerp(const Color(0xFF221D30), color, .12) : Color.lerp(Colors.white, color, .07),
        border: Border.all(color: color.withValues(alpha: .22)),
        boxShadow:
            dark ? null : [BoxShadow(color: color.withValues(alpha: .10), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: child,
    );
  }
}

/// Chữ phụ màu nhạt theo theme.
TextStyle? softText(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return Theme.of(context).textTheme.bodyMedium?.copyWith(color: dark ? Colors.white70 : AppColors.inkSoft);
}
