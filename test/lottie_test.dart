import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const names = ['dove', 'sparkle', 'heart', 'check', 'sunrise', 'star', 'bell', 'bloom', 'candle', 'leaf'];
  for (final n in names) {
    test('Lottie $n đọc được', () async {
      final data = await rootBundle.load('assets/animations/lottie/$n.json');
      final c = await LottieComposition.fromByteData(data);
      expect(c.duration.inMilliseconds, greaterThan(0));
      expect(c.layers, isNotEmpty);
      expect(c.warnings, isEmpty, reason: c.warnings.join('\n'));
    });
  }
}
