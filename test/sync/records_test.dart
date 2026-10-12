import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';

import '../support/sync_env.dart';

void main() {
  test('đếm & tỉ lệ chuyên cần (phép tính theo trọng số, bỏ buổi chưa ghi)', () {
    final s = attendanceStats('CCVPT-');
    expect((s.present, s.late, s.excused, s.absent, s.recorded), (2, 1, 1, 1, 5));
    expect(attendanceRate('CCVPT-'), closeTo((2 + 1 + 0.5) / 5, 1e-9));
    expect(attendanceRate('CCVPT', excusedWeight: 0), closeTo(3 / 5, 1e-9));
    expect(attendanceRate('---'), isNull);
    expect(attendanceRate(''), isNull);
  });

  test('vắng liên tiếp từ buổi gần nhất', () {
    expect(consecutiveAbsences('CCVVV'), 3);
    expect(consecutiveAbsences('CCVV-V'), 3, reason: 'bỏ qua buổi chưa ghi');
    expect(consecutiveAbsences('VVC'), 0);
    expect(consecutiveAbsences('CVPV'), 1);
    expect(consecutiveAbsences('CVPV', countExcused: true), 3);
    expect(consecutiveAbsences(''), 0);
  });

  test('ghép chuỗi điểm danh với ngày buổi học', () {
    expect(decodeAttendance('C-V', ['2026-09-13', '2026-09-20', '2026-09-27']), [('2026-09-13', 'C'), ('2026-09-27', 'V')]);
  });

  test('điểm trung bình có hệ số (bỏ hạnh kiểm, bỏ loại không có hệ số)', () {
    final w = parseWeights('mieng:1, 15p:1,1t:2,hk:3,sai');
    expect(w, {'mieng': 1.0, '15p': 1.0, '1t': 2.0, 'hk': 3.0});
    final avg = weightedAverage(const [ScoreEntry('mieng', 'a', 8), ScoreEntry('1t', 'b', 5), ScoreEntry('khac', 'c', 0)], w);
    expect(avg, closeTo((8 + 5 * 2) / 3, 1e-9));
    expect(weightedAverage(const [], w), isNull);
    expect(weightedAverageRows(const [ScoreRow(hs: 'x', loai: 'hanh_kiem', dot: 'HK1', diem: 'T'), ScoreRow(hs: 'x', loai: 'hk', dot: 'HK1', diem: '7,5')], w), 7.5);
  });

  test('đếm lễ theo khoảng ngày', () {
    const m = ['2026-10-04', '2026-10-11', '2026-11-01'];
    expect(massCount(m), 3);
    expect(massCount(m, from: '2026-10-05', to: '2026-10-31'), 1);
  });

  test('xét điều kiện: chỉ "Đủ" hoặc "Cần xem xét" kèm lý do nhẹ nhàng', () {
    const cfg = ClassConfig();
    final ok = evaluate(a: 'CCCCC', m: const ['a', 'b', 'c'], s: const [ScoreEntry('mieng', 'd', 8)], cfg: cfg, expectedMasses: 4);
    expect(ok.label, 'Đủ');
    final review = evaluate(a: 'CVVVC', m: const [], s: const [ScoreEntry('mieng', 'd', 3)], cfg: cfg, expectedMasses: 4);
    expect(review.label, 'Cần xem xét');
    expect(review.reasons, hasLength(3));
    expect(review.reasons.join(' ').toLowerCase(), isNot(contains('trượt')));
  });

  test('dữ liệu lớp của GLV (contract/teacher_pull_TS2A.json): chuỗi điểm danh, em cần quan tâm', () {
    final d = TeacherClassData.fromJson(contractJson('teacher_pull_TS2A.json')['d'] as Map<String, dynamic>);
    expect(d.sessions(buoi: 'hoc').map((s) => s.ngay), ['2026-09-13', '2026-09-20', '2026-09-27', '2026-10-04', '2026-10-11']);
    expect(d.attendanceString('HS0006'), 'CCVVV');
    expect(d.attendanceString('HS0010'), 'CC---');
    expect(needsCare(d), {'HS0006': 3});
    expect(d.massDates('HS0001'), ['2026-10-04', '2026-10-11']);
    expect(d.attendanceOf('2026-10-11', 'le')['HS0004'], 'V');
    expect(weightedAverageRows(d.scoresOf('HS0001'), parseWeights(d.cfg.heSoDiem)), closeTo(8.5, 1e-9));
  });
}
