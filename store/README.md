# Đăng Hoa Thiêng lên Google Play

Hướng dẫn từng bước cho người đăng app (ban điều hành / người được giao), kèm **câu trả lời đề xuất cho mọi biểu mẫu**
trong Google Play Console. Những chỗ ghi **⚠️ cần quyết định** là việc của người đăng, không tự điền được.

> Câu trả lời dưới đây dựa trên mã nguồn ngày 13/10/2026. Nếu app thêm tính năng gửi dữ liệu đi, phải sửa lại mục
> "An toàn dữ liệu" và chính sách quyền riêng tư cho khớp.

## 0. Có gì trong thư mục này

| File | Dùng ở đâu trong Play Console |
|---|---|
| `android/play_store_512.png` | Biểu tượng ứng dụng 512×512 |
| `play-store/play_store_feature_graphic.png` | Hình ảnh nổi bật 1024×500 |
| `play-store/screenshots/phone-*.png` | Ảnh chụp màn hình điện thoại (8 ảnh 1080×1920) — sinh lại bằng `bash tool/make_store_screenshots.sh` |
| `play-store/listing.md` | Tên, mô tả ngắn, mô tả đầy đủ, ghi chú phát hành |
| `../web/privacy.html` | Chính sách quyền riêng tư (đưa lên web cùng bản PWA) — sinh từ `assets/content/privacy_policy.json` |
| `ios/`, `macos/`, `web/` | Bộ biểu tượng gốc cho các nền tảng khác (đã chép vào dự án bằng `tool/make_icons.py`) |

---

## 1. Chuẩn bị (làm một lần)

### 1.1 Tài khoản nhà phát triển Google Play

- Đăng ký tại play.google.com/console, phí **25 USD một lần** (không gia hạn). Cần xác minh danh tính và số điện thoại.
- **⚠️ cần quyết định — loại tài khoản:**

| | Tổ chức | Cá nhân |
|---|---|---|
| Điều kiện | Có tư cách pháp nhân và **số D-U-N-S** (miễn phí, xin vài ngày đến vài tuần) | Chỉ cần giấy tờ cá nhân |
| Tên nhà phát triển hiển thị | Tên tổ chức (vd. CSA Việt Nam) | Tên người đăng ký |
| Trước khi phát hành chính thức | Không bắt buộc thử nghiệm | **Bắt buộc thử nghiệm kín: ít nhất 12 người thử, liên tục 14 ngày** rồi mới xin mở bản chính thức |

  Tên nhà phát triển trong chính sách quyền riêng tư đang là "CSA Việt Nam" (`assets/content/privacy_policy.json`, khoá `developer`) — sửa nếu khác.

### 1.2 Email liên hệ và trang web

- **Email liên hệ** (bắt buộc, hiện công khai trên Google Play): nên dùng email riêng của dự án, không dùng email cá nhân.
  Điền vào khoá `contact` trong `assets/content/privacy_policy.json`, rồi chạy `python3 -I tool/make_privacy_html.py`.
- **Trang web**: đưa bản web (`build/web/`) lên GitHub Pages (0 đồng). Khi đó có sẵn:
  - Trang app: `https://<tên>.github.io/<kho>/`
  - Chính sách quyền riêng tư: `https://<tên>.github.io/<kho>/privacy.html`
  - Mục xoá dữ liệu: `https://<tên>.github.io/<kho>/privacy.html#xoa-du-lieu`

### 1.3 Giáo xứ mẫu cho người duyệt

Người duyệt của Google cần vào được khu giáo lý viên và quản trị. Dựng một **giáo xứ mẫu** theo
[backend/apps_script/README_TRIEN_KHAI.md §13](../backend/apps_script/README_TRIEN_KHAI.md) (tài khoản Google riêng,
dán thêm `dist/DuLieuMau.gs`, chạy `napDuLieuMau`). Ghi lại địa chỉ `/exec` để điền ở mục 4.2.

### 1.4 Bản quyền nội dung

**⚠️ cần làm trước khi đăng:** xin phép Ban Giáo lý Giáo phận Xuân Lộc (thủ bản Hồng Ân) và nhóm dịch Kinh Thánh.
Google có thể gỡ app nếu bị khiếu nại bản quyền.

---

## 2. Build bản phát hành

```bash
# 1. Tăng số phiên bản trong pubspec.yaml — mỗi lần tải lên phải tăng số sau dấu +
#    version: 2.0.0+2   →  versionName 2.0.0, versionCode 2
# 2. Build gói AAB (Google Play chỉ nhận AAB cho app mới)
flutter build appbundle --release
#    → build/app/outputs/bundle/release/app-release.aab
```

- Gói được ký bằng **khoá tải lên** (`android/key.properties` → `~/.android-keys/hocgiaoly/upload-keystore.jks`).
  Lần đầu tải lên, Play Console tự bật **Play App Signing**: Google giữ khoá ký ứng dụng, mình giữ khoá tải lên.
  Mất khoá tải lên thì xin Google đặt lại được (mất vài ngày), nhưng vẫn phải sao lưu keystore + `key.properties`.
- Đã kiểm tra (13/10/2026):

| Yêu cầu của Google Play | App |
|---|---|
| targetSdk ≥ 36 (bắt buộc với app mới từ 31/08/2026) | 36 ✓ |
| Thư viện native căn trang 16 KB (Android 15+) | tất cả ✓ (`zipalign -c -P 16` đạt) |
| minSdk | 24 (Android 7.0) |
| Quyền | Internet, Máy ảnh (quét QR), Micro (ghi âm trong máy), Thông báo, Khởi động cùng máy, Rung — không quyền nào cần khai báo riêng |

---

## 3. Tạo ứng dụng

Play Console → **Tạo ứng dụng**:

| Ô | Điền |
|---|---|
| Tên ứng dụng | `Hoa Thiêng` |
| Ngôn ngữ mặc định | Tiếng Việt – vi |
| Ứng dụng hay trò chơi | Ứng dụng |
| Miễn phí hay có phí | Miễn phí (không đổi lại được sau khi đã phát hành) |
| Cam kết | Đánh dấu cả hai: Chính sách chương trình dành cho nhà phát triển, Luật xuất khẩu của Hoa Kỳ |

Mã ứng dụng (`com.csavietnam.hocgiaoly`) lấy từ gói AAB tải lên lần đầu và **không đổi được** về sau.

---

## 4. Nội dung ứng dụng (Bảng điều khiển → "Thiết lập ứng dụng")

### 4.1 Chính sách quyền riêng tư

Dán địa chỉ `…/privacy.html` (mục 1.2). Trong app, chính sách nằm ở: ảnh đại diện → Khu phụ huynh → Về Hoa Thiêng → Chính sách quyền riêng tư.

### 4.2 Quyền truy cập ứng dụng

Chọn **"Toàn bộ hoặc một số chức năng bị hạn chế"**, thêm hướng dẫn (nên ghi cả tiếng Anh cho người duyệt):

```
Phần học giáo lý và cầu nguyện dùng ngay, không cần đăng nhập:
  mở app → "Bắt đầu" → chọn nhóm tuổi → nhập tên → "Vào app thôi!".
Khu giáo lý viên / quản trị (cần máy chủ giáo xứ — đã dựng sẵn giáo xứ mẫu):
  màn chào → kéo xuống → "Tôi là giáo lý viên" → ô "URL Web App" dán: <ĐỊA CHỈ /exec CỦA GIÁO XỨ MẪU>
  → "Kiểm tra kết nối" → mã giáo lý viên GLV01 → "Nhập mã PIN" 246810.
  Quản trị: mã ADMIN1, PIN 202601 (mục "Quản trị xứ đoàn").
Phụ huynh liên kết lớp: sau khi tạo hồ sơ con → chạm ảnh đại diện góc trên → "Khu phụ huynh" → chọn hồ sơ con
  → "Liên kết lớp giáo lý" → "Nhập mã bằng tay" → máy chủ: <ĐỊA CHỈ /exec>, mã lớp TS2A-K7M2QX,
  mã cá nhân TABP5FP9V37E → "Liên kết".

Learning and prayer need no login: open the app → "Bắt đầu" → pick an age group → enter a name → "Vào app thôi!".
Catechist / admin areas use an optional parish server (a sample parish is provided):
  welcome screen → scroll down → "Tôi là giáo lý viên" → paste into "URL Web App": <SAMPLE PARISH /exec URL>
  → "Kiểm tra kết nối" → catechist code GLV01 → "Nhập mã PIN" 246810. Admin: ADMIN1 / PIN 202601.
Parent class link: after creating a child profile → tap the avatar (top right) → "Khu phụ huynh" → the child
  → "Liên kết lớp giáo lý" → "Nhập mã bằng tay" → server <SAMPLE PARISH /exec URL>, class code TS2A-K7M2QX,
  personal code TABP5FP9V37E → "Liên kết".
```

### 4.3 Quảng cáo

**Không**, ứng dụng không chứa quảng cáo.

### 4.4 Phân loại nội dung (bảng câu hỏi IARC)

| Câu hỏi | Trả lời |
|---|---|
| Danh mục | Tham khảo, tin tức hoặc giáo dục |
| Bạo lực, máu me | Không (Đàng Thánh Giá chỉ có lời kinh, không có hình ảnh bạo lực) |
| Nội dung gây sợ hãi | Không |
| Tình dục, khoả thân | Không ⚠️ đọc lại các bài giáo lý Hôn Nhân trước khi trả lời |
| Ngôn ngữ thô tục, chất cấm, cờ bạc, hài tục | Không |
| Người dùng tương tác / chia sẻ nội dung với nhau | **Có, giới hạn**: chỉ giáo lý viên và ban điều hành (giáo xứ cấp tài khoản) đăng bảng tin và ý cầu nguyện cho lớp; không có trò chuyện; trẻ không đăng được gì |
| Chia sẻ vị trí | Không |
| Mua hàng kỹ thuật số | Không |
| Truy cập Internet không giới hạn (trình duyệt) | Không |

Kết quả dự kiến: mọi lứa tuổi (IARC 3+ / PEGI 3 / ESRB Everyone), có thể kèm nhãn "Người dùng tương tác".

### 4.5 Đối tượng mục tiêu và nội dung

| Ô | Điền |
|---|---|
| Nhóm tuổi mục tiêu | 6–8, 9–12, 13–15, 16–17 và 18 trở lên (phụ huynh, giáo lý viên) |
| Ứng dụng có thu hút trẻ em không | Có |

Vì có trẻ dưới 13 tuổi nên app chịu **Chính sách dành cho gia đình** của Google Play. App đã đáp ứng: không quảng cáo,
không SDK quảng cáo/phân tích, có chính sách quyền riêng tư, liên kết ra ngoài qua cổng phụ huynh, không thu thập
mã quảng cáo (AAID) hay mã thiết bị phần cứng. Có thể đăng ký thêm chương trình "Teacher Approved" (tuỳ chọn).

### 4.6 An toàn dữ liệu

**Câu hỏi chung**

| Câu hỏi | Trả lời |
|---|---|
| Ứng dụng có thu thập hoặc chia sẻ dữ liệu người dùng thuộc các loại bắt buộc không? | **Có** |
| Mọi dữ liệu có được mã hoá khi truyền không? | **Có** (HTTPS) |
| Người dùng có thể yêu cầu xoá dữ liệu không? | **Có** — địa chỉ `…/privacy.html#xoa-du-lieu` |
| Ứng dụng có cho phép tạo tài khoản không? | **Có** — ban điều hành tạo tài khoản giáo lý viên trong app. Địa chỉ xoá tài khoản: `…/privacy.html#xoa-du-lieu` |

**Các loại dữ liệu thu thập** (mọi dòng: **không chia sẻ**, **có mã hoá khi truyền**)

| Loại (tên trong Play Console) | Cụ thể | Bắt buộc? | Mục đích |
|---|---|---|---|
| Thông tin cá nhân → Tên | Họ tên học sinh, phụ huynh, giáo lý viên | Không bắt buộc (chỉ khi dùng phần giáo xứ) | Chức năng ứng dụng |
| Thông tin cá nhân → Số điện thoại | Số điện thoại phụ huynh, giáo lý viên | Không bắt buộc | Chức năng ứng dụng |
| Thông tin cá nhân → Thông tin khác | Tên thánh, năm sinh, lớp | Không bắt buộc | Chức năng ứng dụng |
| Hoạt động trong ứng dụng → Nội dung khác do người dùng tạo | Điểm danh, điểm, giáo án, sinh hoạt, ý cầu nguyện của lớp, bảng tin | Không bắt buộc | Chức năng ứng dụng |
| Hoạt động trong ứng dụng → Các hành động khác | Số hoa thiêng ẩn danh của lớp, điểm danh dự lễ bằng QR | Không bắt buộc | Chức năng ứng dụng |
| Thông tin và hiệu suất ứng dụng → Chẩn đoán | Google ML Kit (quét QR): đời máy, phiên bản Android và app, thời gian xử lý, mã lỗi | Bắt buộc | Phân tích |
| Mã thiết bị hoặc mã khác | Google ML Kit: mã cài đặt ngẫu nhiên | Bắt buộc | Phân tích |

**Không thu thập** (dữ liệu chỉ nằm trên máy, không gửi đi): vị trí, ảnh/video (khung hình máy ảnh xử lý ngay trên máy),
âm thanh (bản ghi âm lưu trong máy), danh bạ, tệp, lịch, tài chính, sức khoẻ, tin nhắn, lịch sử duyệt web, nhật ký sự cố.

**Vì sao ghi "không chia sẻ":**
- Dữ liệu lớp đi tới máy chủ **do chính giáo xứ dựng** và người dùng tự kết nối → Google xếp vào trường hợp
  "người dùng chủ động chuyển dữ liệu", không tính là chia sẻ với bên thứ ba.
- ML Kit là dịch vụ Google cung cấp cho app; theo Google, dữ liệu này không chuyển cho bên thứ ba.

⚠️ Người đăng app chịu trách nhiệm cuối cùng về các câu trả lời này. Nguồn: trang công bố dữ liệu của ML Kit
(developers.google.com/ml-kit/android-data-disclosure).

### 4.7 Các mục khác

| Mục | Trả lời |
|---|---|
| Ứng dụng tin tức | Không |
| Ứng dụng của cơ quan nhà nước | Không |
| Tính năng tài chính | Không có |
| Ứng dụng sức khoẻ | Không |

---

## 5. Trang ứng dụng chính (Phát triển → Trang thông tin ứng dụng chính)

| Ô | Lấy từ |
|---|---|
| Tên ứng dụng (≤ 30 ký tự) | `Hoa Thiêng` |
| Mô tả ngắn (≤ 80 ký tự) | `play-store/listing.md` |
| Mô tả đầy đủ (≤ 4000 ký tự) | `play-store/listing.md` |
| Biểu tượng | `android/play_store_512.png` |
| Hình ảnh nổi bật | `play-store/play_store_feature_graphic.png` |
| Ảnh chụp màn hình điện thoại (2–8 ảnh) | `play-store/screenshots/phone-01…08.png` |
| Ảnh máy tính bảng | Không bắt buộc — bỏ trống |

**Cài đặt cửa hàng:** danh mục **Giáo dục**; thẻ: Giáo dục, Tôn giáo/Kinh Thánh (chọn trong danh sách gợi ý);
email liên hệ (mục 1.2); trang web: địa chỉ bản PWA.

---

## 6. Phát hành

1. **Kiểm thử nội bộ** (Thử nghiệm → Kiểm thử nội bộ): tải `app-release.aab`, thêm email người thử, phát hành —
   có ngay trong vài phút, không cần duyệt. Dùng để kiểm tra bản trên Play trước.
2. **Kiểm thử kín** (bắt buộc với tài khoản cá nhân): ≥ 12 người thử, liên tục 14 ngày. Gợi ý mời giáo lý viên và
   phụ huynh của một lớp thử nghiệm (idea/12 — thử nghiệm 3 lớp, 4 tuần).
3. **Phát hành chính thức**: chọn quốc gia (ít nhất Việt Nam; có thể thêm các nước có cộng đồng Công giáo Việt Nam),
   tải gói, dán ghi chú phát hành (`play-store/listing.md`), gửi duyệt. Lần đầu Google duyệt thường mất vài ngày,
   app cho trẻ em có thể lâu hơn.

**Mỗi bản cập nhật sau:** tăng `version` trong `pubspec.yaml` → `flutter build appbundle --release` → tải lên → ghi chú
phát hành. Hằng năm Google nâng yêu cầu targetSdk (thường hạn 31/8) — cập nhật Flutter và build lại trước hạn.

---

## 7. iPhone

App hiện phục vụ iPhone bằng **bản web (PWA)** — 0 đồng: mở địa chỉ PWA bằng Safari → Chia sẻ → "Thêm vào MH chính".
Đưa lên App Store cần **Apple Developer Program 99 USD/năm**, một máy Mac có Xcode, và đáp ứng quy định danh mục
Trẻ em (đã có: cổng phụ huynh, không quảng cáo, không SDK phân tích). Bộ biểu tượng iOS đã sẵn trong
`ios/Runner/Assets.xcassets/AppIcon.appiconset/`; tên hiển thị "Hoa Thiêng" đã đặt trong `ios/Runner/Info.plist`.

---

## 8. Việc còn lại trước khi đăng

| Việc | Ai làm |
|---|---|
| Mở tài khoản Google Play (tổ chức hay cá nhân) | ⚠️ người đăng |
| Email liên hệ → `privacy_policy.json` (`contact`) → `python3 -I tool/make_privacy_html.py` | ⚠️ người đăng |
| Đưa bản web lên GitHub Pages để có địa chỉ chính sách quyền riêng tư | người đăng |
| Dựng giáo xứ mẫu, điền địa chỉ `/exec` vào mục 4.2 | người đăng |
| Xin phép bản quyền thủ bản và bản dịch Kinh Thánh | ⚠️ ban điều hành |
| Duyệt chính sách quyền riêng tư, lời đồng ý trên phiếu liên kết, nội dung bản nháp | ⚠️ cha xứ / ban điều hành / người am hiểu pháp lý |
| Tải gói đầu tiên lên Play (`bash tool/deploy_play.sh alpha draft`) | người đăng (mục 9) |

---

## 9. Tự động build và tải lên (fastlane)

Giống các app eco-system: một lệnh chạy test → tăng số phiên bản → build AAB → tải lên Google Play.
Chỉ tải **gói AAB**; trang ứng dụng, ảnh, ghi chú phát hành vẫn sửa trên Play Console (mục 5).

```bash
bash tool/deploy_play.sh                     # Kiểm thử kín (alpha), phát hành ngay cho người thử
bash tool/deploy_play.sh internal            # Kiểm thử nội bộ
bash tool/deploy_play.sh alpha draft         # chỉ tạo bản nháp, kiểm tra rồi bấm phát hành trên Console
bash tool/deploy_play.sh production draft    # bản chính thức dạng nháp (nên luôn dùng draft cho production)
bash tool/deploy_play.sh internal --skip-tests
```

| Bước | Script làm gì |
|---|---|
| Số phiên bản | Hỏi Play versionCode lớn nhất từng tải lên (`tool/play_max_version_code.py`, chỉ đọc) rồi +1, ghi vào `pubspec.yaml` |
| Kiểm tra | `dart analyze`, `flutter test`, test máy chủ giáo xứ — lỗi là dừng, không tải gì lên |
| Build | `flutter build appbundle --release` (ký bằng `android/key.properties`; thiếu file là dừng) |
| Tải lên | `fastlane deploy` (`android/fastlane/Fastfile`) |

**Cài đặt một lần** (đã có sẵn trên máy này):
- Service account JSON dùng chung tài khoản nhà phát triển CSA Việt Nam: `~/.secrets/eco-play-service-account.json`
  (hoặc `PLAY_JSON_KEY=…`). Cách tạo: `eco-system/PLAY_DEPLOY.md` §1. Trong Play Console → Người dùng và quyền,
  service account phải có quyền với app Hoa Thiêng: "Phát hành lên kênh kiểm thử", "Xem thông tin ứng dụng"
  (và "Phát hành bản chính thức" nếu muốn tự đẩy production).
  Kiểm tra: `python3 tool/play_max_version_code.py` in ra một số (ngày 13/10/2026 in `0` — đã có quyền, chưa có gói nào).
- `fastlane` và thư viện Python `google-api-python-client`, `google-auth`.

**Lần tải lên đầu tiên:**
- App chưa từng phát hành thì Google Play thường **chỉ cho tạo bản nháp** → dùng `bash tool/deploy_play.sh alpha draft`
  (hoặc `internal draft`), rồi hoàn tất các mục ở phần 4–5 và bấm phát hành trên Play Console.
- Nếu Play từ chối tải bằng API cho gói đầu tiên, script in đường dẫn AAB để tải tay **một lần** qua Play Console;
  từ lần sau chạy lại lệnh như bình thường.
- Lần tải đầu, Play tự bật Play App Signing; khoá trong `android/key.properties` trở thành khoá tải lên của app.

Sau mỗi lần tải lên thành công, commit `pubspec.yaml` để lưu số phiên bản.
