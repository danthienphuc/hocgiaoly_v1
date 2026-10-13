# Hoa Thiêng

App học giáo lý và gắn kết đức tin mỗi ngày cho thiếu nhi Công giáo Việt Nam.
Tên app lấy từ truyền thống dâng **hoa thiêng** (mỗi kinh, mỗi việc lành là một bông hoa dâng Chúa và Mẹ).

- **Chạy offline 100%**, không quảng cáo, không thu thập dữ liệu, **không phí duy trì**.
- Nội dung bài học, hỏi–đáp và kinh lấy **nguyên văn** từ thủ bản Hồng Ân Huấn Giáo 3 cấp.
- Phần giáo lý viên, quản trị xứ đoàn và "Lớp của con" (tuỳ chọn) đồng bộ qua **1 Google Sheet + Apps Script** của giáo xứ — vẫn 0 đồng.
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
- Giáo lý viên, quản trị, đồng bộ lớp: [idea/13-dong-bo-glv-quan-tri.md](idea/13-dong-bo-glv-quan-tri.md).

## Có gì trong app

| Tab | Nội dung chính |
|---|---|
| **Hôm nay** | Ngày phụng vụ, nút vào Phút Gặp Chúa, vườn nho, Lời Chúa hôm nay, việc lành, bài học tuần này, mùa phụng vụ, vị thánh hôm nay |
| **Học** | Bài học theo giáo án 5 bước, thẻ ôn tập Leitner, chữ biến mất dần, chơi nhanh 60 giây, câu Lời Chúa của tuần, Rung Chuông Vàng |
| **Cầu nguyện** | Phút Gặp Chúa sáng/tối, kinh nguyện, lần hạt Mân Côi, Đàng Thánh Giá, ý cầu nguyện, lọ biết ơn, nhật ký, Thánh Lễ |
| **Khám phá** | Truyện Kinh Thánh, khám phá nhà thờ, dòng thời gian, bánh xe bí tích, "Con sẽ làm gì?", sáng tạo, gia đình |
| **Vườn nho / Hành trình** | Vườn nho, giỏ hoa thiêng, album các thánh, huy hiệu, bản đồ hành hương, mùa phụng vụ |

Ngoài ra có:
- Khu phụ huynh có mã PIN; nhiều hồ sơ trên một máy; giới hạn thời gian dùng; chuẩn bị bí tích.
- Lời nhắc thánh thiện bằng thông báo cục bộ; chuông Truyền Tin (Android).
- Widget "Lời Chúa hôm nay" trên màn hình chính Android.

**Phần giáo xứ (bật khi xứ đoàn cài máy chủ):**

| Ai | Có gì |
|---|---|
| **Giáo lý viên** (mã GLV + PIN) | Điểm danh offline (chạm hoặc quét QR), sổ điểm, giáo án 5 bước & kho giáo án, đề kiểm tra, trình chiếu, sinh hoạt, chỗ ngồi, liên lạc phụ huynh, thống kê chuyên cần, ý nguyện lớp, tài liệu huấn luyện |
| **Quản trị xứ đoàn** | Cây khối–lớp–GLV, nhập học sinh (dán từ bảng tính), lịch năm học, giờ lễ, xét đủ điều kiện ("Đủ" / "Cần xem xét"), sổ bộ CSV/PDF, chứng nhận hàng loạt, bảng tin, phiếu liên kết, QR cửa nhà thờ |
| **Gia đình** | "Lớp của con" (liên kết bằng phiếu QR), bảng tin, lịch, ý nguyện lớp, giỏ hoa lớp ẩn danh, nhắc theo giáo xứ; **giao diện của trẻ không hiện điểm/vắng** |

Nhật ký, xét mình, ý nguyện riêng và tiến độ học của trẻ **không bao giờ rời khỏi máy**.

## Chạy & phát hành

Yêu cầu Flutter ≥ 3.44 (Dart ≥ 3.6).

```bash
flutter pub get
flutter test                 # unit + widget test ở cỡ điện thoại 390×844 và 360×740
flutter run                  # chạy trên máy Android đang cắm
```

```bash
# Android — phát APK trực tiếp, 0 đồng (ký bằng khoá trong android/key.properties)
flutter build apk --release --split-per-abi

# iPhone & máy tính — bản web/PWA chạy offline sau lần mở đầu (đưa lên GitHub Pages, 0 đồng)
flutter build web --release --no-web-resources-cdn --pwa-strategy=offline-first
```

**Google Play:** hướng dẫn đăng app từng bước kèm câu trả lời cho mọi biểu mẫu (an toàn dữ liệu, phân loại nội dung,
đối tượng trẻ em, tài khoản cho người duyệt) ở [store/README.md](store/README.md); ảnh và nội dung trang ứng dụng trong `store/`.
Build + tải lên Play một lệnh: `bash tool/deploy_play.sh [internal|alpha|production] [draft]` (fastlane, như eco-system). Mã ứng dụng `com.csavietnam.hocgiaoly` không đổi được sau khi đã phát hành.

**Khoá ký Android:** `android/key.properties` trỏ tới keystore nằm **ngoài** thư mục dự án; cả hai không có trong git.
Mất keystore thì không phát được bản cập nhật cho máy đã cài — hãy sao lưu keystore + `key.properties` ở nơi an toàn.
Chưa có `key.properties` thì bản release ký bằng khoá debug.

**Máy chủ giáo xứ (Google Sheet + Apps Script):**
- Hướng dẫn triển khai từng bước cho admin: [backend/apps_script/README_TRIEN_KHAI.md](backend/apps_script/README_TRIEN_KHAI.md).
- Mã để dán: `backend/apps_script/dist/HocGiaoLy.gs`. Sau khi sửa `src/`, chạy `node backend/apps_script/tools/bundle.mjs`.
- Test (không cần Google): `node --test backend/apps_script/test/`.
- Máy chủ mô phỏng: `node backend/apps_script/dev/server.mjs --fast`, rồi `flutter run --dart-define=HGL_DEV_API=http://10.0.2.2:8787` (máy ảo Android).

**Xem thử nhanh bản web:**
- Thêm `?demo=1` (🐑), `?demo=2` (🕊️) hoặc `?demo=3` (🔥) vào địa chỉ để có sẵn một hồ sơ mẫu với vài tuần tiến độ.
- `&tab=0..4` mở thẳng một tab.
- `&open=encounter` hoặc `&open=evening` mở Phút Gặp Chúa.

## Nội dung

| Việc | Lệnh |
|---|---|
| Trích lại bài học + kinh từ thủ bản (`.ref/giao-ly/*.docx`) | `python3 -I tool/extract_content.py` |
| Sinh lại 10 hoạt cảnh Lottie gốc | `python3 -I tool/make_lottie.py` |
| Sinh lại 5 hoạt cảnh Rive gốc | `python3 -I tool/make_rive.py` |
| Sinh lại biểu tượng app mọi nền tảng từ bộ ảnh trong `store/` (cần Pillow) | `python3 -I tool/make_icons.py` |
| Sinh trang chính sách quyền riêng tư `web/privacy.html` từ `assets/content/privacy_policy.json` | `python3 -I tool/make_privacy_html.py` |
| Chụp ảnh màn hình cho Google Play (sau khi build web) | `bash tool/make_store_screenshots.sh` |
| Sinh manifest cập nhật nội dung (OTA, #49) | `python3 -I tool/make_ota_manifest.py` |

- Nội dung soạn tay (`assets/content/saints|daily|seasons|explore|family.json`) là **bản nháp — cần giáo lý viên / cha xứ duyệt** trước khi phát hành công khai.
- Thủ bản Hồng Ân Huấn Giáo cần **xin phép Ban Giáo lý Giáo phận Xuân Lộc** trước khi phát hành ngoài phạm vi giáo xứ.
- Quy trình soạn & duyệt: [idea/10-quy-trinh-noi-dung.md](idea/10-quy-trinh-noi-dung.md).

**Hoạt cảnh:** 5 hoạt cảnh Rive (`assets/animations/rive/`, sinh bằng `tool/make_rive.py`) chạy trên Android; bản web dùng Lottie để giữ offline.
App tự chọn Rive → Lottie → hoạt cảnh vẽ bằng code. Có thể thay bằng file `.riv` vẽ tay, giữ đúng tên file và tên state machine.

## Cấu trúc mã nguồn

```
lib/core/       lõi: nội dung, hồ sơ & tiến độ, lịch phụng vụ, ôn tập Leitner, huy hiệu, TTS, lời nhắc,
                điểm cắm module (hooks), đồng bộ (sync/), cập nhật nội dung (ota/)
lib/ui/         theme, bộ giao diện chung, hoạt cảnh (vườn nho, nến, vòng thở, pháo giấy…)
lib/features/   mỗi nhóm tính năng một thư mục (home, encounter, learn, prayers, rewards, …,
                teacher, admin, parent_class)
backend/        Apps Script cho Google Sheet của giáo xứ + test Node + máy chủ mô phỏng
assets/content/ nội dung JSON · assets/animations/ Lottie + Rive · tool/ script nội dung
```

## Giấy phép

Mã nguồn: [MIT](LICENSE). **Không** áp dụng cho nội dung giáo lý (thủ bản, kinh, bản dịch Kinh Thánh) — các phần đó thuộc chủ sở hữu tương ứng.
