import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/admin/admin_common.dart';
import 'package:hocgiaoly_v1/features/admin/approvals.dart';
import 'package:hocgiaoly_v1/features/admin/church_door.dart';
import 'package:hocgiaoly_v1/features/admin/eligibility.dart';
import 'package:hocgiaoly_v1/features/admin/link_slips_pdf.dart';
import 'package:hocgiaoly_v1/features/admin/parish_certificate_pdf.dart';
import 'package:hocgiaoly_v1/features/admin/registry_export.dart';
import 'package:hocgiaoly_v1/features/admin/student_import.dart';

import '../support/sync_env.dart';

OrgData _org() => OrgData.fromJson(Map<String, dynamic>.from(contractJson('admin_pull.json')['d'] as Map), pulledAt: DateTime(2026, 10, 13, 8));

bool _isPdf(List<int> b) => b.length > 1000 && String.fromCharCodes(b.take(4)) == '%PDF';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final today = DateTime(2026, 10, 13);

  group('Dán bảng học sinh (TSV)', () {
    test('bỏ dòng tiêu đề và dòng trống, đọc 5 cột, chuẩn hoá điện thoại / năm sinh', () {
      final rows = parseStudentTable('Tên thánh\tHọ tên\tNăm sinh\tPhụ huynh\tĐiện thoại\r\n'
          'Maria\t  Lê  Thị Hoa \t2016\tGiuse Lê Văn Tư\t0912 345.678\n'
          '\n'
          'Phêrô\tTrần Văn Nam\t20x6\t\t\n'
          'Anna\tPhạm Ngọc Lan\t12/05/2015\tMaria Phạm\t+84 987 654 321\n'
          '\tKhông Tên Thánh\t2017\n');
      expect(rows, hasLength(4));
      expect(rows[0].toJson(), {'tenThanh': 'Maria', 'hoTen': 'Lê Thị Hoa', 'namSinh': '2016', 'phTen': 'Giuse Lê Văn Tư', 'phDt': '0912345678'});
      expect(rows[0].line, 2);
      expect(rows[1].ok, isFalse);
      expect(rows[1].problems, contains('Năm sinh chưa đúng'));
      expect(rows[2].namSinh, '2015');
      expect(rows[2].phDt, '+84987654321');
      expect(rows[3].tenThanh, '');
      expect(rows[3].hoTen, 'Không Tên Thánh');
      expect(rows.where((r) => r.ok), hasLength(3));
    });

    test('dòng một cột = họ tên; thiếu họ tên bị đánh dấu; chấp nhận dấu chấm phẩy', () {
      final rows = parseStudentTable('Nguyễn Văn A\nGiuse;;2015\nTêrêsa;Võ Thị B;2014;;0900');
      expect(rows[0].hoTen, 'Nguyễn Văn A');
      expect(rows[0].ok, isTrue);
      expect(rows[1].problems, contains('Thiếu họ tên'));
      expect(rows[2].hoTen, 'Võ Thị B');
      expect(rows[2].phDt, '0900');
    });
  });

  group('Xét đủ điều kiện (#33)', () {
    test('chỉ "Đủ" / "Cần xem xét", có lý do, không bao giờ "trượt"', () {
      final org = _org();
      final rep = evaluateClass(org, 'TS2A', today: today);
      expect(rep.rows, hasLength(9), reason: 'HS0010 đã chuyển lớp không được xét');
      expect(rep.rows.map((r) => r.label).toSet(), everyElement(isIn(['Đủ', 'Cần xem xét'])));
      final byId = {for (final r in rep.rows) cellOf(r.student, 'ma_hs'): r};
      expect(byId['HS0001']!.label, 'Đủ');
      expect(byId['HS0006']!.label, 'Cần xem xét');
      expect(byId['HS0006']!.verdict, startsWith('Cần xem xét: '));
      expect(byId['HS0006']!.reasons.join(), contains('Chuyên cần'));
      expect(byId['HS0006']!.reasons.join(), contains('Điểm trung bình'));
      // Theo buổi lễ đã điểm danh: lớp có 2 ngày lễ → HS0004 (0 lần) cần xem xét.
      expect(rep.expectedMasses, 2);
      expect(byId['HS0004']!.reasons.join(), contains('Thánh Lễ'));
      for (final r in rep.rows) {
        expect(r.verdict.toLowerCase(), isNot(contains('trượt')));
      }
    });

    test('cách tính Thánh Lễ: không xét / theo Chúa Nhật', () {
      final org = _org();
      expect(evaluateClass(org, 'TS2A', mode: MassMode.none).expectedMasses, isNull);
      // 06/09 → 13/10/2026: 6 Chúa Nhật, không có lễ buộc.
      expect(evaluateClass(org, 'TS2A', mode: MassMode.sundays, today: today).expectedMasses, 6);
      expect(sundaysAndObligations(DateTime(2026, 12, 20), DateTime(2026, 12, 31), leBuoc: ['12-25']), 3);
      // Lớp chưa ghi lễ nào → không xét tiêu chí lễ.
      expect(evaluateClass(org, 'XL1A').expectedMasses, isNull);
    });
  });

  group('Sổ bộ (#34)', () {
    test('CSV có BOM UTF-8, đủ cột, không có mã cá nhân; điện thoại chỉ khi bật', () {
      final org = _org();
      final bytes = registryCsv(org, const RegistryOptions());
      expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      final lines = text.split('\r\n');
      expect(lines.first, startsWith('STT,Mã HS,Mã lớp,Tên lớp,Khối,Tên thánh,Họ tên,Năm sinh'));
      expect(lines, hasLength(1 + 25));
      expect(text, contains('Nguyễn Thị An'));
      expect(text, isNot(contains('TABP5FP9V37E')), reason: 'không bao giờ xuất mã cá nhân');
      expect(text, isNot(contains('SCHJ0')), reason: 'không xuất mã QR');
      expect(text, isNot(contains('0912000001')));
      expect(text, contains('Đã chuyển'));
      final withPhone = utf8.decode(registryCsv(org, const RegistryOptions(phone: true, activeOnly: true, classes: {'TS2A'})).sublist(3));
      expect(withPhone, contains('0912000001'));
      expect(withPhone.split('\r\n'), hasLength(1 + 9));
    });

    test('PDF sổ bộ sinh được', () async {
      expect(_isPdf(await buildRegistryPdf(_org(), const RegistryOptions(), today: today)), isTrue);
    });
  });

  group('PDF', () {
    test('chứng nhận hàng loạt (#35): nhiều trang A4 ngang, bắt đầu %PDF', () async {
      final bytes = await buildParishCertificatesPdf(
        ParishCertInfo(
            tenXu: 'Giáo xứ Thánh Giuse', namHoc: '2026-2027', chaXu: 'Lm. Phêrô', truongBan: 'Giuse Quản', achievement: 'Đã hoàn thành chương trình Giáo lý Thêm Sức', date: today),
        const [
          ParishCertStudent(saintName: 'Maria', fullName: 'Nguyễn Thị An', birthYear: '2015', className: 'Thêm Sức 2A'),
          ParishCertStudent(saintName: 'Phêrô', fullName: 'Trần Minh Bảo', birthYear: '2015', className: 'Thêm Sức 2A'),
        ],
      );
      expect(_isPdf(bytes), isTrue);
      expect(latin1.decode(bytes, allowInvalid: true), contains('/Count 2'));
    });

    test('phiếu liên kết (#48): 2 phiếu / trang, QR theo payloadFor', () async {
      const slips = LinkSlips(lop: 'TS2A', code: 'TS2A-K7M2QX', tenLop: 'Thêm Sức 2A', tenXu: 'Giáo xứ Thử', slips: [
        LinkSlip(maHs: 'HS0001', ten: 'Maria Nguyễn Thị An', maCaNhan: 'TABP5FP9V37E', maQr: 'SCHJ0'),
        LinkSlip(maHs: 'HS0002', ten: 'Phêrô Trần Minh Bảo', maCaNhan: 'EQA9BP5GD8H1', maQr: 'HB8TP'),
        LinkSlip(maHs: 'HS0003', ten: 'Anna Lê Ngọc Châu', maCaNhan: '9TGCWCVS1JWN', maQr: 'PPS5K'),
      ]);
      final bytes = await buildLinkSlipsPdf(slips, testServer, namHoc: '2026-2027');
      expect(_isPdf(bytes), isTrue);
      expect(latin1.decode(bytes, allowInvalid: true), contains('/Count 2'));
      final p = LinkPayload.parse(slips.payloadFor(slips.slips.first, testServer))!;
      expect(p.personalCode, 'TABP5FP9V37E');
      expect(PersonalCode.display('TABP5FP9V37E'), 'TABP-5FP9-V37E');
      expect(consentText(tenXu: 'Giáo xứ Thử', namHoc: '2026-2027'), contains('13/2023/NĐ-CP'));
    });

    test('danh sách xét điều kiện & QR cửa nhà thờ', () async {
      final org = _org();
      expect(_isPdf(await buildEligibilityPdf(org, evaluateClass(org, 'TS2A'), today: today)), isTrue);
      final door = parseDoorInput('HGL1|M|202610|aB3_-x', '202610')!;
      expect(_isPdf(await buildChurchDoorPdf(door, tenXu: org.tenXu)), isTrue);
    });
  });

  test('QR cửa nhà thờ: dán cả dòng hoặc 6 ký tự; app không tự tính mã', () {
    expect(parseDoorInput('HGL1|M|202610|aB3_-x', '202611')!.month, '202610');
    expect(parseDoorInput('aB3_-x', '202610')!.encode(), 'HGL1|M|202610|aB3_-x');
    expect(parseDoorInput('HGL1|S|TS2A|SCHJ0', '202610'), isNull);
    expect(parseDoorInput('quá dài 123', '202610'), isNull);
    expect(doorCodeSnippet, contains('doorCode_('));
  });

  test('chờ duyệt: chỉ giáo án đã chia sẻ, sinh hoạt / tài nguyên chưa duyệt; từ chối bằng upsert', () {
    final org = _org();
    final p = pendingApprovals(org);
    expect(p.total, 1);
    expect(p.media.single['id'], 'tn002');
    expect(approvalPatch('TaiNguyen', 'tn002', approve: true), {'id': 'tn002', 'duyet': true});
    expect(approvalPatch('GiaoAn', 'ga9', approve: false), {'id': 'ga9', 'duyet': false, 'chia_se': false});
    expect(approvalPatch('SinhHoat', 'sh9', approve: false), {'id': 'sh9', 'duyet': false, 'trang_thai': 'an'});
  });

  test('tiện ích tổ chức', () {
    final org = _org();
    expect(org.classCode('TS2A'), 'TS2A-K7M2QX');
    expect(org.scopeLabel('all'), 'Toàn xứ');
    expect(org.scopeLabel('TS'), 'Khối Thêm Sức');
    expect(org.scopeLabel('TS2A'), 'Lớp Thêm Sức 2A');
    expect(org.levelOfScope('TS2B'), 'cap2');
    expect(org.teachersOf('XL1A').map((g) => g['ma_glv']), ['GLV02']);
    expect(org.studentsIn('TS2A', activeOnly: true), hasLength(9));
    expect(org.activeStudentCount, 24);
    expect(dmy('2026-10-18'), '18/10/2026');
    expect(truthy('TRUE'), isTrue);
    expect(truthy('FALSE'), isFalse);
  });
}
