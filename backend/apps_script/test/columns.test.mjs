import { test } from 'node:test';
import assert from 'node:assert/strict';
import { PIN, batch, openBlob, seeded } from './helpers.mjs';

/** Đảo thứ tự cột + chèn cột lạ (admin được phép) cho một tab. */
function shuffleColumns(sheet) {
  const width = sheet.data[0].length;
  const order = [...Array(width).keys()].reverse();
  sheet.data = sheet.data.map((line, r) => {
    const full = [...Array(width)].map((_, i) => line[i] ?? '');
    return [r === 0 ? 'ghi_chu_rieng' : 'x', ...order.map((i) => full[i])];
  });
  sheet.colFormats = {};
}

test('cột đổi thứ tự / thêm cột lạ: đọc, ghi, snapshot vẫn đúng', () => {
  const gas = seeded();
  for (const name of ['HocSinh', 'DiemDanh', 'Lop', 'GLV', 'CauHinh']) shuffleColumns(gas.sheet(name));
  gas.ctx.beginRequest_();
  const t = gas.login('GLV01', PIN.GLV01);
  const r = batch(gas, t, [{ a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0009', tt: 'P' }] } }]);
  assert.equal(r.d.results[0].ok, true);
  const last = gas.sheet('DiemDanh').data.at(-1);
  assert.equal(last[0], '', 'cột lạ để trống');
  gas.run('capNhatSnapshot', true);
  const d = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' }).d;
  assert.equal(openBlob(d, 'Q03FRVNNDSJH', 'TS2A').a, 'CCCCP');
  assert.equal(gas.get({ a: 'ping' }).d.ten_xu, 'Giáo xứ Thánh Giuse (mẫu)');
});

test('thiếu cột bắt buộc → SETUP_REQUIRED nêu rõ cột', () => {
  const gas = seeded();
  const sh = gas.sheet('DiemDanh');
  sh.data[0][sh.data[0].indexOf('ma_hs')] = 'ma_hoc_sinh';
  gas.ctx.beginRequest_();
  const t = gas.login('GLV01', PIN.GLV01);
  const r = gas.call('teacher.pull', { lop: 'TS2A' }, t);
  assert.equal(r.err.code, 'SETUP_REQUIRED');
  assert.match(r.err.msg, /DiemDanh.*ma_hs/);
});

test('Sheets tự đổi kiểu (ngày → Date, mã → số) vẫn đọc đúng; ghi luôn giữ văn bản', () => {
  const gas = seeded();
  const sh = gas.sheet('LichNamHoc');
  // Admin gõ tay vào ô không định dạng văn bản → Sheets đổi thành Date.
  sh.colFormats = {};
  sh.getRange(sh.getLastRow() + 1, 1, 1, 7).setValues([['2026-10-20', 'hoc', 'Học bù', 'all', '', '', '']]);
  assert.equal(Object.prototype.toString.call(sh.data.at(-1)[0]), '[object Date]');
  gas.run('capNhatSnapshot', true);
  assert.ok(gas.get({ a: 'pub' }).d.lich.some((e) => e.ngay === '2026-10-20' && e.tieu_de === 'Học bù'));
  // Số điện thoại phụ huynh ghi qua app giữ số 0 đầu dù cột mất định dạng @.
  gas.sheet('HocSinh').colFormats = {};
  const ad = gas.login('ADMIN1', PIN.ADMIN1);
  const r = gas.call('admin.importStudents', { lop: 'TS2B', rows: [{ hoTen: 'Thử Số', namSinh: '2015', phDt: '0901234567' }] }, ad);
  assert.equal(gas.rows('HocSinh').find((x) => x.ma_hs === r.d.created[0].ma_hs).ph_dt, '0901234567');
});
