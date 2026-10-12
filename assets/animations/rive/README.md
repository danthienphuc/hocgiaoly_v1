# Hoạt cảnh Rive (.riv)

Thả file `.riv` vào thư mục này với đúng tên dưới đây, app sẽ tự dùng thay cho bản Lottie / bản vẽ bằng code.
File `.riv` tạo bằng trình chỉnh sửa Rive (rive.app, có gói miễn phí) hoặc lấy từ Rive Community
— nhớ kiểm tra giấy phép (thường là CC BY) và ghi công tác giả trong màn "Giới thiệu".

| Tên file          | Dùng ở đâu                                   | State machine gợi ý |
|-------------------|----------------------------------------------|---------------------|
| `angel.riv`       | Thiên Thần Nhỏ dẫn đường (🐑🕊️)              | `State Machine 1`   |
| `dove.riv`        | Chim bồ câu Chúa Thánh Thần                   | —                   |
| `candle.riv`      | Nến (Mùa Vọng, kinh tối, tháng các linh hồn)  | —                   |
| `sparkle.riv`     | Lấp lánh khi ăn mừng                         | —                   |
| `bloom.riv`       | Hoa nở (việc lành, hoa thiêng)               | —                   |

Thứ tự ưu tiên của widget `AnimatedAsset`: `rive/<tên>.riv` → `lottie/<tên>.json` → hoạt cảnh vẽ bằng code.
Lưu ý: cần cài gói `rive` (xem `lib/ui/anim/rive_slot.dart`).
