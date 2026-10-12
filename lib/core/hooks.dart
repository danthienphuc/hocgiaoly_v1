import 'package:flutter/widgets.dart';

import 'models.dart';
import 'profile.dart';

typedef SlotBuilder = List<Widget> Function(BuildContext context);

/// Điểm cắm để các module (đồng bộ lớp, giáo lý viên, quản trị, gia đình, chuẩn bị bí tích…)
/// chèn thẻ / mục vào màn hình sẵn có mà KHÔNG phải sửa các màn hình đó.
/// Mỗi module tự đăng ký trong hàm `registerXModule()` gọi từ main.dart.
class Hooks {
  Hooks._();

  /// Thẻ trên tab "Hôm nay" (sau "Bài học tuần này").
  static final homeCards = <SlotBuilder>[];

  /// Mục trong bảng hồ sơ (chạm avatar ở "Hôm nay"), trước "Khu phụ huynh".
  static final menuEntries = <SlotBuilder>[];

  /// Thẻ trên tab "Cầu nguyện" (sau "Lời Chúa của tuần").
  static final prayCards = <SlotBuilder>[];

  /// Ô trên tab "Học".
  static final learnTiles = <SlotBuilder>[];

  /// Ô trên tab "Khám phá".
  static final exploreTiles = <SlotBuilder>[];

  /// Mục trong khu phụ huynh (sau "Hồ sơ các con").
  static final parentSections = <SlotBuilder>[];

  /// Thêm vào cuối màn hình chào mừng (vd. "Tôi là giáo lý viên").
  static final onboardingExtras = <SlotBuilder>[];

  /// Ô trên trang chủ giáo lý viên (vd. "Quản trị xứ đoàn" cho admin).
  static final teacherHomeTiles = <SlotBuilder>[];

  /// Thêm vào màn bài học (trước "Bài này ở cấp khác").
  static final lessonExtras = <Widget Function(BuildContext context, Lesson lesson)>[];

  /// Thêm vào màn chi tiết một con trong khu phụ huynh.
  static final childDetail = <Widget Function(BuildContext context, ChildProfile profile)>[];

  /// Khung "Giỏ hoa của lớp" (#99) — null thì hiện khung "sắp có".
  static Widget Function(BuildContext context)? classBasketPanel;

  /// Màn hình gốc khi máy chưa có hồ sơ trẻ nhưng có vai trò khác (vd. máy chỉ dành cho GLV).
  static Widget Function(BuildContext context)? noProfileHome;

  /// Các Listenable mà gốc app cần lắng nghe thêm (vd. phiên GLV).
  static final rootListenables = <Listenable>[];

  /// Hàm chạy khi app mở / quay lại (vd. đồng bộ, cập nhật nội dung).
  static final onResume = <Future<void> Function()>[];

  static List<Widget> build(List<SlotBuilder> slots, BuildContext context) => [
        for (final s in slots) ...s(context),
      ];

  static void resetForTest() {
    homeCards.clear();
    menuEntries.clear();
    prayCards.clear();
    learnTiles.clear();
    exploreTiles.clear();
    parentSections.clear();
    onboardingExtras.clear();
    teacherHomeTiles.clear();
    lessonExtras.clear();
    childDetail.clear();
    classBasketPanel = null;
    noProfileHome = null;
    rootListenables.clear();
    onResume.clear();
  }
}
