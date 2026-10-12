# Hoạt cảnh Rive (.riv)

Các file `.riv` ở đây được **sinh bằng code**: `python3 -I tool/make_rive.py` (Python thuần, không cần mạng).
Mỗi file: 1 artboard 200×200 nền trong suốt, hoạt cảnh đầu tiên là vòng lặp chính, và state machine
**`State Machine 1`** (entry → hoạt cảnh chính). Chỉ dùng kiểu đối tượng lõi của định dạng Rive 7,
khoá lấy từ mã nguồn chính thức (rive-runtime và rive-flutter 0.13.20).

| Tên file      | Dùng ở đâu                                   | Hoạt cảnh (60 fps)                          |
|---------------|----------------------------------------------|---------------------------------------------|
| `angel.riv`   | Thiên Thần Nhỏ dẫn đường (🐑🕊️)              | `idle` 2,4 s lặp: lơ lửng, vỗ cánh, vầng sáng |
| `dove.riv`    | Chim bồ câu Chúa Thánh Thần                   | `fly` 1,6 s lặp: vỗ cánh, ngậm cành ô-liu    |
| `candle.riv`  | Nến (Mùa Vọng, kinh tối, tháng các linh hồn)  | `flicker` 1,2 s lặp: lửa lung linh           |
| `sparkle.riv` | Lấp lánh khi ăn mừng                         | `twinkle` 2 s lặp                            |
| `bloom.riv`   | Hoa nở (việc lành, hoa thiêng)               | `sway` 3 s lặp + `bloom` 1,4 s (1 lần); SM: nở → đung đưa |

**Đã kiểm tra** bằng runtime chính thức `@rive-app/canvas` / `canvas-advanced` (wasm) trên Chrome headless và Node:
nạp không lỗi, đúng tên hoạt cảnh/state machine, state machine chạy và hình thay đổi theo thời gian, kết xuất
khung hình đã xem bằng mắt. `test/rive_assets_test.dart` kiểm tra file có trong bundle, chữ ký `RIVE`, major 7.

**Thay bằng bản vẽ tay:** người thiết kế có thể thay bằng file làm trong Rive editor (rive.app) hoặc Rive Community,
miễn **giữ đúng tên file và tên state machine `State Machine 1`** (nhớ kiểm tra giấy phép, ghi công trong màn
"Giới thiệu"). Lưu ý gói Flutter `rive` 0.13.x chỉ đọc định dạng 7; xuất từ editor mới cần kiểm tra lại.

**App dùng Rive ở đâu:** gói Flutter `rive` 0.13.20 (`lib/ui/anim/rive_slot.dart`) chạy trên **Android**.
Bản web/PWA và `flutter test` bỏ qua Rive (rive_common tải WASM từ CDN lúc chạy → mất offline; test thiếu thư viện native)
và dùng bản Lottie (`../lottie/<tên>.json`), rồi đến hoạt cảnh vẽ bằng code. Trong lúc file Rive đang nạp cũng hiện bản Lottie.
Thứ tự ưu tiên: `rive/<tên>.riv` → `lottie/<tên>.json` → vẽ bằng code.
