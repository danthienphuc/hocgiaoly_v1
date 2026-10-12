// Nội dung mới: khung bộ Hiệp Thông (HT1–HT12), Giáo lý Hôn Nhân, "Quyết tâm sống" cấp II–III,
// và giao diện chọn chương trình / học bài không có hỏi–đáp.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/models.dart';
import 'package:hocgiaoly_v1/features/learn/learn_common.dart';
import 'package:hocgiaoly_v1/features/learn/learn_hub.dart';
import 'package:hocgiaoly_v1/features/learn/lesson_screen.dart';
import 'package:hocgiaoly_v1/features/learn/quick_play.dart';
import 'package:hocgiaoly_v1/features/learn/weekly_verse.dart';
import 'package:hocgiaoly_v1/features/onboarding/onboarding.dart';

import 'helpers.dart';

final _today = DateTime(2026, 10, 12, 9);
const _sizes = {'phone': phoneSize, 'small': smallPhoneSize};

Future<void> _pump(WidgetTester tester, Widget screen, Size size) async {
  final scale = AppState.i.group.textScale;
  await pumpPhone(
    tester,
    Builder(
      builder: (ctx) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale)),
        child: screen,
      ),
    ),
    size: size,
  );
}

Future<void> _run(WidgetTester tester, [int ms = 900]) async {
  for (var t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _noErrors(WidgetTester tester) => expect(tester.takeException(), isNull);

/// Hồ sơ mới ở [group], đang học cấp [levelId].
Future<void> _profileAt(AgeGroup group, String levelId) async {
  await setUpApp(group: group, today: _today);
  switchLevel(levelId);
}

/// Bấm "Tiếp: …" cho tới bước có [label] (hoặc hết bước).
Future<void> _goToStep(WidgetTester tester, String label) async {
  for (var k = 0; k < 8 && find.textContaining('$label ·').evaluate().isEmpty; k++) {
    if (find.textContaining('Tiếp:').evaluate().isEmpty) break;
    await tester.tap(find.textContaining('Tiếp:'));
    await _run(tester, 700);
  }
}

void main() {
  group('Nội dung', () {
    setUpAll(() => setUpApp(group: AgeGroup.chungNhan, today: _today));

    test('Khung bộ Hiệp Thông: 12 năm, 216 bài, chỉ có ký hiệu Kinh Thánh', () {
      final ht = Content.i.levelsFor('hiepThong');
      expect(ht.map((l) => l.id), [for (var i = 1; i <= 12; i++) 'ht$i']);
      expect(ht.fold<int>(0, (n, l) => n + l.lessons.length), 216);
      for (final l in ht) {
        final n = int.parse(l.id.substring(2));
        expect(l.program, 'hiepThong');
        expect(l.short, 'HT$n');
        expect(l.lessons.length, n <= 6 ? 24 : 12, reason: l.id);
        expect(l.ageGroup, switch (n) { <= 3 => AgeGroup.chienCon, <= 6 => AgeGroup.chungNhan, _ => AgeGroup.monDe });
        expect(l.title, startsWith(n <= 3 ? 'Thiếu nhi I ·' : n <= 6 ? 'Thiếu nhi II ·' : n <= 9 ? 'Thiếu niên I ·' : 'Thiếu niên II ·'));
        for (final les in l.lessons) {
          expect(les.qa, isEmpty);
          expect(les.verse, isNull, reason: 'Không chép văn bản Kinh Thánh cho ${les.id}');
          expect(les.scriptureRef, isNotEmpty, reason: les.id);
          expect(les.title, isNotEmpty);
        }
        final reviews = l.lessons.where((x) => x.isReview).map((x) => x.num).toList();
        expect(reviews, n <= 6 ? [7, 12, 18, 24] : isEmpty, reason: l.id);
      }
      expect(Content.i.lesson('ht1_b01')!.scriptureRef, 'Mc 10,13-16');
      expect(Content.i.lesson('ht1_b07')!.title, 'Thiên Chúa dựng nên trời đất muôn vật');
      expect(Content.i.lesson('ht1_b07')!.scriptureRef, 'Tv 19(18),2-5a');
      // Lỗi nguồn đã biết: giữ nguyên + ghi chú.
      expect(Content.i.lesson('ht2_b08')!.scriptureRef, 'Mt 2,22-32');
      expect(Content.i.lesson('ht2_b08')!.note, contains('Lc 2,22-32'));
      expect(Content.i.lesson('ht10_b08')!.note, contains('HT12 bài 7'));
      expect(Content.i.lesson('ht10_b09')!.scriptureRef, startsWith('1Cr 1,22-25-30-31'));
      expect(Content.i.lesson('ht10_b09')!.note, isNotNull);
      expect(Content.i.level('ht7')!.parts.map((p) => p.num), [1, 2, 3]);
    });

    test('Giáo lý Hôn Nhân: 21 bài, ≥ 80 hỏi–đáp, gợi ý suy nghĩ, cầu nguyện', () {
      final hn = Content.i.level('honnhan')!;
      expect(hn.program, 'honNhan');
      expect(hn.ageGroup, AgeGroup.monDe);
      expect(hn.goal, 'Bí tích Hôn Phối');
      expect(hn.lessons.length, 21);
      expect(hn.parts.map((p) => p.title), ['Ơn gọi hôn nhân', 'Gia đình là Hội Thánh tại gia']);
      expect(hn.lessonsInPart(1).map((l) => l.num), List.generate(12, (i) => i + 1));
      expect(hn.lessonsInPart(2).map((l) => l.num), List.generate(9, (i) => i + 13));
      final qa = [for (final l in hn.lessons) ...l.qa];
      expect(qa.length, greaterThanOrEqualTo(80));
      for (final q in qa) {
        expect(q.q, isNot(startsWith('H.')));
        expect(q.q, isNot(contains('T. ')), reason: q.id);
        expect(q.a, isNot(startsWith('T.')), reason: q.id);
        expect(q.a, isNotEmpty);
        expect(q.a, isNot(contains(RegExp(r'\[\d+\]'))), reason: q.id);
        expect(q.a, isNot(matches(RegExp(r'^\d+\s*(GHI NHỚ|GỢI Ý)'))));
      }
      for (final l in hn.lessons) {
        expect(l.verse?.text, isNotEmpty, reason: l.id);
        expect(l.verse!.ref, isNotEmpty, reason: l.id);
        expect(l.reflect, isNotEmpty, reason: l.id);
        expect(l.prayer, isNotNull, reason: l.id);
        expect(l.prayer, isNot(contains('[1]')));
      }
      final b1 = Content.i.lesson('honnhan_b01')!;
      expect(b1.verse!.ref, 'Mt 19,4-5');
      expect(b1.qa.first.q, 'Hôn nhân là gì?');
      expect(b1.qa[3].a, contains('\n- Một là yêu thương và giúp đỡ lẫn nhau.'));
      expect(b1.reflect.first, 'Tình yêu có gì khác với sự thu hút giữa nam và nữ?');
      // H. và T. dính trên một dòng trong nguồn.
      expect(Content.i.lesson('honnhan_b07')!.qa.first.q, 'Tình yêu vợ chồng có những đặc tính nào?');
      expect(Content.i.lesson('honnhan_b07')!.qa.first.a, startsWith('Tình yêu vợ chồng có những đặc tính này'));
    });

    test('Quyết tâm sống: mọi bài cấp II, III đều có thực hành + bài làm ở nhà', () {
      for (final id in ['cap2', 'cap3']) {
        for (final l in Content.i.level(id)!.lessons) {
          expect(l.practice?.trim(), isNotEmpty, reason: l.id);
          expect(l.homework?.trim(), isNotEmpty, reason: l.id);
        }
      }
      // Dữ liệu giáo án cấp I giữ nguyên.
      expect(Content.i.lesson('cap1_b21')!.practice, 'Em luôn vâng lời cha mẹ');
    });

    test('Chương trình: levelsFor, thứ tự, không lẫn nội dung người lớn', () {
      expect(Content.i.levelsFor('hongAn').map((l) => l.id), ['cap1', 'cap2', 'cap3', 'tuyenhua']);
      expect(Content.i.levelsFor('honNhan').map((l) => l.id), ['honnhan']);
      expect(Content.i.level('cap1')!.program, 'hongAn');
      expect(orderedLevels.map((l) => l.id), ['cap1', 'cap2', 'cap3', 'tuyenhua']);
      expect(Content.i.allVerses.where((v) => v.$2.levelId == 'honnhan'), isEmpty);
      expect(levelGroups('hiepThong').map((g) => g.title), ['Thiếu nhi I', 'Thiếu nhi II', 'Thiếu niên I', 'Thiếu niên II']);
      expect(levelGroups('hiepThong').first.subtitle, '7–9 tuổi');
      expect(defaultLevelFor('hiepThong', AgeGroup.chungNhan), 'ht4');
      expect(defaultLevelFor('hongAn', AgeGroup.chienCon), 'cap1');
      // Tìm kiếm của thiếu nhi không trả về Giáo lý Hôn Nhân.
      final hits = SearchIndex.i.search('hon nhan');
      expect(hits.where((h) => (h.lessonId ?? '').startsWith('honnhan')), isEmpty);
    });

    test('Bài không có hỏi–đáp: không có thẻ, không có trò chơi', () {
      final les = Content.i.lesson('ht1_b01')!;
      expect(lessonCardIds(les), isEmpty);
      expect(memoCard('verse:ht1_b01'), isNull);
      expect(playLessons(lessonId: 'ht1_b01'), isEmpty);
      expect(les.hasMemoContent, isFalse);
    });

    test('Đọc JSON cũ / mới tương thích', () {
      final old = Lesson.fromJson('x', {
        'id': 'x_b01',
        'num': 1,
        'title': 'T',
        'verse': {'text': 'Lời', 'ref': 'Ga 1,1'},
        'qa': [],
      });
      expect(old.kind, 'lesson');
      expect(old.reflect, isEmpty);
      expect(old.prayer, isNull);
      expect(old.note, isNull);
      expect(old.scriptureRef, 'Ga 1,1');
      final refOnly = Lesson.fromJson('ht1', {
        'id': 'ht1_b99',
        'title': 'T',
        'kind': 'review',
        'verse': {'text': '', 'ref': 'Mc 1,1'},
        'qa': [],
      });
      expect(refOnly.verse, isNull);
      expect(refOnly.scriptureRef, 'Mc 1,1');
      expect(refOnly.isReview, isTrue);
      expect(Level.fromJson({'id': 'ht3', 'lessons': []}).program, 'hiepThong');
      expect(Level.fromJson({'id': 'cap2', 'lessons': []}).program, 'hongAn');
      final merged = mergeLessonExtras({
        'id': 'cap1',
        'lessons': [
          {'id': 'a', 'practice': 'Gốc'},
          {'id': 'b'},
        ],
      }, {
        'a': {'practice': 'Nháp', 'homework': 'Nhà'},
        'b': {'practice': 'Nháp B'},
      });
      final ls = merged['lessons'] as List;
      expect(ls[0]['practice'], 'Gốc');
      expect(ls[0]['homework'], 'Nhà');
      expect(ls[1]['practice'], 'Nháp B');
    });
  });

  for (final entry in _sizes.entries) {
    final size = entry.value;
    group('Giao diện · ${entry.key}', () {
      setUp(() => setUpApp(group: AgeGroup.chienCon, today: _today));

      testWidgets('Onboarding chọn Hiệp Thông', (tester) async {
        AppState.i.resetForTest();
        await pumpPhone(tester, const OnboardingScreen(), size: size);
        await _run(tester, 2000);
        await tester.tap(find.text('Bắt đầu'));
        await _run(tester);
        await tester.tap(find.text('Chứng Nhân Nhỏ'));
        await _run(tester, 500);
        await tester.tap(find.text('Tiếp tục'));
        await _run(tester);
        await tester.enterText(find.byType(TextField).first, 'Na');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Tiếp tục'));
        await _run(tester);
        expect(find.textContaining('Lớn Lên Trong Chúa Thánh Thần'), findsWidgets);
        await tester.tap(find.text('Hiệp Thông'));
        await _run(tester);
        _noErrors(tester);
        expect(find.textContaining('Thiếu nhi II'), findsWidgets);
        expect(find.textContaining('HT4 ·'), findsOneWidget); // gợi ý theo lứa tuổi 🕊️
        expect(find.text('Chương trình khác'), findsNothing); // Hôn Nhân chỉ cho 🔥
        await tester.scrollUntilVisible(find.text('Năm 5 · 11 tuổi'), 200,
            scrollable: find.descendant(of: find.byType(PageView), matching: find.byType(Scrollable)).last);
        await _run(tester, 300);
        await tester.tap(find.text('Năm 5 · 11 tuổi'));
        await _run(tester, 600);
        await tester.drag(find.descendant(of: find.byType(PageView), matching: find.byType(Scrollable)).last,
            const Offset(0, 1500));
        await _run(tester, 600);
        expect(find.textContaining('HT5 ·'), findsOneWidget);
        _noErrors(tester);
        await tester.tap(find.text('Vào app thôi!'));
        await _run(tester);
        expect(AppState.i.active?.levelId, 'ht5');
        expect(AppState.i.active?.program, 'hiepThong');
        expect(AppState.i.currentLesson?.id, 'ht5_b01');
        _noErrors(tester);
      });

      testWidgets('Onboarding 🔥: Hôn Nhân ở mục Chương trình khác', (tester) async {
        AppState.i.resetForTest();
        await pumpPhone(tester, const OnboardingScreen(), size: size);
        await _run(tester, 2000);
        await tester.tap(find.text('Bắt đầu'));
        await _run(tester);
        await tester.tap(find.text('Môn Đệ'));
        await _run(tester, 500);
        await tester.tap(find.text('Tiếp tục'));
        await _run(tester);
        await tester.enterText(find.byType(TextField).first, 'Khôi');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Tiếp tục'));
        await _run(tester);
        final list = find.descendant(of: find.byType(PageView), matching: find.byType(Scrollable)).last;
        await tester.scrollUntilVisible(find.text('Giáo lý Hôn Nhân'), 200, scrollable: list);
        await _run(tester, 400);
        expect(find.text('Chương trình khác'), findsOneWidget);
        await tester.tap(find.text('Giáo lý Hôn Nhân'));
        await _run(tester, 600);
        await tester.tap(find.text('Vào app thôi!'));
        await _run(tester);
        expect(AppState.i.active?.levelId, 'honnhan');
        _noErrors(tester);
      });

      for (final (group, levelId) in const [
        (AgeGroup.chienCon, 'ht1'),
        (AgeGroup.chungNhan, 'ht4'),
        (AgeGroup.monDe, 'ht7'),
        (AgeGroup.monDe, 'honnhan'),
      ]) {
        testWidgets('Tab Học · ${group.label} · $levelId', (tester) async {
          await tester.runAsync(() => _profileAt(group, levelId));
          await _pump(tester, const LearnHubScreen(), size);
          await _run(tester);
          _noErrors(tester);
          final lv = Content.i.level(levelId)!;
          expect(find.text(lv.short), findsWidgets);
          if (!lv.hasQa) {
            expect(find.textContaining('Chơi nhanh'), findsNothing);
            expect(find.textContaining('Lời Chúa của tuần'), findsNothing);
            expect(find.textContaining('Đố vui'), findsNothing);
            expect(find.textContaining('📖 Đọc Lời Chúa: ${lv.lessons.first.scriptureRef}'), findsOneWidget);
          }
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -2500));
          await _run(tester);
          _noErrors(tester);
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
          await _run(tester);
          await tester.tap(find.text('Đổi cấp'));
          await _run(tester, 800);
          expect(find.text('Bộ Hiệp Thông'), findsOneWidget);
          expect(find.text('Năm 1 · 7 tuổi'), findsOneWidget);
          expect(find.text('Chương trình khác'), group == AgeGroup.monDe && levelId != 'honnhan' ? findsOneWidget : findsNothing);
          _noErrors(tester);
          // Đổi sang năm khác ngay trong bảng chọn.
          await tester.ensureVisible(find.text('Năm 2 · 8 tuổi'));
          await _run(tester, 300);
          await tester.tap(find.text('Năm 2 · 8 tuổi'));
          await _run(tester, 800);
          expect(AppState.i.level?.id, 'ht2');
          expect(AppState.i.active?.program, 'hiepThong');
          _noErrors(tester);
        });
      }

      testWidgets('Bài Hiệp Thông không có hỏi–đáp: đọc đoạn Kinh Thánh, không đố/thẻ', (tester) async {
        await tester.runAsync(() => _profileAt(AgeGroup.chienCon, 'ht1'));
        await _pump(tester, const LessonScreen(lessonId: 'ht1_b01'), size);
        await _run(tester);
        _noErrors(tester);
        expect(find.text('Mc 10,13-16'), findsOneWidget);
        expect(find.text('Mở Kinh Thánh đọc đoạn Mc 10,13-16 cùng bố mẹ hoặc giáo lý viên.'), findsOneWidget);
        expect(find.textContaining('/4'), findsOneWidget); // Lời Chúa · Cầu nguyện · Sinh hoạt · Quyết tâm
        expect(find.text('Học thuộc'), findsNothing);
        await _goToStep(tester, 'Sinh hoạt');
        expect(find.textContaining('Sinh hoạt ·'), findsOneWidget);
        expect(find.text('Thẻ lật'), findsNothing);
        expect(find.text('Đố vui'), findsNothing);
        expect(find.text('Kể lại cho bố mẹ'), findsOneWidget);
        _noErrors(tester);
        await _goToStep(tester, 'Sống Lời Chúa');
        await tester.tap(find.text('Học xong bài'));
        await _run(tester, 1200);
        expect(AppState.i.progress.lessonsDone, contains('ht1_b01'));
        _noErrors(tester);
      });

      testWidgets('Bài ôn / cử hành và ghi chú nguồn', (tester) async {
        await tester.runAsync(() => _profileAt(AgeGroup.chienCon, 'ht2'));
        await _pump(tester, const LessonScreen(lessonId: 'ht2_b07'), size);
        await _run(tester);
        expect(find.text('Bài ôn và cử hành'), findsOneWidget);
        _noErrors(tester);
        await _pump(tester, const LessonScreen(key: ValueKey('ht2_b08'), lessonId: 'ht2_b08'), size);
        await _run(tester);
        final list = find.descendant(of: find.byKey(const PageStorageKey('step-word')), matching: find.byType(Scrollable));
        await tester.scrollUntilVisible(find.text('Ghi chú cho giáo lý viên'), 200, scrollable: list.first);
        expect(find.text('Ghi chú cho giáo lý viên'), findsOneWidget);
        _noErrors(tester);
      });

      testWidgets('Bài Hôn Nhân: gợi ý suy nghĩ và lời cầu nguyện', (tester) async {
        await tester.runAsync(() => _profileAt(AgeGroup.monDe, 'honnhan'));
        await _pump(tester, const LessonScreen(lessonId: 'honnhan_b01', initialStep: 1), size);
        await _run(tester);
        _noErrors(tester);
        expect(find.textContaining('Bài học ·'), findsOneWidget);
        final list = find.descendant(of: find.byKey(const PageStorageKey('step-qa')), matching: find.byType(Scrollable));
        await tester.scrollUntilVisible(find.text('Gợi ý suy nghĩ'), 300, scrollable: list.first);
        expect(find.text('Gợi ý suy nghĩ'), findsOneWidget);
        _noErrors(tester);
        await _goToStep(tester, 'Cầu nguyện');
        expect(find.text('Lời cầu nguyện của bài'), findsOneWidget);
        final pray = find.descendant(of: find.byKey(const PageStorageKey('step-pray')), matching: find.byType(Scrollable));
        await tester.scrollUntilVisible(find.text('Đã cầu nguyện'), 300, scrollable: pray.first);
        await _run(tester, 300);
        await tester.tap(find.text('Đã cầu nguyện'));
        await _run(tester, 600);
        expect(AppState.i.todayLog.prayed, isNotEmpty);
        _noErrors(tester);
      });

      testWidgets('Chơi nhanh / Lời Chúa của tuần với cấp chưa có hỏi–đáp', (tester) async {
        await tester.runAsync(() => _profileAt(AgeGroup.chungNhan, 'ht4'));
        await _pump(tester, const QuickPlayScreen(lessonId: 'ht4_b01'), size);
        await _run(tester);
        expect(find.text('Bắt đầu'), findsNothing);
        expect(find.textContaining('chưa có câu đố'), findsOneWidget);
        _noErrors(tester);
        await _pump(tester, const QuickPlayScreen(), size);
        await _run(tester);
        expect(find.text('Bắt đầu'), findsNothing);
        _noErrors(tester);
        await _pump(tester, const WeeklyVerseScreen(), size);
        await _run(tester);
        expect(find.textContaining(Content.i.lesson('ht4_b01')!.scriptureRef), findsOneWidget);
        _noErrors(tester);
      });
    });
  }
}
