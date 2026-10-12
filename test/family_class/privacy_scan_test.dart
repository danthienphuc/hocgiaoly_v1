import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Bỏ chú thích và chuỗi (lời giải thích tiếng Việt có thể nhắc tới "nhật ký"… — được phép).
String stripStringsAndComments(String src) {
  var s = src.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), ' ');
  s = s.replaceAll(RegExp(r'//[^\n]*'), ' ');
  s = s.replaceAll(RegExp(r"r?'''[\s\S]*?'''"), "''");
  s = s.replaceAll(RegExp(r'r?"""[\s\S]*?"""'), '""');
  s = s.replaceAll(RegExp(r"r?'(?:\\.|[^'\\\n])*'"), "''");
  s = s.replaceAll(RegExp(r'r?"(?:\\.|[^"\\\n])*"'), '""');
  return s;
}

void main() {
  final files = [
    for (final d in ['lib/features/parent_class', 'lib/core/ota'])
      ...Directory(d).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')),
  ];

  test('module gia đình + OTA không đụng tới nhật ký / xét mình / ý nguyện riêng / người đã khuất', () {
    expect(files.length, greaterThan(10));
    final banned = RegExp(
        r'\b(journal|journals|intentions|examen|deceased|journalPin|addJournal|addIntention|addDeceased|privateUnlocked)\b');
    final problems = <String>[];
    for (final f in files) {
      final code = stripStringsAndComments(f.readAsStringSync());
      for (final m in banned.allMatches(code)) {
        problems.add('${f.path}: ${m[0]}');
      }
    }
    expect(problems, isEmpty);
  });

  test('tiến độ của trẻ chỉ được đọc ở basket_reporter.dart, và chỉ để đếm hoa', () {
    final problems = <String>[];
    for (final f in files) {
      final code = stripStringsAndComments(f.readAsStringSync());
      final uses = RegExp(r'progressOf\([^)]*\)(\.\w+)?|\.progress\b').allMatches(code).toList();
      if (f.path.endsWith('basket_reporter.dart')) {
        for (final u in uses) {
          if (u[1] != '.flowers') problems.add('${f.path}: ${u[0]}');
        }
        expect(uses, isNotEmpty);
      } else {
        problems.addAll(uses.map((u) => '${f.path}: ${u[0]}'));
      }
    }
    expect(problems, isEmpty);
  });

  test('chỉ gửi đi hai loại op ẩn danh: giỏ hoa (qua lõi) và điểm danh lễ ở cửa nhà thờ', () {
    final enqueues = <String>[];
    for (final f in files) {
      final code = stripStringsAndComments(f.readAsStringSync());
      for (final m in RegExp(r'\.enqueue\(\s*([\w.]+)').allMatches(code)) {
        enqueues.add(m[1]!);
      }
      expect(code, isNot(contains('.post(')), reason: '${f.path}: không gọi thẳng máy chủ');
    }
    expect(enqueues, ['Act.massCheckin']);
  });
}
