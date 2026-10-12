import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';

import '../support/fake_teacher_auth.dart';
import '../support/sync_env.dart';

void main() {
  test('PrivacyGuard chặn khoá riêng tư ở mọi độ sâu và action ngoài danh sách trắng', () {
    for (final bad in [
      {'journal': 'x'},
      {'lop': 'TS2A', 'items': [{'hs': 'HS1', 'Intentions': []}]},
      {'deep': {'a': [{'examen': 1}]}},
      {'deceased': ['Ông nội']},
      {'journalPin': '1234'},
      {'note': 'riêng tư'},
    ]) {
      expect(() => PrivacyGuard.check(Act.attPut, bad), throwsA(isA<PrivacyViolation>()), reason: '$bad');
    }
    expect(() => PrivacyGuard.check('journal.put', {}), throwsA(isA<PrivacyViolation>()));
    expect(() => PrivacyGuard.check('progress.sync', {}), throwsA(isA<PrivacyViolation>()));
    PrivacyGuard.check(Act.scorePut, {'lop': 'TS2A', 'items': [{'hs': 'HS1', 'loai': 'mieng', 'dot': 'd', 'diem': '8', 'ghiChu': 'tốt'}]});
    PrivacyGuard.check(Act.intentionPut, {'lop': 'TS2A', 'id': 'yn1', 'noiDung': 'Cầu cho lớp'});
  });

  test('hàng đợi từ chối payload riêng tư — không có gì được lưu', () async {
    final s = await setUpSync();
    s.overrideAuth(FakeTeacherAuth.signedIn());
    await expectLater(s.writer.enqueue(Act.attPut, {'lop': 'TS2A', 'journal': 'bí mật'}), throwsA(isA<PrivacyViolation>()));
    expect(s.writer.ops, isEmpty);
    expect(s.prefs!.getString(SyncKeys.queue) ?? '', isNot(contains('bí mật')));
  });

  test('quét mã nguồn: lõi đồng bộ & màn cài đặt không đụng tới nhật ký / xét mình / ý nguyện riêng / người đã khuất', () {
    final dirs = ['lib/core/sync', 'lib/features/sync_setup'];
    final files = [
      for (final d in dirs) ...Directory(d).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')),
      File('lib/ui/sync_badge.dart'),
      File('lib/ui/qr_scan.dart'),
      File('lib/ui/qr_view.dart'),
    ];
    expect(files.length, greaterThan(10));
    final banned = RegExp(r'\b(journal|journals|intentions|examen|deceased|journalPin|addJournal|addIntention|addDeceased|progressOf|privateUnlocked)\b');
    final bannedMember = RegExp(r'\.progress\b');
    final problems = <String>[];
    for (final f in files) {
      final code = _stripStringsAndComments(f.readAsStringSync());
      for (final m in [...banned.allMatches(code), ...bannedMember.allMatches(code)]) {
        problems.add('${f.path}: ${m[0]}');
      }
    }
    expect(problems, isEmpty);
  });
}

/// Bỏ chú thích và chuỗi (danh sách cấm của PrivacyGuard nằm trong chuỗi — được phép).
String _stripStringsAndComments(String src) {
  var s = src.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), ' ');
  s = s.replaceAll(RegExp(r'//[^\n]*'), ' ');
  s = s.replaceAll(RegExp(r"r?'''[\s\S]*?'''"), "''");
  s = s.replaceAll(RegExp(r'r?"""[\s\S]*?"""'), '""');
  s = s.replaceAll(RegExp(r"r?'(?:\\.|[^'\\\n])*'"), "''");
  s = s.replaceAll(RegExp(r'r?"(?:\\.|[^"\\\n])*"'), '""');
  return s;
}
