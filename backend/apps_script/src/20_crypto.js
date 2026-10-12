/**
 * 20_crypto.js — băm, HMAC, base64url, sinh mã ngẫu nhiên, PIN, token, niêm phong dữ liệu từng em.
 *
 * Mọi mảng byte bên trong là KHÔNG DẤU (0..255). Apps Script dùng byte CÓ DẤU (-128..127) nên chỉ đổi
 * ở ranh giới khi gọi Utilities (s8_ / u8_).
 *
 * Niêm phong (idea/13 §3) — phải khớp Dart (lib/core/sync/seal.dart) và vector Node (contract/seal_vectors.json):
 *   norm(code): viết hoa, bỏ '-'/khoảng trắng, O→0, I/L→1; ^[0-9A-HJKMNP-TV-Z]{12}$
 *   K(p)  = HMAC_SHA256(key=utf8(norm), msg="hgl1|"+p+"|"+ma_lop)
 *   id16  = hex(K("id"))[0..16]
 *   ks_i  = HMAC(K("enc"), nonce‖u32be(i)); ct = utf8(pt) XOR ks
 *   tag   = HMAC(K("mac"), nonce‖ct)[0..16]
 *   out   = "1."+b64url(nonce)+"."+b64url(ct)+"."+b64url(tag)   (b64url không có '=')
 */

var _RND_CTR = 0;

function u8_(arr) {
  var out = new Array(arr.length);
  for (var i = 0; i < arr.length; i++) out[i] = arr[i] & 255;
  return out;
}

function s8_(arr) {
  var out = new Array(arr.length);
  for (var i = 0; i < arr.length; i++) {
    var b = arr[i] & 255;
    out[i] = b > 127 ? b - 256 : b;
  }
  return out;
}

function utf8_(s) {
  return u8_(Utilities.newBlob(String(s)).getBytes());
}

function fromUtf8_(u) {
  return Utilities.newBlob(s8_(u)).getDataAsString('UTF-8');
}

function hmac_(keyU8, msgU8) {
  return u8_(Utilities.computeHmacSha256Signature(s8_(msgU8), s8_(keyU8)));
}

function sha256_(u) {
  return u8_(Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, s8_(u)));
}

function hex_(u) {
  var s = '';
  for (var i = 0; i < u.length; i++) s += (u[i] < 16 ? '0' : '') + u[i].toString(16);
  return s;
}

function sha256Hex_(text) {
  return hex_(sha256_(utf8_(text)));
}

function b64u_(u) {
  if (!u.length) return '';
  return Utilities.base64EncodeWebSafe(s8_(u)).replace(/=+$/, '');
}

function unb64u_(s) {
  s = String(s || '');
  if (!/^[A-Za-z0-9_-]*$/.test(s)) throw err_('BAD_REQUEST', 'Dữ liệu base64 không hợp lệ.');
  if (!s.length) return [];
  while (s.length % 4) s += '=';
  return u8_(Utilities.base64DecodeWebSafe(s));
}

/** So sánh chuỗi thời gian hằng (tránh dò từng ký tự). */
function safeEq_(a, b) {
  a = String(a);
  b = String(b);
  if (a.length !== b.length) return false;
  var r = 0;
  for (var i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
}

/** Byte ngẫu nhiên: Utilities.getUuid() dùng SecureRandom của Java; băm lại cho đều. */
function randomBytes_(n) {
  var out = [];
  while (out.length < n) {
    _RND_CTR++;
    out = out.concat(sha256_(utf8_(Utilities.getUuid() + '|' + Utilities.getUuid() + '|' + _RND_CTR + '|' + nowMs_())));
  }
  return out.slice(0, n);
}

/** Mã Crockford ngẫu nhiên n ký tự (5 bit/ký tự; 256 chia hết cho 32 nên không lệch). */
function randomCode_(n) {
  var b = randomBytes_(n), s = '';
  for (var i = 0; i < n; i++) s += CROCKFORD.charAt(b[i] & 31);
  return s;
}

function randomDigits_(n) {
  var s = '';
  while (s.length < n) {
    var b = randomBytes_(16);
    for (var i = 0; i < b.length && s.length < n; i++) if (b[i] < 250) s += String(b[i] % 10);
  }
  return s;
}

function newSecret_() {
  return b64u_(randomBytes_(32));
}

function newId_(prefix) {
  return prefix + randomCode_(8).toLowerCase();
}

// ───────────────────────── PIN ─────────────────────────

/** pin_hash = sha256^500(pin_salt|pin|PEPPER), hex. */
function hashPin_(salt, pin, pepper) {
  var x = sha256_(utf8_(salt + '|' + pin + '|' + pepper));
  for (var i = 1; i < HGL.PIN_ITER; i++) x = sha256_(x);
  return hex_(x);
}

function isWeakPin_(pin) {
  if (!/^\d{6}$/.test(pin)) return true;
  if (/^(\d)\1{5}$/.test(pin)) return true;
  var bad = ['123456', '654321', '012345', '543210', '123123', '112233', '121212', '696969', '000111'];
  return has_(bad, pin);
}

// ───────────────────────── Token ─────────────────────────

/** Token không trạng thái: b64url(JSON{m,r,e,x}) + "." + b64url(HMAC(SECRET, phần đầu))[0..32]. */
function signToken_(payload, secret) {
  var pb = b64u_(utf8_(JSON.stringify(payload)));
  var sig = b64u_(hmac_(utf8_(secret), utf8_(pb))).substring(0, 32);
  return pb + '.' + sig;
}

/** Trả về payload hoặc null nếu chữ ký sai / hỏng. */
function openToken_(tok, secret) {
  var parts = String(tok || '').split('.');
  if (parts.length !== 2 || !parts[0] || !parts[1]) return null;
  var sig = b64u_(hmac_(utf8_(secret), utf8_(parts[0]))).substring(0, 32);
  if (!safeEq_(sig, parts[1])) return null;
  try {
    return JSON.parse(fromUtf8_(unb64u_(parts[0])));
  } catch (e) {
    return null;
  }
}

// ───────────────────────── Niêm phong ─────────────────────────

function normCode_(code) {
  var s = String(code === null || code === undefined ? '' : code).toUpperCase()
    .replace(/[-\s]/g, '').replace(/O/g, '0').replace(/[IL]/g, '1');
  return /^[0-9A-HJKMNP-TV-Z]{12}$/.test(s) ? s : null;
}

/** Chuẩn hoá mã đọc của lớp (6 ký tự Crockford). */
function normDoc_(code) {
  var s = String(code === null || code === undefined ? '' : code).toUpperCase()
    .replace(/[-\s]/g, '').replace(/O/g, '0').replace(/[IL]/g, '1');
  return /^[0-9A-HJKMNP-TV-Z]{6}$/.test(s) ? s : null;
}

function sealKey_(norm, p, lop) {
  return hmac_(utf8_(norm), utf8_('hgl1|' + p + '|' + lop));
}

function id16_(norm, lop) {
  return hex_(sealKey_(norm, 'id', lop)).substring(0, 16);
}

function u32be_(i) {
  return [(i >>> 24) & 255, (i >>> 16) & 255, (i >>> 8) & 255, i & 255];
}

function sealXor_(kEnc, nonce, data) {
  var out = new Array(data.length);
  for (var i = 0; i * 32 < data.length; i++) {
    var ks = hmac_(kEnc, nonce.concat(u32be_(i)));
    for (var j = 0; j < 32 && i * 32 + j < data.length; j++) out[i * 32 + j] = data[i * 32 + j] ^ ks[j];
  }
  return out;
}

/** Niêm phong chuỗi pt bằng mã cá nhân đã chuẩn hoá. nonce (12 byte) chỉ truyền khi kiểm thử. */
function seal_(norm, lop, pt, nonce) {
  nonce = nonce || randomBytes_(12);
  var ct = sealXor_(sealKey_(norm, 'enc', lop), nonce, utf8_(pt));
  var tag = hmac_(sealKey_(norm, 'mac', lop), nonce.concat(ct)).slice(0, 16);
  return '1.' + b64u_(nonce) + '.' + b64u_(ct) + '.' + b64u_(tag);
}

/** Mở niêm phong (dùng trong kiểm thử / chẩn đoán). null nếu sai mã hoặc dữ liệu bị sửa. */
function unseal_(norm, lop, sealed) {
  var p = String(sealed || '').split('.');
  if (p.length !== 4 || p[0] !== '1') return null;
  try {
    var nonce = unb64u_(p[1]), ct = unb64u_(p[2]), tag = unb64u_(p[3]);
    if (nonce.length !== 12 || tag.length !== 16) return null;
    var want = hmac_(sealKey_(norm, 'mac', lop), nonce.concat(ct)).slice(0, 16);
    if (!safeEq_(hex_(want), hex_(tag))) return null;
    return fromUtf8_(sealXor_(sealKey_(norm, 'enc', lop), nonce, ct));
  } catch (e) {
    return null;
  }
}

/** Mã QR cửa nhà thờ theo tháng: HGL1|M|<yyyymm>|<6 ký tự>. */
function doorCode_(yyyymm, secret) {
  return b64u_(hmac_(utf8_(secret), utf8_('door|' + yyyymm))).substring(0, 6);
}
