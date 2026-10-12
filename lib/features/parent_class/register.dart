// Module gia đình — "Lớp của con", nhắc nhở theo giáo xứ, cập nhật nội dung (#36–#46, #48, #49, #99, #15, #20b).
// Chỉ cắm vào app qua lib/core/hooks.dart; dữ liệu lớp đọc từ Sync.i.links (lib/core/sync).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/hooks.dart';
import '../../core/notifications.dart';
import '../../core/ota/content_updater.dart';
import '../../core/sync/sync.dart';
import 'basket_reporter.dart';
import 'class_basket.dart';
import 'class_prayers.dart';
import 'family_router.dart';
import 'home_cards.dart';
import 'lesson_video.dart';
import 'parent_sections.dart';
import 'parish_source.dart';

Listenable? _hookedLinks;
bool _hookedOpen = false;

/// Đăng ký module lớp của con (gia đình) vào app (điểm cắm trong lib/core/hooks.dart). Gọi một lần từ main.dart.
void registerFamilyModule() {
  // ── Hôm nay / Cầu nguyện / Khu phụ huynh / hồ sơ con / bài học / giỏ hoa ──
  Hooks.homeCards.add((context) => const [FamilyHomeCards()]);
  Hooks.prayCards.add((context) => const [FamilyPrayCards()]);
  Hooks.parentSections.add((context) => const [FamilyParentSection()]);
  Hooks.childDetail.add((context, p) => ChildClassSection(key: ValueKey('family-child-${p.id}'), profileId: p.id));
  Hooks.lessonExtras
      .add((context, lesson) => LessonVideoTiles(key: ValueKey('family-video-${lesson.id}'), lesson: lesson));
  Hooks.classBasketPanel = (context) => const ClassBasketPanel();

  // ── Lời nhắc theo giáo xứ: dựng từ snapshot đã đệm; snapshot đổi (ver) → tự lập lại lịch ──
  ReminderService.parishSource = const FamilyParishSource();
  final links = Sync.i.links;
  if (!identical(_hookedLinks, links)) {
    _hookedLinks?.removeListener(ReminderService.i.refreshIfChanged);
    links.addListener(ReminderService.i.refreshIfChanged);
    _hookedLinks = links;
  }
  if (!_hookedOpen) {
    _hookedOpen = true;
    ReminderService.i.pendingOpen.addListener(FamilyRouter.onPendingOpen);
  }

  // ── Mở app bằng đường dẫn phiếu liên kết trên web (#link=…) ──
  try {
    FamilyRouter.captureWebLink(Uri.base);
  } catch (_) {}

  // ── Cập nhật nội dung (#49): nạp bản OTA đã cài; gốc app dựng lại khi nạp xong ──
  Hooks.rootListenables.add(ContentUpdater.i.revision);
  unawaited(() async {
    try {
      // main.dart thường đã nạp trước khung hình đầu; ở đây chỉ là đường dự phòng.
      if (!ContentUpdater.i.appliedThisSession) await ContentUpdater.i.applyAtStartup();
    } catch (e) {
      debugPrint('Không nạp được nội dung cập nhật: $e');
    }
    await VideoCatalog.load();
  }());

  // ── Mở lại app: góp hoa ẩn danh của tuần trước (nếu phụ huynh bật), tự kiểm tra nội dung mới ──
  Hooks.onResume.add(_onResume);
  _whenSyncReady(() {
    // Bản đệm snapshot vừa đọc được → lập lại lịch nhắc nếu lịch lớp khác lần trước.
    ReminderService.i.refreshIfChanged();
    unawaited(_onResume());
  });
}

Future<void> _onResume() async {
  try {
    await BasketReporter.i.run();
  } catch (e) {
    debugPrint('Góp hoa giỏ lớp: $e');
  }
  try {
    await ContentUpdater.i.maybeAutoCheck();
  } catch (e) {
    debugPrint('Kiểm tra nội dung mới: $e');
  }
}

/// Chạy [f] một lần khi lõi đồng bộ đã nạp xong (registerSyncModule khởi động bất đồng bộ).
void _whenSyncReady(VoidCallback f) {
  final s = Sync.i;
  if (s.ready) {
    f();
    return;
  }
  late VoidCallback l;
  l = () {
    if (!s.ready) return;
    s.revision.removeListener(l);
    f();
  };
  s.revision.addListener(l);
}
