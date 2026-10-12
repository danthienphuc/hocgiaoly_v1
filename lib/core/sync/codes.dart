import 'dart:convert';
import 'dart:math';

import 'api_contract.dart';

/// Mã Crockford base32 (không có I, L, O, U — khó nhầm khi đọc/gõ).
abstract final class Crockford {
  static const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static final _valid = RegExp(r'^[0-9A-HJKMNP-TV-Z]+$');

  /// Viết hoa, bỏ '-'/khoảng trắng, O→0, I/L→1.
  static String clean(String s) =>
      s.toUpperCase().replaceAll(RegExp(r'[-\s]'), '').replaceAll('O', '0').replaceAll(RegExp('[IL]'), '1');

  /// Chuẩn hoá và kiểm độ dài; null nếu sai.
  static String? normalize(String? s, {int length = 12}) {
    if (s == null) return null;
    final c = clean(s);
    return c.length == length && _valid.hasMatch(c) ? c : null;
  }

  static String random(int n, [Random? rnd]) {
    final r = rnd ?? Random.secure();
    return List.generate(n, (_) => alphabet[r.nextInt(32)]).join();
  }

  /// "TABP5FP9V37E" → "TABP-5FP9-V37E" (để in / đọc).
  static String group(String code, [int size = 4]) {
    final out = StringBuffer();
    for (var i = 0; i < code.length; i++) {
      if (i > 0 && i % size == 0) out.write('-');
      out.write(code[i]);
    }
    return out.toString();
  }
}

/// Mã cá nhân bí mật (12 ký tự Crockford, 60 bit) — mở được dữ liệu của riêng một em.
abstract final class PersonalCode {
  static String? normalize(String? s) => Crockford.normalize(s, length: 12);
  static String display(String code) => Crockford.group(normalize(code) ?? code);
}

/// Mã lớp phụ huynh: `MALOP-MADOC` (vd. TS2A-K7M2QX). ma_lop 2–8 chữ/số; ma_doc 6 ký tự Crockford bí mật.
class ClassCode {
  final String lop;
  final String doc;
  const ClassCode(this.lop, this.doc);

  static final _lop = RegExp(r'^[A-Z0-9]{2,8}$');

  static bool isLop(String s) => _lop.hasMatch(s);

  /// Chấp nhận chữ thường, khoảng trắng, O/I/L trong phần mã đọc. null nếu sai dạng.
  static ClassCode? parse(String? raw) {
    if (raw == null) return null;
    final s = raw.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    final i = s.lastIndexOf('-');
    if (i <= 0) return null;
    final lop = s.substring(0, i);
    final doc = Crockford.normalize(s.substring(i + 1), length: 6);
    if (!_lop.hasMatch(lop) || doc == null) return null;
    return ClassCode(lop, doc);
  }

  @override
  String toString() => '$lop-$doc';

  @override
  bool operator ==(Object other) => other is ClassCode && other.lop == lop && other.doc == doc;

  @override
  int get hashCode => Object.hash(lop, doc);
}

enum LinkKind {
  /// Phiếu liên kết hồ sơ con ↔ lớp (#48).
  link,

  /// Thẻ điểm danh của học sinh (#19).
  studentCard,

  /// Cài máy giáo lý viên.
  teacherSetup,

  /// QR dán ở cửa nhà thờ (#20, tuỳ chọn).
  churchDoor,
}

/// Nội dung một mã QR / đường dẫn của hệ thống (mọi dạng ở idea/13 §3).
class LinkPayload {
  final LinkKind kind;

  /// URL Web App (link, teacherSetup).
  final String? server;
  final ClassCode? classCode;

  /// Mã cá nhân đã chuẩn hoá (link).
  final String? personalCode;

  /// Thẻ điểm danh.
  final String? lop;
  final String? maQr;

  /// Cài máy GLV.
  final String? maGlv;

  /// Cửa nhà thờ: tháng yyyymm + mã.
  final String? month;
  final String? doorCode;

  const LinkPayload._(this.kind,
      {this.server, this.classCode, this.personalCode, this.lop, this.maQr, this.maGlv, this.month, this.doorCode});

  factory LinkPayload.link({required String server, required ClassCode classCode, required String personalCode}) =>
      LinkPayload._(LinkKind.link,
          server: server, classCode: classCode, personalCode: PersonalCode.normalize(personalCode) ?? personalCode);

  factory LinkPayload.studentCard(String lop, String maQr) =>
      LinkPayload._(LinkKind.studentCard, lop: lop.toUpperCase(), maQr: maQr.toUpperCase());

  factory LinkPayload.teacherSetup(String server, String maGlv) =>
      LinkPayload._(LinkKind.teacherSetup, server: server, maGlv: maGlv.toUpperCase());

  factory LinkPayload.churchDoor(String month, String doorCode) =>
      LinkPayload._(LinkKind.churchDoor, month: month, doorCode: doorCode);

  static String _b64(String s) => base64Url.encode(utf8.encode(s)).replaceAll('=', '');

  static String? _unb64(String s) {
    try {
      return utf8.decode(base64Url.decode(base64Url.normalize(s)));
    } catch (_) {
      return null;
    }
  }

  static bool _isHttpUrl(String? s) {
    final u = s == null ? null : Uri.tryParse(s);
    return u != null && (u.scheme == 'https' || u.scheme == 'http') && u.host.isNotEmpty;
  }

  /// Đọc mọi dạng: `HGL1|S|…`, `HGL1|L|…`, `HGL1|G|…`, `HGL1|M|…`, hoặc `https://<pwa>/#link=<HGL1|L|… đã mã hoá URL>`.
  /// null nếu không phải mã của app.
  static LinkPayload? parse(String? raw) {
    if (raw == null) return null;
    var s = raw.trim();
    if (s.isEmpty) return null;
    if (s.startsWith('http://') || s.startsWith('https://')) {
      final i = s.indexOf('#${QrKind.webFragment}');
      if (i < 0) return null;
      try {
        s = Uri.decodeComponent(s.substring(i + 1 + QrKind.webFragment.length));
      } catch (_) {
        return null;
      }
    }
    final p = s.split('|');
    if (p.length < 4 || p[0] != QrKind.version) return null;
    switch (p[1]) {
      case QrKind.studentCard:
        final lop = p[2].trim().toUpperCase(), qr = p[3].trim().toUpperCase();
        if (!ClassCode.isLop(lop) || !RegExp(r'^[0-9A-Z]{4,8}$').hasMatch(qr)) return null;
        return LinkPayload.studentCard(lop, qr);
      case QrKind.link:
        if (p.length < 5) return null;
        final url = _unb64(p[2]);
        final cc = ClassCode.parse(p[3]);
        final code = PersonalCode.normalize(p[4]);
        if (!_isHttpUrl(url) || cc == null || code == null) return null;
        return LinkPayload.link(server: url!, classCode: cc, personalCode: code);
      case QrKind.teacherSetup:
        final url = _unb64(p[2]);
        final ma = p[3].trim().toUpperCase();
        if (!_isHttpUrl(url) || !RegExp(r'^[A-Z0-9_-]{2,20}$').hasMatch(ma)) return null;
        return LinkPayload.teacherSetup(url!, ma);
      case QrKind.churchDoor:
        if (!RegExp(r'^\d{6}$').hasMatch(p[2]) || p[3].isEmpty) return null;
        return LinkPayload.churchDoor(p[2], p[3]);
    }
    return null;
  }

  /// Chuỗi chuẩn để in thành QR.
  String encode() => switch (kind) {
        LinkKind.link => [QrKind.version, QrKind.link, _b64(server!), classCode.toString(), personalCode].join('|'),
        LinkKind.studentCard => [QrKind.version, QrKind.studentCard, lop, maQr].join('|'),
        LinkKind.teacherSetup => [QrKind.version, QrKind.teacherSetup, _b64(server!), maGlv].join('|'),
        LinkKind.churchDoor => [QrKind.version, QrKind.churchDoor, month, doorCode].join('|'),
      };

  /// Đường dẫn bản web (PWA) mở thẳng màn liên kết: `https://<pwa>/#link=<…>`.
  String toWebLink(String pwaUrl) {
    final base = pwaUrl.endsWith('/') ? pwaUrl.substring(0, pwaUrl.length - 1) : pwaUrl;
    return '$base/#${QrKind.webFragment}${Uri.encodeComponent(encode())}';
  }

  @override
  String toString() => 'LinkPayload(${kind.name}, ${encode()})';
}

/// Tuần ISO-8601: "2026-W42" (thứ Hai là đầu tuần) — khớp isoWeek_ của Apps Script.
String isoWeek(DateTime day) {
  final d = DateTime.utc(day.year, day.month, day.day);
  final thursday = d.add(Duration(days: 4 - d.weekday));
  final jan1 = DateTime.utc(thursday.year, 1, 1);
  final week = thursday.difference(jan1).inDays ~/ 7 + 1;
  return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
}

final _cidRandom = Random.secure();
const _cidChars = '0123456789abcdefghijklmnopqrstuvwxyz';

/// Mã thao tác 16 ký tự ngẫu nhiên (sinh khi vào hàng đợi, giữ nguyên khi gửi lại).
String newCid([Random? rnd]) {
  final r = rnd ?? _cidRandom;
  return List.generate(16, (_) => _cidChars[r.nextInt(_cidChars.length)]).join();
}
