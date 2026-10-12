import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadGas } from './load.mjs';
import { PIN, openBlob, seeded } from './helpers.mjs';

test('caiDatLanDau: tạo đủ tab, tiêu đề, cột văn bản, tab hệ thống ẩn; PIN admin in ra log; chạy lại không đổi PIN', () => {
  const gas = loadGas({ now: Date.parse('2026-10-13T08:00:00+07:00'), seed: 'setup' });
  const r = gas.run('caiDatLanDau');
  assert.match(r.adminPin, /^\d{6}$/);
  assert.ok(gas.fakes.logs.some((l) => l.includes(r.adminPin)));
  for (const [name, cols] of Object.entries(gas.ctx.TABS)) {
    const sh = gas.sheet(name);
    assert.ok(sh, name);
    for (const c of cols) assert.ok(sh.data[0].includes(c), `${name}.${c}`);
    assert.equal(sh.frozen, 1);
  }
  assert.equal(gas.sheet('_Snapshot').hidden, true);
  assert.equal(gas.sheet('_HeThong').protections.length, 1);
  const hs = gas.sheet('HocSinh');
  assert.equal(hs.colFormats[hs.data[0].indexOf('ph_dt') + 1], '@');
  assert.ok(gas.fakes.props.getProperty('SECRET').length >= 40);
  const cfg = Object.fromEntries(gas.rows('CauHinh').map((x) => [x.khoa, x.gia_tri]));
  assert.equal(cfg.nam_hoc, '2026-2027');
  assert.equal(cfg.ngay_bat_dau, '2026-09-01');
  assert.equal(cfg.nguong_chuyen_can, '0.8');
  const secret = gas.fakes.props.getProperty('SECRET');
  const again = gas.run('caiDatLanDau');
  assert.equal(again.adminPin, null);
  assert.equal(gas.fakes.props.getProperty('SECRET'), secret);
  assert.equal(gas.rows('GLV').length, 1);
  assert.equal(gas.rows('CauHinh').length, cfg ? Object.keys(cfg).length : 0);
  assert.equal(gas.call('auth.login', { ma: 'ADMIN1', pin: r.adminPin }).ok, true);
});

test('caiDatLanDau thêm cột còn thiếu vào tab admin tự tạo', () => {
  const gas = loadGas({ now: Date.now(), seed: 'setup2' });
  const sh = gas.fakes.ss.insertSheet('Lop');
  sh.getRange(1, 1, 1, 2).setValues([['ma_lop', 'ten_lop']]);
  sh.getRange(2, 1, 1, 2).setValues([['TS1A', 'Thêm Sức 1A']]);
  gas.run('caiDatLanDau');
  assert.ok(sh.data[0].includes('ma_doc'));
  assert.equal(gas.rows('Lop')[0].ten_lop, 'Thêm Sức 1A');
});

test('taoTrigger: đúng 1 trigger 15 phút, chạy lại không nhân đôi', () => {
  const gas = seeded();
  gas.run('taoTrigger');
  gas.run('taoTrigger');
  assert.equal(gas.fakes.triggers.length, 1);
  assert.equal(gas.fakes.triggers[0].getHandlerFunction(), 'capNhatSnapshot');
  assert.equal(gas.fakes.triggers[0].minutes, 15);
});

test('kiemTraCauHinh: báo lỗi cấu hình thường gặp', () => {
  const gas = seeded();
  assert.deepEqual(JSON.parse(JSON.stringify(gas.run('kiemTraCauHinh'))).map((x) => x.msg), ['Chưa có trigger capNhatSnapshot — hãy chạy taoTrigger().']);
  const ad = gas.login('ADMIN1', PIN.ADMIN1);
  gas.call('admin.upsert', { tab: 'CauHinh', rows: [{ khoa: 'nguong_chuyen_can', gia_tri: '80' }, { khoa: 'ngay_ket_thuc', gia_tri: '2026-01-01' }] }, ad);
  gas.call('admin.upsert', { tab: 'GLV', rows: [{ ma_glv: 'GLV02', lop: 'TS2B,ZZ9' }] }, ad);
  const msgs = JSON.parse(JSON.stringify(gas.run('kiemTraCauHinh'))).map((x) => x.msg).join('\n');
  assert.match(msgs, /nguong_chuyen_can/);
  assert.match(msgs, /Ngày bắt đầu năm học phải trước ngày kết thúc/);
  assert.match(msgs, /ZZ9/);
});

test('ketThucNamHoc: không có xac_nhan_xoa khớp → không xoá gì', () => {
  const gas = seeded();
  const n = gas.rows('DiemDanh').length;
  assert.throws(() => gas.run('ketThucNamHoc'), /CHƯA XOÁ GÌ.*XOA 2026-2027/);
  assert.equal(gas.rows('DiemDanh').length, n);
});

test('ketThucNamHoc: xoá nhật ký, ý nguyện, em đã nghỉ; đổi mã đọc mọi lớp; xoá xác nhận', () => {
  const gas = seeded();
  const sh = gas.sheet('CauHinh');
  const r = sh.rowsAsObjects().findIndex((x) => x.khoa === 'xac_nhan_xoa') + 2;
  sh.getRange(r, sh.data[0].indexOf('gia_tri') + 1).setValue('xoa 2026-2027');
  const s = JSON.parse(JSON.stringify(gas.run('ketThucNamHoc')));
  assert.equal(s.HocSinhDaNghi, 1);
  assert.ok(s.DiemDanh > 0);
  for (const tab of ['DiemDanh', 'Diem', 'GioHoa', 'YNguyen']) assert.equal(gas.rows(tab).length, 0, tab);
  assert.equal(gas.rows('HocSinh').length, 24);
  assert.equal(gas.rows('CauHinh').find((x) => x.khoa === 'xac_nhan_xoa').gia_tri, '');
  assert.equal(gas.get({ a: 'snap', c: 'TS2A-K7M2QX' }).err.code, 'NOT_FOUND', 'phiếu liên kết năm cũ hết hiệu lực');
  const doc = gas.rows('Lop').find((l) => l.ma_lop === 'TS2A').ma_doc;
  const d = gas.get({ a: 'snap', c: `TS2A-${doc}` }).d;
  assert.equal(openBlob(d, 'TABP5FP9V37E', 'TS2A').a, '');
  assert.equal(gas.call('auth.login', { ma: 'GLV01', pin: PIN.GLV01 }).ok, true, 'GLV vẫn đăng nhập được');
});

test('mất PIN admin duy nhất: đặt trang_thai ADMIN1 = nghi rồi chạy lại caiDatLanDau → PIN mới, phiên cũ bị thu hồi', () => {
  const gas = seeded();
  const old = gas.login('ADMIN1', PIN.ADMIN1);
  const sh = gas.sheet('GLV');
  const r = sh.rowsAsObjects().findIndex((x) => x.ma_glv === 'ADMIN1') + 2;
  sh.getRange(r, sh.data[0].indexOf('trang_thai') + 1).setValue('nghi');
  const res = gas.run('caiDatLanDau');
  assert.match(res.adminPin, /^\d{6}$/);
  assert.equal(gas.call('auth.login', { ma: 'ADMIN1', pin: res.adminPin }).ok, true);
  assert.equal(gas.call('admin.health', {}, old).err.code, 'AUTH_REVOKED');
});
