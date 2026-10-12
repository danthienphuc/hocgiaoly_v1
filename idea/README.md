# Thư mục `idea/`: trải nghiệm đức tin hằng ngày của đứa trẻ

> **Đây là phần 2 của tài liệu thiết kế.** Phần 1 nằm ở [../idea.md](../idea.md), gồm kiến trúc "không phí duy trì" (P1–P4), hai chương trình giáo lý, phần cho GLV và quản trị, các tính năng **#1–#56** và lộ trình GĐ1–GĐ5.
>
> Thư mục này viết đầy đủ kế hoạch *"Học giáo lý & gắn kết đức tin hằng ngày cho trẻ"* (đã duyệt), gồm các tính năng **#57–#110**. Câu hỏi trung tâm: vì sao một em **tự** mở app mỗi ngày, học bằng nhiều cách, nhớ được lâu, và hình thành thói quen cầu nguyện **ngoài đời thật**.

## Trạng thái triển khai (13/10/2026)

Toàn bộ #57–#110 đã có trong app Flutter, cùng phần giáo lý viên, quản trị và đồng bộ lớp (#17–#49, #99 giỏ hoa lớp).
Chi tiết kỹ thuật: [11-ky-thuat-data-model.md](11-ky-thuat-data-model.md) và [13-dong-bo-glv-quan-tri.md](13-dong-bo-glv-quan-tri.md).

**Kiểm chứng:**
- `dart analyze lib test`: 0 vấn đề.
- `flutter test`: 707/707 test qua, chạy ở 3 hồ sơ, cỡ màn 390×844 và 360×740.
- `node --test backend/apps_script/test/`: 90/90 test qua (mã Apps Script thật chạy với Google giả lập).
- Build được APK release (ký bằng khoá riêng, tách theo ABI) và bản web/PWA; đã chạy thử trên máy ảo Android 15 (onboarding, trang chủ, hoạt cảnh Rive, đăng nhập GLV và điểm danh qua máy chủ mô phỏng).

| Nhóm | Tính năng | Mã nguồn |
|---|---|---|
| Hồ sơ lứa tuổi, nhiều hồ sơ/1 máy, giới hạn thời gian | §2, #108 | `lib/core/age_group.dart`, `lib/features/onboarding`, `lib/features/parent`, `lib/features/wellbeing` |
| Phút Gặp Chúa, ý nguyện, lọ biết ơn, nhật ký | #80, #83, #84, #64 | `lib/features/encounter`, `lib/features/pray` |
| Học & ghi nhớ, kinh nguyện, Rung Chuông Vàng | #57 (truyện ở Khám phá), #66, #68–#79, #104 | `lib/features/learn`, `lib/features/prayers`, `lib/features/classroom` |
| Chuẩn bị bí tích, karaoke đọc theo, cây 7 ơn, câu vè | #58–#60, #65, #73, #74, #86–#88 | `lib/features/kids_extras` |
| Lời nhắc, widget | #81, #85–#90 | `lib/core/notifications.dart`, `lib/core/home_widget_service.dart`, `android/` |
| Mùa phụng vụ | #91–#97, #12 | `lib/core/liturgy.dart`, `lib/features/seasons` |
| Khích lệ | #98–#103, #105 | `lib/features/rewards` |
| Khám phá, gia đình | #57–#65, #67, #106–#110 | `lib/features/explore`, `lib/features/family` |
| Giáo lý viên | #17–#30, #46 | `lib/features/teacher` |
| Quản trị xứ đoàn | #31–#36, #48 | `lib/features/admin` |
| Lớp của con, nhắc theo giáo xứ, giỏ hoa lớp, video, OTA | #36–#45, #48, #49, #99, #15 | `lib/features/parent_class`, `lib/core/ota` |
| Đồng bộ (Google Sheet + Apps Script) | idea/13 | `lib/core/sync`, `backend/apps_script` |

**Chưa làm, hoặc mới có phần khung:**
- Apps Script mới chạy với Google giả lập và máy chủ mô phỏng, **chưa thử trên Google thật**.
- Bộ Hiệp Thông: mới có khung 216 bài (tên bài + ký hiệu), chưa có hỏi–đáp.
- Tin Mừng hằng ngày theo lịch phụng vụ: cần quyền bản dịch.
- Danh sách video đã duyệt (`media.json`) và địa chỉ cập nhật nội dung (OTA) đang để trống.
- Mọi nội dung soạn tay vẫn là bản nháp, cần duyệt.

---|---|---|
| Hồ sơ lứa tuổi, nhiều hồ sơ/1 máy | §2, #108 | `lib/core/age_group.dart`, `lib/features/onboarding`, `lib/features/parent` |
| Phút Gặp Chúa, ý nguyện, lọ biết ơn, nhật ký | #80, #83, #84, #64 | `lib/features/encounter`, `lib/features/pray` |
| Học & ghi nhớ, kinh nguyện, Rung Chuông Vàng | #57 (truyện ở Khám phá), #66, #68–#79, #104 | `lib/features/learn`, `lib/features/prayers`, `lib/features/classroom` |
| Lời nhắc, widget | #81, #85–#90 | `lib/core/notifications.dart`, `lib/core/home_widget_service.dart`, `android/` |
| Mùa phụng vụ | #91–#97, #12 | `lib/core/liturgy.dart`, `lib/features/seasons` |
| Khích lệ | #98–#103, #105 | `lib/features/rewards` |
| Khám phá, gia đình | #57–#65, #67, #106–#110 | `lib/features/explore`, `lib/features/family` |

**Chưa làm, hoặc mới có phần khung:**
- 🟡 Giỏ hoa của lớp và đồng bộ Sheet: cần Apps Script, thuộc GĐ3.
- Rive: khe cắm đã có, đang chờ gói `rive` và file `.riv`.
- Nội dung bộ Hiệp Thông.
- Tin Mừng hằng ngày theo lịch phụng vụ: cần quyền bản dịch.
- Mọi nội dung soạn tay vẫn là bản nháp, cần duyệt.

---

## 1. Mục lục

| File | Nội dung | Tính năng |
|---|---|---|
| [README.md](README.md) | Mục lục, quan hệ với `idea.md`, 3 quyết định, 7 nguyên tắc, bảng tổng #57–#110, câu hỏi mở | — |
| [01-ho-so-lua-tuoi.md](01-ho-so-lua-tuoi.md) | 3 hồ sơ lứa tuổi 🐑🕊️🔥: ánh xạ 2 bộ giáo lý, bảng so sánh, "một ngày của em…", màn hình chính, lộ trình chuẩn bị bí tích, chuyển cấp, nhiều hồ sơ trên một máy | Khung chung (mọi tính năng đều dựa vào) |
| [02-phuong-phap-hoc.md](02-phuong-phap-hoc.md) | Học bằng nhiều giác quan: truyện tranh, bài hát, cử điệu, sơ đồ, khám phá nhà thờ, Lectio Divina, Hộp "Tại sao?" | #57–#67 |
| [03-ky-thuat-ghi-nho.md](03-ky-thuat-ghi-nho.md) | Hộp thẻ Leitner, chữ biến mất dần, chữ cái đầu, chơi nhanh 60 giây, câu Lời Chúa của tuần… | #68–#79 |
| [04-phut-gap-chua.md](04-phut-gap-chua.md) | **Tính năng trung tâm.** Kịch bản sáng/tối đầy đủ cho 3 hồ sơ, widget, quy tắc nhân vật Thiên Thần, ý cầu nguyện, nhật ký | #80–#84 |
| [05-loi-nhac-thanh-thien.md](05-loi-nhac-thanh-thien.md) | Lịch nhắc mặc định, giờ yên lặng, giới hạn số lần nhắc, ~20 câu nhắc mẫu cho mỗi hồ sơ | #85–#90 |
| [06-mua-phung-vu.md](06-mua-phung-vu.md) | Mỗi mùa phụng vụ một trải nghiệm, có bản cho 3 hồ sơ | #91–#97 |
| [07-khich-le-lanh-manh.md](07-khich-le-lanh-manh.md) | Vườn Nho, Giỏ Hoa Thiêng, Album Thẻ Các Thánh…; danh sách những thứ KHÔNG làm | #98–#105 |
| [08-gia-dinh.md](08-gia-dinh.md) | Gia đình là Hội Thánh tại gia; khu phụ huynh; quyền riêng tư của hồ sơ 🔥 | #106–#110 |
| [09-noi-dung-viet-nam.md](09-noi-dung-viet-nam.md) | Chân phước Anrê Phú Yên, 117 Thánh Tử Đạo Việt Nam, cung kinh, Tết… | (nội dung) |
| [10-quy-trinh-noi-dung.md](10-quy-trinh-noi-dung.md) | Mẫu Google Sheet 3 cột theo hồ sơ, phân công GLV, quy trình duyệt, bản quyền, ước lượng khối lượng | (quy trình) |
| [11-ky-thuat-data-model.md](11-ky-thuat-data-model.md) | Package Flutter, schema `AgeProfile` / `ChildProfile` / `variants`, dữ liệu trong máy, hẹn giờ thông báo | (kỹ thuật) |
| [12-lo-trinh-do-luong.md](12-lo-trinh-do-luong.md) | Ghép #57–#110 vào GĐ1–GĐ5, thử nghiệm 3 lớp, chỉ số đo | (lộ trình) |

### Đọc theo vai trò

| Bạn là | Nên đọc trước | Sau đó |
|---|---|---|
| **Người khởi xướng / ban giáo lý** | README (mục 3–4), [01](01-ho-so-lua-tuoi.md), [12](12-lo-trinh-do-luong.md) | [07](07-khich-le-lanh-manh.md), [08](08-gia-dinh.md) |
| **Giáo lý viên / cha xứ (duyệt nội dung)** | [04](04-phut-gap-chua.md), [05](05-loi-nhac-thanh-thien.md), [01](01-ho-so-lua-tuoi.md) mục lộ trình bí tích | [02](02-phuong-phap-hoc.md), [06](06-mua-phung-vu.md), [09](09-noi-dung-viet-nam.md), [10](10-quy-trinh-noi-dung.md) |
| **Lập trình viên** | [01](01-ho-so-lua-tuoi.md) (khung hồ sơ), [11](11-ky-thuat-data-model.md) | [04](04-phut-gap-chua.md), [05](05-loi-nhac-thanh-thien.md), [03](03-ky-thuat-ghi-nho.md) |

---

## 2. Quan hệ với `../idea.md`

| | [../idea.md](../idea.md) (phần 1) | `idea/` (phần 2) |
|---|---|---|
| **Phạm vi** | Kiến trúc 0 đồng, hai chương trình, data model, phần GLV, quản trị, phụ huynh, nhắc giờ lễ | Trải nghiệm hằng ngày **của chính đứa trẻ**: học, nhớ, cầu nguyện, thói quen |
| **Đánh số** | #1–#56 | #57–#110 (đánh số tiếp, không trùng) |
| **Ràng buộc chi phí** | Định nghĩa P1–P4 | Tuân thủ P1–P4: mọi tính năng là 🟢, trừ chỗ ghi 🟡 |
| **Lộ trình** | GĐ1–GĐ5 (§5) | Ghép vào đúng GĐ1–GĐ5, chi tiết ở [12-lo-trinh-do-luong.md](12-lo-trinh-do-luong.md) |
| **Data model** | §1.D: `Program → Level → Part → Lesson` | Thêm `AgeProfile` gắn vào `Level`, nội dung có `variants: {cl, cn, md}`, dữ liệu cá nhân theo `ChildProfile` (xem [11](11-ky-thuat-data-model.md)) |

**Tính năng cũ được mở rộng ở đây:**

| Tính năng cũ (idea.md) | Được mở rộng bởi | File |
|---|---|---|
| #3 Liên kết xoắn ốc giữa các cấp | Chuyển cấp, "bài này con đã học ở cấp I" | [01](01-ho-so-lua-tuoi.md) |
| #4 Flashcard SM-2/FSRS, #6 Quiz tự sinh | #68–#79 (lớp hiển thị và trò chơi đặt lên trên thuật toán) | [03](03-ky-thuat-ghi-nho.md) |
| #9 Hạnh các Thánh, #12 Lịch phụng vụ | #80 (Lời Chúa theo ngày), #91–#97, #100 | [04](04-phut-gap-chua.md), [06](06-mua-phung-vu.md), [07](07-khich-le-lanh-manh.md) |
| #10 Bản xét mình theo lứa tuổi | Bản tối của #80, lộ trình xưng tội lần đầu | [04](04-phut-gap-chua.md), [01](01-ho-so-lua-tuoi.md) |
| #13 Streak + huy hiệu | Streak **theo tuần**, #98–#105 | [07](07-khich-le-lanh-manh.md) |
| #14 Chế độ trẻ em | Thay bằng 3 hồ sơ đầy đủ 🐑🕊️🔥 | [01](01-ho-so-lua-tuoi.md) |
| #25 Trình chiếu, #26 Kho sinh hoạt | #104 Rung Chuông Vàng, #59 Cử điệu | [07](07-khich-le-lanh-manh.md), [02](02-phuong-phap-hoc.md) |
| #35 Giấy chứng nhận | #105 Chứng nhận nhỏ | [07](07-khich-le-lanh-manh.md) |
| #39 Kinh gia đình, #40 Con học bài nào tuần này | #106 Giờ kinh gia đình, #107 Thẻ trò chuyện bữa cơm | [08](08-gia-dinh.md) |
| #41 Nhắc giờ lễ, #42 Nhắc ôn bài, #43 Nhắc lễ buộc, #44 Đếm ngược bí tích | #85–#90, chung một "ngân sách nhắc" | [05](05-loi-nhac-thanh-thien.md) |
| #48 Mã lớp + mã cá nhân | Tự chọn hồ sơ theo mã lớp | [01](01-ho-so-lua-tuoi.md) |
| #49 Cập nhật OTA | Đường đưa nội dung 3 bản theo hồ sơ vào app | [10](10-quy-trinh-noi-dung.md) |
| #52 Sao lưu vào Drive người dùng | Sao lưu theo hồ sơ; nhật ký 🔥 chỉ sao lưu khi bạn trẻ đồng ý | [01](01-ho-so-lua-tuoi.md), [08](08-gia-dinh.md) |
| #54 Giải thích từ khó | Thiên Thần Hộ Thủ giải thích từ khó (#82) | [04](04-phut-gap-chua.md) |

---

## 3. Ba quyết định đã chốt

1. **Game hóa nhẹ nhàng, hợp tác.** Không xếp hạng lòng đạo đức.
2. **Làm cho cả 3 nhóm tuổi ngay từ đầu.** Mỗi cấp một trải nghiệm và nội dung riêng theo tâm lý lứa tuổi.
3. **Lưu thành thư mục `idea/` gồm nhiều file chi tiết.** [../idea.md](../idea.md) giữ nguyên làm phần tổng quan (kiến trúc, GLV, quản trị) và có liên kết sang thư mục này.

---

## 4. Bảy nguyên tắc thiết kế

1. **App là cánh cửa, không phải đích đến.** Mỗi phiên kết thúc bằng việc đưa trẻ ra đời thật: cầu nguyện với gia đình, đi lễ, làm việc lành. Thành công đo bằng *hành động*, không đo bằng thời gian dùng app.
2. **Ngắn.** Phiên tự kết thúc ("Hôm nay đủ rồi, con ra chơi nhé!"). Không có nội dung cuộn vô tận. Độ dài phiên tùy cấp (xem [01](01-ho-so-lua-tuoi.md)).
3. **Không gây mặc cảm.** Lỡ một ngày không mất gì. Cây không bao giờ chết. Không bao giờ có câu kiểu "Chúa buồn vì con". Streak tính **theo tuần** (vd. 5/7 ngày) và có "ngày ân sủng" được nghỉ.
4. **Động lực từ bên trong trước, phần thưởng sau.** Phần thưởng dùng để *mừng*, không dùng để *mua chuộc*. Không xếp hạng lòng đạo đức. Không có hộp quà ngẫu nhiên. Không có gì phải trả tiền.
5. **Gia đình là Hội Thánh tại gia.** Nhiều tính năng làm cùng cha mẹ, ông bà.
6. **Mỗi cấp một trải nghiệm.** Cùng một app nhưng giao diện, cách xưng hô, cách học và mức độ tự lập đổi theo lứa tuổi.
7. **An toàn cho trẻ:**
   - Không quảng cáo, không có chat giữa trẻ với nhau.
   - Liên kết ra ngoài phải qua "cổng phụ huynh".
   - Nhật ký và ý nguyện chỉ lưu trong máy.
   - Không gửi thông báo sau 21h hoặc trong giờ học.

---

## 5. Ký hiệu dùng trong thư mục

| Ký hiệu | Nghĩa |
|---|---|
| 🐑 **Chiên Con** | Hồ sơ 6–8 tuổi (Hồng Ân cấp I · Hiệp Thông Thiếu nhi I). Mã trong dữ liệu: `cl` |
| 🕊️ **Chứng Nhân Nhỏ** | Hồ sơ 9–11 tuổi (Hồng Ân cấp II · Hiệp Thông Thiếu nhi II). Mã: `cn` |
| 🔥 **Môn Đệ** | Hồ sơ 12–18 tuổi (Hồng Ân cấp III · Hiệp Thông Thiếu niên I–II). Mã: `md` |
| 🟢 / 🟡 / 🔴 | Như [../idea.md](../idea.md) §3: 🟢 0 đ hoàn toàn (trên máy / tĩnh) · 🟡 0 đ nhưng dùng quota free-tier · 🔴 có nguy cơ phát sinh phí |
| GĐ1–GĐ5 | Các giai đoạn ở [../idea.md](../idea.md) §5 |
| Cột "Hồ sơ" dạng `🕊️ (🐑🔥)` | Hồ sơ **chính** đứng trước; hồ sơ trong ngoặc là **có dùng nhưng không phải trọng tâm** (thường ở dạng rút gọn) |
| ✍️ **Bản nháp** | Câu chữ do nhóm thiết kế tự soạn (kịch bản cầu nguyện, câu nhắc, câu chuyện). **Phải được GLV / cha xứ duyệt trước khi đưa vào app** |
| *Nguyên văn* | Kinh, hỏi–đáp và Lời Chúa chép đúng từ thủ bản / giáo án, có ghi nguồn |

---

## 6. Bảng tổng tính năng #57–#110

> Mỗi số xuất hiện đúng một lần. Giai đoạn theo kế hoạch §11. Dấu `*` = kế hoạch chưa xếp giai đoạn, đây là **đề xuất tạm**, chốt ở [12-lo-trinh-do-luong.md](12-lo-trinh-do-luong.md).

| # | Tên | Hồ sơ | 🟢/🟡 | Giai đoạn | File chi tiết |
|---|---|---|---|---|---|
| 57 | Kể chuyện Kinh Thánh có tranh | 🐑🕊️ | 🟢 | GĐ4 | [02](02-phuong-phap-hoc.md) |
| 58 | Học qua bài hát | 🐑🕊️🔥 | 🟢 | GĐ4 | [02](02-phuong-phap-hoc.md) |
| 59 | Cử điệu & thân thể | 🐑 | 🟢 | GĐ4 | [02](02-phuong-phap-hoc.md) |
| 60 | Hình ảnh & sơ đồ | 🕊️🔥 | 🟢 | GĐ4 | [02](02-phuong-phap-hoc.md) |
| 61 | Khám phá nhà thờ | 🐑🕊️ | 🟢 | GĐ4 | [02](02-phuong-phap-hoc.md) |
| 62 | "Con sẽ làm gì?" | 🕊️🔥 | 🟢 | GĐ4 | [02](02-phuong-phap-hoc.md) |
| 63 | Cầu nguyện bằng trí tưởng tượng | 🕊️🔥 | 🟢 | GĐ5 | [02](02-phuong-phap-hoc.md) |
| 64 | Lectio Divina | 🔥 | 🟢 | GĐ2 | [02](02-phuong-phap-hoc.md) |
| 65 | Sáng tạo | 🐑🕊️ | 🟢 | GĐ4 | [02](02-phuong-phap-hoc.md) |
| 66 | "Con làm giáo lý viên" | 🕊️ | 🟢 | GĐ3 | [02](02-phuong-phap-hoc.md) |
| 67 | Hộp "Tại sao?" | 🔥 | 🟢 | GĐ5 | [02](02-phuong-phap-hoc.md) |
| 68 | Hộp thẻ Leitner nhìn thấy được | 🕊️ (🔥) | 🟢 | GĐ1 | [03](03-ky-thuat-ghi-nho.md) |
| 69 | Chữ biến mất dần | 🐑 (🕊️🔥) | 🟢 | GĐ1 | [03](03-ky-thuat-ghi-nho.md) |
| 70 | Chỉ hiện chữ cái đầu | 🕊️ (🔥) | 🟢 | GĐ1 | [03](03-ky-thuat-ghi-nho.md) |
| 71 | Chơi nhanh 60 giây | 🕊️ (🔥) | 🟢 | GĐ2* | [03](03-ky-thuat-ghi-nho.md) |
| 72 | Tự ghi âm & nghe lại | 🕊️🔥 (🐑) | 🟢 | GĐ5 (nhận dạng giọng); ghi âm–nghe lại GĐ4* | [03](03-ky-thuat-ghi-nho.md) |
| 73 | Mẹo nhớ bằng ngón tay & câu vè | 🕊️ (🐑) | 🟢 | GĐ2* | [03](03-ky-thuat-ghi-nho.md) |
| 74 | Mỗi câu một hình | 🐑 (🕊️) | 🟢 | GĐ1 | [03](03-ky-thuat-ghi-nho.md) |
| 75 | Ôn trộn bài | 🔥 (🕊️) | 🟢 | GĐ1* | [03](03-ky-thuat-ghi-nho.md) |
| 76 | Đố trước khi học | 🕊️🔥 | 🟢 | GĐ2* | [03](03-ky-thuat-ghi-nho.md) |
| 77 | 3 thẻ trước giờ ngủ | 🐑🕊️🔥 | 🟢 | GĐ2* (cùng bản tối của #80) | [03](03-ky-thuat-ghi-nho.md) |
| 78 | Câu Lời Chúa của tuần | 🐑🕊️🔥 | 🟢 | GĐ1 | [03](03-ky-thuat-ghi-nho.md) |
| 79 | Ngôi nhà thờ trí nhớ | 🔥 | 🟢 | GĐ5 | [03](03-ky-thuat-ghi-nho.md) |
| 80 | Phút Gặp Chúa | 🐑🕊️🔥 | 🟢 | GĐ1 (bản đơn giản) · GĐ2 (bản đầy đủ) | [04](04-phut-gap-chua.md) |
| 81 | Widget "Lời Chúa hôm nay" | 🐑🕊️🔥 | 🟢 | GĐ1 | [04](04-phut-gap-chua.md) |
| 82 | Thiên Thần Hộ Thủ đồng hành | 🐑🕊️ | 🟢 | GĐ1* (hình tĩnh + lời đọc) · GĐ4 (hoạt hình) | [04](04-phut-gap-chua.md) |
| 83 | Ý cầu nguyện của con | 🐑🕊️🔥 | 🟢 | GĐ2 | [04](04-phut-gap-chua.md) |
| 84 | Lọ biết ơn / Nhật ký với Chúa | 🐑🕊️🔥 (🔥 có khóa) | 🟢 | GĐ1 | [04](04-phut-gap-chua.md) |
| 85 | Nhắc theo thói quen có sẵn | 🐑🕊️🔥 | 🟢 | GĐ1 | [05](05-loi-nhac-thanh-thien.md) |
| 86 | Chuông Kinh Truyền Tin 6h–12h–18h, Giờ Lòng Thương Xót 15h, kinh trước và sau bữa ăn | 🐑🕊️🔥 | 🟢 | GĐ2 | [05](05-loi-nhac-thanh-thien.md) |
| 87 | Kinh trước giờ học, kinh trước khi thi | 🕊️🔥 (🐑) | 🟢 | GĐ2 | [05](05-loi-nhac-thanh-thien.md) |
| 88 | Chuẩn bị lễ Chúa Nhật | 🐑🕊️🔥 | 🟢 | GĐ2 | [05](05-loi-nhac-thanh-thien.md) |
| 89 | Ngày đặc biệt của con | 🐑🕊️🔥 | 🟢 | GĐ2 | [05](05-loi-nhac-thanh-thien.md) |
| 90 | Kho vài trăm câu nhắc dịu dàng | 🐑🕊️🔥 | 🟢 | GĐ2 | [05](05-loi-nhac-thanh-thien.md) |
| 91 | Mùa Vọng | 🐑🕊️🔥 | 🟢 | GĐ2 | [06](06-mua-phung-vu.md) |
| 92 | Giáng Sinh | 🐑🕊️🔥 | 🟢 | GĐ2 | [06](06-mua-phung-vu.md) |
| 93 | Mùa Chay 40 ngày | 🐑🕊️🔥 | 🟢 | GĐ2 | [06](06-mua-phung-vu.md) |
| 94 | Mùa Phục Sinh | 🐑🕊️🔥 | 🟢 | GĐ2 | [06](06-mua-phung-vu.md) |
| 95 | Các tháng kính | 🐑🕊️🔥 | 🟢 | GĐ2 | [06](06-mua-phung-vu.md) |
| 96 | Tết | 🐑🕊️🔥 | 🟢 | GĐ2 | [06](06-mua-phung-vu.md) |
| 97 | Màu áo lễ | 🐑🕊️🔥 | 🟢 | GĐ2 | [06](06-mua-phung-vu.md) |
| 98 | Vườn Nho của con (Ga 15,5) | 🐑 (🕊️) | 🟢 | GĐ1 | [07](07-khich-le-lanh-manh.md) |
| 99 | Giỏ Hoa Thiêng | 🕊️🐑 | 🟢 giỏ cá nhân · 🟡 giỏ chung của lớp (Sheet) | GĐ2 (cá nhân) · GĐ3 (của lớp) | [07](07-khich-le-lanh-manh.md) |
| 100 | Album Thẻ Các Thánh | 🕊️ (🐑) | 🟢 | GĐ2 | [07](07-khich-le-lanh-manh.md) |
| 101 | Bản đồ hành hương | 🕊️ (🐑🔥) | 🟢 | GĐ4 | [07](07-khich-le-lanh-manh.md) |
| 102 | Cấp bậc "Hạt Cải" (Mt 13,31-32) | 🕊️ | 🟢 | GĐ4 | [07](07-khich-le-lanh-manh.md) |
| 103 | Huy hiệu cột mốc (mở rộng #13) | 🕊️ (🐑) | 🟢 | GĐ4 | [07](07-khich-le-lanh-manh.md) |
| 104 | Rung Chuông Vàng giáo lý | 🕊️ (🔥) | 🟢 | GĐ3 | [07](07-khich-le-lanh-manh.md) |
| 105 | Chứng nhận nhỏ | 🐑🕊️🔥 | 🟢 | GĐ4 | [07](07-khich-le-lanh-manh.md) |
| 106 | Giờ kinh gia đình | 🐑🕊️🔥 | 🟢 | GĐ4 | [08](08-gia-dinh.md) |
| 107 | Thẻ trò chuyện bữa cơm | 🕊️ (🐑🔥) | 🟢 | GĐ3 | [08](08-gia-dinh.md) |
| 108 | Khu phụ huynh có mã PIN | 🐑🕊️🔥 | 🟢 | GĐ4 | [08](08-gia-dinh.md) |
| 109 | Chúc lành cho con trước khi ngủ | 🐑🕊️ (🔥) | 🟢 | GĐ4 | [08](08-gia-dinh.md) |
| 110 | Giọng ông bà | 🐑🕊️🔥 | 🟢 | GĐ4 | [08](08-gia-dinh.md) |

**Đếm nhanh theo giai đoạn** (một tính năng có thể có mặt ở hai giai đoạn: bản đơn giản trước, bản đầy đủ sau):

| Giai đoạn | Tính năng #57–#110 |
|---|---|
| GĐ1 | 68, 69, 70, 74, 78, 80 (đơn giản), 81, 84, 85, 98 · đề xuất thêm: 75*, 82* (hình tĩnh) |
| GĐ2 | 64, 80 (đầy đủ), 83, 86–97, 99 (cá nhân), 100 · đề xuất thêm: 71*, 73*, 76*, 77* |
| GĐ3 | 66, 99 (của lớp), 104, 107 |
| GĐ4 | 57–62, 65, 101–103, 105, 106, 108–110 · đề xuất thêm: 72* (ghi âm), 82 (hoạt hình) |
| GĐ5 | 63, 67, 72 (nhận dạng giọng), 79 |

> **Ghi chú về #108 ở GĐ4:** khung "nhiều hồ sơ trên một máy" và PIN tối thiểu phải có từ **GĐ1** (kế hoạch §11: khung 3 hồ sơ + nhiều hồ sơ trên một máy làm ngay từ đầu). GĐ4 là khu phụ huynh **đầy đủ** (giới hạn thời gian, xem tiến độ, nhiều cài đặt). Xem [01-ho-so-lua-tuoi.md](01-ho-so-lua-tuoi.md) mục 9.

---

## 7. Quy ước viết nội dung (áp dụng cho mọi file)

1. **Nguyên văn trước, diễn giải sau.** Kinh, câu hỏi–đáp và Lời Chúa chép đúng từ tài liệu gốc, ghi rõ bài và số GLCG. Không viết Kinh Thánh hay kinh theo trí nhớ. Câu nào không có trong tài liệu thì chỉ ghi ký hiệu (vd. *Lc 2,51-52*), không chép lời.
2. **Diễn ý cho trẻ nhỏ phải gắn nhãn.** Bản 🐑 và 🕊️ thường cần GLV diễn đạt lại. Câu diễn đạt lại **không bao giờ** trình bày như thể là Kinh Thánh; luôn có nhãn "Diễn ý".
3. **Mọi câu chữ tự soạn đặt dưới ghi chú** "✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app."
4. **Nhân vật hoạt hình không bao giờ đóng vai hay nói thay Chúa** (quy tắc đầy đủ ở [04-phut-gap-chua.md](04-phut-gap-chua.md) mục #82).
5. **Không gây mặc cảm.** Danh sách câu cấm dùng ở [05-loi-nhac-thanh-thien.md](05-loi-nhac-thanh-thien.md).
6. **Liên kết tương đối:** sang phần 1 là `../idea.md`; sang tài liệu gốc là `../.ref/giao-ly/<tên file>`.

**Tài liệu gốc thường trích:**

| Viết tắt trong thư mục | Tài liệu |
|---|---|
| Thủ bản cấp I | [THỦ BẢN ĐẾN BÀN TIỆC THÁNH](<../.ref/giao-ly/THỦ BẢN ĐẾN BÀN TIỆC THÁNH.docx>) |
| Thủ bản cấp II | [THỦ BẢN LỚN LÊN TRONG CHÚA THÁNH THẦN](<../.ref/giao-ly/THỦ BẢN LỚN LÊN TRONG CHÚA THÁNH THẦN.docx>) |
| Thủ bản cấp III | [THỦ BẢN SỐNG ĐẠO](<../.ref/giao-ly/THỦ BẢN SỐNG ĐẠO.docx>) |
| GA cấp I / II / III | [GIÁO ÁN ĐẾN BÀN TIỆC THÁNH](<../.ref/giao-ly/GIÁO ÁN ĐẾN BÀN TIỆC THÁNH.docx>) · [GIÁO ÁN LỚN LÊN TRONG CHÚA THÁNH THẦN](<../.ref/giao-ly/GIÁO ÁN LỚN LÊN TRONG CHÚA THÁNH THẦN.docx>) · [GIÁO ÁN SỐNG ĐẠO](<../.ref/giao-ly/GIÁO ÁN SỐNG ĐẠO.docx>) |
| Hiệp Thông | [bộ sách giáo lý hiệp thông](<../.ref/giao-ly/bộ sách giáo lý hiệp thông.docx>) · [Tổng quát về bộ sách](<../.ref/giao-ly/Tổng-quát-về-bộ-sách-giáo-lý-Hiệp-thông.pdf>) · [Tiến trình buổi gặp gỡ HT1–6](<../.ref/giao-ly/Tiến-trình-tổ-chức-buổi-GGGL-Thiếu-Nhi-HT1-6.pdf>) · [HƯỚNG DẪN SỬ DỤNG](<../.ref/giao-ly/HƯỚNG DẪN SỬ DỤNG.docx>) |
| Ngân hàng Tuyên hứa | [assets/raws/data.json](../assets/raws/data.json) (60 câu Rước lễ Trọng Thể / Tuyên hứa vào đời) |

---

## 8. Câu hỏi mở cần ban giáo lý chốt

Phát sinh khi đọc tài liệu gốc để viết thư mục này:

| # | Câu hỏi | Vì sao quan trọng | Xem |
|---|---|---|---|
| Q1 | **Số bài trong thủ bản và giáo án lệch nhau.** Vd. "Điều răn 4" là bài 21 trong thủ bản cấp I nhưng là bài 22 trong giáo án cấp I; "Tội lỗi" là bài 30 (thủ bản) nhưng bài 17 (giáo án); "Bí tích Thêm sức" là bài 37 (thủ bản cấp II) nhưng bài 36 (giáo án cấp II). App lấy số bài theo tài liệu nào? | `Lesson.id` phải bền vững; nếu sai, liên kết xoắn ốc (#3) và lộ trình bí tích lệch tuần | [01](01-ho-so-lua-tuoi.md) mục 2.3 |
| Q2 | **Câu Lời Chúa khác bản dịch giữa các tài liệu.** Vd. Xh 20,12 là "Ngươi hãy *thờ kính cha mẹ*…" (thủ bản cấp I) nhưng "Ngươi hãy *thờ cha kính mẹ*…" (giáo án cấp I); Lc 2,52 có hai bản dịch khác nhau trong tài liệu cấp II | Cần chốt một bản dịch chuẩn (CGKPV, có xin phép) trước khi nhập dữ liệu | [04](04-phut-gap-chua.md) |
| Q3 | Tên hồ sơ **"Chiên Con"** trùng tên một ngành của Thiếu Nhi Thánh Thể (tài liệu Hiệp Thông cũng xếp "Chiên Con & Ấu" cho HT1–3). Giữ hay đổi? | Có thể là điểm cộng (quen thuộc) hoặc gây nhầm lẫn với lứa tuổi của ngành | [01](01-ho-so-lua-tuoi.md) |
| Q4 | Nhân vật **"Thiên Thần Hộ Thủ"**: trẻ 6–8 tuổi có thể tưởng nhân vật trong điện thoại *chính là* thiên thần hộ thủ của mình. Đặt tên khác (vd. "Thiên Thần Nhỏ") và nói rõ "thiên thần hộ thủ thật không ở trong điện thoại"? | Chính xác thần học, tránh hiểu lầm | [04](04-phut-gap-chua.md) #82 |
| Q5 | Giờ yên lặng 21h có áp dụng cứng cho cả bạn trẻ 16–18 tuổi không? | Bạn trẻ thường cầu nguyện tối sau 21h | [05](05-loi-nhac-thanh-thien.md) |
| Q6 | Có cho in kèm **Tổng đài 111** (bảo vệ trẻ em) trong màn hình "Khi con cần giúp đỡ" của nhật ký không? | Nhật ký chỉ ở trong máy, không ai đọc được; cần một lối ra an toàn khi trẻ gặp chuyện | [04](04-phut-gap-chua.md) #84 |
