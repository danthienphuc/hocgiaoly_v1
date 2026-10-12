// Tiện ích chung cho test Node.
import { contractGas, CONTRACT_NOW } from '../tools/contract_lib.mjs';
import { normCode, open } from '../tools/ref_crypto.mjs';

export { CONTRACT_NOW };

/** GAS đã cài đặt + nạp dữ liệu mẫu, đồng hồ cố định 2026-10-13 08:00 (VN). */
export function seeded(extra = {}) {
  return contractGas(extra);
}

export const PIN = { ADMIN1: '202601', GLV01: '246810', GLV02: '135790' };

/** Mở blob của một em trong ClassSnapshot bằng mã cá nhân (cài đặt tham chiếu node:crypto). */
export function openBlob(snapD, code, lop) {
  const n = normCode(code);
  for (const b of Object.values(snapD.hs)) {
    const o = open(n, lop, b);
    if (o !== null) return JSON.parse(o);
  }
  return null;
}

export function att(lop, ngay, items, buoi = 'hoc') {
  return { a: 'att.put', p: { lop, ngay, buoi, items } };
}

let n = 0;
export function cid() {
  n++;
  return `testcid${String(n).padStart(9, '0')}`;
}

/** Gửi 1 lô op (tự gắn cid nếu thiếu). */
export function batch(gas, token, ops) {
  return gas.call('batch', { ops: ops.map((o) => ({ cid: cid(), ...o })) }, token);
}
