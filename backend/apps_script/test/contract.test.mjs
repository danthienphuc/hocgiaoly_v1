import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { buildContract } from '../tools/contract_lib.mjs';

const read = (name) => JSON.parse(readFileSync(new URL(`../contract/${name}`, import.meta.url), 'utf8'));
const built = buildContract();

for (const name of Object.keys(built)) {
  test(`contract/${name} khớp phản hồi thật của mã GAS (chạy tools/gen_contract.mjs nếu cố ý đổi)`, () => {
    assert.deepEqual(read(name), JSON.parse(JSON.stringify(built[name])));
  });
}

test('errors.json có đủ mọi mã lỗi máy chủ trả về', () => {
  const e = read('errors.json');
  for (const code of e.codes.filter((c) => c !== 'NETWORK')) {
    assert.equal(e.cases[code]?.err?.code, code, code);
  }
  for (const [code, r] of Object.entries(e.cases)) {
    assert.equal(r.ok, false);
    assert.equal(typeof r.err.msg, 'string');
    if (e.retryable.includes(code)) assert.ok(r.err.retry > 0, `${code} phải có retry`);
  }
});

test('hình dạng hợp đồng: các khoá chính có mặt', () => {
  const pub = read('pub.json').d;
  for (const k of ['ver', 'ten_xu', 'nam_hoc', 'lichLe', 'lich', 'bangTin', 'taiNguyen', 'congKhai']) assert.ok(k in pub, k);
  const snap = read('snap_TS2A.json').d;
  for (const k of ['ver', 'lop', 'lich', 'yNguyen', 'bangTin', 'gioHoa', 'buoi', 'xemDiem', 'hs']) assert.ok(k in snap, k);
  for (const [id, blob] of Object.entries(snap.hs)) {
    assert.match(id, /^[0-9a-f]{16}$/);
    assert.match(blob, /^1\.[A-Za-z0-9_-]{16}\.[A-Za-z0-9_-]*\.[A-Za-z0-9_-]{22}$/);
  }
  const tp = read('teacher_pull_TS2A.json').d;
  for (const k of ['ver', 'lop', 'hs', 'att', 'diem', 'yNguyen', 'lich', 'cfg', 'gioHoa']) assert.ok(k in tp, k);
  assert.ok(!JSON.stringify(tp).includes('ma_ca_nhan'), 'teacher.pull không trả mã cá nhân');
  const ad = read('admin_pull.json').d;
  for (const k of ['cauHinh', 'khoi', 'lop', 'glv', 'hocSinh', 'lichNamHoc', 'lichLe', 'bangTin', 'buoi', 'tk']) assert.ok(k in ad, k);
});
