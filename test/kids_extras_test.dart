import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/hooks.dart';
import 'package:hocgiaoly_v1/core/models.dart';
import 'package:hocgiaoly_v1/core/profile.dart';
import 'package:hocgiaoly_v1/features/explore/creative/card_maker.dart';
import 'package:hocgiaoly_v1/features/explore/creative/drawing.dart';
import 'package:hocgiaoly_v1/features/kids_extras/angelus.dart';
import 'package:hocgiaoly_v1/features/kids_extras/bible/bible_ref.dart';
import 'package:hocgiaoly_v1/features/kids_extras/bible/bible_screens.dart';
import 'package:hocgiaoly_v1/features/kids_extras/gestures.dart';
import 'package:hocgiaoly_v1/features/kids_extras/glossary.dart';
import 'package:hocgiaoly_v1/features/kids_extras/journal_media.dart';
import 'package:hocgiaoly_v1/features/kids_extras/karaoke.dart';
import 'package:hocgiaoly_v1/features/kids_extras/kx_common.dart';
import 'package:hocgiaoly_v1/features/kids_extras/kx_data.dart';
import 'package:hocgiaoly_v1/features/kids_extras/qa_picture.dart';
import 'package:hocgiaoly_v1/features/kids_extras/register.dart';
import 'package:hocgiaoly_v1/features/kids_extras/rhymes.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/communion_practice.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/confession_practice.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/examen_screen.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/gifts_tree.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/patron_picker.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/sacrament_prep.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/service_project.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/tuyenhua_bank.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/vocation.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sacrament/witness_mission.dart';
import 'package:hocgiaoly_v1/features/kids_extras/school_prayer.dart';
import 'package:hocgiaoly_v1/features/kids_extras/sunday_prep.dart';
import 'package:hocgiaoly_v1/features/pray/journal_screens.dart';
import 'package:hocgiaoly_v1/ui/widgets.dart';

import 'helpers.dart';

/// Thứ Ba 13/10/2026, 9 giờ sáng (sáng ngày đi học, không phải giờ Truyền Tin).
final _tuesdayMorning = DateTime(2026, 10, 13, 9, 0);

Future<void> _setUp(WidgetTester t, AgeGroup g, {DateTime? now}) async {
  await t.runAsync(() => setUpApp(group: g, today: now ?? _tuesdayMorning));
}

Future<void> _pump(WidgetTester t, Widget w, {Size size = phoneSize}) async {
  final g = AppState.i.group;
  final child = Builder(
    builder: (c) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(g.textScale)), child: w),
  );
  await t.pumpWidget(const SizedBox());
  await pumpPhone(t, child, size: size, brightness: g == AgeGroup.monDe ? Brightness.dark : Brightness.light);
}

Future<void> _settle(WidgetTester t, [int ms = 1000]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Cuộn hết trang để mọi phần tử đều được dựng (phát hiện tràn ở cuối trang).
Future<void> _scrollAll(WidgetTester t) async {
  final s = find.byType(Scrollable);
  if (s.evaluate().isEmpty) return;
  for (var k = 0; k < 6; k++) {
    await t.drag(s.first, const Offset(0, -700), warnIfMissed: false);
    await _settle(t, 300);
  }
}

Future<void> _tapKey(WidgetTester t, String key, {int settle = 600}) async {
  final f = find.byKey(ValueKey(key));
  if (f.evaluate().isEmpty) {
    // Phần tử nằm ngoài vùng đã dựng của danh sách cuộn → cuộn tới.
    final s = find.byType(Scrollable);
    await t.scrollUntilVisible(f, 250, scrollable: s.first, maxScrolls: 40);
  }
  await t.ensureVisible(f.first);
  await t.pump(const Duration(milliseconds: 50));
  await t.tap(f.first, warnIfMissed: false);
  await _settle(t, settle);
}

final Map<String, Widget Function()> _screens = {
  'hub': () => const SacramentPrepScreen(),
  'hub-fc': () => const SacramentPrepScreen(initial: SacTrack.firstCommunion),
  'hub-cf': () => const SacramentPrepScreen(initial: SacTrack.confirmation),
  'hub-cm': () => const SacramentPrepScreen(initial: SacTrack.commitment),
  'examen': () => const ExamenScreen(),
  'confession': () => const ConfessionPracticeScreen(),
  'communion': () => const CommunionPracticeScreen(),
  'gifts': () => const GiftsTreeScreen(),
  'patron': () => const PatronPickerScreen(),
  'mission': () => const WitnessMissionScreen(),
  'vocation': () => const VocationScreen(),
  'service': () => const ServiceProjectScreen(),
  'tuyenhua': () => const TuyenHuaBankScreen(),
  'gestures': () => const GestureScreen(),
  'karaoke-list': () => const KaraokeListScreen(),
  'karaoke': () => const KaraokeScreen(prayerId: 'kinh_truyen_tin'),
  'rhymes': () => const RhymeScreen(),
  'angelus': () => const AngelusScreen(),
  'school': () => const SchoolPrayerScreen(),
  'school-exam': () => const SchoolPrayerScreen(exam: true),
  'sunday': () => const SundayPrepScreen(),
  'glossary': () => const GlossaryScreen(),
  'bible': () => const BibleAbbrevScreen(),
  'cards': () => const CardMakerScreen(),
  'journal': () => const JournalScreen(),
  'voice': () => const JournalVoiceScreen(),
};

void main() {
  setUpAll(() async {
    await setUpApp(today: _tuesdayMorning);
    await KidsExtras.load();
    BellPlayer.playOverride = () async {};
    // TTS giả: nhận lệnh nhưng không gửi sự kiện tiến độ → karaoke chuyển sang tô theo nhịp.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (call) async => 1);
  });

  group('Dữ liệu kids_extras.json', () {
    test('có trạng thái bản nháp và đủ các phần', () {
      final d = KidsExtras.data;
      expect(d.raw['status'], contains('Bản nháp'));
      expect(d.glossary.length, inInclusiveRange(60, 100));
      for (final term in d.glossary) {
        expect(term.cl.isNotEmpty && term.cn.isNotEmpty && term.md.isNotEmpty, isTrue, reason: term.term);
      }
      expect(d.gifts.items, hasLength(7));
      expect(d.confession.fingers, hasLength(5));
      expect(d.examen.sets, hasLength(3));
      expect(d.rhymes.map((r) => r.id), containsAll(['sacraments', 'commandments']));
      expect(d.cardOccasions.length, greaterThanOrEqualTo(5));
    });

    test('tên 7 ơn khớp nguyên văn GLCG.320 (hỏi–đáp cấp II bài 09)', () {
      final qa = Content.i.qa(KidsExtras.data.gifts.qaId)!;
      for (final g in KidsExtras.data.gifts.items) {
        expect(qa.a, contains(g.name), reason: g.name);
      }
    });

    test('vè 7 Bí tích dùng đúng tên trong hỏi–đáp; vè 10 điều răn đủ 10 dòng', () {
      final sac = KidsExtras.data.rhymes.firstWhere((r) => r.id == 'sacraments');
      final qa = Content.i.qa(sac.officialQaId!)!;
      for (final name in ['Rửa tội', 'Thêm sức', 'Hòa giải', 'Xức dầu', 'Truyền chức', 'Hôn phối']) {
        expect(qa.a, contains(name));
        expect(sac.lines.any((l) => l.text.contains(name)), isTrue, reason: name);
      }
      final cmd = KidsExtras.data.rhymes.firstWhere((r) => r.id == 'commandments');
      expect(cmd.lines, hasLength(10));
      expect(Content.i.prayer(cmd.officialPrayerId!), isNotNull);
    });

    test('xét mình không có lời tha tội; tập xưng tội chỉ ghi "(Cha đọc lời tha tội…)"', () {
      final raw = jsonEncode(KidsExtras.data.raw);
      expect(raw.contains('Vậy cha tha tội cho con'), isFalse);
      expect(KidsExtras.data.confession.t('absolution'), contains('Cha đọc lời tha tội'));
    });
  });

  group('#7 Ký hiệu Kinh Thánh', () {
    test('bảng 73 sách: 46 Cựu Ước, 27 Tân Ước, không trùng ký hiệu', () {
      expect(bibleBooks, hasLength(73));
      expect(bibleBooks.where((b) => b.oldTestament), hasLength(46));
      expect(bibleBooks.map((b) => b.abbr).toSet(), hasLength(73));
    });

    test('đọc hiểu ký hiệu', () {
      final a = parseBibleRefs('Mc 10,13-16');
      expect(a.single.book.abbr, 'Mc');
      expect(a.single.chapter, 10);
      expect(a.single.verses.single.from, 13);
      expect(a.single.verses.single.to, 16);
      expect(a.single.describe(), contains('Mác-cô'));

      final b = parseBibleRefs('1 Cr 13,4-7');
      expect(b.single.book.abbr, '1 Cr');
      expect(b.single.chapter, 13);

      final c = parseBibleRefs('St 1,6-10; 2,1');
      expect(c, hasLength(2));
      expect(c[1].book.abbr, 'St');
      expect(c[1].chapter, 2);
      expect(c[1].verses.single.from, 1);

      expect(parseBibleRefs('Ga 20, 22-23').single.chapter, 20);
      expect(parseBibleRefs('Mt 5,13.14').single.verses, hasLength(2));
      expect(parseBibleRefs('Lc 15').single.verses, isEmpty);
      expect(parseBibleRefs('x. Mt 1,18-25; 2,13-23'), hasLength(2));
      expect(parseBibleRefs('không phải ký hiệu'), isEmpty);
    });

    test('dò ký hiệu trong văn bản và chỉ mục nội dung app', () {
      final found = findBibleRefs('Người nói: … (Ga 20, 22-23). GLCG.238');
      expect(found.single.book.abbr, 'Ga');
      final idx = bibleIndex();
      expect(idx.where((p) => p.lessonId != null), isNotEmpty);
    });
  });

  group('#74 Mỗi câu một hình', () {
    test('từ khoá → hình', () {
      String pic(String q) => qaPicture(QA(id: 'x', q: q, a: ''));
      expect(pic('Bí tích Rửa tội là gì?'), '💧');
      expect(pic('Bí tích Thánh Thể là gì?'), '🍞');
      expect(pic('Đức Maria là ai?'), '🌹');
      expect(pic('Chúa Thánh Thần là Đấng nào?'), '🕊️');
      expect(pic('Điều răn thứ hai dạy ta sự gì?'), '📜');
      expect(pic('xyz'), '💡');
    });
  });

  group('Mọi màn mới: không tràn ở 3 hồ sơ × 2 cỡ máy', () {
    for (final g in AgeGroup.values) {
      for (final size in {'phone': phoneSize, 'small': smallPhoneSize}.entries) {
        testWidgets('${g.name} · ${size.key}', (t) async {
          await _setUp(t, g);
          final p = AppState.i.active!;
          p.sacramentDate = ymd(AppState.i.today.add(const Duration(days: 40)));
          AppState.i.updateProfile(p);
          for (final e in _screens.entries) {
            await _pump(t, e.value(), size: size.value);
            await _settle(t, 900);
            expect(t.takeException(), isNull, reason: '${e.key} (đầu trang)');
            await _scrollAll(t);
            expect(t.takeException(), isNull, reason: '${e.key} (cuối trang)');
          }
          await t.pumpWidget(const SizedBox());
          await _settle(t, 300);
        });
      }
    }
  });

  group('Thao tác chính', () {
    testWidgets('chọn thánh bổn mạng → lưu profile.patronSaintId', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      await _pump(t, const PatronPickerScreen());
      await _settle(t);
      await _tapKey(t, 'saint-giuse');
      await _tapKey(t, 'patron-choose');
      await _tapKey(t, 'patron-confirm', settle: 900);
      expect(AppState.i.active!.patronSaintId, 'giuse');
      expect(AppState.i.progress.saints, contains('giuse'));
      await t.drag(find.byType(Scrollable).first, const Offset(0, 5000));
      await _settle(t, 500);
      expect(find.byKey(const ValueKey('patron-current')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('đi hết tập xưng tội (chọn tội mẫu, không mô phỏng lời tha tội)', (t) async {
      await _setUp(t, AgeGroup.chienCon);
      await _pump(t, const ConfessionPracticeScreen(), size: smallPhoneSize);
      await _settle(t);
      var sawAbsolution = false;
      for (var i = 0; i < 12; i++) {
        if (find.byKey(const ValueKey('sample-light-0')).evaluate().isNotEmpty) {
          await _tapKey(t, 'sample-light-0', settle: 400);
        }
        if (find.byKey(const ValueKey('conf-absolution')).evaluate().isNotEmpty) sawAbsolution = true;
        expect(find.textContaining('tha tội cho con'), findsNothing);
        if (kxPracticed('confession')) break;
        await _tapKey(t, 'kx-next', settle: 700);
        expect(t.takeException(), isNull);
      }
      expect(sawAbsolution, isTrue);
      expect(kxPracticed('confession'), isTrue);
      // Không lưu nội dung tội mẫu.
      expect(jsonEncode(AppState.i.progress.toJson()).contains('đánh nhau'), isFalse);
    });

    testWidgets('đi hết tập rước lễ (phải thưa Amen mới đi tiếp)', (t) async {
      await _setUp(t, AgeGroup.chienCon);
      await _pump(t, const CommunionPracticeScreen());
      await _settle(t);
      for (var i = 0; i < 10; i++) {
        if (find.byKey(const ValueKey('say-amen')).evaluate().isNotEmpty) {
          final next = t.widget<BigButton>(find.byKey(const ValueKey('kx-next')));
          expect(next.onPressed, isNull, reason: 'Chưa thưa Amen thì chưa đi tiếp');
          await _tapKey(t, 'say-amen');
        }
        if (find.byKey(const ValueKey('receive-tongue')).evaluate().isNotEmpty) await _tapKey(t, 'receive-tongue');
        if (kxPracticed('communion')) break;
        await _tapKey(t, 'kx-next', settle: 2000);
        expect(t.takeException(), isNull);
      }
      expect(kxPracticed('communion'), isTrue);
    });

    testWidgets('chạm đủ 7 ơn Chúa Thánh Thần', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      await _pump(t, const GiftsTreeScreen());
      await _settle(t, 2000);
      for (var i = 0; i < 7; i++) {
        await _tapKey(t, 'gift-$i');
        expect(find.text(KidsExtras.data.gifts.items[i].title), findsWidgets);
        await t.tapAt(const Offset(10, 10));
        await _settle(t, 500);
      }
      expect(extraIds('kx_gifts_seen'), hasLength(7));
      // Chạm trên hình cây cũng mở được.
      await t.drag(find.byType(Scrollable).first, const Offset(0, 5000));
      await _settle(t, 500);
      final box = t.getRect(find.byKey(const ValueKey('gifts-canvas')));
      final pos = giftPositions(box.size, 7);
      await t.tapAt(box.topLeft + pos[3]);
      await _settle(t, 500);
      expect(find.text('Ơn thứ 4'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('karaoke: bắt đầu, tô chữ, dừng', (t) async {
      await _setUp(t, AgeGroup.chienCon);
      await _pump(t, const KaraokeScreen(prayerId: 'kinh_lay_cha'));
      await _settle(t, 300);
      await _tapKey(t, 'karaoke-toggle', settle: 2500);
      expect(find.text('Dừng'), findsOneWidget);
      expect(find.textContaining('Đang tô theo nhịp'), findsOneWidget);
      await _tapKey(t, 'karaoke-toggle', settle: 300);
      expect(find.text('Bắt đầu'), findsOneWidget);
      // Tắt tiếng → chỉ tô theo nhịp, chạy hết bài.
      await _tapKey(t, 'karaoke-voice', settle: 100);
      await _tapKey(t, 'karaoke-toggle', settle: 200);
      await _settle(t, 60000);
      expect(find.text('Đọc lại'), findsOneWidget);
      expect(AppState.i.todayLog.prayed, contains('kinh_lay_cha'));
      expect(t.takeException(), isNull);
    });

    test('karaoke: chữ hiển thị giữ nguyên văn kinh', () {
      final p = Content.i.prayer('kinh_kinh_mung')!;
      final s = buildKaraoke(p.text, AgeGroup.chungNhan);
      expect(s.words.map((w) => w.shown).join(' '), p.text.replaceAll('\n', ' ').replaceAll(RegExp(r'\s+'), ' ').trim());
      expect(s.spoken, contains('Maria'));
    });

    testWidgets('tra từ điển từ khó (tìm không dấu) và chip từ khó trong bài', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      await _pump(t, const GlossaryScreen());
      await _settle(t);
      await t.enterText(find.byKey(const ValueKey('glossary-search')), 'quan phong');
      await _settle(t, 600);
      expect(find.byKey(const ValueKey('term-quan phòng')), findsOneWidget);
      await _tapKey(t, 'term-quan phòng', settle: 1200);
      expect(find.textContaining('Thiên Chúa luôn gìn giữ'), findsWidgets);
      expect(t.takeException(), isNull);

      final les = Content.i.lesson('cap2_b01')!;
      expect(hardWordsIn(lessonText(les)).map((e) => e.term), contains('quan phòng'));
      await _pump(t, AppPage(title: 'Bài', children: [LessonKidsExtras(lesson: les)]));
      await _settle(t);
      expect(find.byKey(const ValueKey('hardword-quan phòng')), findsOneWidget);
      expect(find.byType(BibleRefChip), findsOneWidget);
      await _tapKey(t, 'bibleref-Mt 6,26', settle: 800);
      expect(find.textContaining('Mát-thêu'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('xét mình: chọn → xong → xoá, KHÔNG lưu nội dung', (t) async {
      await _setUp(t, AgeGroup.chienCon);
      await _pump(t, const ExamenScreen());
      await _settle(t);
      final set = KidsExtras.data.examen.defaultFor(AgeGroup.chienCon)!;
      final item = set.sections.first.items.first;
      await _tapKey(t, 'examen-item-${set.id}-0-0', settle: 300);
      await _tapKey(t, 'examen-done', settle: 800);
      await t.scrollUntilVisible(find.text(item), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(item), findsOneWidget);
      await _tapKey(t, 'examen-clear', settle: 500);
      expect(kxPracticed('examen'), isTrue);
      expect(jsonEncode(AppState.i.progress.toJson()).contains(item), isFalse);
      expect(t.takeException(), isNull);
    });

    testWidgets('tạo thiệp: chọn dịp, dán hình, lưu', (t) async {
      await _setUp(t, AgeGroup.chienCon);
      await _pump(t, const CardMakerScreen(), size: smallPhoneSize);
      await _settle(t);
      await _tapKey(t, 'occ-christmas');
      await _tapKey(t, 'sticker-⭐');
      await _tapKey(t, 'sticker-🐑');
      expect(find.byKey(const ValueKey('placed-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('placed-1')), findsOneWidget);
      await t.drag(find.byKey(const ValueKey('placed-0')), const Offset(30, -20), warnIfMissed: false);
      await _settle(t, 300);
      await _tapKey(t, 'card-save', settle: 800);
      final saved = AppState.i.extraGet<List>(cardsKey)!;
      expect(saved, hasLength(1));
      expect((saved.first as Map)['o'], 'christmas');
      expect(t.takeException(), isNull);
    });

    testWidgets('nhiệm vụ tuần: chọn → xong → một bông hoa việc lành', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      await _pump(t, const WitnessMissionScreen());
      await _settle(t);
      final m = weeklySuggestions().first;
      await _tapKey(t, 'mission-${m.id}');
      expect(currentWitnessMission()?.mission.id, m.id);
      final before = AppState.i.progress.flowers.where((f) => f.kind == FlowerKind.deed).length;
      await _tapKey(t, 'mission-done', settle: 800);
      expect(currentWitnessMission()?.done, isTrue);
      expect(AppState.i.progress.flowers.where((f) => f.kind == FlowerKind.deed).length, before + 1);
      expect(t.takeException(), isNull);
    });

    testWidgets('dự án phục vụ: lập kế hoạch → lưu', (t) async {
      await _setUp(t, AgeGroup.monDe);
      await _pump(t, const ServiceProjectScreen());
      await _settle(t);
      await t.enterText(find.byKey(const ValueKey('service-problem')), 'Tủ sách nhỏ ở nhà thờ');
      await _settle(t, 300);
      await _tapKey(t, 'service-create', settle: 800);
      final p = AppState.i.extraGet<Map>('kx_service')!;
      expect(p['problem'], 'Tủ sách nhỏ ở nhà thờ');
      expect(find.byKey(const ValueKey('service-summary')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('câu vè: luyện điền chữ', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      await _pump(t, const RhymeScreen());
      await _settle(t);
      await t.tap(find.text('Điền chữ'));
      await _settle(t, 600);
      final first = KidsExtras.data.rhymes.first.lines.first.blank;
      await _tapKey(t, 'opt-$first', settle: 1500);
      expect(find.byKey(const ValueKey('rhyme-line-1')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('cử điệu: làm mẫu dấu thánh giá + bố mẹ xác nhận', (t) async {
      await _setUp(t, AgeGroup.chienCon);
      await _pump(t, const GestureScreen());
      await _settle(t);
      await _tapKey(t, 'gesture-play', settle: 7500);
      expect(find.textContaining('Chắp tay'), findsWidgets);
      await _tapKey(t, 'gesture-ok');
      expect(kxPracticed('gesture'), isTrue);
      await _tapKey(t, 'gesture-genuflect');
      await _tapKey(t, 'beat-1', settle: 1200);
      expect(t.takeException(), isNull);
    });

    test('Dấu Thánh Giá tách 3 nhịp, giữ nguyên chữ', () {
      final p = Content.i.prayer('dau_thanh_gia')!;
      final beats = crossBeats(p.text);
      expect(beats, hasLength(3));
      expect(beats.join(' '), p.text.trim());
    });

    testWidgets('chuông Truyền Tin: rung chuông (giả) + ghi đã đọc', (t) async {
      await _setUp(t, AgeGroup.chungNhan);
      var rang = 0;
      BellPlayer.playOverride = () async => rang++;
      await _pump(t, const AngelusScreen());
      await _settle(t);
      await _tapKey(t, 'angelus-bell', settle: 1500);
      expect(rang, 1);
      await _tapKey(t, 'angelus-done');
      expect(AppState.i.todayLog.prayed, contains('kinh_truyen_tin'));
      BellPlayer.playOverride = () async {};
      expect(t.takeException(), isNull);
    });

    testWidgets('nhật ký 🐑: Vẽ lưu vào kho riêng (không lẫn thư viện tranh)', (t) async {
      await _setUp(t, AgeGroup.chienCon);
      await _pump(t, const JournalScreen());
      await _settle(t);
      expect(find.byKey(const ValueKey('journal-voice')), findsOneWidget);
      await _tapKey(t, 'journal-draw', settle: 900);
      await t.tap(find.byKey(const ValueKey('tool-stamp')));
      await _settle(t, 300);
      await t.tap(find.byKey(const ValueKey('draw-canvas')));
      await _settle(t, 300);
      await _tapKey(t, 'draw-save', settle: 800);
      expect(loadDrawings(key: journalDrawingsKey), hasLength(1));
      expect(loadDrawings(), isEmpty);
      expect(AppState.i.progress.journal.where((e) => e.kind == 'drawing'), hasLength(1));
      expect(t.takeException(), isNull);
    });

    testWidgets('nhật ký 🔥 có khoá: vẫn nằm sau TeenPrivateGate', (t) async {
      await _setUp(t, AgeGroup.monDe);
      final p = AppState.i.active!;
      p.journalPin = '1234';
      AppState.i.updateProfile(p);
      AppState.i.privateUnlocked.clear();
      await _pump(t, const JournalScreen());
      await _settle(t);
      expect(find.text('🔒'), findsOneWidget);
      expect(find.byKey(const ValueKey('journal-draw')), findsNothing);
    });
  });

  testWidgets('tôn trọng "giảm chuyển động": hoạt cảnh đứng yên, không lỗi', (t) async {
    await _setUp(t, AgeGroup.chienCon);
    for (final w in const <Widget>[
      SacramentPrepScreen(),
      GiftsTreeScreen(),
      CommunionPracticeScreen(),
      GestureScreen(),
      AngelusScreen(),
      CardMakerScreen(),
    ]) {
      await _pump(t, Builder(builder: (c) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: true), child: w)));
      await _settle(t, 600);
      expect(t.takeException(), isNull, reason: '${w.runtimeType}');
    }
  });

  group('Điểm cắm (Hooks)', () {
    Widget host(List<SlotBuilder> slots) => Builder(
          builder: (context) => AppPage(title: 'Host', children: Hooks.build(slots, context)),
        );

    testWidgets('Hôm nay: chuẩn bị bí tích + kinh trước giờ học (sáng thứ Ba)', (t) async {
      await _setUp(t, AgeGroup.chienCon);
      registerKidsExtras();
      final p = AppState.i.active!;
      p.sacramentDate = ymd(AppState.i.today.add(const Duration(days: 30)));
      AppState.i.updateProfile(p);
      await _pump(t, host(Hooks.homeCards));
      await _settle(t);
      expect(find.byKey(const ValueKey('home-sacrament')), findsOneWidget);
      expect(find.byKey(const ValueKey('school-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('angelus-card')), findsNothing);
      await _tapKey(t, 'home-sacrament', settle: 1200);
      expect(find.byKey(const ValueKey('sac-countdown')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('Giờ Truyền Tin (12:10) và thẻ Chúa Nhật (thứ Bảy)', (t) async {
      await _setUp(t, AgeGroup.chungNhan, now: DateTime(2026, 10, 17, 12, 10));
      registerKidsExtras();
      await _pump(t, host(Hooks.prayCards));
      await _settle(t);
      expect(find.byKey(const ValueKey('angelus-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('sunday-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('pray-school')), findsOneWidget);
      await _pump(t, host(Hooks.homeCards));
      await _settle(t);
      expect(find.byKey(const ValueKey('school-card')), findsNothing, reason: 'Thứ Bảy không có thẻ đi học');
      expect(t.takeException(), isNull);
    });

    testWidgets('Học: ô lối vào theo hồ sơ', (t) async {
      for (final g in AgeGroup.values) {
        await _setUp(t, g);
        registerKidsExtras();
        await _pump(t, host(Hooks.learnTiles), size: smallPhoneSize);
        await _settle(t);
        expect(find.byKey(const ValueKey('learn-sacrament')), findsOneWidget);
        expect(find.byKey(const ValueKey('learn-rhymes')), g == AgeGroup.monDe ? findsNothing : findsOneWidget);
        expect(t.takeException(), isNull);
      }
    });
  });
}
