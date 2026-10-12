import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';

import '../support/fake_teacher_auth.dart';
import '../support/scripted_sync_api.dart';
import '../support/sync_env.dart';

void main() {
  late ScriptedSyncApi api;
  late Sync s;
  late DateTime now;
  final pullJson = contractJson('teacher_pull_TS2A.json')['d'] as Map<String, dynamic>;

  setUp(() async {
    now = DateTime(2026, 10, 13, 8);
    api = ScriptedSyncApi({
      'ping': (_) => ScriptedSyncApi.pingOk(),
      'teacher.pull': (c) => c.p['v'] == pullJson['ver'] ? const ApiResponse(notModified: true) : pullJson,
      'teacher.linkSlips': (c) => {
            'lop': 'TS2A',
            'code': 'TS2A-K7M2QX',
            'tenLop': 'Thêm Sức 2A',
            'tenXu': 'Giáo xứ Thử',
            'slips': [{'ma_hs': 'HS0001', 'ten': 'Maria Nguyễn Thị An', 'ma_ca_nhan': 'TABP5FP9V37E', 'ma_qr': 'SCHJ0'}],
          },
      'teacher.shared': (c) => c.p['v'] == 'v1' ? const ApiResponse(notModified: true) : {'ver': 'v1', 'giaoAn': [], 'sinhHoat': [], 'taiNguyen': []},
      'batch': ScriptedSyncApi.batchAllOk,
    });
    s = await setUpSync(api: api, clock: () => now);
    s.overrideAuth(FakeTeacherAuth.signedIn(lop: ['TS2A']));
  });

  test('pull lưu đệm; lần sau gửi v → nm, giữ dữ liệu', () async {
    final d = await s.teacher.pull('TS2A');
    expect(d.hs, hasLength(10));
    expect(s.prefs!.getString('${SyncKeys.classPrefix}TS2A'), isNotNull);
    now = now.add(const Duration(hours: 1));
    final d2 = await s.teacher.pull('TS2A');
    expect(api.callsOf('teacher.pull').last.p['v'], pullJson['ver']);
    expect(d2.hs, hasLength(10));
    expect(s.teacher.lastPulled('TS2A'), now);
  });

  test('lớp không phụ trách → FORBIDDEN ngay trên máy', () async {
    expect(() => s.teacher.putAttendance('TS2B', '2026-10-11', 'hoc', [const AttItem('HS0011', 'C')]),
        throwsA(isA<SyncError>().having((e) => e.code, 'code', 'FORBIDDEN')));
    await expectLater(s.teacher.pull('TS2B'), throwsA(isA<SyncError>()));
  });

  test('ngoại tuyến: điểm danh / điểm / ý nguyện hiện ngay (lớp phủ), gửi xong thì hết phủ', () async {
    await s.teacher.pull('TS2A');
    api.offline = true;
    await s.teacher.putAttendance('TS2A', '2026-10-11', 'hoc', [const AttItem('HS0009', 'P'), const AttItem('HS0001', '')]);
    await s.teacher.putAttendance('TS2A', '2026-10-13', 'khac', [const AttItem('HS0002', 'C', cach: 'qr')]);
    await s.teacher.putScores('TS2A', [const ScoreItem(hs: 'HS0001', loai: '1t', dot: '2026-10-13', diem: '9')]);
    final yn = await s.teacher.putIntention('TS2A', noiDung: 'Cầu cho thầy cô');
    await s.teacher.deleteIntention('TS2A', 'yn001');
    final d = s.teacher.classData('TS2A')!;
    expect(d.pendingOverlay, 5);
    expect(d.attendanceOf('2026-10-11', 'hoc')['HS0009'], 'P');
    expect(d.attendanceOf('2026-10-11', 'hoc').containsKey('HS0001'), isFalse, reason: 'tt rỗng = xoá');
    expect(d.attendanceOf('2026-10-13', 'khac'), {'HS0002': 'C'});
    expect(d.scoresOf('HS0001').map((r) => r.loai), contains('1t'));
    expect(d.yNguyen.map((y) => y.id), [yn.p['id']]);
    await s.writer.flush();
    expect(s.writer.pendingCount, 5);
    api.offline = false;
    await s.writer.flush(force: true);
    expect(s.writer.ops, isEmpty);
    expect(s.teacher.classData('TS2A')!.pendingOverlay, 0);
    // Đã gửi nhưng chưa tải lại: vẫn thấy điểm danh vừa gửi (không "mất" trên màn hình).
    expect(s.teacher.classData('TS2A')!.attendanceOf('2026-10-11', 'hoc')['HS0009'], 'P');
    // Tải lại sau đó → dữ liệu máy chủ là chuẩn, thôi phủ op đã nhận.
    now = now.add(const Duration(minutes: 10));
    await s.teacher.pull('TS2A', fresh: true);
    expect(s.teacher.classData('TS2A')!.attendanceOf('2026-10-11', 'hoc')['HS0009'], isNot('P'));
  });

  test('RATE_LIMITED / mất mạng khi đã có đệm → trả đệm, không ném lỗi', () async {
    await s.teacher.pull('TS2A');
    api.handlers['teacher.pull'] = (_) => throw const SyncError(ErrCode.rateLimited, 'Vừa tải xong', retryAfter: 30);
    expect((await s.teacher.pull('TS2A', fresh: true)).hs, hasLength(10));
    api.offline = true;
    expect((await s.teacher.pull('TS2A')).hs, hasLength(10));
  });

  test('refreshStale chỉ tải lớp đã cũ', () async {
    await s.teacher.pull('TS2A');
    await s.teacher.refreshStale();
    expect(api.callsOf('teacher.pull'), hasLength(1));
    now = now.add(const Duration(minutes: 31));
    await s.teacher.refreshStale();
    expect(api.callsOf('teacher.pull'), hasLength(2));
  });

  test('phiếu liên kết: chỉ trong bộ nhớ, không lưu mã cá nhân xuống máy', () async {
    final slips = await s.teacher.linkSlips('TS2A');
    expect(slips.slips.single.maCaNhan, 'TABP5FP9V37E');
    final payload = LinkPayload.parse(slips.payloadFor(slips.slips.single, testServer))!;
    expect(payload.personalCode, 'TABP5FP9V37E');
    for (final k in s.prefs!.getKeys()) {
      expect('${s.prefs!.get(k)}', isNot(contains('TABP5FP9V37E')), reason: k);
    }
  });

  test('kho chung: nhớ trong phiên, làm mới gửi v', () async {
    final a = await s.teacher.shared();
    final b = await s.teacher.shared();
    expect(identical(a, b), isTrue);
    await s.teacher.shared(force: true);
    expect(api.callsOf('teacher.shared').last.p['v'], 'v1');
  });

  test('admin: chỉ admin gọi được, dữ liệu tổng chỉ trong bộ nhớ', () async {
    api.handlers['admin.pull'] = (_) => contractJson('admin_pull.json')['d'];
    await expectLater(s.admin.pull(), throwsA(isA<SyncError>().having((e) => e.code, 'code', 'FORBIDDEN')));
    s.overrideAuth(FakeTeacherAuth.signedIn(ma: 'ADMIN1', admin: true, lop: ['TS2A', 'TS2B', 'XL1A']));
    final org = await s.admin.pull();
    expect(org.hocSinh, hasLength(25));
    expect(s.prefs!.getKeys().where((k) => '${s.prefs!.get(k)}'.contains('TABP5FP9V37E')), isEmpty);
    api.handlers['admin.resetPin'] = (c) => {'ma_glv': c.p['ma_glv'], 'pin': '135246'};
    expect(await s.admin.resetPin('GLV02'), '135246');
    s.admin.clear();
    expect(s.admin.org, isNull);
  });
}
