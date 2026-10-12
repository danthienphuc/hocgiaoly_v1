// Mở màn từ bên ngoài: chạm thông báo (`review:<lessonId>`, `open:family`, `open:schoolPrayer`, `open:angelus`)
// và đường dẫn phiếu liên kết trên web (`https://<pwa>/#link=…` → hỏi PIN phụ huynh → màn liên kết).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app.dart' show rootNavigatorKey;
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/notifications.dart';
import '../../core/sync/sync.dart';
import '../../ui/widgets.dart';
import '../family/family_prayer.dart';
import '../kids_extras/angelus.dart';
import '../kids_extras/school_prayer.dart';
import '../learn/lesson_screen.dart';
import 'link_class.dart';

class FamilyRouter {
  FamilyRouter._();

  /// Phiếu liên kết nhận từ đường dẫn web, chờ giao diện sẵn sàng.
  static LinkPayload? pendingLink;
  static bool _scheduled = false;

  /// `https://<pwa>/#link=HGL1%7CL%7C…` → phiếu liên kết; null nếu không phải.
  static LinkPayload? linkFromUri(Uri uri) {
    if (!uri.fragment.startsWith(QrKind.webFragment)) return null;
    final p = LinkPayload.parse(uri.toString());
    return p != null && p.kind == LinkKind.link ? p : null;
  }

  /// Gọi lúc mở app (bản web): đọc `Uri.base.fragment`.
  static void captureWebLink(Uri uri) {
    if (!kIsWeb) return;
    final p = linkFromUri(uri);
    if (p == null) return;
    pendingLink = p;
    schedule();
  }

  /// ReminderService.pendingOpen vừa đổi.
  static void onPendingOpen() {
    if (ReminderService.i.pendingOpen.value != null) schedule();
  }

  /// Chờ navigator gốc + hồ sơ sẵn sàng rồi mở màn (thử lại tối đa ~20 giây).
  static void schedule([int attempt = 0]) {
    if (_scheduled && attempt == 0) return;
    _scheduled = true;
    Timer(Duration(milliseconds: attempt == 0 ? 50 : 500), () {
      final nav = rootNavigatorKey.currentState;
      if (nav == null || AppState.i.active == null) {
        if (attempt < 40) {
          schedule(attempt + 1);
        } else {
          _scheduled = false;
        }
        return;
      }
      _scheduled = false;
      unawaited(handle(nav));
    });
  }

  /// Mở màn đang chờ trên [nav].
  static Future<void> handle(NavigatorState nav) async {
    final open = ReminderService.i.pendingOpen.value;
    if (open != null) {
      ReminderService.i.pendingOpen.value = null;
      final page = pageFor(open);
      if (page != null) nav.push(MaterialPageRoute(builder: (_) => page));
    }
    final link = pendingLink;
    if (link != null) {
      pendingLink = null;
      // Đã liên kết đúng phiếu này rồi thì thôi.
      final already = AppState.i.profiles.any((p) =>
          p.classCode == link.classCode.toString() && PersonalCode.normalize(p.personalCode) == link.personalCode);
      if (already) return;
      final ctx = nav.overlay?.context;
      if (ctx == null || !ctx.mounted) return;
      final ok = await askParentPin(ctx, reason: 'Liên kết hồ sơ con với lớp giáo lý');
      if (ok) nav.push(MaterialPageRoute(builder: (_) => LinkClassScreen(initial: link)));
    }
  }

  /// Màn tương ứng với nội dung thông báo; null nếu không biết.
  static Widget? pageFor(String open) {
    if (open.startsWith('review:')) {
      final id = open.substring('review:'.length);
      return Content.i.lesson(id) == null ? null : LessonScreen(lessonId: id, initialStep: 1);
    }
    return switch (open) {
      'open:family' => const FamilyPrayerScreen(),
      'open:schoolPrayer' => const SchoolPrayerScreen(),
      'open:angelus' => const AngelusScreen(),
      _ => null,
    };
  }
}
