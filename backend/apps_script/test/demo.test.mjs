// Giáo xứ mẫu: dist/DuLieuMau.gs (tệp mã thứ hai, tuỳ chọn) → napDuLieuMau() nạp dữ liệu như máy chủ mô phỏng.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';
import { loadGas } from './load.mjs';
import { createFakes, serializeFakes } from './fakes.mjs';
import { CONTRACT_NOW, PIN, openBlob } from './helpers.mjs';
import { readSeed, seedGas, shiftSeed, weeksSinceAnchor } from '../dev/seed.mjs';
import { buildDemo, DEMO_OUT } from '../tools/build_demo.mjs';
import { bundle } from '../tools/bundle.mjs';

/** Chủ Nhật 2027-10-10, 09:00 giờ VN — cách ngày neo của seed (2026-10-13) gần một năm. */
const NOW = Date.parse('2027-10-10T09:00:00+07:00');
const TODAY = '2027-10-10';
const DEMO_TEXT = () => readFileSync(DEMO_OUT, 'utf8');
const seed = readSeed();

function demoGas(now = NOW) {
  const gas = loadGas({ now, seed: 'demo' });
  vm.runInContext(DEMO_TEXT(), gas.ctx, { filename: 'DuLieuMau.gs' });
  return gas;
}

/** Sheet đã cài đặt + nạp dữ liệu mẫu (như admin giáo xứ mẫu bấm Chạy hai hàm). */
function loadedDemo(now = NOW) {
  const gas = demoGas(now);
  const setup = gas.run('caiDatLanDau');
  const res = gas.run('napDuLieuMau');
  return { gas, setup, res };
}

/** Máy chủ mô phỏng (dev/seed.mjs) ở cùng đồng hồ — chuẩn để so. */
function reference(now = NOW) {
  const ref = loadGas({ now, seed: 'ref' });
  const shifted = shiftSeed(readSeed(), weeksSinceAnchor(readSeed(), now));
  seedGas(ref, shifted);
  return { ref, shifted };
}

const state = (gas) => JSON.stringify(serializeFakes(gas.fakes));
const DATA_TABS = ['CauHinh', 'Khoi', 'Lop', 'HocSinh', 'LichNamHoc', 'LichLe', 'BangTin', 'YNguyen', 'TaiNguyen', 'GiaoAn', 'SinhHoat',
  'DiemDanh', 'Diem', 'GioHoa'];

test('napDuLieuMau trước caiDatLanDau → báo lỗi rõ, KHÔNG ghi gì', () => {
  const gas = demoGas();
  assert.throws(() => gas.run('napDuLieuMau'), /CHƯA NẠP GÌ\..*caiDatLanDau\(\) trước/);
  assert.equal(gas.fakes.ss.sheets.length, 0, 'không tạo tab nào');
  assert.deepEqual(gas.fakes.props.getKeys(), [], 'không đặt thuộc tính nào');
  assert.ok(gas.fakes.logs.some((l) => l.startsWith('⛔ CHƯA NẠP GÌ.')));
});

test('caiDatLanDau → napDuLieuMau: dữ liệu như máy chủ mô phỏng, ngày dời vào năm học hiện tại', () => {
  const { gas, setup, res } = loadedDemo();
  const { ref, shifted } = reference();
  assert.equal(res.build, 'built');
  assert.deepEqual(JSON.parse(JSON.stringify(res.counts)), {
    khoi: 2, lop: 3, glv: 3, hocSinh: 25, diemDanh: 80, diem: 15, gioHoa: 14, seq: 23,
  });

  // Ngày đã dời: năm học chứa hôm nay, mọi buổi điểm danh nằm từ khai giảng đến hôm nay.
  const cfg = Object.fromEntries(gas.rows('CauHinh').map((x) => [x.khoa, x.gia_tri]));
  assert.equal(cfg.ngay_bat_dau, '2027-08-29');
  assert.equal(cfg.ngay_ket_thuc, '2028-05-21');
  assert.equal(cfg.nam_hoc, '2027-2028');
  assert.ok(cfg.ngay_bat_dau <= TODAY && TODAY <= cfg.ngay_ket_thuc);
  assert.match(cfg.ten_xu, /\(mẫu\)/);
  for (const r of gas.rows('DiemDanh')) assert.ok(r.ngay >= cfg.ngay_bat_dau && r.ngay <= TODAY, r.ngay);
  assert.ok(gas.rows('GioHoa').every((r) => /^2027-W\d\d$/.test(r.tuan)));

  // Từng tab trùng khớp với máy chủ mô phỏng ở cùng đồng hồ; SEQ, CV_<lop> cũng vậy.
  for (const tab of DATA_TABS) assert.deepEqual(gas.rows(tab), ref.rows(tab), tab);
  const glvCols = (rows) => rows.map(({ pin_hash, pin_salt, epoch, dang_nhap_cuoi, ...g }) => g);
  assert.deepEqual(glvCols(gas.rows('GLV')), glvCols(ref.rows('GLV')));
  for (const k of ['SEQ', 'CV_TS2A', 'CV_TS2B', 'CV_XL1A', 'CFGV']) {
    assert.equal(gas.fakes.props.getProperty(k), ref.fakes.props.getProperty(k), k);
  }

  // PIN mẫu băm bằng PEPPER riêng của Sheet này — không dùng bí mật "-dev-only".
  const pepper = gas.fakes.props.getProperty('PEPPER');
  assert.notEqual(pepper, seed.secrets.PEPPER);
  assert.notEqual(gas.fakes.props.getProperty('SECRET'), seed.secrets.SECRET);
  for (const g of gas.rows('GLV')) {
    assert.equal(g.pin_hash, gas.ctx.hashPin_(g.pin_salt, PIN[g.ma_glv], pepper), g.ma_glv);
    assert.notEqual(g.pin_hash, gas.ctx.hashPin_(g.pin_salt, PIN[g.ma_glv], seed.secrets.PEPPER));
  }

  // GLV01: đăng nhập, tải lớp TS2A — y như máy chủ mô phỏng.
  const t = gas.login('GLV01', PIN.GLV01);
  const pull = gas.call('teacher.pull', { lop: 'TS2A' }, t);
  assert.equal(pull.ok, true);
  const refPull = ref.call('teacher.pull', { lop: 'TS2A' }, ref.login('GLV01', PIN.GLV01));
  assert.deepEqual(pull.d, refPull.d);
  const ts2a = shifted.hocSinh.filter((h) => h.ma_lop === 'TS2A');
  assert.equal(pull.d.hs.length, 10);
  assert.deepEqual(pull.d.hs.map((h) => h.ma_hs).sort(), ts2a.map((h) => h.ma_hs).sort());
  assert.equal(pull.d.hs.find((h) => h.ma_hs === 'HS0010').trang_thai, 'chuyen');
  assert.ok(pull.d.att.length > 0 && pull.d.att.every((a) => a[0] >= cfg.ngay_bat_dau && a[0] <= TODAY));
  assert.equal(gas.call('teacher.pull', { lop: 'TS2B' }, t).err.code, 'FORBIDDEN');

  // ADMIN1: PIN ngẫu nhiên của caiDatLanDau hết hiệu lực, PIN mẫu đăng nhập được.
  assert.equal(gas.call('auth.login', { ma: 'ADMIN1', pin: setup.adminPin }).ok, false);
  const ad = gas.login('ADMIN1', PIN.ADMIN1);
  const ap = gas.call('admin.pull', {}, ad);
  assert.equal(ap.ok, true);
  assert.equal(ap.d.hocSinh.length, 25);
  assert.equal(ap.d.lop.length, 3);
  assert.equal(ap.d.cauHinh.nam_hoc, '2027-2028');
  assert.equal(gas.login('GLV02', PIN.GLV02).length > 0, true);

  // Phụ huynh: mã lớp + mã cá nhân mở được dữ liệu của con (cùng nội dung với máy chủ mô phỏng).
  const snap = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' });
  const refSnap = ref.get({ a: 'snap', c: 'TS2A-K7M2QX' });
  assert.equal(snap.ok, true);
  assert.equal(snap.d.ver, refSnap.d.ver);
  assert.deepEqual(snap.d.buoi, refSnap.d.buoi);
  assert.equal(snap.d.buoi.length, 5);
  assert.ok(snap.d.buoi.every((d) => d >= cfg.ngay_bat_dau && d <= TODAY));
  const an = openBlob(snap.d, 'TABP5FP9V37E', 'TS2A');
  assert.deepEqual(an, openBlob(refSnap.d, 'TABP5FP9V37E', 'TS2A'));
  assert.equal(an.n, 'Maria Nguyễn Thị An');
  assert.equal(an.a, 'CCCCC');
  assert.equal(an.m.length, 2);
  assert.equal(gas.get({ a: 'pub' }).d.ver, ref.get({ a: 'pub' }).d.ver);
  for (const l of seed.lop) assert.equal(gas.get({ a: 'snap', c: `${l.ma_lop}-${l.ma_doc}` }).ok, true, l.ma_lop);

  // Nhật ký thực thi in đủ tài khoản/PIN, mã lớp và một mã cá nhân ví dụ; NhatKy ghi thao tác (không tên trẻ).
  const log = gas.fakes.logs.join('\n');
  for (const g of seed.glv) assert.match(log, new RegExp(`${g.ma_glv}\\s+${g.pin}`));
  for (const l of seed.lop) assert.ok(log.includes(`${l.ma_lop}-${l.ma_doc}`), l.ma_lop);
  assert.ok(log.includes('TABP5FP9V37E'));
  const nk = gas.rows('NhatKy').find((x) => x.action === 'napDuLieuMau');
  assert.ok(nk, 'có dòng NhatKy napDuLieuMau');
  assert.ok(!String(nk.chi_tiet).includes('Nguyễn'), 'NhatKy không ghi tên trẻ');
});

test('chạy napDuLieuMau lần hai → từ chối, Sheet & thuộc tính không đổi', () => {
  const { gas } = loadedDemo();
  const before = state(gas);
  assert.throws(() => gas.run('napDuLieuMau'), /CHƯA NẠP GÌ\. Sheet này ĐÃ CÓ dữ liệu \(Khoi: 2 dòng; Lop: 3 dòng/);
  assert.equal(state(gas), before);
});

test('làm mới giáo xứ mẫu giữ nguyên URL: xoá tay các dòng dữ liệu + GLV ngoài ADMIN1 rồi nạp lại', () => {
  const { gas } = loadedDemo();
  const { ctx } = gas;
  ctx.beginRequest_();
  for (const tab of DATA_TABS.filter((t) => t !== 'CauHinh')) ctx.clearTab_(tab);
  ctx.keepRows_('GLV', (r) => r.ma_glv === 'ADMIN1');
  gas.fakes.clock.set(Date.parse('2028-03-05T09:00:00+07:00'));
  const r = gas.run('napDuLieuMau');
  assert.equal(r.counts.hocSinh, 25);
  assert.equal(r.counts.seq, 46, 'seq nối tiếp, không trùng cid cũ');
  assert.equal(gas.rows('HocSinh').length, 25);
  const cfg = Object.fromEntries(gas.rows('CauHinh').map((x) => [x.khoa, x.gia_tri]));
  assert.ok(cfg.ngay_bat_dau <= '2028-03-05' && '2028-03-05' <= cfg.ngay_ket_thuc);
  const t = gas.login('GLV01', PIN.GLV01);
  assert.equal(gas.call('teacher.pull', { lop: 'TS2A' }, t).d.hs.length, 10);
  assert.equal(openBlob(gas.get({ a: 'snap', c: 'TS2A-K7M2QX' }).d, 'TABP5FP9V37E', 'TS2A').a, 'CCCCC');
});

test('giáo xứ thật (đã có lớp / GLV / tên xứ) → từ chối, không ghi gì', () => {
  const cases = {
    'đã tạo lớp': (gas, ad) => gas.call('admin.upsert', { tab: 'Lop', rows: [{ ma_lop: 'TS1A', ten_lop: 'Thêm Sức 1A' }] }, ad),
    'đã thêm GLV': (gas, ad) => gas.call('admin.upsert', { tab: 'GLV', rows: [{ ma_glv: 'GLV09', ho_ten: 'Giáo lý viên', vai_tro: 'glv' }] }, ad),
    'đã đặt tên xứ': (gas, ad) => gas.call('admin.upsert', { tab: 'CauHinh', rows: [{ khoa: 'ten_xu', gia_tri: 'Giáo xứ Thánh Tâm' }] }, ad),
  };
  for (const [name, act] of Object.entries(cases)) {
    const gas = demoGas();
    const { adminPin } = gas.run('caiDatLanDau');
    const r = act(gas, gas.login('ADMIN1', adminPin));
    assert.equal(r.ok, true, `${name}: ${JSON.stringify(r)}`);
    const before = state(gas);
    assert.throws(() => gas.run('napDuLieuMau'), /CHƯA NẠP GÌ\. Sheet này ĐÃ CÓ dữ liệu.*không bao giờ nạp vào giáo xứ thật/, name);
    assert.equal(state(gas), before, name);
    assert.equal(gas.call('auth.login', { ma: 'ADMIN1', pin: PIN.ADMIN1 }).ok, false, `${name}: PIN mẫu không lọt vào`);
  }
});

test('đúng ngày neo của seed: phản hồi trùng fixture hợp đồng (contract/*.json)', () => {
  const { gas } = loadedDemo(CONTRACT_NOW);
  const read = (n) => JSON.parse(readFileSync(new URL(`../contract/${n}`, import.meta.url), 'utf8'));
  assert.deepEqual(gas.call('teacher.pull', { lop: 'TS2A' }, gas.login('GLV01', PIN.GLV01)).d, read('teacher_pull_TS2A.json').d);
  assert.equal(gas.get({ a: 'snap', c: 'TS2A-K7M2QX' }).d.ver, read('snap_TS2A.json').d.ver);
  assert.deepEqual(gas.get({ a: 'pub' }), read('pub.json'));
});

test('dist/DuLieuMau.gs khớp tools/build_demo.mjs — chạy lại công cụ sau khi sửa demo/ hoặc dev/seed.json', () => {
  assert.equal(DEMO_TEXT(), buildDemo());
});

test('DuLieuMau.gs: hàm công khai duy nhất napDuLieuMau, không trùng tên với src/, không chứa bí mật dev', () => {
  const text = DEMO_TEXT();
  // Nạp được khi KHÔNG có dịch vụ Google (cấp cao nhất chỉ khai báo).
  const ctx = vm.createContext({});
  vm.runInContext(text, ctx);
  const publicFns = Object.keys(ctx).filter((k) => typeof ctx[k] === 'function' && !k.endsWith('_'));
  assert.deepEqual(publicFns, ['napDuLieuMau']);
  const src = vm.createContext({});
  vm.runInContext(bundle(), src);
  const clash = Object.keys(ctx).filter((k) => k in src);
  assert.deepEqual(clash, [], 'không ghi đè hàm/biến của HocGiaoLy.gs');
  assert.ok(!('secrets' in ctx.DU_LIEU_MAU_) && !('_note' in ctx.DU_LIEU_MAU_));
  for (const v of Object.values(seed.secrets)) assert.ok(!text.includes(v), 'không chứa bí mật -dev-only');
  const { _note, secrets, ...data } = seed;
  assert.deepEqual(JSON.parse(JSON.stringify(ctx.DU_LIEU_MAU_)), data);
});

test('dán như thật: DuLieuMau.gs đứng TRƯỚC HocGiaoLy.gs trong dự án vẫn chạy', () => {
  const fakes = createFakes({ now: NOW, seed: 'paste' });
  const ctx = vm.createContext({ ...fakes.globals });
  vm.runInContext(DEMO_TEXT(), ctx);
  vm.runInContext(bundle(), ctx);
  ctx.nowMs_ = () => fakes.clock.now();
  ctx.caiDatLanDau();
  ctx.napDuLieuMau();
  const call = (a, p, t) => JSON.parse(ctx.doPost({ postData: { contents: JSON.stringify({ api: 1, app: '2.0.0', a, p, t }) } }).getContent());
  const login = call('auth.login', { ma: 'GLV02', pin: PIN.GLV02 });
  assert.equal(login.ok, true);
  assert.equal(call('teacher.pull', { lop: 'XL1A' }, login.d.token).d.hs.length, 7);
});
