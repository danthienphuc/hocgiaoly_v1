import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kiểm tra các file Rive (sinh bởi tool/make_rive.py) mà không cần gói `rive`:
/// có trong asset bundle, đúng chữ ký "RIVE", định dạng major 7, có state machine "State Machine 1".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const names = ['angel', 'dove', 'candle', 'sparkle', 'bloom'];

  test('pubspec khai báo thư mục assets/animations/rive/', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(RegExp(r'^\s*-\s*assets/animations/rive/\s*$', multiLine: true).hasMatch(pubspec), isTrue);
  });

  for (final n in names) {
    test('Rive $n.riv hợp lệ', () async {
      final path = 'assets/animations/rive/$n.riv';
      expect(File(path).existsSync(), isTrue, reason: '$path chưa có — chạy python3 -I tool/make_rive.py');
      final data = await rootBundle.load(path); // có trong asset bundle (pubspec)
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      expect(bytes.length, greaterThan(16));
      expect(ascii.decode(bytes.sublist(0, 4)), 'RIVE');
      var i = 4;
      int varUint() {
        var result = 0, shift = 0;
        while (true) {
          final b = bytes[i++];
          result |= (b & 0x7F) << shift;
          if (b & 0x80 == 0) return result;
          shift += 7;
        }
      }

      expect(varUint(), 7, reason: 'gói rive 0.13.x chỉ đọc định dạng major 7');
      varUint(); // minor
      varUint(); // file id
      final hasStateMachine = utf8.decode(bytes, allowMalformed: true).contains('State Machine 1');
      expect(hasStateMachine, isTrue, reason: 'thiếu state machine "State Machine 1"');
    });
  }
}
