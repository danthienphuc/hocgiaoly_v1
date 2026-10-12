import 'package:flutter/material.dart';

import '../../core/hooks.dart';
import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_home.dart';
import 'link_slips_screen.dart';

/// Đăng ký module quản trị xứ đoàn vào app (điểm cắm trong lib/core/hooks.dart). Gọi một lần từ main.dart.
///
/// Trang chủ giáo lý viên hiện:
/// - "Quản trị xứ đoàn" (chỉ khi `Sync.i.auth.isAdmin`) → [AdminHomeScreen] (#31–#36).
/// - "In phiếu liên kết gia đình" cho MỌI GLV (lớp mình) → [LinkSlipsScreen] (#48).
void registerAdminModule() {
  Hooks.teacherHomeTiles.add((context) {
    final s = Sync.i;
    if (!s.configured || s.auth.me == null) return const [];
    final isAdmin = s.auth.isAdmin;
    final mine = s.teacher.myClasses;
    return [
      if (isAdmin)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TapCard(
            key: const ValueKey('tile-admin'),
            emoji: '🏛️',
            title: 'Quản trị xứ đoàn',
            subtitle: 'Tổ chức, lịch năm học, xét bí tích, sổ bộ, bảng tin',
            color: AppColors.grape,
            onTap: () => pushPage(context, const AdminHomeScreen()),
          ),
        ),
      if (isAdmin || mine.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TapCard(
            key: const ValueKey('tile-link-slips'),
            emoji: '🔗',
            title: 'In phiếu liên kết gia đình',
            subtitle: 'Mã QR để phụ huynh mở "Lớp của con"',
            color: const Color(0xFF2BB3A6),
            compact: true,
            onTap: () => pushPage(context, const LinkSlipsScreen()),
          ),
        ),
    ];
  });
}
