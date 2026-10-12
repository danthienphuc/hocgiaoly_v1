# 11 — Kỹ thuật & data model (đã hiện thực)

> Tài liệu này mô tả **code thật trong repo** (Flutter 3.44 / Dart 3.12), không chỉ là đề xuất.
> Quay về [README.md](README.md) · Phần 1: [../idea.md](../idea.md) §1.D (data model gốc), §4 (kiến trúc 0 đồng).

---

## 1. Nguyên tắc kỹ thuật (giữ đúng P1–P4 của idea.md)

| Nguyên tắc | Cách code tuân thủ |
|---|---|
| **P1 Offline-first** | Toàn bộ nội dung nằm trong `assets/content/*.json`, nạp một lần lúc mở app (`Content.i.load()`). Lịch phụng vụ, thuật toán ôn tập, lời nhắc đều **tính trên máy**. |
| **P2 Không server** | Chưa có backend nào. Phần 🟡 (giỏ hoa của lớp, đồng bộ Sheet) để dành cho GĐ3. |
| **P3 Không tự lưu media** | Không có ảnh/âm thanh tải về. Hình minh hoạ = emoji + vẽ bằng code; hoạt cảnh = Lottie tự sinh + `CustomPainter`; đọc to = TTS của hệ điều hành; ghi âm lưu trong máy. |
| **P4 Không phí định kỳ** | Android: APK. iPhone: bản web/PWA (`flutter build web`). Không có gói trả phí. |
| **Riêng tư trẻ em** | Dữ liệu cá nhân chỉ ở `SharedPreferences` của máy; không gửi đi đâu; hồ sơ 🔥 có khoá nhật ký riêng, phụ huynh không đọc được nội dung. |

---

## 2. Cấu trúc thư mục

```
lib/
├── main.dart                  nạp Content + AppState + định dạng ngày → nội dung OTA đã cài → đăng ký module → runApp → lập lịch nhắc
├── app.dart                   MaterialApp: theme theo hồ sơ + màu áo lễ, tiếng Việt, cỡ chữ, lớp ăn mừng
├── core/                      LÕI — không phụ thuộc giao diện
│   ├── age_group.dart         3 hồ sơ 🐑🕊️🔥 (= "AgeProfile" trong kế hoạch)
│   ├── models.dart            mô hình nội dung tĩnh (Level, Lesson, QA, Prayer, Saint, Mission…)
│   ├── content.dart           Content.i — kho nội dung, tra cứu, chọn "ổn định theo ngày"
│   ├── profile.dart           ChildProfile, ReminderSettings, Progress (dữ liệu cá nhân)
│   ├── app_state.dart         AppState.i — mọi hành động (Phút Gặp Chúa, hoa thiêng, thẻ, huy hiệu…)
│   ├── srs.dart               hộp Leitner 5 ngăn (#68, thay SM-2/FSRS #4)
│   ├── badges.dart            30 huy hiệu cột mốc (#103)
│   ├── liturgy.dart           lịch phụng vụ tính trên máy (#12) + Tết
│   ├── speech.dart            đọc to bằng TTS hệ điều hành (#5)
│   ├── notifications.dart     lời nhắc thánh thiện cục bộ (#85–#90)
│   ├── home_widget_service.dart  widget "Lời Chúa hôm nay" Android (#81)
│   ├── hooks.dart             điểm cắm cho module (thẻ trang chủ, mục menu, khu phụ huynh, bài học…)
│   ├── pdf_kit.dart           PDF tiếng Việt, in, chia sẻ, CSV có BOM
│   ├── ota/                   cập nhật nội dung qua mạng (#49) — xem idea/13 §5
│   ├── sync/                  lõi đồng bộ lớp với Google Sheet (#17–#48) — xem idea/13 §4
│   └── demo.dart              chế độ xem thử trên web (?demo=1|2|3&tab=0..4)
├── ui/
│   ├── theme.dart             token màu, kích thước chạm, chuyển trang mềm
│   ├── widgets.dart           bộ giao diện chung (AppPage, TapCard, SquareTile, BigButton, ScriptureCard, PinPad…)
│   └── anim/                  hoạt cảnh dùng chung (xem §7)
└── features/                  mỗi nhóm tính năng một thư mục
    ├── shell/                 thanh điều hướng 5 tab
    ├── onboarding/            lần đầu mở app / thêm hồ sơ
    ├── home/                  tab "Hôm nay" + DailyPicks (nội dung của ngày)
    ├── encounter/             Phút Gặp Chúa (#80, #64 Lectio, xét mình)
    ├── pray/                  tab "Cầu nguyện", ý nguyện (#83), lọ biết ơn & nhật ký (#84)
    ├── learn/ prayers/ classroom/   tab "Học", kinh nguyện, Rung Chuông Vàng (#57…#79, #104)
    ├── rewards/ seasons/      tab "Vườn nho", mùa phụng vụ (#91–#105)
    ├── explore/ family/       tab "Khám phá", gia đình (#57–#67, #106–#110)
    ├── parent/ settings/      khu phụ huynh (#108), cài đặt lời nhắc
    ├── wellbeing/             giới hạn thời gian dùng, nhắc nghỉ (#108)
    ├── kids_extras/           chuẩn bị bí tích, karaoke đọc theo, cây 7 ơn, câu vè, chuông tự tạo…
    ├── sync_setup/            cài máy chủ giáo xứ (quét QR / dán địa chỉ)
    ├── teacher/               khu giáo lý viên (#17–#30, #46)
    ├── admin/                 quản trị xứ đoàn (#31–#36, #48, QR cửa nhà thờ)
    └── parent_class/          "Lớp của con", liên kết lớp, giỏ hoa lớp, nhắc theo giáo xứ, video, OTA (#36–#49, #99)
backend/apps_script/           Apps Script gắn Google Sheet + test Node + máy chủ mô phỏng (idea/13)
tool/
├── extract_content.py         .docx thủ bản → assets/content/lessons.json + prayers.json (nguyên văn)
└── make_lottie.py             sinh 10 file Lottie gốc → assets/animations/lottie/
```

---

## 3. "AgeProfile" = `AgeGroup` (lib/core/age_group.dart)

Kế hoạch gọi là `AgeProfile` gắn vào `Level`; trong code là enum `AgeGroup` + extension. Mỗi hồ sơ con (`ChildProfile`) có một `ageGroup` và một `levelId` riêng — **hồ sơ đi theo chặng bí tích, không bắt buộc theo tuổi** (vd. bạn 13 tuổi học Rước Lễ Lần Đầu vẫn chọn được giao diện 🔥 với nội dung cấp I).

| Thuộc tính | 🐑 `chienCon` | 🕊️ `chungNhan` | 🔥 `monDe` |
|---|---|---|---|
| `defaultLevelId` | `cap1` | `cap2` | `cap3` (+ `tuyenhua`) |
| `you` / `youCap` (xưng hô) | con / Con | con / Con | bạn / Bạn |
| `encounterMinutes` | 3 | 5 | 8 |
| `showMascot` (Thiên Thần Nhỏ) | ✓ | ✓ | ✗ |
| `readAloudEverywhere` | ✓ | — | — |
| `textScale` | 1.15 | 1.05 | 1.0 |
| `speechRate` (TTS) | 0.38 | 0.45 | 0.5 |
| `remindersToParent` | ✓ | — | — |
| `parentCanReadJournal` | ✓ | ✓ | ✗ |
| Theme | sáng/hệ thống | sáng/hệ thống | **tối mặc định** |
| `weeklyGoal` mặc định | 3 ngày/tuần | 4 | 4 |

---

## 4. Nội dung tĩnh — `assets/content/*.json`

| File | Nguồn | Trạng thái |
|---|---|---|
| `lessons.json` | **Sinh tự động** từ 3 thủ bản Hồng Ân (`.ref/giao-ly/THỦ BẢN *.docx`) + `assets/raws/data.json` (Tuyên hứa) + tài liệu Hôn Nhân + bảng "bộ sách" Hiệp Thông | Hồng Ân: 133 bài nguyên văn + bộ Tuyên hứa (709 hỏi–đáp) · Hôn Nhân: 21 bài, 90 hỏi–đáp · Hiệp Thông HT1–12: 216 bài **chỉ có khung** (tên bài + ký hiệu) · tổng 799 hỏi–đáp |
| `lesson_extras.json`, `kids_extras.json`, `activities.json`, `glv_training.json`, `media.json` | Quyết tâm sống cấp II–III, câu vè, xét mình theo tuổi; kho sinh hoạt; 17 bài huấn luyện GLV (trích .ref); danh sách video đã duyệt (đang trống) | Phần trích là nguyên văn; phần soạn là **bản nháp** |
| `prayers.json` | **Sinh tự động** từ mục "Những kinh cần thuộc" của 3 thủ bản | Nguyên văn — 30 kinh + 20 mầu nhiệm Mân Côi |
| `saints.json`, `daily.json`, `seasons.json`, `explore.json`, `family.json` | Soạn tay theo tài liệu `idea/` | **Bản nháp — cần GLV / cha xứ duyệt** (khoá `"status"` ở đầu file) |

Chạy lại khi tài liệu gốc đổi:

```bash
python3 -I tool/extract_content.py   # chỉ cần Python 3, không cần thư viện ngoài
```

### 4.1 Schema chính (khoá JSON khớp `fromJson` trong `lib/core/models.dart`)

```jsonc
// lessons.json
{ "version": 1, "levels": [ {
    "id": "cap1", "title": "Đến Bàn Tiệc Thánh", "short": "Cấp I", "ageGroup": "chienCon",
    "ages": "6–8 tuổi", "goal": "Xưng tội và Rước Lễ Lần Đầu",
    "parts":   [ { "num": 1, "title": "Tuyên xưng Đức Tin" } ],
    "lessons": [ { "id": "cap1_b21", "num": 21, "part": 2, "title": "Điều răn 4: Thảo kính cha mẹ",
                   "verse": { "text": "Ngươi hãy thờ kính cha mẹ…", "ref": "Xh 20, 12" },
                   "qa": [ { "id": "cap1_b21_q1", "q": "…", "a": "…", "ref": "GLCG.395" } ],
                   "practice": "Em luôn vâng lời cha mẹ",          // từ giáo án (chỉ cấp I)
                   "homework": "Mỗi ngày em cố gắng giúp cha mẹ…" } ] } ] }

// prayers.json
{ "prayers": [ { "id": "kinh_lay_cha", "title": "Kinh Lạy Cha", "text": "…", "level": "cap1" } ],
  "rosary":  [ { "name": "Năm sự vui", "items": [ { "mystery": "…", "fruit": "Ta hãy xin…" } ] } ] }

// Nội dung có bản riêng theo hồ sơ (= "variants {cl, cn, md}" trong kế hoạch):
{ "reminders": { "chienCon": ["…"], "chungNhan": ["…"], "monDe": ["…"], "all": ["…"] } }
// Saint có 3 trường theo hồ sơ: "short" (🐑), "story" (🕊️), "deeper" (🔥) → Saint.textFor(group)
```

**Mã định danh ổn định:** bài `cap1_b21`; câu hỏi `cap1_b21_q1`; kinh = slug không dấu (`kinh_lay_cha`); thẻ Lời Chúa `verse:<lessonId>`. Dữ liệu tiến độ dùng các mã này nên **không được đổi** khi cập nhật nội dung.

---

## 5. Dữ liệu cá nhân — chỉ trong máy

| Khoá `SharedPreferences` | Nội dung |
|---|---|
| `app` | danh sách `ChildProfile`, hồ sơ đang dùng, mã PIN phụ huynh, giảm chuyển động, âm thanh |
| `progress_<profileId>` | `Progress` của từng hồ sơ |

`Progress` (lib/core/profile.dart):

| Trường | Ý nghĩa | Tính năng |
|---|---|---|
| `days["yyyy-MM-dd"]` → `DayLog {m, e, mass, d, min, p[]}` | Phút Gặp Chúa sáng/tối, đi lễ, số việc lành, phút, kinh đã đọc | #80, #88 |
| `cards[id]` → `CardState {b, due, r, l}` | ngăn Leitner, ngày ôn kế tiếp | #68 |
| `flowers[]` → `FlowerEvent {d, k, n}`, `offerings[]` | hoa thiêng & các lần dâng | #99 |
| `saints`, `badges`, `lessonsDone`, `memorized` | album thánh, huy hiệu, bài đã học, kinh/câu đã thuộc | #100, #103 |
| `journal[]`, `intentions[]` | nhật ký, lọ biết ơn, ý cầu nguyện | #83, #84 |
| `deceased`, `lentBeans`, `jesseOpened`, `straws` | tháng Các Linh Hồn, lọ hạt Mùa Chay, Cây Giêsê, máng cỏ | #91–#95 |
| `extra{}` | khoá tự do cho từng tính năng (tranh vẽ, ghi âm, nến Mùa Vọng…) — tránh phải sửa lõi | — |

**Số liệu dẫn xuất (không lưu):** vườn nho `GardenState` (chỉ tăng, không bao giờ héo), cấp Hạt Cải `MustardLevel` (ngưỡng 0–15–60–150 điểm), chuỗi tuần `weekStreak()` (tuần đạt `weeklyGoal` ngày; tuần đang dở không làm đứt chuỗi).

**Sao lưu:** khu phụ huynh xuất toàn bộ khoá trên thành một chuỗi JSON để chép/dán (#52 dạng đơn giản).

---

## 6. Thuật toán trên máy

- **Lịch phụng vụ** (`Liturgy.of(date)`): Phục Sinh theo thuật toán Meeus; Mùa Vọng = 4 Chúa Nhật trước Giáng Sinh; Hiển Linh = Chúa Nhật 2–8/1; Thăng Thiên và Mình Máu Thánh dời về Chúa Nhật (theo thực hành tại Việt Nam — **GLV cần đối chiếu lịch HĐGMVN hằng năm**); năm A/B/C theo `năm phụng vụ mod 3`, ngày thường I/II theo năm lẻ/chẵn; màu áo lễ kể cả Chúa Nhật Hồng (Vọng III, Chay IV); bảng Tết 2024–2035 (cập nhật thêm khi cần). Có test đối chiếu trong `test/widget_test.dart`.
- **Hộp Leitner** (`Leitner.review`): đúng → lên ngăn kế; chưa nhớ → chỉ lùi 1 ngăn (tránh nản); khoảng ôn 0–1–2–4–8–16 ngày; ngăn 5 = "đã thuộc".
- **Chọn nội dung theo ngày** (`pickForDay`): cùng ngày luôn ra cùng mục, qua ngày thì đổi — để "Lời Chúa hôm nay", việc lành, câu hỏi suy nghĩ ổn định cả ngày.

---

## 7. Hệ thống hoạt cảnh

| Lớp | Cách làm |
|---|---|
| Lottie | 10 file tự sinh bằng `tool/make_lottie.py` (dove, sparkle, heart, check, sunrise, star, bell, bloom, candle, leaf) — có test đọc được (`test/lottie_test.dart`) |
| Rive | 5 file tự sinh bằng `tool/make_rive.py` (angel, dove, candle, sparkle, bloom; mỗi file có state machine `State Machine 1`), đã kiểm bằng runtime Rive chính thức. Gói `rive` 0.13.20 chỉ dùng trên Android (`lib/ui/anim/rive_slot.dart`); web bỏ qua vì rive_common tải WASM từ CDN lúc chạy |
| Vẽ bằng code | Vườn nho (`garden.dart`), nến, vòng thở, Thiên Thần Nhỏ, lật thẻ 3D, nền trôi, pháo giấy (`effects.dart`, `confetti.dart`) |
| Hiệu ứng giao diện | `flutter_animate` (xuất hiện lần lượt, nảy, lắc), chuyển trang mềm (`SoftPageTransitionsBuilder`) |

`AnimatedAsset('<tên>', fallback: …)` chọn theo thứ tự **Rive → Lottie → vẽ bằng code**. Mọi hoạt cảnh tôn trọng "giảm chuyển động" (cài đặt hệ điều hành hoặc khu phụ huynh).

Lớp ăn mừng (`CelebrationLayer`) lắng nghe `AppState.i.celebration`: mỗi cột mốc (huy hiệu, hoa thiêng, thuộc kinh…) bắn pháo giấy + thẻ chúc mừng, có hàng đợi.

---

## 8. Giao diện trên điện thoại

- Thiết kế cho màn 360–430dp; trên máy tính bảng/web nội dung giới hạn 600dp ở giữa.
- Vùng chạm ≥ 48dp, nút chính 56dp (`BigButton`), lề 16, `SafeArea`, chữ thân ≥ 16sp (🐑 phóng 1.15×).
- Hành động chính đặt ở đáy màn hình (vùng ngón cái); thanh điều hướng 5 tab: Hôm nay · Học · Cầu nguyện · Khám phá · Vườn nho/Hành trình.
- Màu nhấn đổi theo **màu áo lễ** của ngày (#97).

---

## 9. Chạy, kiểm tra, phát hành

```bash
flutter pub get
flutter test                                   # unit + widget test (kích thước điện thoại 390×844 và 360×740)
flutter run                                    # máy Android đang cắm
flutter build apk --release                    # APK phát trực tiếp (GitHub Releases) — 0 đồng
flutter build web --release --no-web-resources-cdn --pwa-strategy=offline-first
                                               # PWA cho iPhone (GitHub Pages), chạy offline sau lần mở đầu
```

Xem thử nhanh bản web: mở `…/?demo=1` (🐑), `?demo=2` (🕊️), `?demo=3` (🔥), thêm `&tab=0..4` để mở thẳng một tab.

---

## 10. Giới hạn hiện tại

| Hạng mục | Tình trạng |
|---|---|
| Bộ Hiệp Thông | Có khung 216 bài HT1–12 (tên bài + ký hiệu từ bảng "bộ sách"), chưa có hỏi–đáp — cần thủ bản Hiệp Thông |
| Tin Mừng hằng ngày theo lịch phụng vụ | Chưa có bản văn (cần quyền bản dịch); "Lời Chúa hôm nay" dùng câu Lời Chúa nguyên văn đầu các bài thủ bản |
| Đồng bộ lớp (🟡) | Đã làm (idea/13). Apps Script mới chạy qua test Node + máy chủ mô phỏng, **chưa thử trên Google thật** |
| Thông báo trên iPhone (PWA) | Không có — giới hạn của PWA miễn phí |
| Nội dung soạn tay | Toàn bộ là bản nháp, cần duyệt trước khi phát hành công khai; thủ bản cần xin phép Ban Giáo lý GP Xuân Lộc |
