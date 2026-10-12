import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readSeed } from '../dev/seed.mjs';
import { PIN, batch, cid, openBlob, seeded } from './helpers.mjs';

const seed = readSeed();

test('ClassSnapshot không lộ tên, mã học sinh, mã cá nhân, mã QR, điện thoại', () => {
  const gas = seeded();
  for (const lop of seed.lop) {
    const r = gas.get({ a: 'snap', c: `${lop.ma_lop}-${lop.ma_doc}` });
    assert.equal(r.ok, true);
    const text = JSON.stringify(r);
    for (const h of seed.hocSinh) {
      for (const secret of [h.ho_ten, h.ma_hs, h.ma_ca_nhan, h.ma_qr, h.ph_dt, h.ph_ten]) {
        assert.ok(!text.includes(secret), `${lop.ma_lop}: lộ "${secret}"`);
      }
      assert.ok(!text.includes(h.ho_ten.normalize('NFD')));
    }
    for (const g of seed.glv) assert.ok(!text.includes(g.dien_thoai));
  }
  // Tab _Snapshot (bản bền) cũng không có tên ở dạng đọc được.
  const raw = JSON.stringify(gas.sheet('_Snapshot').data);
  for (const h of seed.hocSinh) assert.ok(!raw.includes(h.ho_ten));
});

test('phụ huynh mở đúng blob của con bằng mã cá nhân; mã khác / lớp khác không mở được', () => {
  const gas = seeded();
  const d = gas.get({ a: 'snap', c: 'ts2a-k7m2qx' }).d;
  assert.deepEqual(d.buoi, ['2026-09-13', '2026-09-20', '2026-09-27', '2026-10-04', '2026-10-11']);
  const an = openBlob(d, 'tabp-5fp9-v37e', 'TS2A');
  assert.deepEqual(an, {
    n: 'Maria Nguyễn Thị An', a: 'CCCCC', m: ['2026-10-04', '2026-10-11'],
    s: [['mieng', '2026-10-04', 8], ['15p', '2026-10-11', 9]], hk: 'T',
  });
  const huy = openBlob(d, '8NJRZE82V2XB', 'TS2A');
  assert.equal(huy.a, 'CCVVV');
  assert.equal(openBlob(d, '7ZXG8JEE4CB8', 'TS2A'), null, 'mã của em lớp TS2B');
  assert.equal(openBlob(d, 'CVF3J4ABX8FP', 'TS2A'), null, 'em đã chuyển lớp không còn trong snapshot');
  assert.equal(Object.keys(d.hs).length, 9);
});

test('phu_huynh_xem_diem = FALSE → blob không có điểm & hạnh kiểm', () => {
  const gas = seeded();
  const admin = gas.login('ADMIN1', PIN.ADMIN1);
  gas.call('admin.upsert', { tab: 'CauHinh', rows: [{ khoa: 'phu_huynh_xem_diem', gia_tri: 'FALSE' }] }, admin);
  gas.run('capNhatSnapshot', true);
  const d = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' }).d;
  assert.equal(d.xemDiem, false);
  const an = openBlob(d, 'TABP5FP9V37E', 'TS2A');
  assert.equal(an.s, undefined);
  assert.equal(an.hk, undefined);
});

test('mã đọc sai → NOT_FOUND; sai quá nhiều lần → RATE_LIMITED', () => {
  const gas = seeded();
  assert.equal(gas.get({ a: 'snap', c: 'TS2A-K7M2QA' }).err.code, 'NOT_FOUND');
  assert.equal(gas.get({ a: 'snap', c: 'không hợp lệ' }).err.code, 'VALIDATION');
  gas.ctx.HGL.BAD_CLASS_CODE_PER_HOUR = 3;
  for (let i = 0; i < 2; i++) gas.get({ a: 'snap', c: 'TS2A-AAAAAA' });
  assert.equal(gas.get({ a: 'snap', c: 'TS2A-AAAAAA' }).err.code, 'RATE_LIMITED');
});

test('v trùng → {nm:true}; có thay đổi + dựng lại → ver mới', () => {
  const gas = seeded();
  const p1 = gas.get({ a: 'pub' });
  assert.deepEqual(gas.get({ a: 'pub', v: p1.d.ver }), { ok: true, nm: true });
  const s1 = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' });
  assert.deepEqual(gas.get({ a: 'snap', c: 'TS2A-K7M2QX', v: s1.d.ver }), { ok: true, nm: true });
  const t = gas.login('GLV01', PIN.GLV01);
  batch(gas, t, [{ a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0009', tt: 'P' }] } }]);
  assert.equal(gas.get({ a: 'snap', c: 'TS2A-K7M2QX', v: s1.d.ver }).nm, true, 'chưa dựng lại thì vẫn bản cũ');
  assert.equal(gas.run('capNhatSnapshot', {}), 'built', 'trigger thấy DIRTY');
  const s2 = gas.get({ a: 'snap', c: 'TS2A-K7M2QX', v: s1.d.ver });
  assert.notEqual(s2.d.ver, s1.d.ver);
  assert.equal(openBlob(s2.d, 'Q03FRVNNDSJH', 'TS2A').a, 'CCCCP');
  // Lớp không đổi giữ nguyên ver (không bắt phụ huynh tải lại).
  assert.equal(gas.get({ a: 'snap', c: 'TS2B-R4T8WD' }).d.ver, seededVer('TS2B-R4T8WD'));
});

function seededVer(c) {
  return seeded().get({ a: 'snap', c }).d.ver;
}

test('trigger: bỏ qua ban đêm, bỏ qua khi không đổi, dựng lại sau 6 giờ', () => {
  const gas = seeded();
  assert.equal(gas.run('capNhatSnapshot', {}), 'skip');
  gas.fakes.clock.set(Date.parse('2026-10-13T23:00:00+07:00'));
  assert.equal(gas.run('capNhatSnapshot', {}), 'night');
  gas.fakes.clock.set(Date.parse('2026-10-14T04:59:00+07:00'));
  assert.equal(gas.run('capNhatSnapshot', {}), 'night');
  gas.fakes.clock.set(Date.parse('2026-10-14T05:00:00+07:00'));
  assert.equal(gas.run('capNhatSnapshot', {}), 'built', 'qua ngày mới + quá 6 giờ');
  assert.equal(gas.run('capNhatSnapshot', {}), 'skip');
  gas.fakes.clock.advance(6 * 3600000 + 1000);
  assert.equal(gas.run('capNhatSnapshot', {}), 'built');
  assert.equal(gas.run('capNhatSnapshot'), 'built', 'chạy tay trong trình soạn thảo luôn dựng');
});

test('admin sửa tay trong Sheet (đổi dấu vân tay cấu hình) → trigger dựng lại', () => {
  const gas = seeded();
  const sh = gas.sheet('BangTin');
  const r = sh.rowsAsObjects().findIndex((x) => x.id === 'bt001') + 2;
  sh.getRange(r, sh.data[0].indexOf('tieu_de') + 1).setValue('Tháng Mân Côi — sửa tay');
  assert.equal(gas.run('capNhatSnapshot', {}), 'built');
  assert.equal(gas.get({ a: 'pub' }).d.bangTin[0].tieu_de, 'Tháng Mân Côi — sửa tay');
});

test('cache hết hạn → đọc lại từ tab _Snapshot (cùng nội dung)', () => {
  const gas = seeded();
  const a = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' });
  gas.fakes.cache.clear();
  const b = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' });
  assert.deepEqual(b, a);
  assert.ok(gas.fakes.cache.get('meta'), 'đã đưa lại vào cache');
});

test('snapshot lớn được chia nhiều phần ≤ SNAP_CELL ký tự', () => {
  const gas = seeded();
  gas.ctx.HGL.SNAP_CELL = 500;
  gas.run('capNhatSnapshot', true);
  const rows = gas.rows('_Snapshot').filter((r) => r.khoa === 'c:TS2A');
  assert.ok(rows.length > 3);
  for (const r of rows) assert.ok(String(r.json).length <= 500);
  gas.fakes.cache.clear();
  const d = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' }).d;
  assert.equal(openBlob(d, 'TABP5FP9V37E', 'TS2A').n, 'Maria Nguyễn Thị An');
});

test('lần đầu chưa có snapshot → GET pub tự dựng', () => {
  const gas = seeded();
  gas.ctx.clearTab_('_Snapshot');
  gas.fakes.cache.clear();
  assert.equal(gas.get({ a: 'pub' }).ok, true);
});

test('PublicSnapshot: giờ lễ theo thứ, lịch chung, bảng tin còn hạn (ghim trước), tài nguyên đã duyệt', () => {
  const gas = seeded();
  const d = gas.get({ a: 'pub' }).d;
  assert.deepEqual(d.lichLe.map((m) => `${m.thu} ${m.gio}`), ['CN 05:30', 'CN 07:30', 'CN 17:30', 'T2 05:00', 'T7 18:00']);
  assert.ok(d.lich.every((e) => e.pham_vi === 'all'));
  assert.deepEqual(d.bangTin.map((b) => b.id), ['bt001']);
  assert.deepEqual(d.taiNguyen.map((m) => m.id), ['tn001']);
  assert.deepEqual(d.congKhai.khoi.map((k) => k.ma_khoi), ['XL', 'TS']);
  const c = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' }).d;
  assert.deepEqual(c.bangTin.map((b) => b.id), ['bt002']);
  assert.deepEqual(c.lich.map((e) => e.pham_vi).sort(), ['TS', 'TS', 'TS2A']);
  assert.equal(c.lop.glv, 'Maria Nguyễn Thị Ngọc');
  assert.equal(gas.get({ a: 'snap', c: 'TS2B-R4T8WD' }).d.lop.glv, undefined, 'hien_ten_glv = FALSE');
});

test('giỏ hoa: ẩn khi < 5 người góp trong 4 tuần, hiện khi ≥ 5; không có danh sách người góp', () => {
  const gas = seeded();
  const b = (c) => gas.get({ a: 'snap', c }).d.gioHoa;
  assert.deepEqual(b('TS2B-R4T8WD'), { tong: 0, theoLoai: {}, nguoiGop4Tuan: 2, hien: false });
  const a = b('TS2A-K7M2QX');
  assert.equal(a.hien, true);
  assert.equal(a.nguoiGop4Tuan, 6);
  assert.equal(a.tong, 35);
  for (let i = 0; i < 3; i++) {
    gas.call('basket.add', { c: 'TS2B-R4T8WD', tuan: '2026-W42', counts: { prayer: 2 }, cid: cid(), g: `newfam${i}` });
  }
  gas.run('capNhatSnapshot', {});
  const after = b('TS2B-R4T8WD');
  assert.equal(after.hien, true);
  assert.equal(after.tong, 11);
  assert.ok(!JSON.stringify(after).includes('newfam'));
  // 4 tuần sau, người góp cũ hết tính → ẩn lại.
  gas.fakes.clock.advance(28 * 86400000);
  gas.run('capNhatSnapshot', true);
  assert.equal(b('TS2B-R4T8WD').hien, false);
});
