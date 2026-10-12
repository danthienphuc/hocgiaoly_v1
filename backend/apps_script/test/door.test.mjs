import { test } from 'node:test';
import assert from 'node:assert/strict';
import { PIN, seeded } from './helpers.mjs';

test('inMaQrCuaNhaTho: mã tháng này và tháng sau, đúng định dạng', () => {
  const gas = seeded();
  const out = gas.run('inMaQrCuaNhaTho');
  assert.equal(out.length, 2);
  assert.match(out[0], /^HGL1\|M\|202610\|[A-Za-z0-9_-]{6}$/);
  assert.match(out[1], /^HGL1\|M\|202611\|[A-Za-z0-9_-]{6}$/);
  assert.notEqual(out[0].split('|')[3], out[1].split('|')[3]);
});

test('admin.health: có buildMs và errors24h', () => {
  const gas = seeded();
  const t = gas.login('ADMIN1', PIN.ADMIN1);
  gas.run('capNhatSnapshot', true);
  const d = gas.call('admin.health', {}, t).d;
  assert.equal(typeof d.buildMs, 'number');
  assert.ok(d.buildMs >= 0);
  assert.equal(typeof d.errors24h, 'number');
});
