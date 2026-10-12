import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const SERVER = new URL('../dev/server.mjs', import.meta.url).pathname;

function start(args = []) {
  return new Promise((resolve, reject) => {
    const p = spawn(process.execPath, [SERVER, '--port', '0', '--host', '127.0.0.1', '--quiet', ...args], { stdio: ['ignore', 'pipe', 'pipe'] });
    let buf = '';
    const timer = setTimeout(() => reject(new Error(`máy chủ không lên: ${buf}`)), 10000);
    p.stdout.on('data', (d) => {
      buf += d;
      const m = /HGL_DEV_LISTENING (\S+)/.exec(buf);
      if (m) {
        clearTimeout(timer);
        resolve({ p, url: m[1] });
      }
    });
    p.stderr.on('data', (d) => { buf += d; });
    p.on('exit', (c) => reject(new Error(`máy chủ thoát (${c}): ${buf}`)));
  });
}

const stop = (p) => new Promise((r) => { p.once('exit', r); p.kill('SIGTERM'); });

test('máy chủ mô phỏng: GET ping, POST → 302 → GET Location, dev.build, lưu trạng thái qua khởi động lại', async () => {
  const dir = mkdtempSync(join(tmpdir(), 'hgl-dev-'));
  const state = join(dir, 'state.json');
  let { p, url } = await start(['--state', state]);
  try {
    const ping = await (await fetch(`${url}/?a=ping`)).json();
    assert.equal(ping.d.ten_xu, 'Giáo xứ Thánh Giuse (mẫu)');
    const body = JSON.stringify({ api: 1, app: '2.0.0', a: 'auth.login', p: { ma: 'GLV01', pin: '246810' } });
    const r302 = await fetch(`${url}/exec`, { method: 'POST', body, headers: { 'Content-Type': 'text/plain' }, redirect: 'manual' });
    assert.equal(r302.status, 302);
    const loc = r302.headers.get('location');
    assert.match(loc, /\/echo\?k=/);
    const login = await (await fetch(loc)).json();
    assert.equal(login.ok, true);
    assert.equal((await fetch(loc)).status, 404, 'phản hồi chỉ đọc được một lần');
    const today = new Date(Date.now() + 7 * 3600000).toISOString().slice(0, 10);
    const batch = JSON.stringify({ api: 1, app: '2.0.0', a: 'batch', t: login.d.token, p: { ops: [{ cid: 'devservertest0001', a: 'att.put', ts: Date.now(), p: { lop: 'TS2A', ngay: today, buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'P' }] } }] } });
    const wr = await (await fetch(`${url}/exec`, { method: 'POST', body: batch })).json();
    assert.equal(wr.d.results[0].ok, true, JSON.stringify(wr));
    assert.equal((await (await fetch(`${url}/?a=dev.build`)).json()).d.result, 'built');
    await stop(p);
    ({ p, url } = await start(['--state', state]));
    const st = await (await fetch(`${url}/?a=dev.state`)).json();
    const again = await (await fetch(`${url}/exec`, { method: 'POST', body: batch })).json();
    assert.ok(st.d.tabs.DiemDanh > 0);
    assert.equal(again.ok, true, 'token cũ vẫn hợp lệ sau khi khởi động lại (bí mật cố định của seed)');
  } finally {
    await stop(p);
    rmSync(dir, { recursive: true, force: true });
  }
});
