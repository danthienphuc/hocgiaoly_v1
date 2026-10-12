import { test } from 'node:test';
import assert from 'node:assert/strict';
import { PIN, batch, seeded } from './helpers.mjs';

test('đăng nhập đúng → token, hạn 60 ngày, me + lớp', () => {
  const gas = seeded();
  const r = gas.call('auth.login', { ma: 'glv01', pin: PIN.GLV01, device: 'Pixel' });
  assert.equal(r.ok, true);
  assert.match(r.d.token, /^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]{32}$/);
  assert.equal(r.d.exp, gas.fakes.clock.now() + 60 * 86400000);
  assert.deepEqual(r.d.me, { ma: 'GLV01', ten: 'Maria Nguyễn Thị Ngọc', vaiTro: 'glv', lop: ['TS2A'] });
  assert.equal(r.d.tenXu, 'Giáo xứ Thánh Giuse (mẫu)');
  const admin = gas.call('auth.login', { ma: 'ADMIN1', pin: PIN.ADMIN1 });
  assert.deepEqual(admin.d.me.lop, ['XL1A', 'TS2A', 'TS2B']);
  assert.equal(admin.d.me.vaiTro, 'admin');
});

test('sai PIN: báo số lần còn lại; 5 lần/15 phút → khoá tạm; hết 15 phút mở lại', () => {
  const gas = seeded();
  for (let i = 1; i <= 4; i++) {
    const r = gas.call('auth.login', { ma: 'GLV01', pin: '000001' });
    assert.equal(r.err.code, 'AUTH_REQUIRED');
    assert.match(r.err.msg, new RegExp(`Còn ${5 - i} lần`));
  }
  assert.equal(gas.call('auth.login', { ma: 'GLV01', pin: '000001' }).err.code, 'RATE_LIMITED');
  assert.equal(gas.call('auth.login', { ma: 'GLV01', pin: PIN.GLV01 }).err.code, 'RATE_LIMITED', 'đúng PIN vẫn bị chặn trong 15 phút');
  gas.fakes.clock.advance(15 * 60000 + 1000);
  assert.equal(gas.call('auth.login', { ma: 'GLV01', pin: PIN.GLV01 }).ok, true);
});

test('20 lần sai trong ngày → khoa=TRUE; admin.resetPin mở khoá + PIN tạm', () => {
  const gas = seeded();
  let last;
  for (let i = 0; i < 20; i++) {
    last = gas.call('auth.login', { ma: 'GLV02', pin: '999999' });
    if (i % 5 === 4) gas.fakes.clock.advance(16 * 60000);
  }
  assert.equal(last.err.code, 'FORBIDDEN');
  assert.equal(gas.rows('GLV').find((r) => r.ma_glv === 'GLV02').khoa, true);
  assert.equal(gas.call('auth.login', { ma: 'GLV02', pin: PIN.GLV02 }).err.code, 'FORBIDDEN');
  const admin = gas.login('ADMIN1', PIN.ADMIN1);
  const reset = gas.call('admin.resetPin', { ma_glv: 'GLV02' }, admin);
  assert.match(reset.d.pin, /^\d{6}$/);
  assert.equal(gas.call('auth.login', { ma: 'GLV02', pin: reset.d.pin }).ok, true);
});

test('mã không tồn tại → cùng thông báo như sai PIN (không dò được mã GLV)', () => {
  const gas = seeded();
  const a = gas.call('auth.login', { ma: 'KHONGCO', pin: '123123' });
  assert.equal(a.err.code, 'AUTH_REQUIRED');
  assert.match(a.err.msg, /Mã giáo lý viên hoặc PIN chưa đúng/);
});

test('PIN sai dạng → VALIDATION', () => {
  const gas = seeded();
  assert.equal(gas.call('auth.login', { ma: 'GLV01', pin: '12ab56' }).err.code, 'VALIDATION');
});

test('token: thiếu → AUTH_REQUIRED · sửa → AUTH_REVOKED · quá hạn → AUTH_EXPIRED', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  assert.equal(gas.call('teacher.pull', { lop: 'TS2A' }).err.code, 'AUTH_REQUIRED');
  assert.equal(gas.call('teacher.pull', { lop: 'TS2A' }, t.replace(/.$/, (c) => (c === 'A' ? 'B' : 'A'))).err.code, 'AUTH_REVOKED');
  gas.fakes.clock.advance(61 * 86400000);
  assert.equal(gas.call('teacher.pull', { lop: 'TS2A' }, t).err.code, 'AUTH_EXPIRED');
});

test('token còn < 15 ngày → phản hồi kèm nt (token mới)', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const r1 = gas.call('teacher.pull', { lop: 'TS2A' }, t);
  assert.equal(r1.nt, undefined);
  gas.fakes.clock.advance(50 * 86400000);
  const r2 = gas.call('teacher.pull', { lop: 'TS2A', v: r1.d.ver }, t);
  assert.equal(r2.nm, true);
  assert.ok(r2.nt && r2.nt !== t);
  gas.fakes.clock.advance(20 * 86400000);
  assert.equal(gas.call('teacher.pull', { lop: 'TS2A' }, r2.nt).ok, true);
});

test('thu hồi 1 người (tăng epoch) và thu hồi tất cả (xoayVongBiMat)', () => {
  const gas = seeded();
  const t1 = gas.login('GLV01', PIN.GLV01);
  const t2 = gas.login('GLV02', PIN.GLV02);
  const sh = gas.sheet('GLV');
  const rows = sh.rowsAsObjects();
  const r = rows.findIndex((x) => x.ma_glv === 'GLV01') + 2;
  const col = sh.data[0].indexOf('epoch') + 1;
  sh.getRange(r, col).setValue(1);
  assert.equal(gas.call('teacher.pull', { lop: 'TS2A' }, t1).err.code, 'AUTH_REVOKED');
  assert.equal(gas.call('teacher.pull', { lop: 'TS2B' }, t2).ok, true);
  gas.run('xoayVongBiMat');
  assert.equal(gas.call('teacher.pull', { lop: 'TS2B', fresh: true }, t2).err.code, 'AUTH_REVOKED');
  assert.equal(gas.call('auth.login', { ma: 'GLV02', pin: PIN.GLV02 }).ok, true);
});

test('GLV bị xoá mềm / đổi vai trò có hiệu lực ngay', () => {
  const gas = seeded();
  const admin = gas.login('ADMIN1', PIN.ADMIN1);
  const t = gas.login('GLV02', PIN.GLV02);
  assert.equal(gas.call('admin.delete', { tab: 'GLV', keys: ['GLV02'] }, admin).d.deleted, 1);
  assert.equal(gas.call('teacher.pull', { lop: 'TS2B' }, t).err.code, 'AUTH_REVOKED');
  assert.equal(gas.call('auth.login', { ma: 'GLV02', pin: PIN.GLV02 }).err.code, 'AUTH_REQUIRED');
});

test('đổi PIN: kiểm PIN cũ, chặn PIN dễ đoán, thu hồi phiên khác, trả token mới', () => {
  const gas = seeded();
  const tA = gas.login('GLV01', PIN.GLV01);
  const tB = gas.login('GLV01', PIN.GLV01);
  assert.equal(gas.call('auth.changePin', { old: '000000', new: '482916' }, tA).err.code, 'VALIDATION');
  assert.equal(gas.call('auth.changePin', { old: PIN.GLV01, new: '123456' }, tA).err.code, 'VALIDATION');
  const r = gas.call('auth.changePin', { old: PIN.GLV01, new: '482916' }, tA);
  assert.equal(r.ok, true);
  assert.equal(gas.call('teacher.pull', { lop: 'TS2A' }, tB).err.code, 'AUTH_REVOKED');
  assert.equal(gas.call('teacher.pull', { lop: 'TS2A' }, r.d.token).ok, true);
  assert.equal(gas.call('auth.login', { ma: 'GLV01', pin: '482916' }).ok, true);
});

test('ma trận quyền: GLV chỉ lớp mình, admin mọi lớp, action admin chỉ cho admin', () => {
  const gas = seeded();
  const g1 = gas.login('GLV01', PIN.GLV01);
  const g2 = gas.login('GLV02', PIN.GLV02);
  const ad = gas.login('ADMIN1', PIN.ADMIN1);
  const cases = [
    [g1, 'teacher.pull', { lop: 'TS2A' }, true],
    [g1, 'teacher.pull', { lop: 'TS2B' }, 'FORBIDDEN'],
    [g1, 'teacher.linkSlips', { lop: 'XL1A' }, 'FORBIDDEN'],
    [g2, 'teacher.pull', { lop: 'XL1A' }, true],
    [g2, 'teacher.linkSlips', { lop: 'TS2B' }, true],
    [ad, 'teacher.pull', { lop: 'TS2B' }, true],
    [ad, 'teacher.pull', { lop: 'ZZ99' }, 'NOT_FOUND'],
    [g1, 'admin.pull', {}, 'FORBIDDEN'],
    [g1, 'admin.resetPin', { ma_glv: 'GLV02' }, 'FORBIDDEN'],
    [g1, 'admin.upsert', { tab: 'Lop', rows: [{ ma_lop: 'HACK' }] }, 'FORBIDDEN'],
    [ad, 'admin.pull', {}, true],
  ];
  for (const [t, a, p, want] of cases) {
    const r = gas.call(a, p, t);
    if (want === true) assert.equal(r.ok, true, `${a} ${JSON.stringify(p)} → ${JSON.stringify(r.err)}`);
    else assert.equal(r.err?.code, want, `${a} ${JSON.stringify(p)}`);
  }
  const b = batch(gas, g1, [
    { a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'C' }] } },
    { a: 'att.put', p: { lop: 'TS2B', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0011', tt: 'C' }] } },
  ]);
  assert.equal(b.d.results[0].ok, true);
  assert.equal(b.d.results[1].err.code, 'FORBIDDEN');
});

test('rate limit theo người: quá RATE_PER_MIN/phút → RATE_LIMITED', () => {
  const gas = seeded();
  gas.ctx.HGL.RATE_PER_MIN = 3;
  const t = gas.login('GLV01', PIN.GLV01);
  for (let i = 0; i < 3; i++) gas.call('teacher.shared', {}, t);
  assert.equal(gas.call('teacher.shared', {}, t).err.code, 'RATE_LIMITED');
  gas.fakes.clock.advance(61000);
  assert.equal(gas.call('teacher.shared', {}, t).ok, true);
});
