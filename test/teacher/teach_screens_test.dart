import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/teacher/activities.dart';
import 'package:hocgiaoly_v1/features/teacher/exam.dart';
import 'package:hocgiaoly_v1/features/teacher/lesson_plan.dart';
import 'package:hocgiaoly_v1/features/teacher/present_lesson.dart';
import 'package:hocgiaoly_v1/features/teacher/teacher_store.dart';
import 'package:hocgiaoly_v1/features/teacher/training.dart';
import 'package:hocgiaoly_v1/features/learn/learn_common.dart' show cleanText;

import 'teacher_env.dart';

const landscape = Size(844, 390);

void main() {
  final presentSizes = {...sizes, '844×390 (ngang)': landscape};
  for (final e in presentSizes.entries) {
    testWidgets('#25 trình chiếu ở ${e.key}: tựa → Lời Chúa → câu hỏi (chạm hiện đáp) → … → giỏ hoa, ý nguyện, kinh; phím ←/→', (tester) async {
      await prepareTeacher(tester);
      final platform = mockPlatform(tester);
      final les = Content.i.lesson('cap2_b06')!;
      await pumpScreen(
        tester,
        const PresentLessonScreen(
          lessonId: 'cap2_b06',
          prayerId: 'kinh_sang_danh',
          basket: BasketSummary(tong: 35, theoLoai: {'prayer': 23, 'mass': 2}, nguoiGop4Tuan: 6, hien: true),
          classIntentions: [ClassIntention(id: 'yn001', noiDung: 'Cầu cho các bạn trong lớp đang ốm mau khoẻ.')],
        ),
        size: e.value,
      );
      await settle(tester);
      expect(platform.any((c) => c.method == 'SystemChrome.setPreferredOrientations'), isTrue, reason: 'xin xoay ngang');
      expect(find.text(les.title), findsOneWidget);
      expect(find.textContaining('1/'), findsOneWidget);
      // Phím → sang Lời Chúa.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      expect(find.text('“${les.verse!.text}”'), findsOneWidget);
      expect(find.text('Mt 17,22'), findsOneWidget);
      // Chạm bên phải → câu hỏi 1, chạm lần nữa → hiện đáp án.
      final area = tester.getRect(find.byKey(const ValueKey('present-area')));
      await tester.tapAt(Offset(area.right - 40, area.center.dy));
      await settle(tester);
      expect(find.text(cleanText(les.qa.first.q)), findsOneWidget);
      expect(find.text('👆 Chạm để xem đáp án'), findsOneWidget);
      await tester.tapAt(Offset(area.right - 40, area.center.dy));
      await settle(tester);
      expect(find.text(cleanText(les.qa.first.a)), findsOneWidget);
      // Chạm bên trái → ẩn đáp án; ← → câu trước.
      await tester.tapAt(Offset(area.left + 30, area.center.dy));
      await settle(tester);
      expect(find.text('👆 Chạm để xem đáp án'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await settle(tester);
      expect(find.text('“${les.verse!.text}”'), findsOneWidget);
      // Đi hết các slide.
      final seen = <String>{};
      for (var i = 0; i < 30; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await settle(tester, 5);
        for (final t in ['Quyết tâm sống', 'Ý cầu nguyện của lớp', 'Giỏ hoa của lớp', 'Kinh Sáng Danh']) {
          if (find.textContaining(t).evaluate().isNotEmpty) seen.add(t);
        }
        expect(tester.takeException(), isNull);
      }
      expect(seen, {'Quyết tâm sống', 'Ý cầu nguyện của lớp', 'Giỏ hoa của lớp', 'Kinh Sáng Danh'});
      expect(find.textContaining('Cả lớp đã dâng Chúa 35 bông hoa'), findsNothing, reason: 'đang ở slide kinh cuối');
      await tester.tap(find.byTooltip('Đóng trình chiếu'));
      await settle(tester);
    });
  }

  for (final e in sizes.entries) {
    group('ở ${e.key}', () {
      testWidgets('#25 chuẩn bị trình chiếu: bài theo lịch lớp, công tắc giỏ hoa / ý nguyện', (tester) async {
        await prepareTeacher(tester);
        mockPlatform(tester);
        await pumpScreen(tester, const PresentSetupScreen(), size: e.value);
        await settle(tester);
        expect(find.text('Bài 6 · Cuộc khổ nạn của Chúa Giêsu'), findsOneWidget, reason: 'lịch lớp 18/10: cap2_b06');
        expect(find.text('Chiếu giỏ hoa của lớp'), findsOneWidget);
        expect(find.textContaining('Tổng 35 bông'), findsOneWidget);
        await scrollThrough(tester);
        await tester.tap(find.text('Bắt đầu trình chiếu'));
        await settle(tester);
        expect(find.byType(PresentLessonScreen), findsOneWidget);
      });

      testWidgets('#26 kho sinh hoạt: bản nháp + mục đã duyệt từ máy chủ; lọc loại / lứa tuổi; đề xuất → activity.put', (tester) async {
        final env = await prepareTeacher(tester);
        await pumpScreen(tester, const ActivitiesScreen(), size: e.value);
        await realWait(tester);
        await settle(tester);
        expect(find.textContaining('Bản nháp — cần GLV duyệt'), findsOneWidget);
        final total = (await tester.runAsync(loadActivities))!.items.length + 1;
        expect(find.text('$total sinh hoạt'), findsOneWidget);
        expect(find.text('Trò chơi đã duyệt của xứ'), findsOneWidget);
        await tapChip(tester, '🎵 Bài hát');
        await settle(tester);
        expect(find.text('6 sinh hoạt'), findsOneWidget);
        expect(find.text('Kinh Hòa Bình'), findsOneWidget);
        await tapVisible(tester, find.text('Kinh Hòa Bình'));
        await settle(tester);
        expect(find.textContaining('Lời bài hát: xem sách hát'), findsWidgets);
        Navigator.of(tester.element(find.textContaining('🎵 Kinh Hòa Bình'))).pop();
        await settle(tester);
        await tapChip(tester, 'Mọi loại');
        await tapChip(tester, '6–8 tuổi');
        await settle(tester);
        expect(find.text('Kinh Hòa Bình'), findsNothing, reason: 'Kinh Hòa Bình cho 9+');
        await tester.tap(find.byTooltip('Đề xuất sinh hoạt'));
        await settle(tester);
        await tester.enterText(find.widgetWithText(TextField, 'Tên sinh hoạt'), 'Trò chơi Noel');
        await settle(tester, 3);
        await tester.ensureVisible(find.text('Gửi đề xuất'));
        await settle(tester, 3);
        await tester.tap(find.text('Gửi đề xuất'));
        await realWait(tester);
        await settle(tester);
        final op = env.sync.writer.ops.single;
        expect(op.a, Act.activityPut);
        expect(op.p['ten'], 'Trò chơi Noel');
        expect(op.p['loai'], 'tro_choi');
        expect(find.textContaining('chờ admin duyệt'), findsWidgets);
        await scrollThrough(tester);
      });

      testWidgets('#30 huấn luyện GLV: mục lục 5 phần, tìm không dấu, đánh dấu đã đọc', (tester) async {
        await prepareTeacher(tester);
        await pumpScreen(tester, const TrainingScreen(), size: e.value);
        await settle(tester);
        expect(find.text('Đã đọc 0/17 bài · nguyên văn "Tài liệu huấn luyện giáo lý viên"'), findsOneWidget);
        expect(find.text('Mở đầu'), findsOneWidget);
        await tester.enterText(find.byKey(const ValueKey('training-search')), 'linh dao');
        await settle(tester);
        expect(find.textContaining('bài có "linh dao"'), findsOneWidget);
        expect(find.text('Bài 3 · PHẦN I: LINH ĐẠO GIÁO LÝ VIÊN'), findsOneWidget);
        await tester.enterText(find.byKey(const ValueKey('training-search')), '');
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('training-glv_b01')));
        await settle(tester);
        expect(find.text('GỢI Ý SUY NGHĨ VỀ VAI TRÒ GIÁO LÝ VIÊN'), findsOneWidget);
        await scrollTo(tester, selectable('Thánh Têrêsa D’Avila'));
        expect(selectable('Thánh Têrêsa D’Avila'), findsOneWidget, reason: 'nguyên văn');
        await tester.tap(find.text('Đánh dấu đã đọc'));
        await settle(tester);
        expect(TeacherStore.i.trainingRead, {'glv_b01'});
        expect(find.text('Đã đọc ✓'), findsOneWidget);
        await scrollThrough(tester);
        await tester.pageBack();
        await settle(tester);
        expect(find.textContaining('Đã đọc 1/17'), findsOneWidget);
        await scrollThrough(tester);
      });

      testWidgets('#22 soạn giáo án 5 bước điền sẵn → lưu trên máy → chia sẻ (plan.put, chờ duyệt)', (tester) async {
        final env = await prepareTeacher(tester);
        await pumpScreen(tester, const PlansScreen(initialLevelId: 'cap2'), size: e.value);
        await settle(tester);
        expect(find.text('Chưa có giáo án nào trên máy.'), findsOneWidget);
        await tester.tap(find.text('Soạn giáo án mới'));
        await settle(tester);
        await tester.scrollUntilVisible(find.text('Bài 6 · Cuộc khổ nạn của Chúa Giêsu'), 200, scrollable: find.byType(Scrollable).last);
        await tester.tap(find.text('Bài 6 · Cuộc khổ nạn của Chúa Giêsu'));
        await realWait(tester);
        await settle(tester, 8);
        expect(find.text('Soạn giáo án'), findsOneWidget);
        final les = Content.i.lesson('cap2_b06')!;
        final step0 = tester.widget<TextField>(find.byKey(const ValueKey('plan-step-0'))).controller!.text;
        expect(step0, contains(les.verse!.text));
        await scrollTo(tester, find.byKey(const ValueKey('plan-step-3')));
        final step3 = tester.widget<TextField>(find.byKey(const ValueKey('plan-step-3'))).controller!.text;
        expect(step3, contains(':'), reason: 'gợi ý sinh hoạt từ kho');
        await tester.tap(find.text('Lưu'));
        await settle(tester);
        expect(TeacherStore.i.planJsons, hasLength(1));
        await tester.pump(const Duration(seconds: 5)); // SnackBar "Đã lưu" tự ẩn
        await settle(tester);
        await tapVisible(tester, find.text('Chia sẻ lên kho chung'));
        await settle(tester);
        await tester.tap(find.text('Chia sẻ'));
        await realWait(tester);
        await settle(tester);
        final op = env.sync.writer.ops.single;
        expect(op.a, Act.planPut);
        expect(op.p['chiaSe'], isTrue);
        expect(op.p['bai'], 'cap2_b06');
        expect((op.p['buoc'] as List), hasLength(5));
        expect(find.textContaining('chờ admin duyệt'), findsOneWidget);
        await scrollThrough(tester);
        await tester.pageBack();
        await settle(tester);
        expect(find.text('Giáo án của tôi (1)'), findsOneWidget);
      });

      testWidgets('#23 kho giáo án chung: đã duyệt / chờ duyệt, lọc cấp, "Dùng giáo án này"', (tester) async {
        await prepareTeacher(tester);
        await pumpScreen(tester, const SharedPlansScreen(), size: e.value);
        await realWait(tester);
        await settle(tester);
        expect(find.text('Cuộc khổ nạn — giáo án mẫu của xứ'), findsOneWidget);
        expect(find.textContaining('Đã duyệt'), findsOneWidget);
        expect(find.textContaining('Chờ admin duyệt'), findsOneWidget);
        await tapChip(tester, 'Cấp I');
        await settle(tester);
        expect(find.text('Cuộc khổ nạn — giáo án mẫu của xứ'), findsNothing);
        await tapChip(tester, 'Mọi cấp');
        await settle(tester);
        await tester.tap(find.text('Cuộc khổ nạn — giáo án mẫu của xứ'));
        await settle(tester);
        await tester.ensureVisible(find.text('Dùng giáo án này'));
        await tester.pump();
        await tester.tap(find.text('Dùng giáo án này'));
        await settle(tester, 8);
        expect(find.text('Soạn giáo án'), findsOneWidget);
        final plan = LessonPlan.fromJson(TeacherStore.i.planJsons.single);
        expect(plan.sharedFrom, 'ga001');
        expect(plan.buoc.first.noiDung, 'Đọc Mt 17,22');
        expect(tester.takeException(), isNull);
      });

      testWidgets('#24 đề kiểm tra: chọn bài, số câu, mã đề; xem trước có đáp án', (tester) async {
        await prepareTeacher(tester);
        await pumpScreen(tester, const ExamScreen(levelId: 'cap2'), size: e.value);
        await settle(tester);
        await scrollTo(tester, find.textContaining('Mã đề: 101, 102'));
        expect(find.textContaining('Mã đề: 101, 102'), findsOneWidget);
        await scrollThrough(tester);
        expect(find.textContaining('Đáp án: 1'), findsOneWidget);
        tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('exam-lesson-cap2_b00')));
        await settle(tester);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
