// Gộp src/*.js thành MỘT file để dán vào trình soạn thảo Apps Script: dist/HocGiaoLy.gs
// Chạy: node backend/apps_script/tools/bundle.mjs
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { basename } from 'node:path';
import { sourceFiles } from '../test/load.mjs';

export function bundle() {
  const parts = sourceFiles().map((f) => `// ════════ ${basename(f)} ════════\n${readFileSync(f, 'utf8').trim()}\n`);
  return `// Học Giáo Lý — máy chủ Apps Script (bản gộp, sinh tự động từ src/ bởi tools/bundle.mjs — đừng sửa tay).\n// Dán TOÀN BỘ file này vào một tệp mã (vd. Code.gs) trong trình soạn thảo Apps Script.\n\n${parts.join('\n')}`;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const out = new URL('../dist/', import.meta.url);
  mkdirSync(out, { recursive: true });
  writeFileSync(new URL('HocGiaoLy.gs', out), bundle());
  console.log(`Đã ghi ${new URL('HocGiaoLy.gs', out).pathname}`);
}
