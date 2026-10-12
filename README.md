# Học Giáo Lý

App học giáo lý và gắn kết đức tin mỗi ngày cho thiếu nhi Công giáo Việt Nam.

- **Chạy offline 100%**, không quảng cáo, không thu thập dữ liệu, **không phí duy trì**.
- Nội dung bài học, hỏi–đáp và kinh lấy **nguyên văn** từ thủ bản Hồng Ân Huấn Giáo 3 cấp.
- Ba trải nghiệm theo lứa tuổi:

| Hồ sơ | Tuổi | Cấp | Hướng tới |
|---|---|---|---|
| 🐑 Chiên Con | 6–8 | Cấp I · Đến Bàn Tiệc Thánh | Xưng tội & Rước Lễ Lần Đầu |
| 🕊️ Chứng Nhân Nhỏ | 9–11 | Cấp II · Lớn Lên Trong Chúa Thánh Thần | Thêm Sức |
| 🔥 Môn Đệ | 12–18 | Cấp III · Sống Đạo (+ Tuyên hứa) | Tuyên hứa Vào Đời |

Tài liệu thiết kế:
- [idea.md](idea.md): phần 1 — kiến trúc 0 đồng, phần cho GLV, quản trị.
- [idea/](idea/README.md): phần 2 — trải nghiệm hằng ngày của trẻ, tính năng #57–#110.
- Kỹ thuật & data model: [idea/11-ky-thuat-data-model.md](idea/11-ky-thuat-data-model.md).

## Có gì trong app

| Tab | Nội dung chính |
|---|---|
| **Hôm nay** | Ngày phụng vụ, nút vào Phút Gặp Chúa, vườn nho, Lời Chúa hôm nay, việc lành, bài học tuần này, mùa phụng vụ, vị thánh hôm nay |
| **Học** | Bài học theo giáo án 5 bước, thẻ ôn tập Leitner, chữ biến mất dần, chơi nhanh 60 giây, câu Lời Chúa của tuần, Rung Chuông Vàng |
| **Cầu nguyện** | Phút Gặp Chúa sáng/tối, kinh nguyện, lần hạt Mân Côi, Đàng Thánh Giá, ý cầu nguyện, lọ biết ơn, nhật ký, Thánh Lễ |
| **Khám phá** | Truyện Kinh Thánh, khám phá nhà thờ, dòng thời gian, bánh xe bí tích, "Con sẽ làm gì?", sáng tạo, gia đình |
| **Vườn nho / Hành trình** | Vườn nho, giỏ hoa thiêng, album các thánh, huy hiệu, bản đồ hành hương, mùa phụng vụ |

Ngoài ra có:
- Khu phụ huynh có mã PIN; nhiều hồ sơ trên một máy.
- Lời nhắc thánh thiện bằng thông báo cục bộ.
- Widget "Lời Chúa hôm nay" trên màn hình chính Android.

## Chạy & phát hành

Yêu cầu Flutter ≥ 3.44 (Dart ≥ 3.6).

```bash
flutter pub get
flutter test                 # unit + widget test ở cỡ điện thoại 390×844 và 360×740
flutter run                  # chạy trên máy Android đang cắm
```

```bash
# Android — phát APK trực tiếp, 0 đồng
flutter build apk --release

# iPhone & máy tính — bản web/PWA chạy offline sau lần mở đầu (đưa lên GitHub Pages, 0 đồng)
flutter build web --release --no-web-resources-cdn --pwa-strategy=offline-first
```

**Xem thử nhanh bản web:**
- Thêm `?demo=1` (🐑), `?demo=2` (🕊️) hoặc `?demo=3` (🔥) vào địa chỉ để có sẵn một hồ sơ mẫu với vài tuần tiến độ.
- `&tab=0..4` mở thẳng một tab.
- `&open=encounter` hoặc `&open=evening` mở Phút Gặp Chúa.

## Nội dung

| Việc | Lệnh |
|---|---|
| Trích lại bài học + kinh từ thủ bản (`.ref/giao-ly/*.docx`) | `python3 -I tool/extract_content.py` |
| Sinh lại 10 hoạt cảnh Lottie gốc | `python3 -I tool/make_lottie.py` |

- Nội dung soạn tay (`assets/content/saints|daily|seasons|explore|family.json`) là **bản nháp — cần giáo lý viên / cha xứ duyệt** trước khi phát hành công khai.
- Thủ bản Hồng Ân Huấn Giáo cần **xin phép Ban Giáo lý Giáo phận Xuân Lộc** trước khi phát hành ngoài phạm vi giáo xứ.
- Quy trình soạn & duyệt: [idea/10-quy-trinh-noi-dung.md](idea/10-quy-trinh-noi-dung.md).

**Hoạt cảnh Rive:** thả file `.riv` vào `assets/animations/rive/` (xem README trong thư mục đó). App tự chọn Rive → Lottie → hoạt cảnh vẽ bằng code.

## Cấu trúc mã nguồn

```
lib/core/       lõi: nội dung, hồ sơ & tiến độ, lịch phụng vụ, ôn tập Leitner, huy hiệu, TTS, lời nhắc
lib/ui/         theme, bộ giao diện chung, hoạt cảnh (vườn nho, nến, vòng thở, pháo giấy…)
lib/features/   mỗi nhóm tính năng một thư mục (home, encounter, learn, prayers, rewards, seasons, explore, family, parent…)
assets/content/ nội dung JSON · assets/animations/ Lottie + Rive · tool/ script nội dung
```
