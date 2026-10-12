import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';

import '../support/sync_env.dart';

void main() {
  final v = contractJson('seal_vectors.json');

  test('chuẩn hoá mã cá nhân khớp vector Node', () {
    for (final c in (v['norm'] as List).cast<Map>()) {
      expect(Seal.norm(c['in'] as String), c['out'], reason: '${c['in']}');
    }
  });

  test('id16 và niêm phong khớp từng byte với node:crypto / Apps Script', () {
    for (final c in (v['seal'] as List).cast<Map>()) {
      final code = c['code'] as String, lop = c['lop'] as String, pt = c['pt'] as String;
      expect(Seal.id16(code, lop), c['id16']);
      final iv = base64Url.decode(base64Url.normalize(c['nonce'] as String));
      expect(Seal.seal(code, lop, pt, nonce: iv), c['sealed']);
      expect(Seal.open(code, lop, c['sealed'] as String), pt);
      // Mã viết thường / có gạch vẫn mở được.
      expect(Seal.open(code.toLowerCase().replaceAllMapped(RegExp('.{4}'), (m) => '${m[0]}-'), lop, c['sealed'] as String), pt);
    }
  });

  test('từ chối dữ liệu bị sửa, sai mã, sai lớp, sai phiên bản', () {
    for (final c in (v['reject'] as List).cast<Map>()) {
      expect(Seal.open(c['code'] as String, c['lop'] as String, c['sealed'] as String), isNull, reason: '${c['why']}');
    }
    expect(Seal.open('KHONGHOPLE', 'TS2A', (v['seal'] as List).first['sealed'] as String), isNull);
  });

  test('nonce ngẫu nhiên: mỗi lần khác nhau, vẫn mở được', () {
    final a = Seal.seal('TABP5FP9V37E', 'TS2A', 'Xin chào 🙏');
    final b = Seal.seal('TABP5FP9V37E', 'TS2A', 'Xin chào 🙏');
    expect(a, isNot(b));
    expect(Seal.open('TABP5FP9V37E', 'TS2A', a), 'Xin chào 🙏');
  });

  test('bằng chứng điểm danh lễ khớp vector', () {
    for (final c in (v['checkin'] as List).cast<Map>()) {
      expect(Seal.checkinProof(c['code'] as String, c['lop'] as String, c['ngay'] as String, c['door'] as String), c['proof']);
    }
  });

  test('mở được blob trong snapshot thật của máy chủ (contract/snap_TS2A.json) bằng mã trên phiếu', () {
    final snap = ClassSnapshot.fromJson(contractJson('snap_TS2A.json')['d'] as Map<String, dynamic>);
    final seed = seedJson();
    var opened = 0;
    for (final h in (seed['hocSinh'] as List).cast<Map>().where((h) => h['ma_lop'] == 'TS2A' && h['trang_thai'] == null)) {
      final blob = snap.hs[Seal.id16(h['ma_ca_nhan'] as String, 'TS2A')];
      expect(blob, isNotNull, reason: '${h['ma_hs']}');
      final rec = MyRecord.decode(Seal.open(h['ma_ca_nhan'] as String, 'TS2A', blob!)!);
      expect(rec.name, '${h['ten_thanh']} ${h['ho_ten']}');
      opened++;
    }
    expect(opened, 9);
  });
}
