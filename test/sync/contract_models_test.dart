import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';

import '../support/sync_env.dart';

/// DTO đọc đúng phản hồi THẬT của mã Apps Script (fixture sinh bởi backend/apps_script/tools/gen_contract.mjs).
void main() {
  test('PublicSnapshot', () {
    final r = ApiResponse.fromJson(contractJson('pub.json'));
    final p = PublicSnapshot.fromJson(r.map);
    expect(p.tenXu, 'Giáo xứ Thánh Giuse (mẫu)');
    expect(p.namHoc, '2026-2027');
    expect(p.ver, isNotEmpty);
    expect(p.lichLe.first.dayLabel, 'Chúa Nhật');
    expect(p.lichLe.first.time, (5, 30));
    expect(p.lichLe.map((m) => m.weekday), [7, 7, 7, 1, 6]);
    expect(p.lich.every((e) => e.phamVi == 'all'), isTrue);
    expect(p.bangTin.single.ghim, isTrue);
    expect(p.taiNguyen.single.url.toString(), 'https://www.youtube.com/watch?v=aBcDeFgHiJk');
    expect(p.congKhai.leBuoc, ['12-25', '08-15', '11-01']);
    expect(p.congKhai.khoi.map((k) => k.levelId), ['cap1', 'cap2']);
    expect(PublicSnapshot.fromJson(p.toJson()).toJson(), p.toJson());
  });

  test('ClassSnapshot + MyClassView', () {
    final s = ClassSnapshot.fromJson(ApiResponse.fromJson(contractJson('snap_TS2A.json')).map);
    expect(s.lop.ma, 'TS2A');
    expect(s.lop.glv, 'Maria Nguyễn Thị Ngọc');
    expect(s.buoi, hasLength(5));
    expect(s.hs, hasLength(9));
    expect(s.gioHoa.hien, isTrue);
    expect(s.gioHoa.theoLoai['prayer'], 23);
    expect(s.xemDiem, isTrue);
    expect(ClassSnapshot.fromJson(s.toJson()).toJson(), s.toJson());
    final pub = PublicSnapshot.fromJson(ApiResponse.fromJson(contractJson('pub.json')).map);
    final rec = MyRecord.decode(Seal.open('TABP5FP9V37E', 'TS2A', s.hs[Seal.id16('TABP5FP9V37E', 'TS2A')]!)!);
    final v = MyClassView(server: testServer, classCode: const ClassCode('TS2A', 'K7M2QX'), snap: s, record: rec, pub: pub, fetchedAt: DateTime(2026, 10, 13));
    expect(v.record!.a, 'CCCCC');
    expect(v.record!.s.map((e) => '${e.loai}:${e.diem}'), ['mieng:8', '15p:9']);
    expect(v.record!.hk, 'T');
    expect(v.calendar.map((e) => e.ngay).toList(), [...v.calendar.map((e) => e.ngay)]..sort());
    expect(v.bulletins.first.ghim, isTrue);
    expect(v.upcoming(DateTime(2026, 10, 13)).first.ngay, '2026-10-18');
    expect(v.isStale(DateTime(2026, 10, 15)), isTrue);
  });

  test('TeacherClassData (không có mã cá nhân)', () {
    final d = TeacherClassData.fromJson(ApiResponse.fromJson(contractJson('teacher_pull_TS2A.json')).map);
    expect(d.hs, hasLength(10));
    expect(d.activeStudents, hasLength(9));
    expect(d.student('HS0001')!.displayName, 'Maria Nguyễn Thị An');
    expect(d.byQr('schj0')!.ma, 'HS0001');
    expect(d.student('HS0001')!.phDt, '0912000001');
    expect(d.cfg.canhBaoVang, 3);
    expect(d.cfg.leBuoc, ['12-25', '08-15', '11-01']);
    expect(d.yNguyen.single.id, 'yn001');
    final round = TeacherClassData.fromJson(d.toJson());
    expect(round.toJson(), d.toJson());
    expect(d.student('HS0001')!.qrPayload('TS2A'), 'HGL1|S|TS2A|SCHJ0');
  });

  test('OrgData (admin, chỉ trong bộ nhớ)', () {
    final o = OrgData.fromJson(ApiResponse.fromJson(contractJson('admin_pull.json')).map);
    expect(o.hocSinh, hasLength(25));
    expect(o.classes.map((c) => c.ma), containsAll(['TS2A', 'TS2B', 'XL1A']));
    expect(o.studentsOf('TS2B'), hasLength(8));
    expect(o.tk['HS0006']!.a, 'CCVVV');
    expect(o.buoi['XL1A'], ['2026-10-11']);
    expect(o.config.nguongChuyenCan, 0.8);
    expect(o.glv.every((g) => !g.containsKey('pin_hash')), isTrue);
  });

  test('kết quả batch: ok / dup / lỗi từng op', () {
    final ok = (ApiResponse.fromJson(contractJson('batch_ok.json')['response'] as Map<String, dynamic>).map['results'] as List)
        .map((e) => OpResult.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(ok.every((r) => r.ok && r.seq != null), isTrue);
    final mixed = (ApiResponse.fromJson(contractJson('batch_mixed.json')['response'] as Map<String, dynamic>).map['results'] as List)
        .map((e) => OpResult.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(mixed.map((r) => r.ok ? (r.dup ? 'dup' : 'ok') : r.err!.code),
        ['ok', 'dup', 'VALIDATION', 'FORBIDDEN', 'VALIDATION', 'VALIDATION', 'BAD_REQUEST', 'BAD_REQUEST']);
  });

  test('errors.json: mọi mã lỗi đọc được, cờ thử lại khớp máy chủ', () {
    final e = contractJson('errors.json');
    final retryable = (e['retryable'] as List).cast<String>().toSet();
    expect(ErrCode.retryable, retryable);
    final cases = (e['cases'] as Map).cast<String, dynamic>();
    for (final entry in cases.entries) {
      final err = SyncError.fromJson((entry.value as Map)['err'] as Map<String, dynamic>);
      expect(err.code, entry.key);
      expect(err.retryable, retryable.contains(entry.key), reason: entry.key);
      expect(err.message, isNotEmpty);
      if (err.retryable) expect(err.retryAfter, greaterThan(0));
    }
    expect(SyncError.fromJson(cases['AUTH_EXPIRED']['err'] as Map<String, dynamic>).isAuth, isTrue);
  });
}
