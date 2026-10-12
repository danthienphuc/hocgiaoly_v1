import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'codes.dart';

/// Niêm phong dữ liệu từng em (idea/13 §3) — khớp Apps Script (src/20_crypto.js) và vector Node
/// (backend/apps_script/contract/seal_vectors.json):
///
///   K(p)  = HMAC_SHA256(key=utf8(norm), msg="hgl1|"+p+"|"+ma_lop)
///   id16  = hex(K("id"))[0..16]
///   ks_i  = HMAC(K("enc"), nonce‖u32be(i)); ct = utf8(pt) XOR ks
///   tag   = HMAC(K("mac"), nonce‖ct)[0..16]
///   out   = "1."+b64url(nonce)+"."+b64url(ct)+"."+b64url(tag)
///
/// Chỉ ai có mã cá nhân (in trên phiếu liên kết) mới mở được; snapshot lộ ra ngoài vẫn an toàn.
abstract final class Seal {
  /// Chuẩn hoá mã cá nhân (viết hoa, bỏ '-', O→0, I/L→1); null nếu sai dạng.
  static String? norm(String? code) => PersonalCode.normalize(code);

  static List<int> _key(String norm, String p, String lop) =>
      Hmac(sha256, utf8.encode(norm)).convert(utf8.encode('hgl1|$p|$lop')).bytes;

  /// Khoá bí danh 16 hex của em trong `ClassSnapshot.hs`.
  static String id16(String code, String lop) {
    final n = norm(code);
    if (n == null) throw ArgumentError('Mã cá nhân không hợp lệ');
    return _hex(_key(n, 'id', lop)).substring(0, 16);
  }

  static String _hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

  static String _b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');

  static Uint8List? _unb64(String s) {
    if (!RegExp(r'^[A-Za-z0-9_-]*$').hasMatch(s)) return null;
    try {
      return base64Url.decode(base64Url.normalize(s));
    } catch (_) {
      return null;
    }
  }

  static Uint8List _xor(List<int> kEnc, List<int> nonce, List<int> data) {
    final out = Uint8List(data.length);
    final h = Hmac(sha256, kEnc);
    for (var i = 0; i * 32 < data.length; i++) {
      final ctr = [(i >> 24) & 255, (i >> 16) & 255, (i >> 8) & 255, i & 255];
      final ks = h.convert([...nonce, ...ctr]).bytes;
      for (var j = 0; j < 32 && i * 32 + j < data.length; j++) {
        out[i * 32 + j] = data[i * 32 + j] ^ ks[j];
      }
    }
    return out;
  }

  /// Niêm phong (máy chủ làm việc này; ở app dùng cho kiểm thử). [nonce] 12 byte — để trống thì sinh ngẫu nhiên.
  static String seal(String code, String lop, String plaintext, {List<int>? nonce}) {
    final n = norm(code);
    if (n == null) throw ArgumentError('Mã cá nhân không hợp lệ');
    final iv = nonce ?? List<int>.generate(12, (_) => Random.secure().nextInt(256));
    if (iv.length != 12) throw ArgumentError('nonce phải 12 byte');
    final ct = _xor(_key(n, 'enc', lop), iv, utf8.encode(plaintext));
    final tag = Hmac(sha256, _key(n, 'mac', lop)).convert([...iv, ...ct]).bytes.sublist(0, 16);
    return '1.${_b64(iv)}.${_b64(ct)}.${_b64(tag)}';
  }

  /// Mở niêm phong; null nếu sai mã, sai lớp hoặc dữ liệu bị sửa.
  static String? open(String code, String lop, String sealed) {
    final n = norm(code);
    if (n == null) return null;
    final p = sealed.split('.');
    if (p.length != 4 || p[0] != '1') return null;
    final iv = _unb64(p[1]), ct = _unb64(p[2]), tag = _unb64(p[3]);
    if (iv == null || ct == null || tag == null || iv.length != 12 || tag.length != 16) return null;
    final want = Hmac(sha256, _key(n, 'mac', lop)).convert([...iv, ...ct]).bytes;
    var diff = 0;
    for (var i = 0; i < 16; i++) {
      diff |= want[i] ^ tag[i];
    }
    if (diff != 0) return null;
    try {
      return utf8.decode(_xor(_key(n, 'enc', lop), iv, ct));
    } catch (_) {
      return null;
    }
  }

  /// Bằng chứng biết mã cá nhân khi điểm danh lễ ở cửa nhà thờ: hex(HMAC(K("chk"), ngay+"|"+door))[0..32].
  static String checkinProof(String code, String lop, String ngay, String door) {
    final n = norm(code);
    if (n == null) throw ArgumentError('Mã cá nhân không hợp lệ');
    return _hex(Hmac(sha256, _key(n, 'chk', lop)).convert(utf8.encode('$ngay|$door')).bytes).substring(0, 32);
  }
}
