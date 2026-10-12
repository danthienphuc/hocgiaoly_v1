import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_teacher_auth.dart';
import '../support/scripted_sync_api.dart';
import '../support/sync_env.dart';

void main() {
  late ScriptedSyncApi api;
  late Sync s;
  late DateTime now;

  setUp(() async {
    now = DateTime(2026, 10, 13, 8, 42);
    api = ScriptedSyncApi({'ping': (_) => ScriptedSyncApi.pingOk(), 'batch': ScriptedSyncApi.batchAllOk, 'basket.add': (_) => {'seq': 1}});
    s = await setUpSync(api: api, clock: () => now);
    s.overrideAuth(FakeTeacherAuth.signedIn());
  });

  Future<PendingOp> att(String hs, String tt, {String ngay = '2026-10-11'}) =>
      s.writer.enqueue(Act.attPut, {'lop': 'TS2A', 'ngay': ngay, 'buoi': 'hoc', 'items': [{'hs': hs, 'tt': tt}]}, mergeKey: 'att|TS2A|$ngay|hoc');

  test('enqueue lưu xuống máy (sync_queue_v1), gắn cid 16 ký tự, chủ op, giờ máy', () async {
    final op = await att('HS0001', 'C');
    expect(op.cid, matches(RegExp(r'^[0-9a-z]{16}$')));
    expect(op.owner, 'GLV01');
    expect(op.ts, now.millisecondsSinceEpoch);
    expect(op.server, testServer);
    final reloaded = Sync.resetForTest();
    reloaded.apiFactory = (_) => api;
    await reloaded.init(prefs: await SharedPreferences.getInstance());
    expect(reloaded.writer.ops.single.cid, op.cid);
  });

  test('gộp theo mergeKey khi op chưa gửi lần nào (mới đè cũ theo từng em)', () async {
    await att('HS0001', 'C');
    await att('HS0002', 'V');
    await att('HS0001', 'P');
    expect(s.writer.ops, hasLength(1));
    final items = (s.writer.ops.single.p['items'] as List).cast<Map>();
    expect({for (final i in items) i['hs']: i['tt']}, {'HS0001': 'P', 'HS0002': 'V'});
    await att('HS0003', 'C', ngay: '2026-10-04');
    expect(s.writer.ops, hasLength(2), reason: 'khác buổi → op riêng');
  });

  test('không gộp vào op đã thử gửi (tránh mất dữ liệu khi máy chủ đã nhận cid cũ)', () async {
    api.offline = true;
    await att('HS0001', 'C');
    await s.writer.flush();
    expect(s.writer.ops.single.attempts, 1);
    await att('HS0002', 'V');
    expect(s.writer.ops, hasLength(2));
  });

  test('flush gửi FIFO theo lô ≤ 100, xoá op đã nhận, ghi giờ đồng bộ', () async {
    for (var i = 0; i < 230; i++) {
      await s.writer.enqueue(Act.attPut, {'lop': 'TS2A', 'ngay': '2026-10-11', 'buoi': 'hoc', 'items': [{'hs': 'HS$i', 'tt': 'C'}]});
    }
    final first = s.writer.ops.first.cid;
    final r = await s.writer.flush();
    expect(r.sent, 230);
    final batches = api.callsOf('batch');
    expect(batches.map((c) => (c.p['ops'] as List).length), [100, 100, 30]);
    expect((batches.first.p['ops'] as List).first['cid'], first);
    expect(batches.first.token, 'fake-token-GLV01');
    expect((batches.first.p['ops'] as List).first.keys, containsAll(['cid', 'a', 'ts', 'p']));
    expect(s.writer.ops, isEmpty);
    expect(s.writer.lastSyncAt, now);
    expect(s.status.label, '✓ Đã đồng bộ 08:42');
  });

  test('dup:true coi như đã gửi; VALIDATION/FORBIDDEN → lỗi riêng từng op, op khác vẫn đi', () async {
    api.handlers['batch'] = (c) {
      final ops = (c.p['ops'] as List).cast<Map>();
      return {
        'results': [
          {'cid': ops[0]['cid'], 'ok': true, 'dup': true, 'seq': 5},
          {'cid': ops[1]['cid'], 'ok': false, 'err': {'code': 'VALIDATION', 'msg': 'Điểm phải từ 0 đến 10.'}},
          {'cid': ops[2]['cid'], 'ok': false, 'err': {'code': 'FORBIDDEN', 'msg': 'Bạn không phụ trách lớp TS2B.'}},
          {'cid': ops[3]['cid'], 'ok': true, 'seq': 6},
        ]
      };
    };
    await att('HS1', 'C', ngay: '2026-10-01');
    await att('HS2', 'C', ngay: '2026-10-02');
    await att('HS3', 'C', ngay: '2026-10-03');
    await att('HS4', 'C', ngay: '2026-10-04');
    final r = await s.writer.flush();
    expect((r.sent, r.failed), (2, 2));
    expect(s.writer.ops.map((o) => o.error!.code), ['VALIDATION', 'FORBIDDEN']);
    expect(s.writer.failedCount, 2);
    expect(s.status.state, SyncState.error);
    expect(s.status.label, '⚠️ 2 lỗi — chạm để xem');
    api.handlers['batch'] = ScriptedSyncApi.batchAllOk;
    await s.writer.retry(s.writer.ops.first.cid);
    expect(s.writer.ops, hasLength(1));
    await s.writer.remove(s.writer.ops.single.cid);
    expect(s.writer.ops, isEmpty);
  });

  test('mất mạng → lùi lại có nhiễu, trạng thái ngoại tuyến; bật mạng → gửi được', () async {
    api.offline = true;
    await att('HS1', 'C');
    final r = await s.writer.flush();
    expect(r.error!.code, 'NETWORK');
    final op = s.writer.ops.single;
    expect(op.attempts, 1);
    final wait = op.nextAt - now.millisecondsSinceEpoch;
    expect(wait, inInclusiveRange(3750, 6250), reason: '5 giây × nhiễu 0,75–1,25');
    expect(s.status.state, SyncState.offline);
    expect(s.status.label, '📴 Ngoại tuyến — sẽ tự gửi');
    // Chưa tới giờ thử lại: flush thường không gửi.
    api.offline = false;
    await s.writer.flush();
    expect(api.callsOf('batch'), hasLength(1));
    now = now.add(const Duration(seconds: 7));
    await s.writer.flush();
    expect(s.writer.ops, isEmpty);
  });

  test('lùi lại tăng dần (×2), tối đa 30 phút; theo retry máy chủ nếu có', () async {
    api.offline = true;
    await att('HS1', 'C');
    final waits = <int>[];
    for (var i = 0; i < 12; i++) {
      await s.writer.flush(force: true);
      waits.add(s.writer.ops.single.nextAt - now.millisecondsSinceEpoch);
    }
    expect(waits[1], greaterThan(waits[0]));
    expect(waits.last, lessThanOrEqualTo(const Duration(minutes: 30).inMilliseconds * 1.25));
    api.offline = false;
    api.handlers['batch'] = (_) => throw const SyncError(ErrCode.rateLimited, 'Chậm lại', retryAfter: 120);
    await s.writer.flush(force: true);
    final w = s.writer.ops.single.nextAt - now.millisecondsSinceEpoch;
    expect(w, inInclusiveRange(90000, 150000));
  });

  test('mở lại app: op chờ vì mất mạng gửi ngay; op bị máy chủ bảo chờ (RATE_LIMITED) vẫn chờ', () async {
    api.offline = true;
    await att('HS1', 'C', ngay: '2026-10-01');
    await s.writer.flush();
    api.offline = false;
    api.handlers['batch'] = (_) => throw const SyncError(ErrCode.rateLimited, 'Chậm lại', retryAfter: 600);
    await att('HS2', 'C', ngay: '2026-10-02');
    await s.writer.flush();
    expect(api.callsOf('batch'), hasLength(2));
    api.handlers['batch'] = ScriptedSyncApi.batchAllOk;
    await s.onResume();
    expect(api.callsOf('batch'), hasLength(3));
    expect(s.writer.ops.map((o) => (o.p['items'] as List).first['hs']), ['HS2'], reason: 'HS1 (mất mạng) đã gửi; HS2 vẫn chờ 10 phút');
    now = now.add(const Duration(minutes: 13));
    await s.onResume();
    expect(s.writer.ops, isEmpty);
  });

  test('AUTH_EXPIRED → dừng gửi, giữ op, báo cần đăng nhập lại', () async {
    api.handlers['batch'] = (_) => throw const SyncError(ErrCode.authExpired, 'Phiên đăng nhập đã hết hạn.');
    await att('HS1', 'C');
    await s.writer.flush();
    final auth = s.auth as FakeTeacherAuth;
    expect(auth.needsRelogin, isTrue);
    expect(s.writer.ops.single.attempts, 0);
    expect(s.writer.ops.single.failed, isFalse);
    expect(s.status.label, '🔑 Cần đăng nhập lại');
    await s.writer.flush();
    expect(api.callsOf('batch'), hasLength(1), reason: 'không gửi tiếp khi chờ đăng nhập lại');
  });

  test('nt trong phản hồi → cập nhật token', () async {
    api.handlers['batch'] = (c) => ApiResponse(data: ScriptedSyncApi.batchAllOk(c), newToken: 'token-moi');
    await att('HS1', 'C');
    await s.writer.flush();
    expect(s.auth.token, 'token-moi');
  });

  test('op của GLV khác không được gửi bằng token hiện tại', () async {
    await att('HS1', 'C');
    s.overrideAuth(FakeTeacherAuth.signedIn(ma: 'GLV02', lop: ['TS2B']));
    await s.writer.flush();
    expect(api.callsOf('batch'), isEmpty);
    expect(s.writer.ops, hasLength(1));
  });

  test('chưa đăng nhập / chưa cấu hình → không cho thêm op GLV', () async {
    s.overrideAuth(FakeTeacherAuth());
    await expectLater(att('HS1', 'C'), throwsA(isA<SyncError>().having((e) => e.code, 'code', 'AUTH_REQUIRED')));
    final s2 = await setUpSync(configured: false);
    s2.overrideAuth(FakeTeacherAuth.signedIn());
    await expectLater(
        s2.writer.enqueue(Act.attPut, {'lop': 'TS2A'}), throwsA(isA<SyncError>().having((e) => e.code, 'code', 'SETUP_REQUIRED')));
  });

  test('op ẩn danh (giỏ hoa): gửi riêng tới máy chủ của lớp, kèm cid, không token; gộp cộng dồn', () async {
    const other = 'https://script.google.com/macros/s/OTHER_PARISH_DEPLOYMENT_ID/exec';
    await s.writer.enqueue(Act.basketAdd, {'c': 'TS2A-K7M2QX', 'tuan': '2026-W42', 'counts': {'prayer': 2}, 'g': 'abc'},
        server: other, mergeKey: 'b|1');
    await s.writer.enqueue(Act.basketAdd, {'c': 'TS2A-K7M2QX', 'tuan': '2026-W42', 'counts': {'prayer': 3, 'mass': 1}, 'g': 'abc'},
        server: other, mergeKey: 'b|1');
    expect(s.writer.ops.single.p['counts'], {'prayer': 5, 'mass': 1});
    expect(s.writer.ops.single.owner, isNull);
    final cid = s.writer.ops.single.cid;
    await s.writer.flush();
    final call = api.callsOf('basket.add').single;
    expect(call.token, isNull);
    expect(call.p['cid'], cid);
    expect(s.writer.ops, isEmpty);
  });

  test('trạng thái: chưa cấu hình (ẩn) → chờ gửi → đã đồng bộ', () async {
    final s2 = await setUpSync(configured: false);
    expect(s2.status.state, SyncState.unconfigured);
    await att('HS1', 'C');
    expect(s.status.label, '⏳ 1 thay đổi chờ gửi');
  });
}
