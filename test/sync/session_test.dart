import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/scripted_sync_api.dart';
import '../support/sync_env.dart';

void main() {
  late ScriptedSyncApi api;
  late Sync s;
  late DateTime now;

  setUp(() async {
    now = DateTime(2026, 10, 13, 8);
    api = ScriptedSyncApi({
      'ping': (_) => ScriptedSyncApi.pingOk(),
      'auth.login': (c) {
        if (c.p['pin'] != '246810') throw const SyncError(ErrCode.authRequired, 'Mã giáo lý viên hoặc PIN chưa đúng. Còn 4 lần thử.');
        final ma = '${c.p['ma']}';
        return ScriptedSyncApi.loginOk(ma: ma, lop: ma == 'GLV01' ? ['TS2A'] : ['TS2B'], token: 'tok-$ma');
      },
      'auth.changePin': (c) => {'token': 'tok-new', 'exp': now.add(const Duration(days: 60)).millisecondsSinceEpoch},
      'teacher.pull': (c) => contractJson('teacher_pull_TS2A.json')['d'],
      'batch': ScriptedSyncApi.batchAllOk,
    });
    s = await setUpSync(api: api, clock: () => now);
  });

  test('đăng nhập: token, me, mở khoá; sai PIN → lỗi tiếng Việt, vẫn chưa đăng nhập', () async {
    expect(s.auth.state, TeacherAuthState.signedOut);
    await expectLater(s.auth.login('glv01', '000000'), throwsA(isA<SyncError>().having((e) => e.message, 'msg', contains('Còn 4 lần'))));
    expect(s.auth.state, TeacherAuthState.signedOut);
    expect(s.auth.needsRelogin, isFalse);
    await expectLater(s.auth.login('GLV01', '12'), throwsA(isA<SyncError>().having((e) => e.code, 'code', 'VALIDATION')));
    final rev = s.revision.value;
    final me = await s.auth.login(' glv01 ', '246810');
    expect(me.ma, 'GLV01');
    expect(api.callsOf('auth.login').last.p['ma'], 'GLV01');
    expect(s.auth.state, TeacherAuthState.unlocked);
    expect(s.auth.token, 'tok-GLV01');
    expect(s.teacher.myClasses, ['TS2A']);
    expect(s.revision.value, greaterThan(rev), reason: 'gốc app dựng lại');
  });

  test('mở app lại → khoá; mở bằng PIN cục bộ (không gọi mạng)', () async {
    await s.auth.login('GLV01', '246810');
    final prefs = await SharedPreferences.getInstance();
    final s2 = Sync.resetForTest()..apiFactory = (_) => api;
    await s2.init(prefs: prefs);
    expect(s2.auth.state, TeacherAuthState.locked);
    expect(s2.auth.me!.ma, 'GLV01');
    final calls = api.calls.length;
    expect(s2.auth.unlock('111111'), isFalse);
    expect(s2.auth.unlock('246810'), isTrue);
    expect(s2.auth.state, TeacherAuthState.unlocked);
    expect(api.calls.length, calls);
    expect(prefs.getString(SyncKeys.session), isNot(contains('246810')), reason: 'không lưu PIN dạng rõ');
  });

  test('ở nền ≥ 10 phút → tự khoá; ngắn hơn thì không', () async {
    await s.auth.login('GLV01', '246810');
    s.auth.notePaused();
    now = now.add(const Duration(minutes: 9));
    s.auth.noteResumed();
    expect(s.auth.state, TeacherAuthState.unlocked);
    s.auth.notePaused();
    now = now.add(const Duration(minutes: 10));
    await s.onResume();
    expect(s.auth.state, TeacherAuthState.locked);
  });

  test('sai PIN cục bộ 10 lần → tự đăng xuất, xoá dữ liệu', () async {
    await s.auth.login('GLV01', '246810');
    s.auth.lock();
    for (var i = 0; i < 10; i++) {
      s.auth.unlock('000000');
    }
    await Future<void>.delayed(Duration.zero);
    expect(s.auth.state, TeacherAuthState.signedOut);
  });

  test('đăng xuất: xoá token, dữ liệu lớp, thay đổi GLV chưa gửi (giữ op ẩn danh của gia đình)', () async {
    await s.auth.login('GLV01', '246810');
    await s.teacher.pull('TS2A');
    await s.teacher.putAttendance('TS2A', '2026-10-11', 'hoc', [const AttItem('HS0001', 'P')]);
    await s.writer.enqueue(Act.basketAdd, {'c': 'TS2A-K7M2QX', 'tuan': '2026-W42', 'counts': {'prayer': 1}}, server: testServer);
    final prefs = s.prefs!;
    expect(prefs.getKeys().any((k) => k.startsWith(SyncKeys.classPrefix)), isTrue);
    await s.auth.logout();
    expect(s.auth.state, TeacherAuthState.signedOut);
    expect(s.auth.token, isNull);
    expect(prefs.getKeys().any((k) => k.startsWith(SyncKeys.classPrefix)), isFalse);
    expect(prefs.getString(SyncKeys.session), isNull);
    expect(s.teacher.classData('TS2A'), isNull);
    expect(s.writer.ops.map((o) => o.a), [Act.basketAdd]);
  });

  test('máy chuyển sang GLV khác → không giữ dữ liệu lớp / op của người trước', () async {
    await s.auth.login('GLV01', '246810');
    await s.teacher.pull('TS2A');
    await s.teacher.putAttendance('TS2A', '2026-10-11', 'hoc', [const AttItem('HS0001', 'P')]);
    s.auth.lock();
    await s.auth.login('GLV02', '246810');
    expect(s.writer.ops, isEmpty);
    expect(s.teacher.classData('TS2A'), isNull);
  });

  test('đổi PIN: token mới + PIN cục bộ mới', () async {
    await s.auth.login('GLV01', '246810');
    await s.auth.changePin('246810', '482916');
    expect(s.auth.token, 'tok-new');
    s.auth.lock();
    expect(s.auth.unlock('246810'), isFalse);
    expect(s.auth.unlock('482916'), isTrue);
  });

  test('AUTH_REVOKED khi gọi → cần đăng nhập lại; đăng nhập lại thì hết', () async {
    await s.auth.login('GLV01', '246810');
    api.handlers['teacher.pull'] = (_) => throw const SyncError(ErrCode.authRevoked, 'Phiên đăng nhập đã bị thu hồi.');
    await expectLater(s.teacher.pull('TS2A'), throwsA(isA<SyncError>()));
    expect(s.auth.needsRelogin, isTrue);
    expect(s.status.state, SyncState.needLogin);
    await s.auth.login('GLV01', '246810');
    expect(s.auth.needsRelogin, isFalse);
  });

  test('updateToken đọc hạn mới từ token', () async {
    await s.auth.login('GLV01', '246810');
    s.auth.updateToken('eyJtIjoiR0xWMDEiLCJyIjoiZ2x2IiwiZSI6MCwieCI6MTc5NzAzNzIwMH0.abc');
    expect(s.auth.tokenExpiry, DateTime.fromMillisecondsSinceEpoch(1797037200 * 1000));
  });

  test('đổi máy chủ khác → đăng xuất phiên cũ', () async {
    await s.auth.login('GLV01', '246810');
    await s.configure('https://script.google.com/macros/s/OTHER_PARISH_DEPLOYMENT_ID/exec',
        const PingInfo(tenXu: 'Xứ khác', namHoc: '2026-2027', schema: 1, appToiThieu: '2.0.0'));
    expect(s.auth.state, TeacherAuthState.signedOut);
    expect(s.config!.tenXu, 'Xứ khác');
    await s.disconnect();
    expect(s.configured, isFalse);
    expect(s.status.state, SyncState.unconfigured);
  });
}
