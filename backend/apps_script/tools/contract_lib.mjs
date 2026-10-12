// Dựng các fixture hợp đồng (contract/*.json) bằng cách chạy mã GAS THẬT với dữ liệu mẫu, đồng hồ cố định
// và getUuid() tất định. test/contract.test.mjs dựng lại và so khớp từng byte; Dart đọc cùng các file này.
import { loadGas } from '../test/load.mjs';
import { readSeed, seedGas } from '../dev/seed.mjs';

/** 2026-10-13 08:00 giờ Việt Nam (thứ Ba). */
export const CONTRACT_NOW = Date.parse('2026-10-13T08:00:00+07:00');

export function contractGas(extra = {}) {
  const gas = loadGas({ now: CONTRACT_NOW, seed: 'contract', ...extra });
  seedGas(gas, readSeed());
  return gas;
}

const req = (a, p, t) => ({ api: 1, app: '2.0.0', a, ...(t ? { t: '<token GLV01>' } : {}), p });

export function buildContract() {
  const gas = contractGas();
  const out = {};
  out['pub.json'] = gas.get({ a: 'pub' });
  out['snap_TS2A.json'] = gas.get({ a: 'snap', c: 'TS2A-K7M2QX' });
  const glv = gas.login('GLV01', '246810');
  out['teacher_pull_TS2A.json'] = gas.call('teacher.pull', { lop: 'TS2A' }, glv);
  const admin = gas.login('ADMIN1', '202601');
  out['admin_pull.json'] = gas.call('admin.pull', {}, admin);

  const okOps = [
    { cid: 'c0ntract0000att1', a: 'att.put', ts: CONTRACT_NOW - 60000, p: { lop: 'TS2A', ngay: '2026-10-13', buoi: 'khac', items: [{ hs: 'HS0001', tt: 'C', cach: 'tay' }, { hs: 'HS0002', tt: 'V' }, { hs: 'HS0003', tt: 'C', cach: 'qr' }] } },
    { cid: 'c0ntract000score', a: 'score.put', ts: CONTRACT_NOW - 50000, p: { lop: 'TS2A', items: [{ hs: 'HS0001', loai: '1t', dot: '2026-10-13', diem: '8.5', ghiChu: '' }, { hs: 'HS0002', loai: 'hanh_kiem', dot: 'HK1', diem: 'K' }] } },
    { cid: 'c0ntract0000int1', a: 'intention.put', ts: CONTRACT_NOW - 40000, p: { lop: 'TS2A', id: 'yn-contract-1', noiDung: 'Cầu cho ông bà của các bạn trong lớp.', ngay: '2026-10-13', hetHan: '2026-10-31' } },
  ];
  out['batch_ok.json'] = { request: req('batch', { ops: okOps }, true), response: gas.call('batch', { ops: okOps }, glv) };

  const mixedOps = [
    { cid: 'c0ntract0000att2', a: 'att.put', ts: CONTRACT_NOW - 30000, p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0009', tt: 'P' }] } },
    okOps[0],
    { cid: 'c0ntract0000bad1', a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0011', tt: 'C' }] } },
    { cid: 'c0ntract0000bad2', a: 'att.put', p: { lop: 'TS2B', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0011', tt: 'C' }] } },
    { cid: 'c0ntract0000bad3', a: 'score.put', p: { lop: 'TS2A', items: [{ hs: 'HS0001', loai: 'mieng', dot: '2026-10-11', diem: '11' }] } },
    { cid: 'c0ntract0000bad4', a: 'att.put', p: { lop: 'TS2A', ngay: '2027-12-01', buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'C' }] } },
    { cid: 'x', a: 'att.put', p: {} },
    { cid: 'c0ntract0000bad5', a: 'journal.put', p: {} },
  ];
  out['batch_mixed.json'] = { request: req('batch', { ops: mixedOps }, true), response: gas.call('batch', { ops: mixedOps }, glv) };

  const cases = {};
  cases.AUTH_REQUIRED = gas.call('teacher.pull', { lop: 'TS2A' });
  cases.AUTH_REVOKED = gas.call('teacher.pull', { lop: 'TS2A' }, 'eyJtIjoiR0xWMDEifQ.saichuky');
  cases.FORBIDDEN = gas.call('teacher.pull', { lop: 'TS2B' }, glv);
  cases.NOT_FOUND = gas.get({ a: 'snap', c: 'TS2A-AAAAAA' });
  cases.VERSION_UNSUPPORTED = gas.post({ api: 2, app: '9.0.0', a: 'teacher.pull', p: {} });
  cases.BAD_REQUEST = gas.call('khong.co', {});
  cases.VALIDATION = gas.call('auth.login', { ma: 'GLV01', pin: '12' });
  gas.call('teacher.pull', { lop: 'TS2A', fresh: true }, glv);
  cases.RATE_LIMITED = gas.call('teacher.pull', { lop: 'TS2A', fresh: true }, glv);
  gas.fakes.busy.script = true;
  cases.LOCK_TIMEOUT = gas.call('batch', { ops: [{ cid: 'c0ntractlock0001', a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'C' }] } }] }, glv);
  gas.fakes.busy.script = false;
  const saved = gas.ctx.HGL.DAILY_POST_MAX;
  gas.ctx.HGL.DAILY_POST_MAX = 0;
  cases.QUOTA = gas.call('teacher.pull', { lop: 'TS2A' }, glv);
  gas.ctx.HGL.DAILY_POST_MAX = saved;
  const realPull = gas.ctx.teacherPull_;
  gas.ctx.teacherPull_ = () => { throw new Error('Lỗi bất ngờ trong mã (giả lập)'); };
  cases.SERVER = gas.call('teacher.pull', { lop: 'TS2A' }, glv);
  gas.ctx.teacherPull_ = realPull;
  gas.fakes.clock.advance(61 * 86400000);
  cases.AUTH_EXPIRED = gas.call('teacher.pull', { lop: 'TS2A' }, glv);
  const fresh = loadGas({ now: CONTRACT_NOW, seed: 'contract' });
  cases.SETUP_REQUIRED = fresh.get({ a: 'ping' });
  out['errors.json'] = {
    _note: 'Ví dụ phản hồi lỗi thật của máy chủ. NETWORK do client tự sinh (mất mạng / quá 25 giây).',
    retryable: gas.ctx.RETRYABLE.slice(),
    codes: ['BAD_REQUEST', 'VALIDATION', 'AUTH_REQUIRED', 'AUTH_EXPIRED', 'AUTH_REVOKED', 'FORBIDDEN', 'NOT_FOUND', 'VERSION_UNSUPPORTED',
      'SETUP_REQUIRED', 'RATE_LIMITED', 'LOCK_TIMEOUT', 'QUOTA', 'SERVER', 'NETWORK'],
    cases,
  };
  return out;
}
