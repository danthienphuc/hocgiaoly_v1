// Sinh dist/DuLieuMau.gs — tệp mã THỨ HAI (tuỳ chọn) chỉ dán cho "giáo xứ mẫu" (người duyệt Google Play / tập huấn GLV):
//   lời dẫn + `var DU_LIEU_MAU_ = <dev/seed.json bỏ "_note" và "secrets">;` + demo/du_lieu_mau.js
// Chạy: node backend/apps_script/tools/build_demo.mjs   (kết quả tất định; test/demo.test.mjs so khớp từng byte)
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { readSeed } from '../dev/seed.mjs';

export const DEMO_SRC = new URL('../demo/du_lieu_mau.js', import.meta.url);
export const DEMO_OUT = new URL('../dist/DuLieuMau.gs', import.meta.url);

/** Dữ liệu mẫu đưa vào Apps Script: KHÔNG có bí mật "-dev-only" của máy chủ mô phỏng, không có ghi chú. */
export function demoData(seed = readSeed()) {
  const { _note, secrets, ...data } = seed;
  return data;
}

/** Literal JS dễ đọc, giống bố cục seed.json: mỗi khoá cấp 1 một dòng, mảng mỗi phần tử một dòng. */
function inline(v) {
  if (Array.isArray(v)) return `[${v.map(inline).join(', ')}]`;
  if (v && typeof v === 'object') {
    const kv = Object.entries(v).map(([k, x]) => `${JSON.stringify(k)}: ${inline(x)}`);
    return kv.length ? `{ ${kv.join(', ')} }` : '{}';
  }
  return JSON.stringify(v);
}

function literal(data) {
  const keys = Object.keys(data);
  const lines = keys.map((k, i) => {
    const v = data[k];
    const end = i < keys.length - 1 ? ',' : '';
    let body;
    if (Array.isArray(v)) body = v.length ? `[\n${v.map((x) => `    ${inline(x)}`).join(',\n')}\n  ]` : '[]';
    else if (v && typeof v === 'object') {
      body = `{\n${Object.entries(v).map(([kk, x]) => `    ${JSON.stringify(kk)}: ${inline(x)}`).join(',\n')}\n  }`;
    } else body = inline(v);
    return `  ${JSON.stringify(k)}: ${body}${end}`;
  });
  return `{\n${lines.join('\n')}\n}`;
}

const HEADER = `// Hoa Thiêng — DỮ LIỆU MẪU cho "giáo xứ mẫu" (sinh tự động bởi tools/build_demo.mjs từ dev/seed.json + demo/du_lieu_mau.js — đừng sửa tay).
//
// ⚠️ CHỈ dùng cho một giáo xứ MẪU (người duyệt Google Play, buổi tập huấn giáo lý viên). KHÔNG BAO GIỜ dán vào giáo xứ thật.
// Cách dùng — trên một Google Sheet MỚI (tốt nhất của một tài khoản Google riêng cho giáo xứ mẫu):
//   1. Dán dist/HocGiaoLy.gs vào tệp mã thứ nhất + appsscript.json (như README_TRIEN_KHAI.md, bước 3).
//   2. Bấm dấu + cạnh "Tệp" → Tập lệnh, đặt tên DuLieuMau, dán TOÀN BỘ file này vào tệp mã THỨ HAI đó → Lưu.
//   3. Chạy caiDatLanDau() trước, rồi chạy napDuLieuMau(). Nhật ký thực thi in tài khoản GLV + PIN mẫu và mã lớp.
//   4. Triển khai Web App (Thực thi: Tôi · Ai có quyền: Bất kỳ ai), rồi chạy taoTrigger().
// napDuLieuMau() tự TỪ CHỐI (không ghi gì) nếu chưa chạy caiDatLanDau hoặc Sheet đã có dữ liệu (lớp, học sinh, điểm danh, GLV…).
// Mọi tên, số điện thoại, mã trong dữ liệu mẫu đều là GIẢ. Ngày được dời vào năm học hiện tại lúc nạp.
`;

export function buildDemo() {
  const src = readFileSync(DEMO_SRC, 'utf8').trim();
  return `${HEADER}\nvar DU_LIEU_MAU_ = ${literal(demoData())};\n\n${src}\n`;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  mkdirSync(new URL('./', DEMO_OUT), { recursive: true });
  writeFileSync(DEMO_OUT, buildDemo());
  console.log(`Đã ghi ${DEMO_OUT.pathname}`);
}
