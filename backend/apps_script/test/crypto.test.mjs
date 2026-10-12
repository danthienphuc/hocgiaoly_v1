import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { loadGas } from './load.mjs';
import { buildVectors } from '../tools/gen_vectors.mjs';

const V = JSON.parse(readFileSync(new URL('../contract/seal_vectors.json', import.meta.url), 'utf8'));
const gas = loadGas({ now: Date.parse('2026-10-13T08:00:00+07:00'), seed: 'crypto' });
const c = gas.ctx;
const bytes = (b64u) => Array.from(Buffer.from(b64u, 'base64url'));

test('file vector khớp bộ sinh (chạy lại tools/gen_vectors.mjs nếu đổi công thức)', () => {
  assert.deepEqual(V, JSON.parse(JSON.stringify(buildVectors())));
});

test('normCode_ khớp vector', () => {
  for (const v of V.norm) assert.equal(c.normCode_(v.in), v.out, v.in);
});

test('seal_/id16_ của GAS khớp vector node:crypto', () => {
  for (const v of V.seal) {
    const n = c.normCode_(v.code);
    assert.equal(c.id16_(n, v.lop), v.id16);
    assert.equal(c.seal_(n, v.lop, v.pt, bytes(v.nonce)), v.sealed);
    assert.equal(c.unseal_(n, v.lop, v.sealed), v.pt);
  }
});

test('unseal_ từ chối dữ liệu bị sửa / sai mã / sai lớp', () => {
  for (const v of V.reject) assert.equal(c.unseal_(c.normCode_(v.code), v.lop, v.sealed), null, v.why);
});

test('seal_ với nonce ngẫu nhiên: mỗi lần khác nhau nhưng mở được', () => {
  const n = c.normCode_('TABP5FP9V37E');
  const a = c.seal_(n, 'TS2A', 'xin chào');
  const b = c.seal_(n, 'TS2A', 'xin chào');
  assert.notEqual(a, b);
  assert.equal(c.unseal_(n, 'TS2A', a), 'xin chào');
});

test('hashPin_ = sha256^500(salt|pin|pepper)', () => {
  for (const v of V.pin) assert.equal(c.hashPin_(v.salt, v.pin, v.pepper), v.hash);
});

test('token ký/mở đúng, sai chữ ký → null', () => {
  for (const v of V.token) {
    assert.equal(c.signToken_(v.payload, v.secret), v.token);
    assert.deepEqual(JSON.parse(JSON.stringify(c.openToken_(v.token, v.secret))), v.payload);
    assert.equal(c.openToken_(v.token, 'khac'), null);
    assert.equal(c.openToken_(v.token.slice(0, -1) + 'A', v.secret), null);
  }
  assert.equal(c.openToken_('rác', 'x'), null);
});

test('checkinProof_ khớp vector', () => {
  for (const v of V.checkin) assert.equal(c.checkinProof_(c.normCode_(v.code), v.lop, v.ngay, v.door), v.proof);
});

test('mã ngẫu nhiên đúng bảng chữ Crockford, PIN 6 số', () => {
  for (let i = 0; i < 50; i++) {
    assert.match(c.randomCode_(12), /^[0-9A-HJKMNP-TV-Z]{12}$/);
    assert.match(c.randomDigits_(6), /^\d{6}$/);
  }
  assert.equal(c.isWeakPin_('123456'), true);
  assert.equal(c.isWeakPin_('777777'), true);
  assert.equal(c.isWeakPin_('246810'), false);
});

test('tuần ISO & tiện ích ngày', () => {
  assert.equal(c.isoWeek_('2026-10-13'), '2026-W42');
  assert.equal(c.isoWeek_('2027-01-01'), '2026-W53');
  assert.equal(c.isoWeek_('2026-01-01'), '2026-W01');
  assert.equal(c.daysYmd_(c.isoWeekMonday_('2026-W42')), '2026-10-12');
  assert.equal(c.isYmd_('2026-02-30'), false);
  assert.equal(c.cmpVer_('2.1.0', '2.0.9'), 1);
  assert.equal(c.cmpVer_('2.0', '2.0.0'), 0);
});
