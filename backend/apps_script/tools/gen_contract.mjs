// Ghi lại các fixture hợp đồng: node backend/apps_script/tools/gen_contract.mjs
// (chạy sau mỗi lần đổi định dạng phản hồi; test/contract.test.mjs báo lỗi nếu quên.)
import { writeFileSync } from 'node:fs';
import { buildContract } from './contract_lib.mjs';
import { buildVectors } from './gen_vectors.mjs';

const dir = new URL('../contract/', import.meta.url);
const files = { ...buildContract(), 'seal_vectors.json': buildVectors() };
for (const [name, data] of Object.entries(files)) {
  writeFileSync(new URL(name, dir), `${JSON.stringify(data, null, 2)}\n`);
  console.log(`Đã ghi contract/${name}`);
}
