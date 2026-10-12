import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadGas } from './load.mjs';
import { seeded } from './helpers.mjs';

test('chưa cài đặt → SETUP_REQUIRED cho cả GET và POST', () => {
  const gas = loadGas({ now: Date.now(), seed: 'r' });
  assert.equal(gas.get({ a: 'ping' }).err.code, 'SETUP_REQUIRED');
  assert.equal(gas.call('auth.login', { ma: 'ADMIN1', pin: '123456' }).err.code, 'SETUP_REQUIRED');
});

test('ping trả tên xứ, năm học, schema; phản hồi là JSON', () => {
  const gas = seeded();
  const out = gas.ctx.doGet({ parameter: { a: 'ping' } });
  assert.equal(out.getMimeType(), 'application/json');
  const r = JSON.parse(out.getContent());
  assert.equal(r.ok, true);
  assert.equal(r.d.ten_xu, 'Giáo xứ Thánh Giuse (mẫu)');
  assert.equal(r.d.nam_hoc, '2026-2027');
  assert.equal(r.d.schema, 1);
  assert.equal(typeof r.sv, 'number');
});

test('GET không có a → ping; action lạ → BAD_REQUEST', () => {
  const gas = seeded();
  assert.equal(gas.get({}).ok, true);
  assert.equal(gas.get({ a: 'xoaHet' }).err.code, 'BAD_REQUEST');
});

test('POST: body rỗng / không phải JSON / mảng → BAD_REQUEST', () => {
  const gas = seeded();
  assert.equal(JSON.parse(gas.ctx.doPost({}).getContent()).err.code, 'BAD_REQUEST');
  assert.equal(gas.post('không phải json').err.code, 'BAD_REQUEST');
  assert.equal(gas.post('[1,2]').err.code, 'BAD_REQUEST');
});

test('api khác 1 hoặc app cũ hơn app_toi_thieu → VERSION_UNSUPPORTED', () => {
  const gas = seeded();
  assert.equal(gas.post({ api: 2, app: '2.0.0', a: 'auth.login', p: {} }).err.code, 'VERSION_UNSUPPORTED');
  assert.equal(gas.post({ api: 1, app: '1.9.9', a: 'auth.login', p: {} }).err.code, 'VERSION_UNSUPPORTED');
  assert.equal(gas.post({ api: 1, a: 'auth.login', p: {} }).err.code, 'VERSION_UNSUPPORTED');
});

test('action lạ (kể cả không token) → BAD_REQUEST, không lộ là cần đăng nhập', () => {
  const gas = seeded();
  assert.equal(gas.call('journal.sync', {}).err.code, 'BAD_REQUEST');
});

test('lỗi bất ngờ → SERVER (retry) và ghi NhatKy không kèm dữ liệu cá nhân', () => {
  const gas = seeded();
  const t = gas.login('GLV01', '246810');
  gas.ctx.teacherPull_ = () => { throw new Error('boom'); };
  const r = gas.call('teacher.pull', { lop: 'TS2A' }, t);
  assert.equal(r.err.code, 'SERVER');
  assert.ok(r.err.retry > 0);
  assert.ok(gas.rows('NhatKy').some((x) => x.muc === 'loi' && String(x.chi_tiet).includes('boom')));
});

test('lỗi quota của Google → QUOTA', () => {
  const gas = seeded();
  const t = gas.login('GLV01', '246810');
  gas.ctx.teacherPull_ = () => { throw new Error('Service invoked too many times for one day: urlfetch.'); };
  assert.equal(gas.call('teacher.pull', { lop: 'TS2A' }, t).err.code, 'QUOTA');
});

test('vượt số yêu cầu/ngày → QUOTA', () => {
  const gas = seeded();
  gas.ctx.HGL.DAILY_POST_MAX = 1;
  gas.call('auth.login', { ma: 'GLV01', pin: '246810' });
  assert.equal(gas.call('auth.login', { ma: 'GLV01', pin: '246810' }).err.code, 'QUOTA');
});

test('mã nguồn: cấp cao nhất chỉ khai báo hàm + hằng (nạp được khi KHÔNG có dịch vụ Google)', async () => {
  const { sourceFiles } = await import('./load.mjs');
  const { readFileSync } = await import('node:fs');
  const vm = await import('node:vm');
  const ctx = vm.createContext({});
  for (const f of sourceFiles()) vm.runInContext(readFileSync(f, 'utf8'), ctx, { filename: f });
  for (const fn of ['doGet', 'doPost', 'caiDatLanDau', 'taoTrigger', 'capNhatSnapshot', 'xoayVongBiMat', 'ketThucNamHoc', 'kiemTraCauHinh']) {
    assert.equal(typeof ctx[fn], 'function', fn);
  }
  // Hàm nội bộ phải kết thúc bằng "_" (không hiện trong menu Chạy, không gọi được qua google.script.run).
  const publicFns = Object.keys(ctx).filter((k) => typeof ctx[k] === 'function' && !k.endsWith('_'));
  assert.deepEqual(publicFns.sort(), ['caiDatLanDau', 'capNhatSnapshot', 'doGet', 'doPost', 'inMaQrCuaNhaTho', 'ketThucNamHoc', 'kiemTraCauHinh', 'taoTrigger', 'xoayVongBiMat']);
});

test('appsscript.json: V8, múi giờ VN, đúng 2 scope, web app USER_DEPLOYING/ANYONE_ANONYMOUS', async () => {
  const { readFileSync } = await import('node:fs');
  const m = JSON.parse(readFileSync(new URL('../appsscript.json', import.meta.url), 'utf8'));
  assert.equal(m.runtimeVersion, 'V8');
  assert.equal(m.timeZone, 'Asia/Ho_Chi_Minh');
  assert.deepEqual(m.oauthScopes.sort(), [
    'https://www.googleapis.com/auth/script.scriptapp',
    'https://www.googleapis.com/auth/spreadsheets.currentonly',
  ]);
  assert.deepEqual(m.webapp, { executeAs: 'USER_DEPLOYING', access: 'ANYONE_ANONYMOUS' });
});

test('dist/HocGiaoLy.gs (bản gộp để dán) khớp src/ — chạy tools/bundle.mjs sau khi sửa mã', async () => {
  const { readFileSync } = await import('node:fs');
  const { bundle } = await import('../tools/bundle.mjs');
  assert.equal(readFileSync(new URL('../dist/HocGiaoLy.gs', import.meta.url), 'utf8'), bundle());
  // Bản gộp cũng nạp được trong vm.
  const vm = await import('node:vm');
  const ctx = vm.createContext({});
  vm.runInContext(bundle(), ctx);
  assert.equal(typeof ctx.doPost, 'function');
});
