// Nạp mã Apps Script THẬT (src/*.js) vào Node `vm` với bộ giả lập dịch vụ Google.
import { readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';
import { createFakes } from './fakes.mjs';

export const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
export const SRC = join(ROOT, 'src');

export function sourceFiles() {
  return readdirSync(SRC).filter((f) => f.endsWith('.js')).sort().map((f) => join(SRC, f));
}

/**
 * @param {object} opts  now (ms cố định), seed (uuid tất định), fakes (dùng lại bộ giả lập có sẵn)
 * @returns {{ctx, fakes, get, post, call, run}}
 */
export function loadGas(opts = {}) {
  const fakes = opts.fakes || createFakes(opts);
  const ctx = vm.createContext({ ...fakes.globals });
  for (const f of sourceFiles()) vm.runInContext(readFileSync(f, 'utf8'), ctx, { filename: f });
  // Đồng hồ giả cho mọi phép tính thời gian trong mã GAS.
  ctx.nowMs_ = () => fakes.clock.now();
  const gas = {
    ctx,
    fakes,
    /** GET ?a=… → JSON đã parse. */
    get(params = {}) {
      const out = ctx.doGet({ parameter: { ...params } });
      return JSON.parse(out.getContent());
    },
    /** POST thô (chuỗi hoặc object) → JSON đã parse. */
    post(body) {
      const contents = typeof body === 'string' ? body : JSON.stringify(body);
      const out = ctx.doPost({ postData: { contents, type: 'text/plain', length: contents.length }, parameter: {} });
      return JSON.parse(out.getContent());
    },
    /** Gọi action theo hợp đồng {api:1, app, a, t, p}. */
    call(a, p = {}, t = undefined, extra = {}) {
      return gas.post({ api: 1, app: '2.0.0', a, t, p, ...extra });
    },
    /** Chạy một hàm toàn cục (vd. caiDatLanDau) như khi bấm "Chạy" trong trình soạn thảo. */
    run(name, ...args) {
      ctx.beginRequest_();
      return ctx[name](...args);
    },
    sheet(name) {
      return fakes.ss.getSheetByName(name);
    },
    rows(name) {
      const s = fakes.ss.getSheetByName(name);
      return s ? s.rowsAsObjects() : [];
    },
    login(ma, pin) {
      const r = gas.call('auth.login', { ma, pin, device: 'test' });
      if (!r.ok) throw new Error(`Đăng nhập ${ma} lỗi: ${JSON.stringify(r.err)}`);
      return r.d.token;
    },
  };
  return gas;
}
