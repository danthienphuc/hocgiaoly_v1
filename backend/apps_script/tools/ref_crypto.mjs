// Cài đặt THAM CHIẾU (node:crypto, độc lập với mã GAS) cho niêm phong, PIN, token — dùng sinh vector kiểm thử.
import { createHash, createHmac } from 'node:crypto';

export const b64u = (buf) => Buffer.from(buf).toString('base64url');
export const unb64u = (s) => Buffer.from(s, 'base64url');

export function normCode(code) {
  const s = String(code ?? '').toUpperCase().replace(/[-\s]/g, '').replace(/O/g, '0').replace(/[IL]/g, '1');
  return /^[0-9A-HJKMNP-TV-Z]{12}$/.test(s) ? s : null;
}

export const K = (norm, p, lop) => createHmac('sha256', Buffer.from(norm, 'utf8')).update(`hgl1|${p}|${lop}`, 'utf8').digest();
export const id16 = (norm, lop) => K(norm, 'id', lop).toString('hex').slice(0, 16);

function xor(kEnc, nonce, data) {
  const out = Buffer.alloc(data.length);
  for (let i = 0; i * 32 < data.length; i++) {
    const ctr = Buffer.alloc(4);
    ctr.writeUInt32BE(i);
    const ks = createHmac('sha256', kEnc).update(Buffer.concat([nonce, ctr])).digest();
    for (let j = 0; j < 32 && i * 32 + j < data.length; j++) out[i * 32 + j] = data[i * 32 + j] ^ ks[j];
  }
  return out;
}

export function seal(norm, lop, pt, nonce) {
  const ct = xor(K(norm, 'enc', lop), nonce, Buffer.from(pt, 'utf8'));
  const tag = createHmac('sha256', K(norm, 'mac', lop)).update(Buffer.concat([nonce, ct])).digest().subarray(0, 16);
  return `1.${b64u(nonce)}.${b64u(ct)}.${b64u(tag)}`;
}

export function open(norm, lop, sealed) {
  const p = String(sealed).split('.');
  if (p.length !== 4 || p[0] !== '1') return null;
  const nonce = unb64u(p[1]), ct = unb64u(p[2]), tag = unb64u(p[3]);
  if (nonce.length !== 12 || tag.length !== 16) return null;
  const want = createHmac('sha256', K(norm, 'mac', lop)).update(Buffer.concat([nonce, ct])).digest().subarray(0, 16);
  if (!want.equals(tag)) return null;
  return xor(K(norm, 'enc', lop), nonce, ct).toString('utf8');
}

export function checkinProof(norm, lop, ngay, door) {
  return createHmac('sha256', K(norm, 'chk', lop)).update(`${ngay}|${door}`, 'utf8').digest('hex').slice(0, 32);
}

export function hashPin(salt, pin, pepper, iter = 500) {
  let x = createHash('sha256').update(`${salt}|${pin}|${pepper}`, 'utf8').digest();
  for (let i = 1; i < iter; i++) x = createHash('sha256').update(x).digest();
  return x.toString('hex');
}

export function signToken(payload, secret) {
  const pb = b64u(Buffer.from(JSON.stringify(payload), 'utf8'));
  return `${pb}.${b64u(createHmac('sha256', Buffer.from(secret, 'utf8')).update(pb, 'utf8').digest()).slice(0, 32)}`;
}
