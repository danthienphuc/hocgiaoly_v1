# 12 · Lộ trình, thử nghiệm và đo lường

> Thuộc thư mục [idea/](README.md). Viết đầy đủ cho §11 và §13 của kế hoạch, ghép vào **5 giai đoạn** ở [../idea.md](../idea.md) §5.
> Khối lượng nội dung từng giai đoạn: [10-quy-trinh-noi-dung.md](10-quy-trinh-noi-dung.md) §9.
>
> **Hồ sơ:** 🐑 Chiên Con (6–8) · 🕊️ Chứng Nhân Nhỏ (9–11) · 🔥 Môn Đệ (12–18). **Chi phí:** 🟢 0 đ chạy trên máy · 🟡 0 đ nhưng dùng quota free-tier · 🔴 có nguy cơ phát sinh phí.

---

## 1. Năm nguyên tắc của lộ trình

1. **Khung 3 hồ sơ lứa tuổi thuộc GĐ 1.** Làm sau thì phải sửa lại toàn bộ giao diện.
2. **Ở mọi giai đoạn, mỗi hồ sơ có ít nhất 1 cách học thuộc và 1 thói quen mỗi ngày.** Không để một cấp nào "chờ giai đoạn sau".
3. **Nội dung đi trước code.** Tính năng chỉ được coi là xong khi đã có **nội dung thật, đã duyệt** cho tính năng đó (xem [10](10-quy-trinh-noi-dung.md)).
4. **Thử nhỏ trước, mở rộng sau.** Hết GĐ 1 thì thử nghiệm 3 lớp, mỗi cấp 1 lớp (§4). Tính năng nào trẻ không dùng thật ở cấp nào thì không mở rộng cho cấp đó.
5. **Thành công đo bằng hành động ngoài đời**, không đo bằng thời gian dùng app (§5).

---

## 2. Bảng tổng quan

| Giai đoạn ([../idea.md](../idea.md) §5) | Tính năng gốc (idea.md) | Thêm phần cho trẻ | Điều kiện xong (tóm tắt) | Nội dung chính cần có |
|---|---|---|---|---|
| **GĐ 1** Sách giáo lý trong túi | 1, 2, 4, 5, 6, 8, 16, 42, 47, 53 | **Khung 3 hồ sơ + nhiều hồ sơ/1 máy**, phần lõi #108; 69, 74, 98 (🐑); 68, 70, 78 (🕊️); 84 có khóa (🔥); 80 bản đơn giản cho cả 3 cấp; 81; 85 | Mỗi hồ sơ chạy offline với nội dung thật; đã thử nghiệm 3 lớp và có quyết định giữ/bỏ | Hỏi–đáp 3 thủ bản (script trích), 133 Câu Lời Chúa của tuần, 5 kinh nền tảng + thu âm, câu nhắc, nhiệm vụ theo bài |
| **GĐ 2** Lịch phụng vụ & nhắc nhở | 12, 41, 43, 44, 45, 9, 7, 10, 11 | 80 đầy đủ (Lời Chúa theo ngày, 3 cấp), 83, 86–97, 99 (giỏ hoa cá nhân), 100, 64 (🔥) | Lịch đúng 3 năm liền (kể cả Tết, 24/11); Phút Gặp Chúa lấy đúng Lời Chúa theo cấp; trải nghiệm mùa có nội dung | Tin Mừng Chúa Nhật năm sắp tới (3 bản), trải nghiệm mùa kế tiếp, truyện thánh đợt 1, nội dung Việt Nam đã kiểm chứng |
| **GĐ 3** Phần cho GLV | 17, 18, 19, 21, 24, 25, 26, 31, 32 + Apps Script + snapshot | 66, 104, 107, 99 (giỏ hoa của lớp 🟡) | Rung Chuông Vàng chạy trình chiếu, chỉ thi kiến thức; thẻ bữa cơm theo lịch năm học; giỏ hoa lớp chỉ cộng dồn | Thẻ bữa cơm cấp I–II, bộ câu thi |
| **GĐ 4** Phụ huynh, quản trị, mở rộng | 33–40, 46, 3, 54, 51, 55 | 57–62, 65, 101–103, 105, 106, **108 đầy đủ**, 109, 110 | Khu phụ huynh đúng ma trận quyền xem; giờ kinh gia đình chiếu TV; PWA cho iPhone | Truyện tranh + kho tranh, thu âm kinh P2–P4, từ khó, nghi thức gia đình |
| **GĐ 5** Mở rộng chương trình | Hôn Nhân, Huấn luyện GLV, Rước lễ Trọng Thể (`data.json`), Hiệp Thông đầy đủ | 63, 67, 72 (nhận dạng giọng), 79 | Hộp "Tại sao?" đã được cha xứ duyệt; #72 tự tắt khi máy không hỗ trợ offline | Hộp "Tại sao?", audio cầu nguyện tưởng tượng, hạnh các thánh đầy đủ |

---

## 3. Chi tiết từng giai đoạn

### GĐ 1: "Sách giáo lý trong túi" + khung 3 hồ sơ lứa tuổi

**Mục tiêu.** App dùng được thật, hoàn toàn offline. Mỗi em mở ra thấy **đúng trải nghiệm của tuổi mình**. Theo [../idea.md](../idea.md) §5, đây là mốc **nên ra mắt**.

**Tính năng thêm cho trẻ**

| # | Tính năng | Hồ sơ | Chi phí | Ghi chú |
|---|---|---|---|---|
| — | **Khung 3 hồ sơ lứa tuổi** (`AgeProfile`: giao diện, xưng hô, độ dài phiên, lời nhắc mặc định, tính năng bật) | cả 3 | 🟢 | [01](01-ho-so-lua-tuoi.md), [11](11-ky-thuat-data-model.md) |
| — | **Nhiều hồ sơ trên một máy** + màn hình chọn hồ sơ | cả 3 | 🟢 | |
| 108 (lõi) | PIN để thêm/sửa hồ sơ và giờ nhắc | cả 3 | 🟢 | Bản đầy đủ ở GĐ 4. Xem [08](08-gia-dinh.md) §5 |
| 69 | Chữ biến mất dần | 🐑 | 🟢 | Áp dụng cho 5 kinh nền tảng |
| 74 | Mỗi câu một hình | 🐑 | 🟢 | Icon cho hỏi–đáp cấp I |
| 98 | Vườn Nho của con | 🐑 | 🟢 | Cây không bao giờ héo |
| 68 | Hộp thẻ Leitner nhìn thấy được | 🕊️ | 🟢 | Chạy trên thuật toán của #4 |
| 70 | Chỉ hiện chữ cái đầu | 🕊️ | 🟢 | |
| 78 | Câu Lời Chúa của tuần | 🕊️ (cả 3 dùng chung dữ liệu) | 🟢 | 133 câu có sẵn trong thủ bản |
| 84 | Nhật ký với Chúa, **có khóa** | 🔥 | 🟢 | Khóa riêng; PIN phụ huynh không mở được |
| 80 (đơn giản) | Phút Gặp Chúa, **dùng Câu Lời Chúa của tuần** thay cho Lời Chúa hằng ngày | cả 3 | 🟢 | Đủ 7 bước; tự kết thúc |
| 81 | Widget "Lời Chúa hôm nay" | cả 3 | 🟢 | GĐ 1 hiển thị Câu Lời Chúa của tuần |
| 85 | Nhắc theo thói quen có sẵn | cả 3 | 🟢 | Tối đa 2 lần/ngày; không gửi sau 21h |

**Điều kiện xong (đánh dấu được)**
- [ ] Chọn hồ sơ theo mã lớp (#48) hoặc năm sinh. Phụ huynh sửa được.
- [ ] Hai hồ sơ trên cùng một máy chuyển qua lại **không lẫn dữ liệu**: vườn, thẻ học, nhật ký.
- [ ] Giao diện đổi đúng theo hồ sơ:
  - 🐑: xưng "con", nút 🔊 ở mọi chữ, mỗi màn 1 ý
  - 🕊️: xưng "con", kiểu game nhẹ
  - 🔥: xưng "bạn", tối giản, có chế độ tối, không có nhân vật hoạt hình
- [ ] Mỗi hồ sơ có **ít nhất 1 cách học thuộc** chạy với **nội dung thật đã duyệt**:
  - 🐑: #69 với 5 kinh nền tảng
  - 🕊️: #68 + #70 với hỏi–đáp cấp II và phần Bổn
  - 🔥: #4 flashcard với hỏi–đáp cấp III / `data.json`
- [ ] Phút Gặp Chúa bản đơn giản **tự kết thúc** đúng độ dài mặc định của từng hồ sơ ([04](04-phut-gap-chua.md)).
- [ ] Lời nhắc: không quá 2 lần/ngày, không gửi sau 21h hay trong giờ học. Kiểm tra trên máy thật.
- [ ] Chạy trơn tru trên **một máy Android đời cũ, cấu hình thấp** mà giáo xứ có sẵn. Tắt mạng hoàn toàn vẫn dùng được (#47).
- [ ] App **không gửi dữ liệu** nào ra ngoài. Ngoại lệ duy nhất là kiểm tra cập nhật nội dung, nếu đã có giấy phép (xem [10](10-quy-trinh-noi-dung.md) §7.3).
- [ ] **Đã thử nghiệm 3 lớp** (§4). Kết quả giữ/sửa/hoãn/bỏ đã ghi vào bảng tổng ở [README](README.md).

**Nội dung cần có** (đợt 0–1 ở [10](10-quy-trinh-noi-dung.md) §9.3, khoảng 95 giờ GLV)
- JSON hỏi–đáp và kinh của 3 thủ bản, trích bằng `tool/extract_content.py`, đã đối chiếu báo cáo bất thường.
- 133 Câu Lời Chúa của tuần (đã chọn đoạn ngắn cho 🐑).
- 5 kinh nền tảng: văn bản thống nhất + bản thu âm cung kinh ([09](09-noi-dung-viet-nam.md) §4).
- 1–2 nhiệm vụ việc lành mỗi bài, lấy từ "Thực hành / Bài làm ở nhà" của giáo án.
- 6 khung Phút Gặp Chúa (sáng/tối × 3 hồ sơ); 30 câu nhắc mỗi hồ sơ; icon cho hỏi–đáp cấp I.
- **Thư xin phép bản quyền đã gửi** ([10](10-quy-trinh-noi-dung.md) §8). Chưa có trả lời thì phát hành **bản nội bộ giáo xứ**.

**Phụ thuộc và rủi ro**
- Phải nâng Flutter/Dart 3 trước ([../idea.md](../idea.md) §7). Các package `drift`, `home_widget`, `flutter_local_notifications` cần Dart mới.
- Nếu chưa có giấy phép thì không làm OTA. Nội dung nhúng vào APK.

---

### GĐ 2: Lịch phụng vụ & nhắc nhở

**Mục tiêu.** Có lịch phụng vụ tính trên máy (#12) nên Phút Gặp Chúa có **Lời Chúa của đúng ngày, theo cấp**. Mỗi mùa có một trải nghiệm riêng.

**Tính năng thêm cho trẻ:** 80 (đầy đủ) · 83 Ý cầu nguyện · 86–90 lời nhắc · 91–97 mùa phụng vụ · 99 Giỏ Hoa Thiêng (cá nhân) · 100 Album Thẻ Các Thánh · 64 Lectio Divina (🔥). Tất cả 🟢.

**Điều kiện xong**
- [ ] Lịch phụng vụ khớp **Lịch Công giáo HĐGMVN** trong 3 năm liên tiếp, kể cả **Tết âm lịch** (múi giờ UTC+7), lễ 24/11 và các trường hợp trùng lịch như Tết trùng Mùa Chay ([09](09-noi-dung-viet-nam.md) §5.2).
- [ ] Phút Gặp Chúa lấy đúng bản `cl`/`cn`/`md` của ngày. Ngày nào chưa có bản ngày thường thì **tự dùng Tin Mừng Chúa Nhật + Câu Lời Chúa của tuần** ([10](10-quy-trinh-noi-dung.md) §9.2).
- [ ] Giao diện đổi màu theo mùa (#97). Trải nghiệm của **mùa kế tiếp** đã có đủ nội dung 3 bản.
- [ ] Album: thẻ nào cũng **mở bằng việc đọc**, không có ngẫu nhiên.
- [ ] Hái lộc Tết theo đúng các ràng buộc ở [09](09-noi-dung-viet-nam.md) §5.3: không có lộc hiếm, không mua thêm lượt.
- [ ] Bản tối của Phút Gặp Chúa (xét mình) **không lưu nội dung** ([08](08-gia-dinh.md) §5.4).

**Nội dung cần có:**
- Tin Mừng Chúa Nhật của **năm phụng vụ sắp tới** (khoảng 60 mục × 3 bản).
- Trải nghiệm mùa kế tiếp.
- 120 câu nhắc mỗi hồ sơ.
- Truyện thánh đợt 1 (12 vị) và Chân phước Anrê Phú Yên.
- Bảng kiểm chứng nội dung Việt Nam ([09](09-noi-dung-viet-nam.md) §7, hạng mục 1–5, 12, 18).

---

### GĐ 3: Phần cho Giáo Lý Viên

**Mục tiêu.** Đã có Sheet và chế độ trình chiếu, nên bắt đầu các tính năng **nối lớp học với gia đình**.

**Tính năng thêm cho trẻ:** 66 "Con làm giáo lý viên" (🕊️) · 104 Rung Chuông Vàng (trình chiếu trên lớp) · 107 Thẻ trò chuyện bữa cơm · 99 Giỏ hoa chung của lớp (🟡 đồng bộ qua Sheet).

**Điều kiện xong**
- [ ] Rung Chuông Vàng **chỉ thi kiến thức** (câu hỏi sinh từ hỏi–đáp, #6), chơi theo đội, không lưu điểm cá nhân lâu dài.
- [ ] Giỏ hoa của lớp **chỉ cộng dồn**, không hiện tên hay số hoa của từng em.
- [ ] Thẻ bữa cơm tự theo **lịch năm học** của lớp (#32). Không có mã lớp thì phụ huynh chọn bài.
- [ ] Dữ liệu đồng bộ lên Sheet **không chứa** nội dung riêng tư nào (nhật ký, ý cầu nguyện, xét mình).

**Nội dung cần có:** khoảng 550 thẻ bữa cơm cấp I–II (20 thẻ mẫu ở [08](08-gia-dinh.md) §4.6); hướng dẫn GLV dùng Rung Chuông Vàng.

---

### GĐ 4: Phụ huynh, quản trị, mở rộng

**Mục tiêu.** Hoàn thiện phần **gia đình** và phần học đa giác quan cần nhiều tranh và âm thanh.

**Tính năng thêm cho trẻ:**
- Học đa giác quan: 57–62, 65 ([02](02-phuong-phap-hoc.md)).
- Khích lệ: 101–103, 105 ([07](07-khich-le-lanh-manh.md)).
- Gia đình: 106 Giờ kinh gia đình, **108 Khu phụ huynh đầy đủ**, 109 Chúc lành, 110 Giọng ông bà ([08](08-gia-dinh.md)).

**Điều kiện xong**
- [ ] Ma trận quyền xem ([08](08-gia-dinh.md) §5.4) đã được **kiểm thử với bạn trẻ 🔥 thật**: bạn ấy xác nhận phụ huynh không xem được nhật ký.
- [ ] Giờ kinh gia đình chiếu được lên TV bằng cách phản chiếu màn hình hoặc mở PWA. Có chia vai; kinh theo mùa đã có văn bản được duyệt.
- [ ] Giọng ông bà: ghi âm, phát lại, xóa, sao lưu vào Drive của gia đình (#52). Không bản ghi nào rời khỏi máy nếu người dùng không chủ động gửi.
- [ ] PWA (#51) chạy được các tính năng chính trên iPhone. Thông báo đẩy là ngoại lệ đã biết.

**Nội dung cần có:**
- Truyện tranh theo bài (79 truyện) và kho khoảng 150 tranh dùng lại.
- Thu âm kinh P2–P4.
- Từ khó.
- Nghi thức gia đình ngày Tết.
- Bộ câu hỏi phỏng vấn ông bà.

---

### GĐ 5: Mở rộng chương trình

**Mục tiêu.** Phần đào sâu cho 🕊️🔥, cùng các chương trình phụ đã nêu ở [../idea.md](../idea.md) §5.

**Tính năng thêm cho trẻ:** 63 Cầu nguyện bằng trí tưởng tượng (🕊️🔥) · 67 Hộp "Tại sao?" (🔥) · 72 Tự ghi âm, có nhận dạng giọng nói (chạy trên máy) · 79 Ngôi nhà thờ trí nhớ (🔥).

**Điều kiện xong**
- [ ] Hộp "Tại sao?" có **ít nhất 40 câu**, câu nào cũng có `cha_xu_duyet` và nguồn GLHTCG.
- [ ] #72 **tự tắt** trên máy không nhận dạng giọng offline được. Không bao giờ gửi giọng nói lên mạng.
- [ ] Audio #63 (giọng thu sẵn) có giấy đồng ý của người đọc.

**Nội dung cần có:** khoảng 80 câu "Tại sao?", khoảng 20 bài audio cầu nguyện tưởng tượng, hạnh các thánh theo lịch chung, các đợt truyện 117 Thánh còn lại.

---

## 4. Thử nghiệm 3 lớp (sau GĐ 1)

### 4.1 Ba câu hỏi thử nghiệm phải trả lời

1. Ở **mỗi cấp**, trẻ có **tự mở** app không, và tính năng nào được dùng thật?
2. App có **dẫn ra hành động ngoài đời** không: cầu nguyện, kinh gia đình, đi lễ, việc lành?
3. Có **tác dụng phụ** nào không: mặc cảm, lo âu, so bì, giành máy, dùng quá lâu, phụ huynh thấy phiền?

### 4.2 Chọn lớp

- **3 lớp**, mỗi hồ sơ 1 lớp: 🐑 (cấp I), 🕊️ (cấp II), 🔥 (cấp III).
- **Tiêu chí:**
  - GLV của lớp tình nguyện tham gia.
  - Có ít nhất 10 gia đình đồng ý.
  - Có ít nhất 2 gia đình có **nhiều con khác cấp**, để thử nhiều hồ sơ trên một máy.
  - Lớp không rơi vào 4 tuần ngay trước ngày lãnh bí tích, vì lúc đó cả lớp và gia đình đều bận.
- **Gia đình không có máy Android** (iPhone, hoặc không có máy): GĐ 1 chưa có PWA. Các em này dùng **bản giấy** (thẻ học, thẻ bữa cơm in sẵn) để **không em nào bị bỏ lại**. Kết quả của nhóm này cũng là dữ liệu so sánh.

### 4.3 Thời điểm

- Ngay sau khi xong GĐ 1. Kéo dài **4 tuần liên tục**.
- Tránh Tết, tránh tuần thi học kỳ ở trường.
- Năm học giáo lý thường bắt đầu tháng 9. Hướng dẫn sử dụng bộ Hiệp Thông ghi (nguyên văn): "Năm học giáo lý thường khởi sự vào tháng 9." Gợi ý: **tuần 4–8 của năm học**, khi lớp đã ổn định. Hoặc ngay sau Tết.

### 4.4 Chuẩn bị (tuần 0)

- **Họp phụ huynh 45 phút:**
  - giới thiệu app;
  - giải thích quyền riêng tư bằng lời dễ hiểu ([08](08-gia-dinh.md) §5);
  - cài app (APK nội bộ) và tạo hồ sơ ngay tại chỗ.
- **Giấy đồng ý của phụ huynh**, cộng với **sự đồng ý của trẻ** bằng lời đơn giản. Em nào không muốn tham gia thì không tham gia.
- **Khảo sát đầu kỳ** (5 câu, trên giấy, phụ huynh trả lời cùng con). Cuối kỳ hỏi lại đúng 5 câu này:
  1. Tuần qua, nhà mình đọc kinh chung mấy tối?
  2. Tuần qua, con cầu nguyện riêng (sáng hoặc tối) mấy ngày?
  3. Tháng qua, con đi lễ Chúa Nhật mấy lần?
  4. Con đã thuộc những kinh nào? (đánh dấu vào danh sách)
  5. Trong bữa cơm, nhà mình có nói chuyện về Chúa hay về bài giáo lý không? (chưa bao giờ / thỉnh thoảng / thường xuyên)

### 4.5 Kế hoạch 4 tuần

| Tuần | Trọng tâm | Bật trong app | GLV làm | Phụ huynh làm | Thu thập |
|---|---|---|---|---|---|
| **1** | Làm quen | Hồ sơ, Phút Gặp Chúa bản đơn giản, 1 cách học thuộc mỗi hồ sơ, Vườn Nho (🐑). **Chưa bật lời nhắc** | Đầu buổi học dành 3 phút hướng dẫn. Không hỏi ai đã làm bao nhiêu | Giúp con mở app lần đầu; 🐑 thì ngồi cùng con | Chỉ số trong máy (§5) |
| **2** | Lời nhắc | Bật **nhắc theo thói quen** (#85) và widget (#81) | Hỏi chung cả lớp: "Tuần qua ai muốn kể một điều nhớ được?" | Chọn mốc thói quen ("sau khi đánh răng tối") | So số ngày Phút Gặp Chúa của tuần 2 với tuần 1 |
| **3** | Gia đình (thử bằng giấy) | Không thêm gì | Phát **thẻ bữa cơm in giấy** (7 thẻ của bài tuần này, theo mẫu ở [08](08-gia-dinh.md) §4.6) và **thẻ chúc lành** (🐑🕊️). Lớp 🔥 nhận thẻ câu hỏi mở | Dùng thẻ; đánh dấu ✓ lên thẻ đã dùng | Thẻ giấy thu lại; ghi chú của phụ huynh |
| **4** | Ổn định | Không thêm gì. Tuần này để đo mức dùng **sau khi hết hiệu ứng mới lạ** | Phỏng vấn trẻ (§4.7) | Trả lời phỏng vấn; tự chọn gửi **bản tổng kết** (§5.5) | Phỏng vấn, khảo sát cuối kỳ |

Tuần 3 dùng giấy có chủ ý: thẻ bữa cơm (#107, GĐ 3) và chúc lành (#109, GĐ 4) **được thử trước khi viết code**. Chi phí gần như bằng 0, mà biết ngay gia đình có dùng hay không.

### 4.6 Bảo vệ trẻ khi thử nghiệm

- Có giấy đồng ý của phụ huynh. Trẻ được hỏi ý và **được dừng bất cứ lúc nào**.
- Phỏng vấn 🐑 có phụ huynh ngồi cùng. Phỏng vấn 🕊️🔥 ở **chỗ mở**, nhìn thấy được từ bên ngoài, hoặc có 2 người lớn.
- **Không hỏi** nội dung nhật ký, xét mình, ý cầu nguyện. **Không xem máy** của trẻ.
- Không ghi âm phỏng vấn trẻ, trừ khi phụ huynh đồng ý. Ghi chú **không ghi tên**: dùng mã "🐑-03".
- Dữ liệu thô (ghi chú, khảo sát) **hủy sau buổi tổng kết**. Chỉ giữ bảng tổng hợp ẩn danh.

### 4.7 Câu hỏi phỏng vấn

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi dùng.

**Trẻ em** (khoảng 10 phút/em)
- Với 🐑: dùng 3 thẻ mặt cười 😀 😐 🙁 để em chỉ, và để em *cầm máy chỉ cho mình xem*.
- Với 🔥: đổi "con" thành "bạn"; thêm 2 câu cuối.

1. Trong app, con thích làm cái gì nhất? Con chỉ cho cô (anh/chị) xem được không?
2. Có cái gì trong app làm con thấy chán, khó, hoặc không muốn mở không?
3. Con thường mở app lúc nào trong ngày? Con tự nhớ, hay có ai (hoặc điện thoại) nhắc con?
4. Phút Gặp Chúa với con là dài quá, ngắn quá, hay vừa?
5. Bốn tuần qua con thuộc thêm kinh nào, câu nào? Con đọc thử một câu nhé. (🔥: "Câu Lời Chúa nào còn ở lại trong đầu bạn?")
6. Có lúc nào app làm con buồn hay sợ không? Ví dụ khi con quên một ngày.
7. Ở nhà, con làm một mình hay làm cùng bố mẹ, anh chị? Con thích kiểu nào hơn?
8. Có việc lành nào trong app mà con đã làm thật không? Kể cho cô một việc.
9. Nếu được đổi một điều trong app, con muốn đổi gì?
10. Con có muốn dùng tiếp không? Vì sao?
- 🔥 thêm: "Bạn có yên tâm về chuyện riêng tư (nhật ký) không? Có điều gì làm bạn lo bố mẹ xem được không?" · "Giao diện có 'trẻ con' quá với bạn không?"

**Phụ huynh** (khoảng 15 phút)
1. Bốn tuần qua, nhà anh chị dùng app vào những lúc nào? Ai thường mở?
2. Con tự mở app, hay cần nhắc? Nếu cần thì ai nhắc: điện thoại hay bố mẹ?
3. Lời nhắc giúp ích hay làm phiền? Giờ nhắc có hợp với nếp nhà mình không?
4. Anh chị có thấy thay đổi gì *ngoài đời* không: con cầu nguyện, đi lễ, làm việc lành, nói chuyện về Chúa?
5. Giờ kinh tối của gia đình có khác trước không? Trước đây và bây giờ mấy tối mỗi tuần?
6. Thẻ bữa cơm bằng giấy (tuần 3): nhà mình dùng mấy lần? Câu nào hay, câu nào gượng?
7. Có lúc nào app gây căng thẳng trong nhà không: giành máy, cãi nhau, con buồn?
8. Dùng chung một máy cho nhiều con có khó không?
9. (Nhà có con 🔥) Anh chị nghĩ sao về việc không xem được nhật ký của con?
10. Anh chị muốn app bớt hay thêm gì? Anh chị có sẵn lòng giới thiệu app cho gia đình khác không?

**Giáo lý viên** (khoảng 20 phút)
1. Trên lớp, các em có nhắc đến app không? Nhắc chuyện gì?
2. Việc thuộc kinh và thuộc bài của lớp so với năm trước hay với lớp khác thế nào? Có ví dụ cụ thể không?
3. Em nào dùng nhiều, em nào không dùng, vì sao: không có máy, hoàn cảnh gia đình, hay không thích? (Không ghi tên vào báo cáo.)
4. Có em nào bị thiệt thòi vì không có máy không? Làm sao để các em ấy không bị bỏ lại?
5. Có tính năng nào làm các em so bì, ganh đua với nhau không?
6. Phụ huynh nói gì với anh chị về app?
7. Nội dung trong app có chỗ nào chưa đúng với bài, chưa vừa với tuổi, hay khác cách anh chị dạy?
8. App giúp hay cản việc dạy trên lớp? Ví dụ các em học bài trước, hay bị xao nhãng.
9. Anh chị có sẵn lòng soạn nội dung khoảng 2 giờ/tuần không? Phần nào anh chị muốn soạn ([10](10-quy-trinh-noi-dung.md) §2)?
10. Nếu chỉ được giữ 2 tính năng cho lớp mình, anh chị giữ tính năng nào?

---

## 5. Chỉ số đo

### 5.1 Nguyên tắc

- **Không tối ưu "thời gian dùng app".** Thời gian dùng chỉ là **chỉ số canh chừng**: tăng quá mức là dấu hiệu xấu.
- **Mọi chỉ số lưu trong máy.** Không có analytics, không có server, không SDK theo dõi. Phụ huynh xem trong khu phụ huynh, **theo đúng quyền xem của từng hồ sơ** ([08](08-gia-dinh.md) §5.4).
- **Tính theo tuần, không tính chuỗi ngày liên tục.** Hiển thị "5/7 ngày", không hiển thị "mất chuỗi" (nguyên tắc 3).
- Việc ngoài đời (đi lễ, việc lành, kinh gia đình) là **tự khai**, không xác minh. App tin trẻ và gia đình.

### 5.2 Bốn chỉ số chính (theo kế hoạch §13)

| Chỉ số | Cách tính trong máy | Ai thấy | Dùng để làm gì |
|---|---|---|---|
| **Số ngày làm Phút Gặp Chúa / tuần** | Ngày có ít nhất 1 phiên đi tới bước 4 "Thưa chuyện với Chúa" (#80) | Trẻ; phụ huynh 🐑🕊️; 🔥 chỉ khi bạn trẻ chia sẻ | Thói quen cầu nguyện |
| **Số câu đã thuộc** | Thẻ ở ngăn 4–5 của hộp Leitner (#68), cộng các kinh đã qua lượt cuối của #69 | Như trên | Học thuộc |
| **Số tuần đi lễ** | Tuần có đánh dấu "đã đi lễ" sau Chúa Nhật (#88) | Như trên | Nối app với nhà thờ |
| **Số việc lành** | Nhiệm vụ được đánh dấu "con đã làm" | Như trên | Hành động ngoài đời |

### 5.3 Chỉ số phụ và chỉ số canh chừng (dùng trong thử nghiệm)

| Chỉ số | Loại | Ngưỡng cần chú ý (đề xuất) |
|---|---|---|
| Số tối có giờ kinh gia đình / tuần (phụ huynh bấm "Xong") | Phụ | Trong thử nghiệm thì so với khảo sát đầu kỳ |
| Số thẻ bữa cơm đã dùng / tuần | Phụ | Tuần 3 đếm trên thẻ giấy |
| Tỷ lệ phiên **tự kết thúc** đúng độ dài | Canh chừng | Dưới 80% thì phiên đang quá dài, hoặc trẻ đang "ở lại" quá lâu |
| Thời lượng trung bình mỗi ngày | **Canh chừng** | Vượt độ dài mặc định ×2 thì xem lại thiết kế |
| Số lần mở app **sau 21h** | **Canh chừng** | Mục tiêu gần bằng 0 |
| Số lời nhắc bị tắt hoặc hoãn | Canh chừng (mức phiền) | Trên 30% thì giảm số lời nhắc hoặc đổi giờ |
| Số ngày có lời nhắc mà có cầu nguyện trong vòng 60 phút | Phụ (lời nhắc có hiệu quả không) | Chỉ dùng để chọn giờ nhắc, không hiển thị cho trẻ |

### 5.4 Những thứ KHÔNG đo

- Điểm "đạo đức", "mức độ thánh thiện", hay bất kỳ bảng xếp hạng cá nhân nào.
- Nội dung nhật ký, xét mình, ý cầu nguyện.
- Vị trí (GPS), danh bạ, thông tin của ứng dụng khác.
- Thời gian dùng app **như một mục tiêu cần tăng**.

### 5.5 Bản tổng kết thử nghiệm (phụ huynh chủ động gửi)

Cuối tuần 4, khu phụ huynh có nút **"Tạo bản tổng kết thử nghiệm"**. App tạo một đoạn chữ ngắn, **không có tên**, và phụ huynh tự gửi cho GLV qua Zalo (deep link #28, 🟢):

```
Hồ sơ: 🕊️ · Mã: 🕊️-07
Tuần 1–4 · Phút Gặp Chúa (ngày): 3 · 5 · 5 · 4
Câu mới thuộc: 4 · 3 · 2 · 3
Đi lễ CN: ✓ · ✓ · ✗ · ✓
Việc lành: 2 · 4 · 3 · 3
Kinh gia đình (tối): 1 · 3 · 4 · 3
Thời lượng TB/ngày (phút): 6 · 5 · 5 · 4
Nhắc bị tắt/hoãn: 1/14 · 2/14 · 0/14 · 1/14
```

Với hồ sơ 🔥, bản tổng kết **chỉ tạo được khi bạn trẻ đồng ý**. Bạn trẻ xem trước nội dung.

---

## 6. Tiêu chí giữ / sửa / hoãn / bỏ tính năng

### 6.1 Năm câu hỏi cho từng tính năng ở từng hồ sơ

| # | Câu hỏi | Đo bằng | Ngưỡng đề xuất (cần nhóm chốt) |
|---|---|---|---|
| 1 | **Trẻ có dùng thật không?** | Chỉ số trong máy ở **tuần 3–4** (sau hiệu ứng mới lạ) | Ít nhất 40% trẻ trong lớp dùng ít nhất 2 lần/tuần |
| 2 | **Có dẫn ra đời thật không?** | Phỏng vấn phụ huynh và GLV; khảo sát trước/sau | Ít nhất 1/3 phụ huynh hoặc GLV kể ra một hành động cụ thể |
| 3 | **Có gây hại không?** | Phỏng vấn (câu 6 của trẻ, câu 7 của phụ huynh, câu 5 của GLV); chỉ số canh chừng | **Không có** báo cáo về mặc cảm, sợ hãi, so bì, cãi nhau |
| 4 | **Có đáng công làm nội dung không?** | Giờ soạn thực tế ([10](10-quy-trinh-noi-dung.md) §9) so với mức dùng | Nhóm tự đánh giá |
| 5 | **Đúng giáo lý và an toàn không?** | Cha xứ, GLV trưởng | Bắt buộc đạt |

### 6.2 Quyết định

| Quyết định | Khi nào |
|---|---|
| **Giữ** | Đạt câu 1, 2, 3, 5 |
| **Sửa** | Đạt câu 3 và 5, thiếu câu 1 hoặc 2, nhưng phỏng vấn chỉ ra rõ lý do và cách sửa (vd. lời nhắc sai giờ, phiên quá dài) |
| **Hoãn** | Đạt câu 3 và 5, nhưng không đạt câu 1 và 2, và nội dung tốn công (câu 4) |
| **Bỏ** | **Không đạt câu 3 hoặc câu 5, bất kể trẻ dùng nhiều đến đâu** |

**Lằn ranh đỏ:** tính năng nào làm trẻ **sợ, mặc cảm hay so bì** thì **tắt ngay** (qua OTA hoặc bản cập nhật), không chờ hết 4 tuần.

Kết luận tách theo hồ sơ: một tính năng có thể **bỏ ở 🔥 nhưng giữ ở 🐑**, ví dụ Vườn Nho. Bảng tổng ở [README](README.md) ghi quyết định theo từng hồ sơ.

### 6.3 Ví dụ áp dụng (số liệu giả định, chỉ để minh họa cách đọc)

| Tính năng · hồ sơ | Câu 1 | Câu 2 | Câu 3 | Quyết định |
|---|---|---|---|---|
| #69 Chữ biến mất · 🐑 | 70% dùng | Phụ huynh: "con đọc Kinh Kính Mừng một mình được rồi" | Không có vấn đề | **Giữ** |
| #85 Nhắc theo thói quen · 🕊️ | Số ngày Phút Gặp Chúa tăng từ tuần 1 sang tuần 2 | — | 35% lời nhắc bị tắt | **Sửa**: chỉ nhắc 1 lần/ngày, cho chọn mốc khác |
| #98 Vườn Nho · 🐑 | 60% | — | 2 em buồn vì "cây của bạn to hơn" khi so máy với nhau | **Sửa**: bỏ số đếm hiển thị, cây lớn theo mùa thay vì theo số lần |
| #84 Nhật ký có khóa · 🔥 | 25% | Không đo được (riêng tư) | Không có vấn đề | **Giữ** dù dùng ít. Đây là tính năng cho người cần, không cần đông người dùng |
| Thẻ bữa cơm giấy (#107) · 🕊️ | 8/12 gia đình dùng ít nhất 3 thẻ | Phụ huynh kể con hỏi lại bài | Không có vấn đề | **Giữ** cho GĐ 3 |

### 6.4 Họp tổng kết

- **Ai dự:** người khởi xướng, 3 GLV của 3 lớp, GLV trưởng, 1–2 phụ huynh, cha xứ (hoặc người được ủy quyền).
- **Tài liệu mang theo:** bảng tổng hợp chỉ số (ẩn danh), tóm tắt phỏng vấn theo từng câu, giờ soạn nội dung thực tế.
- **Kết quả:**
  1. Quyết định giữ/sửa/hoãn/bỏ cho từng tính năng × hồ sơ, cập nhật vào bảng tổng ở [README](README.md).
  2. Danh sách sửa đổi cho GĐ 2.
  3. Điều chỉnh ước lượng nội dung ở [10](10-quy-trinh-noi-dung.md) §9.
- **Vòng thử nghiệm 2:** sau GĐ 2, thử 4 tuần trong **Mùa Vọng hoặc Mùa Chay** để kiểm tra Phút Gặp Chúa đầy đủ và trải nghiệm mùa.

---

## 7. Lịch gợi ý theo năm học

Mốc **tương đối**, cần nhóm chốt theo sức người thực tế.

| Mốc | Khi nào (gợi ý) | Vì sao |
|---|---|---|
| Gửi thư xin phép bản quyền | **Ngay bây giờ** | Chờ trả lời lâu; quyết định có làm OTA công khai được không |
| Đợt nội dung 0–1 + code GĐ 1 | Trước năm học | |
| **Thử nghiệm vòng 1** (3 lớp) | Tuần 4–8 của năm học (năm học bắt đầu tháng 9) | Lớp đã ổn định, chưa vào mùa thi |
| GĐ 2 phát hành | **Trước Mùa Vọng** | Tin Mừng Chúa Nhật đổi chu kỳ từ Mùa Vọng. Mùa Vọng 2026 bắt đầu Năm B ([10](10-quy-trinh-noi-dung.md) §9.3) |
| **Thử nghiệm vòng 2** | Mùa Chay | Có đủ trải nghiệm mùa để thử |
| GĐ 3 | Đầu năm học kế tiếp | Phần GLV cần lịch năm học (#32) |
| GĐ 4, GĐ 5 | Các năm sau | Phụ thuộc tranh, thu âm, nội dung |

---

## 8. Câu hỏi mở cho người duyệt

1. Có đồng ý đưa **phần lõi #108** (PIN, quản lý nhiều hồ sơ) vào GĐ 1 không? ([08](08-gia-dinh.md) §Tóm tắt)
2. Các **ngưỡng** ở §6.1 (40% dùng, 1/3 phụ huynh kể ra hành động) chỉ là đề xuất. Nhóm cần chốt **trước** khi thử nghiệm, để không chỉnh ngưỡng theo kết quả.
3. Giáo xứ nào, 3 lớp nào thử nghiệm? GLV nào phụ trách?
4. Có cần **ý kiến của Ban Giáo lý giáo phận** về việc thử nghiệm trên lớp giáo lý không?
