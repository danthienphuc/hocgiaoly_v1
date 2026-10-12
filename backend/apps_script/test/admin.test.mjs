import { test } from 'node:test';
import assert from 'node:assert/strict';
import { PIN, openBlob, seeded } from './helpers.mjs';

test('admin.pull: dữ liệu tổng, không có pin_hash/pin_salt; tk có chuỗi điểm danh theo buổi', () => {
  const gas = seeded();
  const t = gas.login('ADMIN1', PIN.ADMIN1);
  const d = gas.call('admin.pull', {}, t).d;
  assert.ok(!JSON.stringify(d.glv).includes('pin_hash'));
  assert.ok(!JSON.stringify(d.glv).includes('pin_salt'));
  assert.equal(d.hocSinh.length, 25);
  assert.equal(d.tk.HS0006.a, 'CCVVV');
  assert.deepEqual(d.tk.HS0001.m, ['2026-10-04', '2026-10-11']);
  assert.deepEqual(d.buoi.TS2B, ['2026-10-04', '2026-10-11']);
  assert.equal(d.cauHinh.ten_xu, 'Giáo xứ Thánh Giuse (mẫu)');
});

test('admin.importStudents: sinh ma_hs, ma_qr, ma_ca_nhan; bỏ qua trùng & dòng lỗi', () => {
  const gas = seeded();
  const t = gas.login('ADMIN1', PIN.ADMIN1);
  const r = gas.call('admin.importStudents', {
    lop: 'XL1A',
    rows: [
      { tenThanh: 'Maria', hoTen: 'Nguyễn Hồng Nhung', namSinh: '2018', phTen: 'Bố Nhung', phDt: '0987 654 321' },
      { tenThanh: 'Giuse', hoTen: 'Võ Minh Đức', namSinh: '2018' },
      { tenThanh: '', hoTen: '', namSinh: '2018' },
      { hoTen: 'Trần Văn Bé', namSinh: '18' },
    ],
  }, t);
  assert.equal(r.ok, true);
  assert.equal(r.d.created.length, 1);
  const c = r.d.created[0];
  assert.match(c.ma_hs, /^HS[0-9A-HJKMNP-TV-Z]{5}$/);
  assert.match(c.ma_qr, /^[0-9A-HJKMNP-TV-Z]{5}$/);
  assert.match(c.ma_ca_nhan, /^[0-9A-HJKMNP-TV-Z]{12}$/);
  assert.deepEqual(r.d.skipped.map((s) => s.ly_do), ['Đã có trong lớp', 'Thiếu họ tên', 'Năm sinh không hợp lệ']);
  const row = gas.rows('HocSinh').find((x) => x.ma_hs === c.ma_hs);
  assert.equal(row.ph_dt, '0987654321', 'số điện thoại giữ số 0 đầu');
  gas.run('capNhatSnapshot', true);
  const d = gas.get({ a: 'snap', c: 'XL1A-H3K9PZ' }).d;
  assert.equal(openBlob(d, c.ma_ca_nhan, 'XL1A').n, 'Maria Nguyễn Hồng Nhung');
});

test('admin.genCodes: mã cá nhân mới, mã cũ không mở được nữa', () => {
  const gas = seeded();
  const t = gas.login('ADMIN1', PIN.ADMIN1);
  const r = gas.call('admin.genCodes', { ma_hs: ['HS0001'] }, t);
  const code = r.d.codes[0].ma_ca_nhan;
  assert.notEqual(code, 'TABP5FP9V37E');
  gas.run('capNhatSnapshot', {});
  const d = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' }).d;
  assert.equal(openBlob(d, 'TABP5FP9V37E', 'TS2A'), null);
  assert.equal(openBlob(d, code, 'TS2A').n, 'Maria Nguyễn Thị An');
});

test('admin.rotateClassKey: mã lớp cũ → NOT_FOUND, mã mới đọc được', () => {
  const gas = seeded();
  const t = gas.login('ADMIN1', PIN.ADMIN1);
  const r = gas.call('admin.rotateClassKey', { lop: 'TS2A' }, t);
  assert.match(r.d.code, /^TS2A-[0-9A-HJKMNP-TV-Z]{6}$/);
  gas.run('capNhatSnapshot', {});
  assert.equal(gas.get({ a: 'snap', c: 'TS2A-K7M2QX' }).err.code, 'NOT_FOUND');
  assert.equal(gas.get({ a: 'snap', c: r.d.code }).ok, true);
});

test('admin.upsert: Lop mới tự sinh ma_doc; GLV mới có PIN tạm, không nhận pin_hash từ client', () => {
  const gas = seeded();
  const t = gas.login('ADMIN1', PIN.ADMIN1);
  const l = gas.call('admin.upsert', { tab: 'Lop', rows: [{ ma_lop: 'ts3a', ten_lop: 'Thêm Sức 3A', ma_khoi: 'TS', level_id: 'cap2' }] }, t);
  assert.match(l.d.created[0].code, /^TS3A-[0-9A-HJKMNP-TV-Z]{6}$/);
  assert.equal(gas.call('admin.upsert', { tab: 'Lop', rows: [{ ma_lop: 'X' }] }, t).err.code, 'VALIDATION');
  const g = gas.call('admin.upsert', { tab: 'GLV', rows: [{ ma_glv: 'GLV03', ho_ten: 'Mới', lop: 'TS3A', pin_hash: 'x', epoch: 99 }] }, t);
  const pin = g.d.created[0].pin;
  assert.match(pin, /^\d{6}$/);
  const row = gas.rows('GLV').find((r) => r.ma_glv === 'GLV03');
  assert.notEqual(row.pin_hash, 'x');
  assert.equal(row.epoch, 0);
  const login = gas.call('auth.login', { ma: 'GLV03', pin });
  assert.deepEqual(login.d.me.lop, ['TS3A']);
  // Sửa dòng có sẵn (đổi lớp) giữ nguyên PIN.
  gas.call('admin.upsert', { tab: 'GLV', rows: [{ ma_glv: 'GLV03', lop: 'TS3A,TS2B' }] }, t);
  assert.deepEqual(gas.call('auth.login', { ma: 'GLV03', pin }).d.me.lop, ['TS3A', 'TS2B']);
  assert.equal(gas.call('admin.upsert', { tab: 'CauHinh', rows: [{ khoa: 'xac_nhan_xoa', gia_tri: 'XOA 2026-2027' }] }, t).err.code, 'FORBIDDEN');
  assert.equal(gas.call('admin.upsert', { tab: '_Snapshot', rows: [{ khoa: 'x' }] }, t).err.code, 'BAD_REQUEST');
});

test('admin.upsert/delete bảng tin: tự sinh id, xoá mềm, snapshot cập nhật', () => {
  const gas = seeded();
  const t = gas.login('ADMIN1', PIN.ADMIN1);
  const r = gas.call('admin.upsert', { tab: 'BangTin', rows: [{ ngay: '2026-10-13', pham_vi: 'all', tieu_de: 'Tin mới', noi_dung: 'Nội dung', ghim: false }] }, t);
  const id = r.d.created[0].key;
  gas.run('capNhatSnapshot', {});
  assert.ok(gas.get({ a: 'pub' }).d.bangTin.some((b) => b.id === id));
  assert.equal(gas.call('admin.delete', { tab: 'BangTin', keys: [id] }, t).d.deleted, 1);
  gas.run('capNhatSnapshot', {});
  assert.ok(!gas.get({ a: 'pub' }).d.bangTin.some((b) => b.id === id));
  assert.equal(gas.rows('BangTin').find((b) => b.id === id).trang_thai, 'xoa');
  assert.equal(gas.call('admin.upsert', { tab: 'BangTin', rows: [{ ngay: '13/10/2026', tieu_de: 'x' }] }, t).err.code, 'VALIDATION');
  assert.equal(gas.call('admin.delete', { tab: 'LichLe', keys: [['CN', '05:30']] }, t).d.deleted, 1);
});

test('teacher.linkSlips: trả mã cá nhân để in phiếu, tự sinh mã còn thiếu, ghi NhatKy không kèm mã', () => {
  const gas = seeded();
  const sh = gas.sheet('HocSinh');
  const r = sh.rowsAsObjects().findIndex((x) => x.ma_hs === 'HS0011') + 2;
  sh.getRange(r, sh.data[0].indexOf('ma_ca_nhan') + 1).setValue('');
  const t = gas.login('GLV02', PIN.GLV02);
  const res = gas.call('teacher.linkSlips', { lop: 'TS2B' }, t).d;
  assert.equal(res.code, 'TS2B-R4T8WD');
  assert.equal(res.slips.length, 8);
  const s = res.slips.find((x) => x.ma_hs === 'HS0011');
  assert.match(s.ma_ca_nhan, /^[0-9A-HJKMNP-TV-Z]{12}$/);
  const log = JSON.stringify(gas.rows('NhatKy'));
  assert.ok(log.includes('teacher.linkSlips'));
  assert.ok(!log.includes(s.ma_ca_nhan));
});

test('admin.health / makeViews / rebuild', () => {
  const gas = seeded();
  const t = gas.login('ADMIN1', PIN.ADMIN1);
  gas.run('taoTrigger');
  const h = gas.call('admin.health', {}, t).d;
  assert.equal(h.triggers, 1);
  assert.equal(h.tabs.HocSinh, 25);
  assert.deepEqual(h.warnings, []);
  const v = gas.call('admin.makeViews', {}, t).d;
  assert.deepEqual(v.views.sort(), ['Xem_TS2A', 'Xem_TS2B', 'Xem_XL1A']);
  assert.match(gas.sheet('Xem_TS2A').getRange(2, 1).getFormula(), /^=QUERY\(DiemDanh!A:K, "select \* where D = 'TS2A'", 1\)$/);
  assert.equal(gas.call('admin.rebuild', {}, t).d.result, 'built');
});
