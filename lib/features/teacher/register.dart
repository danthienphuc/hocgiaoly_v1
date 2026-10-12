import 'package:flutter/material.dart';

import '../../core/hooks.dart';
import '../../core/sync/sync.dart';
import '../../ui/widgets.dart';
import 'teacher_gate.dart';
import 'teacher_store.dart';

export 'teacher_gate.dart' show NoProfileHome, TeacherGate, openTeacherArea;

/// Đăng ký module giáo lý viên vào app (điểm cắm trong lib/core/hooks.dart). Gọi một lần từ main.dart.
void registerTeacherModule() {
  // Bảng hồ sơ ở "Hôm nay": "Khu giáo lý viên".
  Hooks.menuEntries.add((context) {
    final s = Sync.i;
    final me = s.auth.me;
    final subtitle = !s.configured
        ? 'Điểm danh, sổ điểm, soạn bài, trình chiếu…'
        : (s.auth.state == TeacherAuthState.signedOut || me == null ? s.config!.tenXu : '${me.ten} · ${me.ma}');
    return [
      TapCard(
        key: const ValueKey('menu-teacher'),
        emoji: '🧑‍🏫',
        title: 'Khu giáo lý viên',
        subtitle: subtitle,
        compact: true,
        onTap: () {
          final nav = Navigator.of(context);
          nav.pop();
          openTeacherArea(nav);
        },
      ),
    ];
  });

  // Màn chào: "Tôi là giáo lý viên".
  Hooks.onboardingExtras.add((context) => [
        const SizedBox(height: 12),
        TapCard(
          key: const ValueKey('onboarding-teacher'),
          emoji: '🧑‍🏫',
          title: 'Tôi là giáo lý viên',
          subtitle: 'Điểm danh, sổ điểm, giáo án — kết nối máy chủ giáo xứ',
          compact: true,
          onTap: () => openTeacherArea(Navigator.of(context), toRoot: true),
        ),
      ]);

  // Máy chỉ dùng cho GLV: chưa có hồ sơ trẻ nhưng đã kết nối + có phiên GLV → vào thẳng khu GLV.
  Hooks.noProfileHome = (context) => const NoProfileHome();

  TeacherStore.i.attach();
}
