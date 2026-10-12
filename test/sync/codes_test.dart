import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';

import '../support/sync_env.dart';

void main() {
  group('Crockford & mã', () {
    test('chuẩn hoá, độ dài, nhóm hiển thị', () {
      expect(Crockford.normalize('k7m2-qx9a-b3cd'), 'K7M2QX9AB3CD');
      expect(Crockford.normalize('oil0 oil0 oil0'), '011001100110');
      expect(Crockford.normalize('ABCDEFGHJKMU'), isNull, reason: 'U không có trong Crockford');
      expect(Crockford.normalize('K7M2QX', length: 6), 'K7M2QX');
      expect(PersonalCode.display('tabp5fp9v37e'), 'TABP-5FP9-V37E');
      expect(RegExp(r'^[0-9A-HJKMNP-TV-Z]{12}$').hasMatch(Crockford.random(12)), isTrue);
    });

    test('ClassCode.parse chấp nhận chữ thường, khoảng trắng, O/I/L trong mã đọc', () {
      expect(ClassCode.parse('ts2a-k7m2qx'), const ClassCode('TS2A', 'K7M2QX'));
      expect(ClassCode.parse(' TS2A - K7M2QO '), const ClassCode('TS2A', 'K7M2Q0'));
      expect(ClassCode.parse('TS2A-K7M2Q'), isNull);
      expect(ClassCode.parse('T-K7M2QX'), isNull);
      expect(ClassCode.parse('TS2AK7M2QX'), isNull);
      expect(ClassCode.parse(null), isNull);
      expect(ClassCode.parse('XL1A-H3K9PZ').toString(), 'XL1A-H3K9PZ');
    });

    test('newCid: 16 ký tự, không trùng', () {
      final s = {for (var i = 0; i < 500; i++) newCid()};
      expect(s.length, 500);
      expect(s.every((c) => RegExp(r'^[0-9a-z]{16}$').hasMatch(c)), isTrue);
    });

    test('isoWeek khớp Apps Script', () {
      expect(isoWeek(DateTime(2026, 10, 13)), '2026-W42');
      expect(isoWeek(DateTime(2026, 10, 12)), '2026-W42');
      expect(isoWeek(DateTime(2026, 10, 18)), '2026-W42');
      expect(isoWeek(DateTime(2027, 1, 1)), '2026-W53');
      expect(isoWeek(DateTime(2026, 1, 1)), '2026-W01');
      expect(isoWeek(DateTime(2024, 12, 30)), '2025-W01');
    });
  });

  group('LinkPayload — mọi dạng QR (idea/13 §3)', () {
    const url = testServer;

    test('phiếu liên kết: mã hoá ↔ đọc lại, dạng web #link=', () {
      final p = LinkPayload.link(server: url, classCode: const ClassCode('TS2A', 'K7M2QX'), personalCode: 'tabp-5fp9-v37e');
      final s = p.encode();
      expect(s, startsWith('HGL1|L|'));
      expect(s.split('|').sublist(3), ['TS2A-K7M2QX', 'TABP5FP9V37E']);
      final back = LinkPayload.parse(s)!;
      expect(back.kind, LinkKind.link);
      expect(back.server, url);
      expect(back.classCode, const ClassCode('TS2A', 'K7M2QX'));
      expect(back.personalCode, 'TABP5FP9V37E');
      final web = p.toWebLink('https://xu-doan.github.io/hocgiaoly/');
      expect(web, startsWith('https://xu-doan.github.io/hocgiaoly/#link=HGL1%7CL%7C'));
      expect(LinkPayload.parse(web)!.personalCode, 'TABP5FP9V37E');
    });

    test('thẻ điểm danh, cài máy GLV, cửa nhà thờ', () {
      final card = LinkPayload.parse('HGL1|S|TS2A|SCHJ0')!;
      expect((card.kind, card.lop, card.maQr), (LinkKind.studentCard, 'TS2A', 'SCHJ0'));
      expect(LinkPayload.studentCard('ts2a', 'schj0').encode(), 'HGL1|S|TS2A|SCHJ0');
      final g = LinkPayload.teacherSetup(url, 'glv01');
      final g2 = LinkPayload.parse(g.encode())!;
      expect((g2.kind, g2.server, g2.maGlv), (LinkKind.teacherSetup, url, 'GLV01'));
      final m = LinkPayload.parse('HGL1|M|202610|Ab3-_x')!;
      expect((m.kind, m.month, m.doorCode), (LinkKind.churchDoor, '202610', 'Ab3-_x'));
    });

    test('mã lạ / hỏng → null', () {
      for (final bad in [
        '',
        'xin chào',
        'HGL2|S|TS2A|SCHJ0',
        'HGL1|S|T|SCHJ0',
        'HGL1|L|khongphaibase64!|TS2A-K7M2QX|TABP5FP9V37E',
        'HGL1|L|${LinkPayload.teacherSetup(url, 'X1').encode().split('|')[2]}|TS2A-K7M2QX|SAI',
        'HGL1|G|aGVsbG8|GLV01',
        'HGL1|M|2026|abc',
        'https://example.com/khong-co-link',
        'HGL1|X|a|b',
      ]) {
        expect(LinkPayload.parse(bad), isNull, reason: bad);
      }
    });
  });
}
