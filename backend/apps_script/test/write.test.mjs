import { test } from 'node:test';
import assert from 'node:assert/strict';
import { PIN, batch, cid, seeded } from './helpers.mjs';

function attRows(gas, filter = {}) {
  return gas.rows('DiemDanh').filter((r) => Object.entries(filter).every(([k, v]) => r[k] === v));
}

test('chỉ-thêm: sửa điểm danh = thêm dòng mới, dòng cũ giữ nguyên', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const before = gas.rows('DiemDanh');
  const r = batch(gas, t, [{ a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0009', tt: 'P' }] } }]);
  assert.equal(r.d.results[0].ok, true);
  const after = gas.rows('DiemDanh');
  assert.equal(after.length, before.length + 1);
  assert.deepEqual(after.slice(0, before.length), before);
  const last = after.at(-1);
  assert.equal(last.tt, 'P');
  assert.equal(last.ma_glv, 'GLV01');
  assert.equal(last.ngay, '2026-10-11', 'ngày phải giữ là văn bản');
  assert.equal(r.d.results[0].seq, last.seq);
  assert.equal(r.sv, last.seq);
});

test('chống trùng cid: gửi lại → dup:true, không thêm dòng; trùng trong cùng lô cũng vậy', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const op = { cid: cid(), a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'T' }] } };
  const r1 = gas.call('batch', { ops: [op, op] }, t);
  assert.equal(r1.d.results[0].ok, true);
  assert.equal(r1.d.results[1].dup, true);
  const n = gas.rows('DiemDanh').length;
  const r2 = gas.call('batch', { ops: [op] }, t);
  assert.deepEqual(r2.d.results[0], { cid: op.cid, ok: true, dup: true, seq: r1.d.results[0].seq });
  assert.equal(gas.rows('DiemDanh').length, n);
});

test('mới nhất thắng theo ts_may (gửi muộn nhưng sửa trước thì thua)', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const now = gas.fakes.clock.now();
  batch(gas, t, [{ a: 'att.put', ts: now - 1000, p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0002', tt: 'V' }] } }]);
  // Máy khác sửa TRƯỚC (ts_may cũ hơn) nhưng gửi SAU.
  batch(gas, t, [{ a: 'att.put', ts: now - 5000, p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0002', tt: 'P' }] } }]);
  const pull = gas.call('teacher.pull', { lop: 'TS2A' }, t);
  const rec = pull.d.att.find((a) => a[0] === '2026-10-11' && a[1] === 'hoc' && a[2] === 'HS0002');
  assert.equal(rec[3], 'V');
});

test('giờ máy lệch > 48 giờ → dùng giờ server', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const now = gas.fakes.clock.now();
  batch(gas, t, [{ a: 'att.put', ts: now + 30 * 86400000, p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0003', tt: 'V' }] } }]);
  gas.fakes.clock.advance(1000);
  batch(gas, t, [{ a: 'att.put', ts: gas.fakes.clock.now(), p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0003', tt: 'C' }] } }]);
  const pull = gas.call('teacher.pull', { lop: 'TS2A' }, t);
  assert.equal(pull.d.att.find((a) => a[0] === '2026-10-11' && a[2] === 'HS0003')[3], 'C');
});

test('tt rỗng = xoá điểm danh của em đó', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  batch(gas, t, [{ a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'le', items: [{ hs: 'HS0001', tt: '' }] } }]);
  const pull = gas.call('teacher.pull', { lop: 'TS2A' }, t);
  assert.equal(pull.d.att.find((a) => a[0] === '2026-10-11' && a[1] === 'le' && a[2] === 'HS0001'), undefined);
});

test('kiểm từng op: em ngoài lớp, ngày ngoài năm học / tương lai, điểm > 10, hạnh kiểm sai — lỗi riêng, op đúng vẫn ghi', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const r = batch(gas, t, [
    { a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0011', tt: 'C' }] } },
    { a: 'att.put', p: { lop: 'TS2A', ngay: '2026-08-01', buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'C' }] } },
    { a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-20', buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'C' }] } },
    { a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'X' }] } },
    { a: 'score.put', p: { lop: 'TS2A', items: [{ hs: 'HS0001', loai: 'mieng', dot: 'd1', diem: '10.5' }] } },
    { a: 'score.put', p: { lop: 'TS2A', items: [{ hs: 'HS0001', loai: 'hanh_kiem', dot: 'HK1', diem: 'A' }] } },
    { a: 'score.put', p: { lop: 'TS2A', items: [{ hs: 'HS0001', loai: 'mieng', dot: 'd2', diem: '7,5' }] } },
  ]);
  const codes = r.d.results.map((x) => (x.ok ? 'ok' : x.err.code));
  assert.deepEqual(codes, ['VALIDATION', 'VALIDATION', 'VALIDATION', 'VALIDATION', 'VALIDATION', 'VALIDATION', 'ok']);
  assert.equal(gas.rows('Diem').at(-1).diem, '7.5');
});

test('lô > 100 op → BAD_REQUEST; items > giới hạn → VALIDATION', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const ops = Array.from({ length: 101 }, () => ({ cid: cid(), a: 'att.put', p: {} }));
  assert.equal(gas.call('batch', { ops }, t).err.code, 'BAD_REQUEST');
  const many = Array.from({ length: 121 }, () => ({ hs: 'HS0001', tt: 'C' }));
  assert.equal(batch(gas, t, [{ a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', items: many } }]).d.results[0].err.code, 'VALIDATION');
});

test('khoá bận → LOCK_TIMEOUT cả lô (client gửi lại), không ghi gì', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const n = gas.rows('DiemDanh').length;
  gas.fakes.busy.script = true;
  const r = batch(gas, t, [{ a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'C' }] } }]);
  gas.fakes.busy.script = false;
  assert.equal(r.err.code, 'LOCK_TIMEOUT');
  assert.ok(r.err.retry > 0);
  assert.equal(gas.rows('DiemDanh').length, n);
  assert.equal(gas.fakes.locks.script.held, false, 'khoá phải được nhả');
});

test('khoá luôn được nhả kể cả khi lỗi giữa chừng', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const orig = gas.ctx.appendRows_;
  gas.ctx.appendRows_ = () => { throw new Error('Sheets lỗi'); };
  const r = batch(gas, t, [{ a: 'att.put', p: { lop: 'TS2A', ngay: '2026-10-11', buoi: 'hoc', items: [{ hs: 'HS0001', tt: 'C' }] } }]);
  gas.ctx.appendRows_ = orig;
  assert.equal(r.err.code, 'SERVER');
  assert.equal(gas.fakes.locks.script.held, false);
});

test('ý nguyện lớp: thêm, sửa, xoá mềm; GLV lớp khác không sửa được', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  batch(gas, t, [{ a: 'intention.put', p: { lop: 'TS2A', id: 'yn-x1', noiDung: 'Cầu cho thầy cô', hetHan: '2026-12-31' } }]);
  batch(gas, t, [{ a: 'intention.put', p: { lop: 'TS2A', id: 'yn-x1', noiDung: 'Cầu cho thầy cô và cha xứ' } }]);
  let rows = gas.rows('YNguyen').filter((r) => r.id === 'yn-x1');
  assert.equal(rows.length, 1);
  assert.equal(rows[0].noi_dung, 'Cầu cho thầy cô và cha xứ');
  const g2 = gas.login('GLV02', PIN.GLV02);
  const r = batch(gas, g2, [{ a: 'intention.del', p: { lop: 'TS2B', id: 'yn-x1' } }]);
  assert.equal(r.d.results[0].err.code, 'FORBIDDEN');
  batch(gas, t, [{ a: 'intention.del', p: { lop: 'TS2A', id: 'yn-x1' } }]);
  rows = gas.rows('YNguyen').filter((r) => r.id === 'yn-x1');
  assert.equal(rows[0].trang_thai, 'xoa');
  assert.equal(batch(gas, t, [{ a: 'intention.del', p: { lop: 'TS2A', id: 'khong-co' } }]).d.results[0].err.code, 'NOT_FOUND');
});

test('giáo án / sinh hoạt: GLV tạo (chờ duyệt), chỉ tác giả hoặc admin được sửa', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  const r = batch(gas, t, [
    { a: 'plan.put', p: { id: 'ga-t1', levelId: 'cap2', bai: 'cap2_b06', tieuDe: 'Giáo án của tôi', buoc: { buoc: ['a', 'b'] }, chiaSe: true } },
    { a: 'activity.put', p: { id: 'sh-t1', loai: 'tro_choi', ten: 'Trò chơi mới' } },
    { a: 'plan.put', p: { id: 'ga001', tieuDe: 'Sửa giáo án người khác' } },
  ]);
  assert.deepEqual(r.d.results.map((x) => x.ok || x.err.code), [true, true, 'FORBIDDEN']);
  const plan = gas.rows('GiaoAn').find((x) => x.id === 'ga-t1');
  assert.equal(plan.duyet, false);
  assert.deepEqual(JSON.parse(plan.buoc_json), { buoc: ['a', 'b'] });
  const shared = gas.call('teacher.shared', {}, t).d;
  assert.deepEqual(shared.giaoAn.map((g) => g.id).sort(), ['ga-t1', 'ga001']);
  assert.equal(shared.giaoAn.find((g) => g.id === 'ga-t1').cua_toi, true);
  const g2 = gas.login('GLV02', PIN.GLV02);
  assert.deepEqual(gas.call('teacher.shared', {}, g2).d.giaoAn.map((g) => g.id), ['ga001'], 'giáo án chưa duyệt không hiện cho người khác');
  assert.equal(gas.call('teacher.shared', { v: shared.ver }, t).nm, true);
});

test('chống chèn công thức: nội dung bắt đầu bằng "=" được lưu là văn bản', () => {
  const gas = seeded();
  const t = gas.login('GLV01', PIN.GLV01);
  batch(gas, t, [{ a: 'intention.put', p: { lop: 'TS2A', id: 'yn-f', noiDung: '=IMPORTXML("http://x","//a")' } }]);
  const row = gas.rows('YNguyen').find((r) => r.id === 'yn-f');
  assert.equal(row.noi_dung, '=IMPORTXML("http://x","//a")');
});

test('giỏ hoa ẩn danh: cộng dồn, chống trùng cid, kiểm mã lớp & tuần & loại hoa', () => {
  const gas = seeded();
  const c1 = cid();
  const ok = gas.call('basket.add', { c: 'TS2B-R4T8WD', tuan: '2026-W42', counts: { prayer: 3, mass: 1 }, cid: c1, g: 'famX01' });
  assert.equal(ok.ok, true);
  assert.equal(gas.call('basket.add', { c: 'TS2B-R4T8WD', tuan: '2026-W42', counts: { prayer: 3 }, cid: c1 }).d.dup, true);
  assert.equal(gas.rows('GioHoa').filter((r) => r.cid === c1).length, 2);
  assert.equal(gas.call('basket.add', { c: 'TS2B-AAAAAA', tuan: '2026-W42', counts: { prayer: 1 }, cid: cid() }).err.code, 'NOT_FOUND');
  assert.equal(gas.call('basket.add', { c: 'TS2B-R4T8WD', tuan: '2026-W30', counts: { prayer: 1 }, cid: cid() }).err.code, 'VALIDATION');
  assert.equal(gas.call('basket.add', { c: 'TS2B-R4T8WD', tuan: '2026-W42', counts: { journal: 1 }, cid: cid() }).err.code, 'VALIDATION');
  assert.equal(gas.call('basket.add', { c: 'TS2B-R4T8WD', tuan: '2026-W42', counts: { prayer: 500 }, cid: cid() }).err.code, 'VALIDATION');
  assert.equal(gas.call('basket.add', { c: 'TS2B-R4T8WD', tuan: '2026-W42', counts: {}, cid: cid() }).err.code, 'VALIDATION');
});

test('điểm danh lễ bằng QR cửa nhà thờ: cần mã cửa đúng tháng + bằng chứng biết mã cá nhân', () => {
  const gas = seeded();
  const ctx = gas.ctx;
  const secret = gas.fakes.props.getProperty('SECRET');
  const door = ctx.doorCode_('202610', secret);
  const norm = ctx.normCode_('TABP5FP9V37E');
  const id = ctx.id16_(norm, 'TS2A');
  const proof = ctx.checkinProof_(norm, 'TS2A', '2026-10-13', door);
  const base = { c: 'TS2A-K7M2QX', id16: id, ngay: '2026-10-13', door: `HGL1|M|202610|${door}` };
  assert.equal(gas.call('mass.checkin', { ...base, proof: '0'.repeat(32), cid: cid() }).err.code, 'NOT_FOUND');
  assert.equal(gas.call('mass.checkin', { ...base, door: 'HGL1|M|202610|xxxxxx', proof, cid: cid() }).err.code, 'VALIDATION');
  const ok = gas.call('mass.checkin', { ...base, proof, cid: cid() });
  assert.equal(ok.ok, true);
  assert.equal(gas.call('mass.checkin', { ...base, proof, cid: cid() }).d.dup, true);
  const row = gas.rows('DiemDanh').at(-1);
  assert.deepEqual([row.ma_hs, row.buoi, row.tt, row.cach], ['HS0001', 'le', 'C', 'cua']);
});
