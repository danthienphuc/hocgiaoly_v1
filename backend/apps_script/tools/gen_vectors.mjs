// Sinh vector kiểm thử niêm phong / PIN / token bằng node:crypto → contract/seal_vectors.json.
// Chạy: node backend/apps_script/tools/gen_vectors.mjs   (Dart: test/sync/seal_test.dart · GAS: test/crypto.test.mjs)
import { writeFileSync } from 'node:fs';
import { checkinProof, hashPin, id16, normCode, open, seal, signToken } from './ref_crypto.mjs';

export function buildVectors() {
  const nonce = (n) => Buffer.from(Array.from({ length: 12 }, (_, i) => (n * 31 + i * 7) & 255));
  const norm = [
    ['k7m2-qx9a-b3cd', 'K7M2QX9AB3CD'],
    ['TABP 5FP9 V37E', 'TABP5FP9V37E'],
    ['oil0-oil0-oil0', '011001100110'],
    ['tabp5fp9v37e', 'TABP5FP9V37E'],
    ['ABCDEFGHJKMU', null],
    ['ABC', null],
    ['TABP5FP9V37E1', null],
    ['', null],
  ].map(([input, out]) => ({ in: input, out }));
  const cases = [
    ['TABP5FP9V37E', 'TS2A', '{"n":"Maria Nguyễn Thị An","a":"CCCCC","m":["2026-10-04","2026-10-11"],"s":[["mieng","2026-10-04",8]],"hk":"T"}'],
    ['EQA9BP5GD8H1', 'TS2A', ''],
    ['9TGCWCVS1JWN', 'TS2A', 'Mot khoi dung 32 byte!!!!!!!!!!!'],
    ['HQ31MRJJ225H', 'TS2A', 'Mot khoi dung 64 byte!!!!!!!!!!!Mot khoi dung 64 byte!!!!!!!!!!!'],
    ['7ZXG8JEE4CB8', 'TS2B', 'Chúa ở cùng con 🙏 — Kinh Lạy Cha, Kinh Kính Mừng, Kinh Sáng Danh, lặp lại nhiều lần cho dài hơn 64 byte.'],
    ['99P4AA926TVA', 'XL1A', '{"n":"Giuse","a":"-","m":[]}'],
  ];
  const sealCases = cases.map(([code, lop, pt], i) => {
    const n = normCode(code);
    const s = seal(n, lop, pt, nonce(i + 1));
    if (open(n, lop, s) !== pt) throw new Error('vector tự kiểm sai');
    return { code, lop, pt, nonce: nonce(i + 1).toString('base64url'), id16: id16(n, lop), sealed: s };
  });
  const flip = (s) => {
    const p = s.split('.');
    const ct = Buffer.from(p[2], 'base64url');
    ct[0] ^= 1;
    return [p[0], p[1], ct.toString('base64url'), p[3]].join('.');
  };
  const first = sealCases[0];
  return {
    _note: 'Sinh bởi tools/gen_vectors.mjs (node:crypto). GAS (src/20_crypto.js) và Dart (lib/core/sync/seal.dart) phải khớp.',
    formula: {
      norm: "viết hoa, bỏ '-'/khoảng trắng, O→0, I/L→1; ^[0-9A-HJKMNP-TV-Z]{12}$",
      K: 'HMAC_SHA256(key=utf8(norm), msg="hgl1|"+p+"|"+ma_lop)',
      id16: 'hex(K("id"))[0..16]',
      seal: 'ks_i=HMAC(K("enc"), nonce‖u32be(i)); ct=utf8(pt) XOR ks; tag=HMAC(K("mac"), nonce‖ct)[0..16]; "1."+b64url(nonce)+"."+b64url(ct)+"."+b64url(tag)',
      checkinProof: 'hex(HMAC(K("chk"), ngay+"|"+door))[0..32]',
    },
    norm,
    seal: sealCases,
    reject: [
      { why: 'sửa 1 bit bản mã', code: first.code, lop: first.lop, sealed: flip(first.sealed) },
      { why: 'sai mã cá nhân', code: 'EQA9BP5GD8H1', lop: first.lop, sealed: first.sealed },
      { why: 'sai lớp', code: first.code, lop: 'TS2B', sealed: first.sealed },
      { why: 'sai phiên bản', code: first.code, lop: first.lop, sealed: '2' + first.sealed.slice(1) },
      { why: 'thiếu phần', code: first.code, lop: first.lop, sealed: first.sealed.split('.').slice(0, 3).join('.') },
    ],
    checkin: [
      { code: 'TABP5FP9V37E', lop: 'TS2A', ngay: '2026-10-11', door: 'Ab3-_x', proof: checkinProof('TABP5FP9V37E', 'TS2A', '2026-10-11', 'Ab3-_x') },
    ],
    pin: [
      { salt: 'seedGLV01', pin: '246810', pepper: 'pepper-test', iter: 500, hash: hashPin('seedGLV01', '246810', 'pepper-test') },
      { salt: 'S4LT', pin: '000000', pepper: '', iter: 500, hash: hashPin('S4LT', '000000', '') },
    ],
    token: [
      { payload: { m: 'GLV01', r: 'glv', e: 0, x: 1797037200 }, secret: 'secret-test', token: signToken({ m: 'GLV01', r: 'glv', e: 0, x: 1797037200 }, 'secret-test') },
    ],
  };
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const out = new URL('../contract/seal_vectors.json', import.meta.url);
  writeFileSync(out, `${JSON.stringify(buildVectors(), null, 2)}\n`);
  console.log(`Đã ghi ${out.pathname}`);
}
