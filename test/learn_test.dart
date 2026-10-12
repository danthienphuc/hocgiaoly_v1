import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/features/classroom/golden_bell.dart';
import 'package:hocgiaoly_v1/features/classroom/teach_parents.dart';
import 'package:hocgiaoly_v1/features/learn/learn_common.dart';
import 'package:hocgiaoly_v1/features/learn/learn_hub.dart';
import 'package:hocgiaoly_v1/features/learn/lesson_screen.dart';
import 'package:hocgiaoly_v1/features/learn/memorize_screen.dart';
import 'package:hocgiaoly_v1/features/learn/memory_palace.dart';
import 'package:hocgiaoly_v1/features/learn/quick_play.dart';
import 'package:hocgiaoly_v1/features/learn/review_cards.dart';
import 'package:hocgiaoly_v1/features/learn/weekly_verse.dart';

import 'helpers.dart';

final _today = DateTime(2026, 10, 12, 9);
const _sizes = {'phone': phoneSize, 'small': smallPhoneSize};

/// Dựng màn hình với cỡ chữ thật của hồ sơ (🐑 phóng to 1.15).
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

/// Chạy các khung hình (không dùng pumpAndSettle vì có hoạt cảnh lặp vô hạn).
Future<void> _run(WidgetTester tester, [int ms = 900]) async {
  for (var t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _noErrors(WidgetTester tester) => expect(tester.takeException(), isNull);

void main() {
  group('Tiện ích học', () {
    setUp(() => setUpApp(group: AgeGroup.chungNhan, today: _today));

    test('Bỏ dấu và làm sạch chữ trích xuất', () {
      expect(foldVi('Kinh Lạy Cha'), 'kinh lay cha');
      expect(foldVi('Đức Mẹ'), 'duc me');
      expect(foldVi('Lạy').length, 'Lạy'.length);
      expect(cleanText('Ta phải tin. Ä TÌM BÀI KINH NGUYỆN'), 'Ta phải tin.');
      expect(cleanText('Em biết như thế. TUYÊN XƯNGĐỨC TIN'), 'Em biết như thế.');
      expect(cleanText('Làm sao? #'), 'Làm sao?');
    });

    test('Chữ cái đầu (#70)', () {
      expect(firstLetterOf('Lạy'), 'L');
      expect(firstLetterOf('ở'), 'ở');
      expect(firstLetterOf('A-men.'), 'A-m.');
      expect(firstLetterOf('trời,'), 't,');
    });

    test('Thẻ học thuộc từ id hỏi–đáp, kinh, câu Lời Chúa', () {
      final qa = memoCard('cap1_b01_q1');
      expect(qa?.kind, MemoKind.qa);
      expect(qa?.lesson?.id, 'cap1_b01');
      expect(memoCard('kinh_lay_cha')?.answer, startsWith('Lạy Cha chúng con'));
      final v = memoCard('verse:cap1_b01');
      expect(v?.kind, MemoKind.verse);
      expect(v?.answer, Content.i.lesson('cap1_b01')!.verse!.text);
      expect(memoCard('khong_co'), isNull);
    });

    test('Tìm kiếm không dấu ra kinh và hỏi–đáp (#16)', () {
      final hits = SearchIndex.i.search('lay cha');
      expect(hits.any((h) => h.prayerId == 'kinh_lay_cha'), isTrue);
      final qa = SearchIndex.i.search('bi tich hoa giai');
      expect(qa.any((h) => h.kind == HitKind.qa), isTrue);
      expect(matchRanges('Kinh Lạy Cha', 'lay'), isNotEmpty);
    });

    test('Liên kết xoắn ốc giữa các cấp (#3)', () {
      final links = spiralLinks(Content.i.lesson('cap1_b01')!);
      expect(links.any((l) => l.level.id == 'cap2' && l.deeper), isTrue);
    });

    test('Hàng đợi ôn tập và ôn trộn (#68, #75)', () {
      final ids = todayReviewIds();
      expect(ids, isNotEmpty);
      expect(ids.length, lessThanOrEqualTo(AgeGroup.chungNhan.reviewLimit + AgeGroup.chungNhan.newCardsPerDay));
      final mixed = mixedReviewIds(random: Random(1));
      expect(mixed, isNotEmpty);
      final a = Content.i.lesson('cap2_b01')!.qa.take(2).map((q) => memoCard(q.id)!);
      final b = Content.i.lesson('cap2_b02')!.qa.take(2).map((q) => memoCard(q.id)!);
      final cards = interleave([...a, ...b]);
      for (var i = 1; i < cards.length; i++) {
        expect(cards[i].groupKey, isNot(cards[i - 1].groupKey));
      }
    });

    test('Bộ sinh câu đố có đủ 4 dạng (#71)', () {
      final lessons = Content.i.level('cap2')!.lessons.take(6).toList();
      final gen = PlayGenerator(lessons: lessons, levelId: 'cap2', r: Random(3), group: AgeGroup.chungNhan);
      final items = gen.build(16);
      expect(items.whereType<McqItem>(), isNotEmpty);
      expect(items.whereType<FillItem>(), isNotEmpty);
      expect(items.whereType<OrderItem>(), isNotEmpty);
      expect(items.whereType<MatchItem>(), isNotEmpty);
      for (final m in items.whereType<McqItem>()) {
        expect(m.correct, inInclusiveRange(0, m.options.length - 1));
      }
      for (final o in items.whereType<OrderItem>()) {
        expect(o.shuffled.toSet().length, o.chunks.length);
      }
    });

    test('Ngôi nhà thờ trí nhớ dùng nguyên văn 10 điều răn (#79)', () {
      final stops = palaceStops();
      expect(stops.length, 10);
      expect(stops.first.commandment, startsWith('Thứ nhất'));
      expect(Content.i.prayer('kinh_muoi_dieu_ran')!.text, contains(stops[4].commandment));
    });
  });

  for (final g in AgeGroup.values) {
    for (final entry in _sizes.entries) {
      group('${g.label} · ${entry.key}', () {
        final size = entry.value;
        setUp(() => setUpApp(group: g, today: _today));

        testWidgets('Tab Học hiển thị không tràn', (tester) async {
          await _pump(tester, const LearnHubScreen(), size);
          await _run(tester);
          expect(find.textContaining('Học'), findsWidgets);
          _noErrors(tester);
          if (!g.isKid) {
            await tester.enterText(find.byType(TextField).first, 'lay cha');
            await _run(tester, 600);
            expect(find.textContaining('kết quả'), findsOneWidget);
            _noErrors(tester);
          }
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500));
          await _run(tester);
          _noErrors(tester);
        });

        testWidgets('Bài học 5 bước → Học xong bài (#2)', (tester) async {
          final les = AppState.i.currentLesson!;
          await _pump(tester, LessonScreen(lessonId: les.id), size);
          await _run(tester);
          _noErrors(tester);
          for (var k = 0; k < 8 && find.text('Học xong bài').evaluate().isEmpty; k++) {
            await tester.tap(find.textContaining('Tiếp:'));
            await _run(tester, 700);
            _noErrors(tester);
          }
          await tester.tap(find.text('Học xong bài'));
          await _run(tester, 1200);
          expect(AppState.i.progress.lessonsDone, contains(les.id));
          _noErrors(tester);
        });

        testWidgets('Che đáp án và hiện đáp án (#5)', (tester) async {
          final les = AppState.i.currentLesson!;
          await _pump(tester, LessonScreen(lessonId: les.id, initialStep: 1), size);
          await _run(tester);
          if (find.textContaining('Chạm để xem đáp án').evaluate().isEmpty) {
            await tester.tap(find.byType(Switch).first);
            await _run(tester, 500);
          }
          final a = cleanText(les.qa.first.a);
          expect(find.text('T. $a'), findsNothing);
          await tester.tap(find.textContaining('Chạm để xem đáp án').first);
          await _run(tester, 800);
          expect(find.text('T. $a'), findsOneWidget);
          _noErrors(tester);
        });

        testWidgets('Thẻ lật Leitner: lật và lên ngăn (#68)', (tester) async {
          final les = AppState.i.currentLesson!;
          final ids = lessonCardIds(les);
          await _pump(tester, ReviewCardsScreen(cardIds: ids, limit: 2), size);
          await _run(tester);
          await tester.tap(find.text('Lật thẻ'));
          await _run(tester, 800);
          final yes = switch (g) {
            AgeGroup.chienCon => 'Con nhớ rồi',
            AgeGroup.chungNhan => 'Nhớ rồi',
            AgeGroup.monDe => 'Nhớ được',
          };
          await tester.tap(find.text(yes));
          await _run(tester, 1400);
          expect(ids.where((id) => AppState.i.boxOf(id) == 2), isNotEmpty);
          _noErrors(tester);
        });

        testWidgets('Chơi nhanh: chọn đáp án cập nhật hộp thẻ (#71)', (tester) async {
          await _pump(tester, const QuickPlayScreen(seed: 7), size);
          await _run(tester);
          await tester.tap(find.text('Bắt đầu'));
          await _run(tester, 700);
          expect(find.byType(McqView), findsOneWidget);
          await tester.tap(find.text('A'));
          await _run(tester, 2200);
          expect(AppState.i.progress.cards, isNotEmpty);
          _noErrors(tester);
        });

        testWidgets('Chữ biến mất dần 5 lượt → đã thuộc (#69)', (tester) async {
          await _pump(tester, const MemorizeScreen(itemId: 'kinh_lay_cha'), size);
          await _run(tester);
          for (var r = 2; r <= 5; r++) {
            await tester.tap(find.text('Lượt $r'));
            await _run(tester, 1200);
            _noErrors(tester);
          }
          await tester.tap(find.textContaining('đã thuộc'));
          await _run(tester, 1200);
          expect(AppState.i.progress.memorized, contains('kinh_lay_cha'));
          _noErrors(tester);
        });

        testWidgets('Câu Lời Chúa của tuần, ôn trộn (#78, #75)', (tester) async {
          await _pump(tester, const WeeklyVerseScreen(), size);
          await _run(tester);
          expect(find.text('Câu Lời Chúa của tuần'), findsOneWidget);
          _noErrors(tester);
          await _pump(tester,
              ReviewCardsScreen(cardIds: mixedReviewIds(random: Random(2)), limit: 5, title: 'Ôn trộn bài'), size);
          await _run(tester);
          _noErrors(tester);
        });

        testWidgets('Con làm giáo lý viên (#66)', (tester) async {
          await _pump(tester, const TeachParentsScreen(), size);
          await _run(tester);
          await tester.tap(find.text('Bắt đầu'));
          await _run(tester, 800);
          await tester.tap(find.textContaining('Lật'));
          await _run(tester, 900);
          final next = g.isKid ? find.text('Câu tiếp') : find.text('Đúng rồi');
          await tester.tap(next);
          await _run(tester, 800);
          final les = nextLesson()!;
          expect(find.text('Câu 2/${min(g.isKid ? 3 : 5, les.qa.length)}'), findsOneWidget);
          _noErrors(tester);
        });
      });
    }
  }

  group('Chữ cái đầu & lớp học', () {
    setUp(() => setUpApp(group: AgeGroup.monDe, today: _today));

    testWidgets('Chữ cái đầu: chạm hiện chữ, tự chấm (#70)', (tester) async {
      await _pump(tester, const MemorizeScreen(itemId: 'kinh_lay_cha', firstLetters: true), smallPhoneSize);
      await _run(tester);
      expect(find.text('L'), findsWidgets);
      await tester.tap(find.text('L').first);
      await _run(tester, 500);
      expect(find.text('Lạy'), findsOneWidget);
      await tester.tap(find.text('Nhớ được'));
      await _run(tester, 1000);
      expect(AppState.i.boxOf('kinh_lay_cha'), 2);
      _noErrors(tester);
    });

    testWidgets('Ngôi nhà thờ trí nhớ: lộ trình, đi một vòng, hỏi nhảy (#79)', (tester) async {
      await _pump(tester, const MemoryPalaceScreen(), smallPhoneSize);
      await _run(tester, 2200);
      _noErrors(tester);
      await tester.tap(find.text('Chạm để xem điều răn ở chỗ này').first);
      await _run(tester, 800);
      expect(find.text(palaceStops().first.commandment), findsOneWidget);
      _noErrors(tester);
      await tester.tap(find.text('Đi một vòng'));
      await _run(tester, 800);
      await tester.tap(find.text('Lật xem'));
      await _run(tester, 800);
      await tester.tap(find.text('Nhớ được'));
      await _run(tester, 800);
      expect(find.textContaining('Chỗ 2'), findsOneWidget);
      await tester.tap(find.text('Hỏi nhảy'));
      await _run(tester, 800);
      expect(find.byType(McqView), findsOneWidget);
      _noErrors(tester);
    });

    for (final entry in {..._sizes, 'landscape': const Size(844, 390)}.entries) {
      testWidgets('Rung Chuông Vàng trình chiếu · ${entry.key} (#104)', (tester) async {
        await _pump(tester, const GoldenBellScreen(), entry.key == 'landscape' ? phoneSize : entry.value);
        await _run(tester);
        _noErrors(tester);
        final qs = Content.i.level('cap3')!.lessons.first.qa;
        await _pump(tester, GoldenBellPlay(questions: qs, teams: 4, seconds: 15), entry.value);
        await _run(tester);
        await tester.tap(find.text('Lật đáp án'));
        await _run(tester, 900);
        expect(find.text('ĐÁP ÁN'), findsOneWidget);
        await tester.tap(find.text('Đội 2'));
        await _run(tester, 600);
        expect(find.text('✓ +1 câu này'), findsOneWidget);
        await tester.tap(find.text('Câu tiếp'));
        await _run(tester, 900);
        expect(find.text('Câu 2/${qs.length}'), findsOneWidget);
        _noErrors(tester);
      });
    }
  });
}
