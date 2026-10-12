import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/learn/learn_common.dart' show cleanText, shorten;
import 'package:hocgiaoly_v1/features/teacher/activities.dart';
import 'package:hocgiaoly_v1/features/teacher/attendance.dart';
import 'package:hocgiaoly_v1/features/teacher/contact.dart';
import 'package:hocgiaoly_v1/features/teacher/exam.dart';
import 'package:hocgiaoly_v1/features/teacher/gradebook.dart';
import 'package:hocgiaoly_v1/features/teacher/lesson_plan.dart';
import 'package:hocgiaoly_v1/features/teacher/present_lesson.dart';
import 'package:hocgiaoly_v1/features/teacher/qr_attendance.dart';
import 'package:hocgiaoly_v1/features/teacher/stats.dart';
import 'package:hocgiaoly_v1/features/teacher/teacher_store.dart';
import 'package:hocgiaoly_v1/features/teacher/training.dart';

import '../support/sync_env.dart';

TeacherClassData classData() => TeacherClassData.fromJson(Map<String, dynamic>.from(contractJson('teacher_pull_TS2A.json')['d'] as Map),
    pulledAt: DateTime(2026, 10, 18));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => Content.i.load());

  group('#24 buildExam', () {
    final lessons = ['cap2_b01', 'cap2_b02', 'cap2_b03', 'cap2_b04', 'cap2_b05', 'cap2_b06'];
    const spec = ExamSpec(levelId: 'cap2', lessonIds: ['cap2_b01', 'cap2_b02', 'cap2_b03', 'cap2_b04', 'cap2_b05', 'cap2_b06'], mcqCount: 10, essayCount: 3, seed: 42);

    test('tất định theo mã đề; các mã đề cùng bộ câu, khác thứ tự', () {
      final a = buildExam(spec, 101), a2 = buildExam(spec, 101), b = buildExam(spec, 102);
      expect(a.answerKey, a2.answerKey);
      expect(a.mcq.map((q) => q.qaId).toList(), a2.mcq.map((q) => q.qaId).toList());
      expect(a.mcq.map((q) => q.qaId).toSet(), b.mcq.map((q) => q.qaId).toSet(), reason: 'cùng bộ câu hỏi');
      expect(a.essays.map((q) => q.qaId).toSet(), b.essays.map((q) => q.qaId).toSet());
      final orderOrOptionsDiffer = a.mcq.map((q) => q.qaId).join() != b.mcq.map((q) => q.qaId).join() ||
          a.mcq.map((q) => q.options.join('|')).join() != b.mcq.map((q) => q.options.join('|')).join();
      expect(orderOrOptionsDiffer, isTrue);
      expect(examCodes(3), [101, 102, 103]);
    });

    test('không trùng câu, đáp án đúng chỗ, phương án khác nhau', () {
      final pool = examPool('cap2', lessons);
      final byId = {for (final q in pool) q.id: q};
      for (final code in examCodes(4)) {
        final e = buildExam(spec, code);
        expect(e.mcq, hasLength(10));
        expect(e.essays, hasLength(3));
        final ids = [...e.mcq.map((q) => q.qaId), ...e.essays.map((q) => q.qaId)];
        expect(ids.toSet().length, ids.length, reason: 'không trùng câu (kể cả giữa trắc nghiệm và tự luận)');
        for (final q in e.mcq) {
          final qa = byId[q.qaId]!;
          expect(q.options[q.correct], shorten(cleanText(qa.a), 180), reason: 'đáp án đúng nằm đúng vị trí ${q.correctLetter}');
          expect(q.options.toSet().length, q.options.length);
          expect(q.options.length, inInclusiveRange(2, 4));
          expect(q.prompt, cleanText(qa.q));
        }
        for (final q in e.essays) {
          expect(q.answer, cleanText(byId[q.qaId]!.a), reason: 'đáp án tự luận nguyên văn');
          expect(q.lines, inInclusiveRange(3, 8));
        }
      }
    });

    test('ít câu hơn yêu cầu → lấy hết, không lặp; đổi seed đổi bộ câu', () {
      final pool = examPool('cap1', ['cap1_b02']);
      expect(pool, hasLength(3));
      final e = buildExam(const ExamSpec(levelId: 'cap1', lessonIds: ['cap1_b02'], mcqCount: 10, essayCount: 2), 101);
      expect(e.mcq.length + e.essays.length, 3);
      expect(e.mcq, hasLength(3));
      expect(e.essays, isEmpty);
      final big = examPool('cap3', Content.i.level('cap3')!.lessons.map((l) => l.id));
      expect(big.length, greaterThan(50));
      final s1 = buildExam(ExamSpec(levelId: 'cap3', lessonIds: Content.i.level('cap3')!.lessons.map((l) => l.id).toList(), seed: 1), 101);
      final s2 = buildExam(ExamSpec(levelId: 'cap3', lessonIds: Content.i.level('cap3')!.lessons.map((l) => l.id).toList(), seed: 2), 101);
      expect(s1.mcq.map((q) => q.qaId).toSet(), isNot(s2.mcq.map((q) => q.qaId).toSet()));
    });

    test('bài Hiệp Thông không có hỏi–đáp → đề trống, không lỗi', () {
      final e = buildExam(const ExamSpec(levelId: 'ht1', lessonIds: ['ht1_b03']), 101);
      expect(e.mcq, isEmpty);
      expect(e.essays, isEmpty);
    });

    test('PDF đề + đáp án', () async {
      final exams = [for (final c in examCodes(2)) buildExam(spec, c)];
      final paper = await buildExamPdf(exams, tenXu: 'Giáo xứ Thánh Giuse', lop: 'Thêm Sức 2A');
      final key = await buildAnswerKeyPdf(exams, tenXu: 'Giáo xứ Thánh Giuse');
      expect(String.fromCharCodes(paper.take(4)), '%PDF');
      expect(String.fromCharCodes(key.take(4)), '%PDF');
      expect(paper.length, greaterThan(5000));
    });
  });

  group('#29 thống kê chuyên cần', () {
    test('tỉ lệ theo em, theo buổi, em cần quan tâm', () {
      final d = classData();
      final rates = studentRates(d);
      expect(rates.map((r) => r.student.ma), isNot(contains('HS0010')), reason: 'em đã chuyển lớp không tính');
      expect(rates.first.student.ma, 'HS0006', reason: 'thấp nhất lên đầu');
      expect(rates.first.rate, closeTo(.4, 1e-9));
      expect(rates.first.streak, 3);
      final an = rates.firstWhere((r) => r.student.ma == 'HS0003');
      expect(an.rate, closeTo(.9, 1e-9), reason: '4 C + 1 P × 0.5 trên 5 buổi');
      final sessions = sessionRates(d);
      expect(sessions.map((s) => s.ref.ngay), ['2026-09-13', '2026-09-20', '2026-09-27', '2026-10-04', '2026-10-11']);
      final s27 = sessions.firstWhere((s) => s.ref.ngay == '2026-09-27');
      expect(s27.present, 7);
      expect(s27.absent, 2);
      expect(s27.total, 9);
      expect(s27.rate, closeTo(7 / 9, 1e-9));
      final mass = sessionRates(d, buoi: 'le');
      expect(mass.first.ref.ngay, '2026-10-04');
      expect(mass.first.total, 9, reason: 'lễ: mẫu số là sĩ số');
      expect(mass.first.rate, closeTo(3 / 9, 1e-9));
      expect(needsCare(d), {'HS0006': 3});
      expect(classRate(rates), isNotNull);
      expect(pct(.456), '46%');
    });
  });

  group('#28 liên lạc phụ huynh', () {
    test('đường dẫn tel / sms / zalo', () {
      expect(telUri('0912 000 001').toString(), 'tel:0912000001');
      final sms = smsUri('0912000001', 'Kính chào anh/chị, em vắng học.');
      expect(sms.toString(), startsWith('sms:0912000001?body='));
      expect(sms.toString(), contains('%20'));
      expect(sms.toString(), isNot(contains('+')));
      expect(Uri.decodeComponent(sms.toString().split('body=').last), 'Kính chào anh/chị, em vắng học.');
      expect(zaloUri('0912.000.001').toString(), 'https://zalo.me/0912000001');
      expect(zaloUri('+84912000001').toString(), 'https://zalo.me/0912000001');
    });

    test('mẫu tin nhắn điền sẵn tên em, phụ huynh, lớp', () {
      final d = classData();
      final s = d.student('HS0006')!;
      final m = contactMessage(ContactTemplate.streak, s: s, lop: d.lop, glv: 'Maria Ngọc', streak: 3);
      expect(m, contains('Têrêsa Đỗ Thị Mai'));
      expect(m, contains('Phaolô Vũ Gia Huy'));
      expect(m, contains('Thêm Sức 2A'));
      expect(m, contains('3 buổi'));
      expect(m, contains('GLV Maria Ngọc'));
      expect(contactMessage(ContactTemplate.absent, s: s, lop: d.lop, day: '2026-10-11'), contains('11/10'));
    });
  });

  group('#19 quét thẻ', () {
    test('resolveScan: đúng, trùng, lớp khác, không có, mã lạ, nhập tay', () {
      final d = classData();
      expect(resolveScan('HGL1|S|TS2A|SCHJ0', d, {}).student?.ma, 'HS0001');
      expect(resolveScan('HGL1|S|TS2A|SCHJ0', d, {'HS0001'}).outcome, ScanOutcome.duplicate);
      final other = resolveScan('HGL1|S|TS2B|AAAAA', d, {});
      expect(other.outcome, ScanOutcome.otherClass);
      expect(other.lop, 'TS2B');
      expect(resolveScan('HGL1|S|TS2A|ZZZZZ', d, {}).outcome, ScanOutcome.unknown);
      expect(resolveScan('HGL1|S|TS2A|E9HTX', d, {}).outcome, ScanOutcome.unknown, reason: 'em đã chuyển lớp');
      expect(resolveScan('https://example.com', d, {}).outcome, ScanOutcome.invalid);
      expect(resolveScan(LinkPayload.teacherSetup(testServer, 'GLV01').encode(), d, {}).outcome, ScanOutcome.invalid);
      expect(resolveScan(' hb8tp ', d, {}).student?.ma, 'HS0002', reason: 'nhập tay mã 5 ký tự');
    });

    test('PDF thẻ QR A4 3×4', () async {
      final bytes = await buildQrCardsPdf(classData(), tenXu: 'Giáo xứ Thánh Giuse');
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('#17 điểm danh', () {
    test('đếm trạng thái, chạm đổi C ↔ V', () {
      expect(countStates(['C', 'C', 'V', 'P', 'T', 'C']), {'C': 3, 'V': 1, 'P': 1, 'T': 1});
      expect(nextTap('C'), 'V');
      expect(nextTap('V'), 'C');
      expect(nextTap('P'), 'C');
      expect(buoiLabel('le'), 'Thánh Lễ');
    });

    test('applyOps: phủ thay đổi vừa gửi, giữ bản ghi mới hơn', () {
      final d = classData();
      PendingOp op(String a, Map<String, dynamic> p, int ts) => PendingOp(cid: 'c$ts', a: a, p: p, ts: ts, server: testServer, owner: 'GLV01');
      final out = TeacherStore.applyOps(d, [
        op(Act.attPut, {
          'lop': 'TS2A',
          'ngay': '2026-10-18',
          'buoi': 'hoc',
          'items': [
            {'hs': 'HS0001', 'tt': 'V', 'cach': 'tay'},
          ],
        }, 1),
        op(Act.attPut, {
          'lop': 'TS2A',
          'ngay': '2026-10-11',
          'buoi': 'hoc',
          'items': [
            {'hs': 'HS0001', 'tt': 'V'},
          ],
        }, 5),
        op(Act.scorePut, {
          'lop': 'TS2A',
          'items': [
            {'hs': 'HS0002', 'loai': 'mieng', 'dot': '2026-10-18', 'diem': '7'},
          ],
        }, 2),
        op(Act.intentionDel, {'lop': 'TS2A', 'id': 'yn001'}, 3),
      ]);
      expect(out.attendanceOf('2026-10-18', 'hoc'), {'HS0001': 'V'});
      expect(out.attendanceOf('2026-10-11', 'hoc')['HS0001'], 'C', reason: 'bản ghi máy chủ (ts lớn hơn) được giữ');
      expect(out.scoresOf('HS0002').any((r) => r.dot == '2026-10-18' && r.diem == '7'), isTrue);
      expect(out.yNguyen, isEmpty);
    });
  });

  group('#21 sổ điểm', () {
    test('chuẩn hoá điểm, cột điểm có sẵn', () {
      expect(normalizeScore('8,5'), '8.5');
      expect(normalizeScore('10'), '10');
      expect(normalizeScore(''), '');
      expect(normalizeScore('11'), isNull);
      expect(normalizeScore('8.555'), isNull);
      expect(normalizeScore('abc'), isNull);
      final cols = scoreColumns(classData());
      expect(cols, containsAll(const [ScoreColumn('mieng', '2026-10-04'), ScoreColumn('15p', '2026-10-11'), ScoreColumn('hanh_kiem', 'HK1')]));
      expect(const ScoreColumn('15p', '2026-10-11').label, '15 phút · 11/10');
    });
  });

  group('#27 sơ đồ chỗ ngồi', () {
    test('đặt, đổi chỗ, bỏ, đổi kích thước, xếp tự động, lưu JSON', () {
      var c = const SeatingChart(rows: 2, cols: 2);
      c = c.place('A', 0, 0).place('B', 0, 1);
      expect(c.at(0, 0), 'A');
      c = c.place('A', 0, 1);
      expect(c.at(0, 1), 'A');
      expect(c.at(0, 0), 'B', reason: 'đổi chỗ');
      c = c.place('C', 0, 0);
      expect(c.at(0, 0), 'C');
      expect(c.seatOf('B'), isNull, reason: 'em bị chiếm chỗ về khay');
      c = c.remove('C').autoFill(['A', 'B', 'C', 'D', 'E']);
      expect(c.seats.length, 4);
      expect(c.resize(1, 2).seats.length, 2);
      expect(SeatingChart.fromJson(jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>).seats, c.seats);
    });
  });

  group('#22 giáo án', () {
    test('5 bước điền sẵn nguyên văn từ lessons.json; payload chia sẻ qua được PrivacyGuard', () {
      final les = Content.i.lesson('cap2_b06')!;
      final plan = defaultPlan(les, id: 'ga_test01');
      expect(plan.buoc.map((s) => s.ten), planStepNames);
      expect(plan.buoc[0].noiDung, contains(les.verse!.text));
      expect(plan.buoc[0].noiDung, contains('Mt 17,22'));
      for (final q in les.qa) {
        expect(plan.buoc[1].noiDung, contains(cleanText(q.q)));
        expect(plan.buoc[1].noiDung, contains(cleanText(q.a)));
      }
      expect(plan.buoc[4].noiDung, contains(les.practice!.trim()));
      final payload = plan.toSharePayload();
      expect(payload['chiaSe'], isTrue);
      expect(payload['levelId'], 'cap2');
      PrivacyGuard.check(Act.planPut, payload);
      final back = LessonPlan.fromJson(jsonDecode(jsonEncode(plan.toJson())) as Map<String, dynamic>);
      expect(back.buoc.map((s) => s.noiDung), plan.buoc.map((s) => s.noiDung));
      expect(stepsFromJson(['a', 'b']).map((s) => s.ten), ['Lắng nghe Lời Chúa', 'Giáo lý (hỏi – đáp)']);
      final ht = defaultPlan(Content.i.lesson('ht1_b03')!);
      expect(ht.buoc[0].noiDung, contains('St 1,6-10'));
    });

    test('PDF giáo án', () async {
      final bytes = await buildPlanPdf(defaultPlan(Content.i.lesson('cap2_b06')!), glv: 'Maria Ngọc', tenXu: 'Giáo xứ Thánh Giuse');
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('#25 trình chiếu', () {
    test('slide: tựa → Lời Chúa → câu hỏi → quyết tâm → ý nguyện → giỏ hoa (chỉ khi hien) → kinh', () {
      final les = Content.i.lesson('cap2_b06')!;
      final slides = buildSlides(les,
          prayer: Content.i.prayer('kinh_sang_danh'),
          basket: const BasketSummary(tong: 35, theoLoai: {'prayer': 23}, nguoiGop4Tuan: 6, hien: true),
          classIntentions: const [ClassIntention(id: 'yn1', noiDung: 'Cầu cho bạn ốm')]);
      expect(slides.map((s) => s.kind).toList(), [
        SlideKind.title,
        SlideKind.verse,
        ...List.filled(les.qa.length, SlideKind.question),
        SlideKind.practice,
        SlideKind.classPrayer,
        SlideKind.basket,
        SlideKind.prayer,
      ]);
      expect(slides[1].body, contains(les.verse!.text));
      expect(slides[2].answer, cleanText(les.qa.first.a));
      final hidden = buildSlides(les, basket: const BasketSummary(tong: 3, nguoiGop4Tuan: 2, hien: false));
      expect(hidden.any((s) => s.kind == SlideKind.basket), isFalse, reason: 'giỏ hoa chưa đủ 5 gia đình thì không chiếu');
      const style = TextStyle(fontSize: 10);
      final short = fitFontSize('Bài 6', style, const Size(800, 300), maxSize: 64);
      final long = fitFontSize(cleanText(les.qa.first.a) * 3, style, const Size(800, 300), maxSize: 64);
      expect(short, 64, reason: 'chữ ngắn dùng cỡ lớn nhất');
      expect(long, lessThan(short), reason: 'chữ dài tự co');
      expect(long, greaterThanOrEqualTo(12));
      expect(activeIntentions(const [ClassIntention(id: 'a', noiDung: 'x', hetHan: '2026-10-01'), ClassIntention(id: 'b', noiDung: 'y')], DateTime(2026, 10, 18)).map((x) => x.id),
          ['b']);
    });
  });

  group('nội dung', () {
    test('#26 activities.json: ~30 mục bản nháp, loại hợp lệ, bài hát chỉ ghi tên', () {
      final j = jsonDecode(File('assets/content/activities.json').readAsStringSync()) as Map<String, dynamic>;
      final lib = ActivityLibrary.fromJson(j);
      expect(lib.status, 'Bản nháp — cần GLV duyệt');
      expect(lib.items.length, greaterThanOrEqualTo(28));
      expect(lib.items.map((a) => a.id).toSet().length, lib.items.length);
      for (final a in lib.items) {
        expect(activityKinds, contains(a.loai), reason: a.id);
        expect(a.ten, isNotEmpty);
        expect(a.moTa, isNotEmpty);
        expect(a.luaTuoi.every(ageBands.contains), isTrue, reason: a.id);
        expect(a.chuDe.every(lib.topics.contains), isTrue, reason: a.id);
        if (a.loai == 'bai_hat') expect(a.moTa.length, lessThan(200), reason: 'bài hát chỉ ghi tên + ghi chú, không chép lời');
      }
      for (final k in activityKinds) {
        expect(lib.items.where((a) => a.loai == k), isNotEmpty, reason: k);
      }
      expect(filterActivities(lib.items, kind: 'bai_hat').every((a) => a.loai == 'bai_hat'), isTrue);
      expect(filterActivities(lib.items, age: '6-8').every((a) => a.fitsAge('6-8')), isTrue);
      expect(filterActivities(lib.items, query: 'ket chum').map((a) => a.ten), ['Kết chùm']);
      final s = Activity.fromShared(const SharedActivity(id: 'x', ten: 'T', loai: 'tro_choi', luaTuoi: '6–8, 9-11', chuDe: 'Ôn bài; Lời Chúa'));
      expect(s.luaTuoi, ['6-8', '9-11']);
      expect(s.chuDe, ['Ôn bài', 'Lời Chúa']);
    });

    test('#30 glv_training.json: 17 bài, 5 phần, tìm không dấu', () {
      final doc = TrainingDoc.fromJson(jsonDecode(File('assets/content/glv_training.json').readAsStringSync()) as Map<String, dynamic>);
      expect(doc.lessons.map((l) => l.num), List.generate(17, (i) => i + 1));
      expect(doc.parts.map((p) => p.$1), ['mo_dau', 'linh_dao', 'nhan_ban', 'than_hoc', 'su_pham']);
      expect(doc.lessons.map((l) => l.part).toSet(), doc.parts.map((p) => p.$1).toSet());
      expect(doc.lessons.every((l) => l.blocks.isNotEmpty && l.title.isNotEmpty), isTrue);
      expect(doc.lessons[1].title, 'GIÁO LÝ VIÊN LÀ AI ?', reason: 'tiêu đề dính số "BÀI 2" được tách');
      expect(doc.lessons.any((l) => l.title.startsWith('Bài')), isFalse, reason: 'không lẫn dòng mục lục');
      final hits = searchTraining(doc, 'linh dao giao ly vien');
      expect(hits.first.lesson.num, 3);
      expect(searchTraining(doc, 'UNESCO').first.lesson.num, 9);
      expect(searchTraining(doc, 'x'), isEmpty);
    });
  });

  test('riêng tư: mã nguồn module GLV không đụng tới nhật ký / ý nguyện riêng / tiến độ học của trẻ', () {
    final files = Directory('lib/features/teacher').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();
    expect(files.length, greaterThan(10));
    final banned = RegExp(r'\b(journal|journals|intentions|examen|deceased|journalPin|addJournal|addIntention|addDeceased|progressOf|privateUnlocked|AppState)\b');
    final bannedMember = RegExp(r'\.progress\b');
    final problems = <String>[];
    for (final f in files) {
      final code = _strip(f.readAsStringSync());
      for (final m in [...banned.allMatches(code), ...bannedMember.allMatches(code)]) {
        problems.add('${f.path}: ${m[0]}');
      }
    }
    expect(problems, isEmpty);
  });
}

String _strip(String src) {
  var s = src.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), ' ');
  s = s.replaceAll(RegExp(r'//[^\n]*'), ' ');
  s = s.replaceAll(RegExp(r"r?'''[\s\S]*?'''"), "''");
  s = s.replaceAll(RegExp(r'r?"""[\s\S]*?"""'), '""');
  s = s.replaceAll(RegExp(r"r?'(?:\\.|[^'\\\n])*'"), "''");
  s = s.replaceAll(RegExp(r'r?"(?:\\.|[^"\\\n])*"'), '""');
  return s;
}
