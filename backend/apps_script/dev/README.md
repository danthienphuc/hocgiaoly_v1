# Máy chủ mô phỏng (chạy thử không cần Google)

`dev/server.mjs` chạy **đúng mã Apps Script** trong `../src/` bằng Node (bộ giả lập `../test/fakes.mjs`), nạp dữ liệu mẫu
`seed.json` (1 giáo xứ, 2 khối, 3 lớp, 3 GLV, 25 em, lịch, giờ lễ, bảng tin, giỏ hoa) và **giả lập 302** cho POST như
script.google.com (app Android phải tự GET theo `Location`). Ngày trong dữ liệu mẫu tự dời theo tuần hiện tại.

```bash
node backend/apps_script/dev/server.mjs                     # cổng 8787, nghe 0.0.0.0
node backend/apps_script/dev/server.mjs --port 0 --quiet    # cổng ngẫu nhiên (in "HGL_DEV_LISTENING <url>")
node backend/apps_script/dev/server.mjs --state /tmp/hgl.json --fast
```

| Tuỳ chọn | Ý nghĩa |
|---|---|
| `--port N` | cổng (0 = ngẫu nhiên) |
| `--host H` | địa chỉ nghe (mặc định 0.0.0.0 để điện thoại cùng Wi-Fi vào được) |
| `--state file.json` | lưu/nạp trạng thái (khởi động lại vẫn giữ dữ liệu; token cũ vẫn dùng được) |
| `--seed file.json` | dữ liệu mẫu khác |
| `--fast` | bỏ giới hạn "GLV tải lớp ≤ 1 lần / 5 phút" để thử nhanh |
| `--quiet` | chỉ in dòng `HGL_DEV_LISTENING` |

Đường dẫn riêng của máy chủ mô phỏng: `/?a=dev.build` (dựng snapshot ngay), `/?a=dev.state` (đếm dòng các tab).
Có thay đổi thì tự dựng lại snapshot sau mỗi 60 giây (thay cho trigger 15 phút).

## Tài khoản & mã mẫu (CHỈ dùng thử)

| Mã GLV | PIN | Vai trò / lớp |
|---|---|---|
| `ADMIN1` | `202601` | admin — mọi lớp |
| `GLV01` | `246810` | lớp TS2A |
| `GLV02` | `135790` | lớp TS2B, XL1A |

Mã lớp phụ huynh: `XL1A-H3K9PZ`, `TS2A-K7M2QX`, `TS2B-R4T8WD`.
Mã cá nhân ví dụ: `TABP5FP9V37E` (Maria Nguyễn Thị An, TS2A), `EQA9BP5GD8H1` (Phêrô Trần Minh Bảo, TS2A),
`7ZXG8JEE4CB8` (Maria Lý Thanh Tâm, TS2B) — xem đủ trong `seed.json`.

## Chạy app thật với máy chủ mô phỏng

```bash
node backend/apps_script/dev/server.mjs --fast
flutter run --dart-define=HGL_DEV_API=http://10.0.2.2:8787      # Android emulator
flutter run --dart-define=HGL_DEV_API=http://192.168.x.y:8787   # điện thoại thật cùng Wi-Fi
flutter run -d chrome --dart-define=HGL_DEV_API=http://127.0.0.1:8787
```

Có `HGL_DEV_API` thì máy tự kết nối máy chủ mô phỏng (không cần dán URL). Android chặn `http://` mặc định:
bản **debug** cần `android:usesCleartextTraffic="true"` trong `android/app/src/debug/AndroidManifest.xml`
(thẻ `<application>`), hoặc dùng `adb reverse tcp:8787 tcp:8787` rồi trỏ `http://127.0.0.1:8787`.

## Kiểm thử

```bash
node --test backend/apps_script/test/          # mã GAS thật trong vm + giả lập dịch vụ Google
node backend/apps_script/tools/gen_vectors.mjs  # vector niêm phong (contract/seal_vectors.json)
node backend/apps_script/tools/gen_contract.mjs # fixture hợp đồng (contract/*.json) — chạy lại khi cố ý đổi định dạng phản hồi
node backend/apps_script/tools/bundle.mjs       # gộp src/ → dist/HocGiaoLy.gs (để dán vào trình soạn thảo)
flutter test test/sync test/e2e                 # Dart: lõi đồng bộ + e2e với máy chủ này (tự bỏ qua nếu không có node)
```
