import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/scripted_sync_api.dart';
import '../support/sync_env.dart';

void main() {
  late ScriptedSyncApi api;
  late Sync s;
  late DateTime now;
  final snapJson = contractJson('snap_TS2A.json')['d'] as Map<String, dynamic>;
  final pubJson = contractJson('pub.json')['d'] as Map<String, dynamic>;

  setUp(() async {
    now = DateTime(2026, 10, 13, 8);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    AppState.i.resetForTest();
    await AppState.i.load(prefs: prefs);
    api = ScriptedSyncApi({
      'pub': (c) => c.query['v'] == pubJson['ver'] ? const ApiResponse(notModified: true) : pubJson,
      'snap': (c) {
        if (c.query['c'] != 'TS2A-K7M2QX') throw const SyncError(ErrCode.notFound, 'Mã lớp không đúng.');
        return c.query['v'] == snapJson['ver'] ? const ApiResponse(notModified: true) : snapJson;
      },
      'basket.add': (_) => {'seq': 1},
    });
    s = await setUpSync(api: api, clock: () => now, configured: false, prefs: prefs);
  });

  LinkPayload slip(String code) =>
      LinkPayload.link(server: testServer, classCode: const ClassCode('TS2A', 'K7M2QX'), personalCode: code);

  test('liên kết bằng phiếu: lưu vào hồ sơ, mở đúng dữ liệu của con', () async {
    final p = AppState.i.addProfile(name: 'An', group: AgeGroup.chungNhan);
    expect(s.links.isLinked(p), isFalse);
    final v = await s.links.link(p, LinkPayload.parse(slip('tabp-5fp9-v37e').encode())!);
    expect(v.record!.name, 'Maria Nguyễn Thị An');
    expect(v.record!.a, 'CCCCC');
    expect(v.classInfo.ten, 'Thêm Sức 2A');
    expect(v.pub!.tenXu, 'Giáo xứ Thánh Giuse (mẫu)');
    final saved = AppState.i.profiles.single;
    expect((saved.classCode, saved.personalCode, saved.classServer), ('TS2A-K7M2QX', 'TABP5FP9V37E', testServer));
    expect(s.links.isLinked(saved), isTrue);
    expect(s.links.view(saved)!.record!.m, ['2026-10-04', '2026-10-11']);
  });

  test('mã cá nhân sai / mã lớp sai → lỗi tiếng Việt, hồ sơ không đổi', () async {
    final p = AppState.i.addProfile(name: 'Bình', group: AgeGroup.chungNhan);
    await expectLater(s.links.link(p, slip('7ZXG8JEE4CB8')), throwsA(isA<SyncError>().having((e) => e.message, 'msg', contains('không khớp'))));
    await expectLater(
        s.links.link(p, LinkPayload.link(server: testServer, classCode: const ClassCode('TS2A', 'AAAAAA'), personalCode: 'TABP5FP9V37E')),
        throwsA(isA<SyncError>().having((e) => e.code, 'code', 'NOT_FOUND')));
    await expectLater(s.links.link(p, LinkPayload.studentCard('TS2A', 'SCHJ0')), throwsA(isA<SyncError>()));
    expect(p.classCode, isNull);
    expect(s.links.isLinked(p), isFalse);
  });

  test('chính sách làm mới: đệm 6 giờ, kéo làm mới tối đa 1 lần / 10 phút, gửi v → nm', () async {
    final p = AppState.i.addProfile(name: 'An', group: AgeGroup.chungNhan);
    await s.links.link(p, slip('TABP5FP9V37E'));
    final n = api.callsOf('snap').length;
    await s.links.refresh(p);
    expect(api.callsOf('snap').length, n, reason: 'còn mới');
    await s.links.refresh(p, force: true);
    expect(api.callsOf('snap').length, n, reason: 'chưa quá 10 phút');
    now = now.add(const Duration(minutes: 11));
    await s.links.refresh(p, force: true);
    expect(api.callsOf('snap').length, n + 1);
    expect(api.callsOf('snap').last.query['v'], snapJson['ver']);
    now = now.add(const Duration(hours: 7));
    await s.links.refreshAll();
    expect(api.callsOf('snap').length, n + 2);
    expect(s.snapshots.fetchedAt(testServer, const ClassCode('TS2A', 'K7M2QX')), now);
  });

  test('mất mạng vẫn xem được bản đệm', () async {
    final p = AppState.i.addProfile(name: 'An', group: AgeGroup.chungNhan);
    await s.links.link(p, slip('TABP5FP9V37E'));
    api.offline = true;
    now = now.add(const Duration(days: 2));
    final v = await s.links.refresh(p, force: true);
    expect(v!.record!.name, 'Maria Nguyễn Thị An');
    expect(v.isStale(now), isTrue);
  });

  test('giỏ hoa: chỉ khi phụ huynh bật; ẩn danh (mã ngẫu nhiên, không tên, không mã cá nhân)', () async {
    final p = AppState.i.addProfile(name: 'An', group: AgeGroup.chungNhan);
    await s.links.link(p, slip('TABP5FP9V37E'));
    expect(await s.links.contributeFlowers(p, {'prayer': 3}), isNull, reason: 'chưa đồng ý');
    p.classFlowers = true;
    AppState.i.updateProfile(p);
    final op = await s.links.contributeFlowers(p, {'prayer': 3, 'mass': 1, 'journal': 9, 'deed': 0}, day: DateTime(2026, 10, 13));
    expect(op!.p['counts'], {'prayer': 3, 'mass': 1});
    expect(op.p['tuan'], '2026-W42');
    expect(op.p['c'], 'TS2A-K7M2QX');
    final text = op.toJson().toString();
    expect(text, isNot(contains('TABP5FP9V37E')));
    expect(text, isNot(contains('An')));
    final g = op.p['g'];
    await s.links.contributeFlowers(p, {'prayer': 2}, day: DateTime(2026, 10, 14));
    expect(s.writer.ops.single.p['counts'], {'prayer': 5, 'mass': 1}, reason: 'cùng tuần → gộp');
    expect(s.writer.ops.single.p['g'], g);
    await s.writer.flush();
    expect(api.callsOf('basket.add').single.p['cid'], isNotEmpty);
  });

  test('huỷ liên kết xoá mã khỏi hồ sơ và tắt góp hoa', () async {
    final p = AppState.i.addProfile(name: 'An', group: AgeGroup.chungNhan);
    await s.links.link(p, slip('TABP5FP9V37E'));
    p.classFlowers = true;
    await s.links.unlink(p);
    expect((p.classCode, p.personalCode, p.classServer, p.classFlowers), (null, null, null, false));
    expect(s.links.view(p), isNull);
  });
}
