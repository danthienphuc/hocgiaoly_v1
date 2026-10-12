#!/usr/bin/env node
// Máy chủ MÔ PHỎNG Web App Apps Script — chạy ĐÚNG mã GAS (src/*.js) với bộ giả lập + dữ liệu mẫu dev/seed.json.
//
//   node backend/apps_script/dev/server.mjs [--port 8787] [--host 0.0.0.0] [--state /tmp/hgl.json] [--seed path] [--fast] [--quiet]
//
// - GET  /?a=ping|pub|snap…   → doGet
// - POST /                     → doPost, trả 302 sang /echo?k=… giống script.google.com (Android phải tự GET theo Location)
// - GET  /?a=dev.build         → dựng snapshot ngay (chỉ có ở máy chủ mô phỏng)
// - GET  /?a=dev.state         → tóm tắt số dòng các tab (chỉ có ở máy chủ mô phỏng)
// Dòng máy đọc được khi sẵn sàng: "HGL_DEV_LISTENING http://127.0.0.1:<port>"
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import http from 'node:http';
import { networkInterfaces } from 'node:os';
import { randomBytes } from 'node:crypto';
import { loadGas } from '../test/load.mjs';
import { restoreFakes, serializeFakes } from '../test/fakes.mjs';
import { readSeed, seedGas, shiftSeed, weeksSinceAnchor, SEED_PATH } from './seed.mjs';

function parseArgs(argv) {
  const o = { port: 8787, host: '0.0.0.0', state: null, seed: null, fast: false, quiet: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    const next = () => argv[++i];
    if (a === '--port') o.port = Number(next());
    else if (a === '--host') o.host = next();
    else if (a === '--state') o.state = next();
    else if (a === '--seed') o.seed = next();
    else if (a === '--fast') o.fast = true;
    else if (a === '--quiet') o.quiet = true;
    else if (a === '--help' || a === '-h') {
      console.log('node dev/server.mjs [--port 8787] [--host 0.0.0.0] [--state file.json] [--seed seed.json] [--fast] [--quiet]');
      process.exit(0);
    }
  }
  return o;
}

const opts = parseArgs(process.argv.slice(2));
const log = (...a) => { if (!opts.quiet) console.log(...a); };

const gas = loadGas({ quiet: true });
const seed = shiftSeed(readSeed(opts.seed || SEED_PATH), weeksSinceAnchor(readSeed(opts.seed || SEED_PATH), Date.now()));
if (opts.state && existsSync(opts.state)) {
  restoreFakes(gas.fakes, JSON.parse(readFileSync(opts.state, 'utf8')));
  log(`↻ Nạp lại trạng thái từ ${opts.state}`);
} else {
  seedGas(gas, seed);
}
if (opts.fast) {
  // Bỏ giới hạn tần suất để thử nhanh trên máy thật.
  gas.ctx.HGL.PULL_MIN_S = 0;
  gas.ctx.HGL.PULL_FRESH_MIN_S = 0;
}

function persist() {
  if (!opts.state) return;
  writeFileSync(opts.state, JSON.stringify(serializeFakes(gas.fakes)));
}

const echoes = new Map();

function send(res, status, body, headers = {}) {
  res.writeHead(status, {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Cache-Control': 'no-store',
    ...headers,
  });
  res.end(body);
}

const json = (o) => JSON.stringify(o);

const server = http.createServer((req, res) => {
  const url = new URL(req.url, `http://${req.headers.host || 'localhost'}`);
  if (req.method === 'OPTIONS') return send(res, 204, '');
  if (req.method === 'GET' && url.pathname.endsWith('/echo')) {
    const k = url.searchParams.get('k');
    const body = echoes.get(k);
    if (body === undefined) return send(res, 404, 'Không tìm thấy phản hồi (đã hết hạn).', { 'Content-Type': 'text/plain; charset=utf-8' });
    echoes.delete(k);
    return send(res, 200, body, { 'Content-Type': 'application/json; charset=utf-8' });
  }
  if (req.method === 'GET') {
    const params = Object.fromEntries(url.searchParams);
    if (params.a === 'dev.build') {
      gas.ctx.beginRequest_();
      const r = gas.ctx.runBuild_(true);
      persist();
      return send(res, 200, json({ ok: true, d: { result: r } }), { 'Content-Type': 'application/json; charset=utf-8' });
    }
    if (params.a === 'dev.state') {
      const tabs = Object.fromEntries(gas.fakes.ss.sheets.map((s) => [s.name, Math.max(0, s.getLastRow() - 1)]));
      return send(res, 200, json({ ok: true, d: { tabs, seq: gas.fakes.props.getProperty('SEQ'), dirty: gas.fakes.props.getProperty('DIRTY') } }),
        { 'Content-Type': 'application/json; charset=utf-8' });
    }
    const out = gas.ctx.doGet({ parameter: params });
    return send(res, 200, out.getContent(), { 'Content-Type': 'application/json; charset=utf-8' });
  }
  if (req.method === 'POST') {
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => {
      const contents = Buffer.concat(chunks).toString('utf8');
      let body;
      try {
        body = gas.ctx.doPost({ postData: { contents, type: req.headers['content-type'] || 'text/plain', length: contents.length }, parameter: Object.fromEntries(url.searchParams) }).getContent();
      } catch (e) {
        body = json({ ok: false, err: { code: 'SERVER', msg: `Lỗi máy chủ mô phỏng: ${e.message}`, retry: 5 } });
      }
      persist();
      const k = randomBytes(12).toString('hex');
      echoes.set(k, body);
      setTimeout(() => echoes.delete(k), 60000).unref();
      const loc = `http://${req.headers.host || `127.0.0.1:${server.address().port}`}/echo?k=${k}`;
      send(res, 302, `<HTML><HEAD><TITLE>Moved Temporarily</TITLE></HEAD><BODY>The document has moved <A HREF="${loc}">here</A>.</BODY></HTML>`,
        { Location: loc, 'Content-Type': 'text/html; charset=UTF-8' });
    });
    return undefined;
  }
  return send(res, 405, 'Method Not Allowed');
});

// Giả lập trigger 15 phút: có thay đổi thì dựng lại snapshot sau mỗi 60 giây.
setInterval(() => {
  if (gas.fakes.props.getProperty('DIRTY')) {
    gas.ctx.beginRequest_();
    gas.ctx.runBuild_(true);
    persist();
  }
}, 60000).unref();

server.listen(opts.port, opts.host, () => {
  const port = server.address().port;
  const ips = Object.values(networkInterfaces()).flat().filter((i) => i && i.family === 'IPv4' && !i.internal).map((i) => i.address);
  log('');
  log('⛪ Máy chủ mô phỏng Học Giáo Lý (chạy đúng mã Apps Script trong backend/apps_script/src)');
  log(`   Giáo xứ: ${seed.cauHinh.ten_xu} · năm học ${seed.cauHinh.nam_hoc}`);
  log(`   Máy này:          http://127.0.0.1:${port}`);
  log(`   Android emulator: http://10.0.2.2:${port}   (flutter run --dart-define=HGL_DEV_API=http://10.0.2.2:${port})`);
  for (const ip of ips) log(`   Điện thoại cùng Wi-Fi: http://${ip}:${port}`);
  log('   Tài khoản (PIN):');
  for (const g of seed.glv) log(`     ${g.ma_glv.padEnd(7)} ${g.pin}  ${g.vai_tro === 'admin' ? 'admin — mọi lớp' : `lớp ${g.lop}`}`);
  log('   Mã lớp phụ huynh:');
  for (const l of seed.lop) log(`     ${l.ma_lop}-${l.ma_doc}`);
  const s1 = seed.hocSinh[0];
  log(`   Ví dụ mã cá nhân: ${s1.ma_ca_nhan} (${s1.ten_thanh} ${s1.ho_ten}, lớp ${s1.ma_lop})`);
  log(`   Dựng snapshot ngay: http://127.0.0.1:${port}/?a=dev.build`);
  log('');
  console.log(`HGL_DEV_LISTENING http://127.0.0.1:${port}`);
});

for (const sig of ['SIGINT', 'SIGTERM']) {
  process.on(sig, () => {
    persist();
    server.close();
    process.exit(0);
  });
}
