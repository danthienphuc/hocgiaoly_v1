import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/hooks.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/core/sync/sync_module.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('registerSyncModule: mặc định chưa cấu hình, cắm onResume + rootListenables', () async {
    SharedPreferences.setMockInitialValues({});
    Hooks.resetForTest();
    Sync.resetForTest();
    registerSyncModule();
    expect(Hooks.rootListenables, contains(Sync.i.revision));
    expect(Hooks.onResume, hasLength(1));
    for (var i = 0; i < 20 && !Sync.i.ready; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(Sync.i.ready, isTrue);
    expect(Sync.i.configured, isFalse);
    expect(Sync.i.status.state, SyncState.unconfigured);
    await Hooks.onResume.single();
    expect(() => Sync.i.api, throwsA(isA<SyncError>()));
  });

  test('normalizeServer: chấp nhận /exec, từ chối /dev và URL sai', () {
    const id = 'AKfycbx_abcdefghijklmnopqrstuvwxyz0123456789';
    expect(Sync.normalizeServer('  https://script.google.com/macros/s/$id/exec?x=1#y '), 'https://script.google.com/macros/s/$id/exec');
    expect(Sync.normalizeServer('https://script.google.com/a/macros/giaoxu.org/s/$id/exec'), isNotEmpty);
    expect(() => Sync.normalizeServer('https://script.google.com/macros/s/$id/dev'), throwsA(isA<FormatException>().having((e) => e.message, 'msg', contains('/exec'))));
    expect(() => Sync.normalizeServer('script.google.com/macros'), throwsFormatException);
    expect(() => Sync.normalizeServer('https://script.google.com/macros/s/short/exec'), throwsFormatException);
    expect(Sync.normalizeServer('http://10.0.2.2:8787'), 'http://10.0.2.2:8787', reason: 'debug cho phép máy chủ mô phỏng');
  });
}
