# 01. Ba hồ sơ lứa tuổi: 🐑 Chiên Con · 🕊️ Chứng Nhân Nhỏ · 🔥 Môn Đệ

> Thuộc thư mục [idea/](README.md). Đây là **khung chung**: mọi tính năng #57–#110 đều đọc hồ sơ của trẻ để quyết định giao diện, cách xưng hô, độ dài phiên và quyền riêng tư.
> Kế hoạch §2 · Quyết định đã chốt số 2: *làm cho cả 3 nhóm tuổi ngay từ đầu, mỗi cấp một trải nghiệm riêng.*

**Nội dung:** 1. Hồ sơ là gì · 2. Ánh xạ hai bộ giáo lý · 3. Chọn hồ sơ · 4. Bảng so sánh · 5. 🐑 Chiên Con · 6. 🕊️ Chứng Nhân Nhỏ · 7. 🔥 Môn Đệ · 8. Chuyển cấp · 9. Nhiều hồ sơ trên một máy · 10. Tóm tắt cho lập trình viên

---

## 1. Hồ sơ là gì

idea.md đã có #14 "Chế độ trẻ em (6–9 tuổi)". Kế hoạch này thay #14 bằng **3 hồ sơ đầy đủ**, vì một em 7 tuổi và một bạn 15 tuổi khác nhau ở mọi thứ: cách đọc, cách nghĩ, nhu cầu riêng tư, vai trò của cha mẹ.

Cần tách bạch hai khái niệm:

| Khái niệm | Trả lời câu hỏi | Ví dụ | Nằm ở đâu |
|---|---|---|---|
| **Lớp / cấp** (`Level`) | Em học **nội dung** gì? | Hồng Ân cấp I, bài 21 | idea.md §1.D |
| **Hồ sơ trải nghiệm** (`AgeProfile`) | App **trò chuyện** với em thế nào? | Icon to, có loa, xưng "con", phụ huynh làm cùng | File này + [11](11-ky-thuat-data-model.md) |

Mặc định mỗi `Level` gắn với một `AgeProfile`. Nhưng phụ huynh được **đổi hồ sơ trải nghiệm mà không đổi nội dung**. Trường hợp điển hình: một bạn 13 tuổi mới học giáo lý để Rước Lễ Lần Đầu. Nội dung là cấp I, nhưng giao diện phải là 🔥, vì bạn ấy sẽ bỏ app ngay nếu thấy giao diện "con nít".

---

## 2. Hai bộ giáo lý → ba hồ sơ

### 2.1 Bảng ánh xạ

| Hồ sơ | Hồng Ân Huấn Giáo (GP. Xuân Lộc) | Giáo lý Hiệp Thông (TGP. TP.HCM) | Đích bí tích / cột mốc |
|---|---|---|---|
| 🐑 **Chiên Con** (6–8) | **Cấp I: Đến Bàn Tiệc Thánh**. 6–8 tuổi, lớp 1–3 văn hóa. Bài mở đầu + 36 bài, 4 phần. | **Thiếu nhi I** (7–9): HT1 *Chúa Giêsu muốn con đến với Chúa* · HT2 *Chúa Giêsu mời con ở lại với Chúa* · HT3 *Con đến và ở lại với Chúa Giêsu* | Xưng tội lần đầu + Rước Lễ Lần Đầu |
| 🕊️ **Chứng Nhân Nhỏ** (9–11) | **Cấp II: Lớn Lên Trong Chúa Thánh Thần**. 9–11 tuổi, lớp 4–6. Bài mở đầu "Em lớn khôn" + 41 bài. | **Thiếu nhi II** (10–12): HT4 *Chúng ta là Dân Thiên Chúa* · HT5 *Chúng ta là môn đệ Chúa Giêsu* · HT6 *Chúng ta là chứng nhân Tin Mừng* | Thêm Sức |
| 🔥 **Môn Đệ** (12–18) | **Cấp III: Sống Đạo**. Thiếu niên (tài liệu nghiên cứu ghi 12–14 tuổi, lớp 7–9). 55 bài / 132 tiết. | **Thiếu niên I** (13–15): *Phúc được làm người · sống với người thân cận · là người tự do* · **Thiếu niên II** (16–18): *Phúc được biết · theo · dấn thân với Chúa Giêsu* | Tuyên hứa Vào Đời / Rước lễ Trọng Thể (ngân hàng 60 câu hỏi–đáp trong [data.json](../assets/raws/data.json)) |

Nguồn: [Thủ bản cấp I](<../.ref/giao-ly/THỦ BẢN ĐẾN BÀN TIỆC THÁNH.docx>), [Thủ bản cấp II](<../.ref/giao-ly/THỦ BẢN LỚN LÊN TRONG CHÚA THÁNH THẦN.docx>), [Thủ bản cấp III](<../.ref/giao-ly/THỦ BẢN SỐNG ĐẠO.docx>), [bộ sách giáo lý hiệp thông](<../.ref/giao-ly/bộ sách giáo lý hiệp thông.docx>), [HƯỚNG DẪN SỬ DỤNG](<../.ref/giao-ly/HƯỚNG DẪN SỬ DỤNG.docx>), [../idea.md](../idea.md) §1.A–B.

### 2.2 Hồ sơ đi theo **chặng bí tích**, không theo năm sinh

Tuổi của hai bộ sách lệch nhau khoảng 1 năm. Quy tắc: **hồ sơ đi theo lớp đang học (chặng bí tích), không theo năm sinh.**

| Trường hợp | Tuổi | Lớp | Hồ sơ | Lý do |
|---|---|---|---|---|
| Em học HT3 (Hiệp Thông năm ba) | 9 | Thiếu nhi I | 🐑 | HT3 là năm dọn mình xưng tội và rước lễ: các buổi gặp gỡ 9–12 về ơn tha thứ (Lc 15; Lc 19,1-10; Ga 8,3-11), 13–24 về Thánh lễ và Mình Máu Chúa |
| Em học HT6 | 12 | Thiếu nhi II | 🕊️ | HT6 có các buổi 1–7 dẫn tới Bí tích Thêm Sức (Cv 19,1-6) |
| Bạn 13 tuổi mới học để Rước Lễ Lần Đầu | 13 | Hồng Ân cấp I | Nội dung cấp I, **giao diện 🔥** | Xem mục 1: đổi trải nghiệm, giữ nội dung |
| Em 8 tuổi đọc giỏi, muốn "giống anh" | 8 | Cấp I | 🐑, có thể bật vài trò chơi 🕊️ | Phụ huynh bật từng tính năng trong khu phụ huynh (#108); lộ trình bí tích vẫn của 🐑 |

### 2.3 Lưu ý về số bài

Số bài trong **thủ bản** và **giáo án** không khớp nhau. Ví dụ:

| Đề tài | Thủ bản | Giáo án |
|---|---|---|
| Tội lỗi (cấp I) | Bài 30 | Bài 17 |
| Điều răn 4: Thảo kính cha mẹ (cấp I) | Bài 21 | Bài 22 |
| Lãnh nhận Bí tích Hòa giải (cấp I) | Bài 31 | Bài 31a–31d (tách 4 buổi) |
| Bí tích Thêm sức (cấp II) | Bài 37 | Bài 36 |

File này ghi **"Thủ bản bài X · GA bài Y"** khi hai số khác nhau. Khi nhập dữ liệu cần một `Lesson.id` bền vững, không phụ thuộc số bài in (câu hỏi mở Q1 ở [README](README.md)).

---

## 3. Chọn hồ sơ cho trẻ

```
Mở app lần đầu
  └─ Nhập mã lớp + mã cá nhân (#48)
       ├─ Có mã  → tra Level → AgeProfile mặc định → hỏi phụ huynh xác nhận
       └─ Chưa có mã (học ở nhà, xứ chưa dùng app)
            → chọn chương trình (Hồng Ân / Hiệp Thông) → chọn lớp → gợi ý hồ sơ theo lớp
            → chưa biết lớp: gợi ý theo năm sinh (chỉ cần năm)
Khu phụ huynh (#108)
  └─ "Đổi trải nghiệm" (không đổi nội dung) · bật/tắt từng tính năng · đổi giờ nhắc
```

- Phụ huynh **luôn** xác nhận lần đầu, vì hồ sơ 🐑 sẽ gửi nhắc tới máy phụ huynh.
- Hồ sơ 🔥 khi tạo xong sẽ hỏi chính bạn trẻ đặt mã riêng và chọn mức chia sẻ (mục 7.6).
- Không thu thập ngày sinh đầy đủ. Chỉ cần lớp, tên gọi, tên thánh. Ngày Rửa Tội và lễ bổn mạng là tùy chọn (dùng cho #89).

---

## 4. Bảng so sánh ba hồ sơ

| | 🐑 Chiên Con (6–8) | 🕊️ Chứng Nhân Nhỏ (9–11) | 🔥 Môn Đệ (12–18) |
|---|---|---|---|
| **Tâm lý lứa tuổi** | Mới biết đọc; nghĩ bằng hình ảnh cụ thể; thích truyện, bài hát, vận động | Đọc tốt; thích sưu tập, thử thách, luật chơi công bằng, anh hùng, làm việc nhóm | Bắt đầu tư duy trừu tượng; tìm bản sắc; hay đặt câu hỏi; cần tự chủ và riêng tư; ghét giao diện "con nít" |
| **Giao diện** | Icon to; mọi chữ đều có nút loa; mỗi màn hình 1 ý; chỉ chạm/kéo, không phải gõ; màu ấm | Kiểu game: bản đồ, album, nhiều màu | Tối giản như app nhật ký/thiền; có chế độ tối; không có nhân vật hoạt hình |
| **Nhập liệu** | Chạm, kéo, nói (không lưu giọng trừ khi phụ huynh bật) | Chạm, gõ ngắn | Gõ, ghi âm, vẽ |
| **Xưng hô / người dẫn dắt** | "con"; Thiên Thần Hộ Thủ nói nhiều, dẫn từng bước | "con"; Thiên Thần chỉ thỉnh thoảng gợi ý; gương mẫu là các thánh trẻ | "bạn"; không có nhân vật; gương mẫu là Chân phước Anrê Phú Yên và các thánh trẻ |
| **Độ dài một phiên** (đề xuất) | ≤ 5 phút; tổng ≤ 15 phút/ngày | ≤ 10 phút; tổng ≤ 25 phút/ngày | ≤ 15 phút; bạn trẻ tự đặt giới hạn |
| **Phút Gặp Chúa (#80)** | 2–3 phút, **phụ huynh làm cùng**. Chọn "Cảm ơn / Xin lỗi / Xin giúp" bằng hình | 3–5 phút, tự làm. Tối có xét mình đơn giản | 5–10 phút. Lectio Divina với Tin Mừng trong ngày; xét mình Examen 5 bước; có nhạc nền yên tĩnh |
| **Lời Chúa (bản theo cấp)** | 1 câu + 1 tranh | 1 đoạn ngắn + 1 câu hỏi | Bản văn phụng vụ đầy đủ + câu hỏi suy niệm |
| **Cách học chính** | Truyện tranh có đọc (#57), bài hát & cử điệu (#58, #59), khám phá nhà thờ (#61), tô màu (#65) | Bản đồ hành hương (#101), dòng thời gian (#60), "Con sẽ làm gì?" (#62), Rung Chuông Vàng (#104), dạy lại cho cha mẹ (#66) | Hộp "Tại sao?" (#67), Lectio Divina (#64), cầu nguyện tưởng tượng (#63), tình huống khó (mạng xã hội, bạn bè, gia đình, tình cảm tuổi mới lớn), dự án phục vụ |
| **Học thuộc cái gì, bằng cách nào** | **Kinh nền tảng:** Dấu Thánh Giá, Lạy Cha, Kính Mừng, Sáng Danh, Ăn Năn Tội. Nghe và đọc lặp lại, chữ biến mất kèm hình (#69, #74) | **Phần Bổn:** 10 Điều Răn, 7 Bí tích, 7 ơn Chúa Thánh Thần, 8 Mối Phúc. Leitner (#68), chữ cái đầu (#70), chơi nhanh 60 giây (#71), mẹo ngón tay (#73), câu Lời Chúa của tuần (#78) | **Học để hiểu hơn là thuộc:** diễn đạt lại bằng lời mình, ôn trộn (#75), ngôi nhà thờ trí nhớ (#79) |
| **Khích lệ** | Vườn Nho (#98), cọng rơm máng cỏ (#92), sticker | Album Thẻ Các Thánh (#100), cấp bậc Hạt Cải (#102), huy hiệu (#103), Giỏ Hoa Thiêng (#99) | Rất nhẹ: thống kê riêng tư (số ngày cầu nguyện), nhật ký đức tin. Không có huy hiệu kiểu trẻ con |
| **Lời nhắc** | Gửi tới **máy phụ huynh**: "Đến giờ cả nhà đọc kinh tối" | Gửi tới trẻ, phụ huynh chỉnh giờ | Trẻ tự đặt; giọng tôn trọng, không ra lệnh |
| **Vai trò phụ huynh** | Đồng hành 100% | Đồng hành một phần: thẻ trò chuyện bữa cơm (#107), "Con làm GLV" (#66) | **Tôn trọng riêng tư:** phụ huynh chỉ thấy *có làm hay không* (nếu bạn trẻ đồng ý), **không xem nội dung** nhật ký hay xét mình |
| **Chuẩn bị bí tích** | Lộ trình theo tuần; xét mình theo tuổi (#10); **tập xưng tội** bằng đóng vai; tập cách rước lễ; đếm ngược (#44) | Tìm hiểu 7 ơn Chúa Thánh Thần; chọn thánh bổn mạng; mỗi tuần 1 nhiệm vụ làm chứng/phục vụ | Ngân hàng hỏi–đáp Tuyên hứa (`data.json`); tìm hiểu ơn gọi; sống đạo giữa đời |

---

## 5. 🐑 Chiên Con (6–8 tuổi)

### 5.1 Chân dung tâm lý

| Mặt | Đặc điểm | Hệ quả thiết kế |
|---|---|---|
| **Nhận thức** | Mới đọc được (lớp 1–3). Nghĩ bằng hình ảnh cụ thể, hiểu theo nghĩa đen. Chú ý được vài phút. Nhớ bằng lặp lại, nhịp điệu, cử động. | Mọi chữ có nút loa. Mỗi màn hình 1 ý. Học thuộc bằng nghe và đọc theo, chữ biến mất dần kèm hình (#69, #74). Bài hát, cử điệu (#58, #59). |
| **Nghĩa đen** | Nghe "Cha ở trên trời" dễ hình dung Chúa ngồi trên mây. Chính thủ bản đã lường trước: GLCG.477 giải thích "ở trên trời" không phải "một nơi nào đó trên không trung". | Tranh minh họa và lời diễn ý phải được GLV duyệt để tránh hình ảnh sai. |
| **Cảm xúc** | Hình ảnh về Thiên Chúa gắn liền với hình ảnh cha mẹ. Dễ lo sợ, dễ mặc cảm. | Luôn trình bày Thiên Chúa là Cha nhân hậu (thủ bản cấp I mở đầu bằng chủ đích: "Thiên Chúa là Cha quyền năng yêu thương"). Không bao giờ dọa. Cây không bao giờ héo. |
| **Luân lý** | Đúng/sai theo luật và theo người lớn. Rất nhạy với khen chê. | Khen hành động cụ thể, không khen "con ngoan đạo". Xét mình bằng hình, không chấm điểm, không lưu (#10). |
| **Xã hội** | Phụ thuộc cha mẹ; thường chưa có máy riêng. | Phút Gặp Chúa **làm cùng phụ huynh**. Nhắc gửi tới máy phụ huynh. Nhiều hồ sơ trên một máy (mục 9). |
| **Đức tin** | Hiệp Thông xác định mục tiêu: *"Nhận biết và yêu mến Chúa Giêsu, nhờ Ngài, nhận biết và yêu mến Chúa Cha và Chúa Thánh Thần (7 tuổi)"*; *"Sống với Chúa Giêsu qua việc cầu nguyện và tham dự thánh lễ…(8 tuổi)"*; *"Ở lại trong tình thương của Chúa Giêsu bằng cách tuân giữ các điều răn của Ngài…(9 tuổi)"* (HƯỚNG DẪN SỬ DỤNG). Giai đoạn 7–9 tuổi là "hướng nội", củng cố "hiệp thông hiếu thảo với Thiên Chúa". | Trọng tâm là **tương quan cá nhân với Chúa Giêsu** và thói quen cầu nguyện gia đình, chưa phải kiến thức. |

### 5.2 Một ngày của em Na

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.
>
> *Để dễ so sánh, mục 5.2, 6.2 và 7.2 kể về ba anh chị em trong cùng một nhà, cùng tuần học chủ đề "Điều răn 4: Thảo kính cha mẹ". Kịch bản chi tiết của các phiên ở [04-phut-gap-chua.md](04-phut-gap-chua.md).*

**Na**, 7 tuổi, tên thánh Maria, học lớp Đến Bàn Tiệc Thánh, còn 23 ngày nữa Rước Lễ Lần Đầu. Na chưa có điện thoại, dùng chung máy của mẹ.

- **6:15 sáng.** Máy mẹ rung nhẹ: *"Phút Gặp Chúa buổi sáng: Na và mẹ cùng dâng ngày mới cho Chúa nhé."* Hai mẹ con ngồi trước bàn thờ gia đình. Na chạm nút to "Gặp Chúa". Thiên Thần Nhỏ chỉ cách làm dấu thánh giá rồi "thổi bong bóng" ba lần cho Na thở chậm. Hiện ra bức tranh Chúa Giêsu nhỏ phụ thánh Giuse làm mộc. Mẹ đọc câu Lời Chúa. Na chạm hình "Cảm ơn" và nói: "Con cảm ơn Chúa vì có mẹ." Việc lành hôm nay: Na chọn hình "dọn chén bát". Màn hình hiện: *"Hôm nay đủ rồi, con đi học nhé!"* Tất cả mất hơn 2 phút.
- **Cả ngày ở trường.** App im lặng (giờ học).
- **18:30, bữa cơm.** Na nhớ việc lành, tự dọn chén. Mẹ khen. Lời khen này đến từ mẹ, không phải từ app.
- **20:00, đánh răng xong.** Máy mẹ báo: *"Đến giờ cả nhà đọc kinh tối."* Cả nhà quây quần, anh Tín xướng kinh (#106). Sau đó Na làm phần của mình với mẹ trong 3 phút:
  - Chọn hình "Hôm nay con vui vì…": bạn cho mượn bút màu.
  - "Con chưa ngoan khi…": giành điều khiển ti vi với anh Tín. Na thưa nhỏ với Chúa. Mẹ không hỏi thêm. App không lưu lại.
  - "Con đã dọn chén chưa?" Na chạm "Rồi!", và một bông hoa nở trên cây nho của Na (#98).
  - Ba thẻ trước giờ ngủ (#77) với chữ biến mất dần.
  - Bố vẽ dấu thánh giá trên trán Na (#109). Màn hình tối dần: *"Chúc con ngủ ngon."*

**Tổng thời gian Na nhìn màn hình: khoảng 6 phút.** Những việc quan trọng (dọn chén, kinh tối, dấu thánh giá của bố) đều xảy ra ngoài đời.

### 5.3 Màn hình chính

```
┌──────────────────────────────────────┐
│ Chào Na!          [loa]  [đổi bé]    │
├──────────────────────────────────────┤
│                                      │
│      (Thiên Thần Nhỏ vẫy tay)        │
│   "Mình cùng gặp Chúa nhé!" [loa]    │
│                                      │
│  ┌──────────────────────────────┐    │
│  │     [ GẶP CHÚA ]  2 phút     │    │
│  │      nút to, có hình nến     │    │
│  └──────────────────────────────┘    │
│                                      │
│   [Vườn Nho]          [Truyện]       │
│   tưới 4/7 ngày       Kinh Thánh     │
│                                      │
│   [Hát kinh]          [Tô màu]       │
│                                      │
├──────────────────────────────────────┤
│  Còn 23 ngày đến Rước Lễ Lần Đầu     │
│                     [ổ khóa Bố mẹ]   │
└──────────────────────────────────────┘
```

- Chỉ **5 nút** lớn. Nút "Gặp Chúa" luôn to nhất.
- `[loa]` đọc to mọi chữ trên màn hình (`flutter_tts` hoặc giọng GLV thu sẵn).
- "Vườn Nho: tưới 4/7 ngày" đếm **theo tuần**, không có chuỗi ngày liên tục.
- Đếm ngược bí tích (#44) chỉ hiện khi phụ huynh nhập ngày.
- `[ổ khóa Bố mẹ]` mở khu phụ huynh (#108) bằng PIN.
- Không có: bảng xếp hạng, thông báo đỏ, cuộn vô tận, nút mua.

### 5.4 Lộ trình chuẩn bị Hòa Giải + Rước Lễ Lần Đầu

Đếm ngược từ ngày Rước Lễ Lần Đầu (T0) do phụ huynh hoặc GLV nhập (#44). Cột "Ngoài đời" chép **nguyên văn** mục *Thực hành* trong giáo án cấp I. Thứ tự và số tuần là gợi ý: GLV chỉnh theo lịch giáo xứ trong Sheet.

| Tuần | Bài (Thủ bản · GA) | Hỏi–đáp trọng tâm | Trong app | Ngoài đời (Thực hành, GA cấp I) |
|---|---|---|---|---|
| T−12 | Bài 28 Bí tích Rửa tội · GA 29 | GLCG.204, 205 | Phụ huynh nhập **ngày Rửa Tội** (#89); xem ảnh ngày ấy; truyện Chúa Giêsu chịu phép Rửa (#57) | "Hãnh diện được làm con Chúa, em luôn cố gắng sống tốt với mọi người." |
| T−11 | Bài 29 Bí tích Hòa giải · GA 30 | GLCG.237, 238 | Truyện tranh *người con trở về* (Lc 15), câu Lời Chúa của tuần Lc 15,21 (#78) | "Khi lỡ phạm tội, em biết nhận lỗi." |
| T−10 | Bài 30 Tội lỗi · GA 17 | GLCG.321, **329** | Trò chơi phân loại "việc tốt / việc chưa tốt" bằng hình. Kết bài luôn bằng GLCG.329: *"Chúa hằng tỏ lòng từ bi thương xót và sẵn sàng tha thứ cho những người thật lòng sám hối ăn năn."* | "Em quyết tâm không làm điều xấu." |
| T−9 | Bài 31 Lãnh nhận BT Hòa giải (1) Xét mình · GA 31a | GLCG.243, 244 | Bật phần xét mình bằng hình ở bản tối của Phút Gặp Chúa (#80). Bản xét mình theo tuổi (#10), **không lưu** | "Em tập xét mình mỗi tối trước khi đi ngủ." |
| T−8 | (2) Ăn năn dốc lòng chừa · GA 31b | GLCG.245 | Học thuộc **Kinh Ăn Năn Tội** bằng chữ biến mất dần (#69) | "Mỗi khi lỡ phạm tội, em ăn năn tội ngay". |
| T−7 | (3) Xưng tội · GA 31c | GLCG.246, 247 | **Tập xưng tội theo 5 ngón tay** (xem bên dưới) | "Khi làm buồn lòng ai, em đến xin lỗi ngay." |
| T−6 | (4) Đền tội · GA 31d | GLCG.248 | "Việc lành hôm nay" trong Phút Gặp Chúa nối với ý đền tội | "Mỗi ngày làm một việc lành để đền tội." |
| T−5 | **Xưng tội lần đầu** (theo lịch giáo xứ; có thể kèm nghi thức sám hối chung, phụ trương GA 31b) | Ôn 243–248 | Danh sách chuẩn bị cho **phụ huynh** (giờ, nơi, áo, đến sớm). Sau khi xưng tội: một màn hình mừng riêng, không ghi gì về nội dung | — |
| T−4 | Bài 32 Bí tích Thánh Thể · GA 32 | GLCG.221, 222, 224 | Khám phá nhà thờ (#61): nhà tạm, đèn chầu | "Em quyết tâm sống trong sạch, để xứng đáng rước Mình Thánh Chúa." |
| T−3 | Bài 33 Thánh lễ · GA 33 | GLCG.229, 231 | Sơ đồ hai phần Thánh lễ; câu Lời Chúa của tuần Lc 22,19 | "Em sốt sắng tham dự Thánh lễ." |
| T−2 | Bài 34 Rước lễ · GA 34 | GLCG.234, 235 | **Tập cách rước lễ** bằng hình động (#59) theo hướng dẫn của giáo xứ; nhắc điều kiện rước lễ trong GLCG.234 | "Em luôn giữ linh hồn sạch tội để đáng Chúa ngự vào lòng." |
| T−1 | Tĩnh tâm *"Đến với Chúa là Cha yêu thương"* (phụ trương GA, 3 ngày); xưng tội trước ngày lễ | Ôn toàn bộ | Đếm ngược hằng ngày (#44); chuẩn bị **Giỏ Hoa Thiêng** để dâng (#99) | Bài làm GA 34: "Lạy Chúa, con ước ao Chúa ngự vào lòng con." |
| **T0** | **Rước Lễ Lần Đầu** + giờ chầu tạ ơn (phụ trương GA) | — | Dâng giỏ hoa; ảnh ngày lễ vào album (lưu trong máy); chứng nhận nhỏ (#105) | — |
| T+1 → T+4 | Bài 35–36 Kinh Lạy Cha | GLCG.475–485 | Huy hiệu "4 tuần đi lễ liền" (#103); xét mình tối tiếp tục | GA 35: "Khi thức dậy buổi sáng, em đọc kinh Lạy Cha". |

**Đối chiếu Hiệp Thông (HT3):** buổi 9 *Con làm mất lòng Chúa khi không sống như Chúa dạy (Lc 15,1-19)* · 10 *Con hối hận và xin Chúa thứ tha (Lc 15,20-24)* · 11 *Con thú nhận tội lỗi (Lc 19,1-10)* · 12 *Con đón nhận lòng thương xót và ơn tha thứ của Thiên Chúa (Ga 8,3-11)* · 13–24 về Thánh lễ và Mình Máu Chúa. App dùng cùng khung tuần ở trên, thay cột "Bài".

**Tập xưng tội theo 5 ngón tay.** Nguyên văn GA 31c (GLV giơ từng ngón tay):

> 1. Thưa cha, con xưng tội lần đầu (các lần sau : thưa cha, con đã xưng tội.... tháng).
> 2. Con xưng tội trọng : ....
> 3. Con xưng tội nhẹ : ....
> 4. Con xưng hết.
> 5. Amen - Con cám ơn cha.

Quy tắc khi đưa vào app:

- Màn hình là một bàn tay; chạm từng ngón để nghe và nói theo câu tương ứng. Nối với mẹo ngón tay (#73).
- Phần "tội" chỉ dùng **ví dụ của một nhân vật hư cấu**. App **không bao giờ** có ô cho trẻ nhập hay nói tội thật. Không ghi âm, không lưu.
- **Không mô phỏng lời tha tội.** Bước 5 chỉ hiện chữ "(Cha đọc lời tha tội. Con làm dấu thánh giá và thưa «Amen».)". *Cần cha xứ duyệt quy tắc này.*
- Cuối buổi luôn có câu trấn an trong GA 31c: lỡ quên tội vì run thì *"Chúa vẫn tha cả tội ấy cho em"* (GA giải thích thêm: nếu quên tội trọng thì lần xưng tội sau xưng ra).
- Công thức xưng tội có thể khác nhau tùy giáo xứ. GLV chỉnh được nội dung 5 ngón tay trong Sheet.

### 5.5 Ví dụ một bài thật: Bài 35 Kinh Lạy Cha (cấp I)

**Dữ liệu gốc** (Thủ bản cấp I, bài 35; GA cấp I, bài 35):

- **Lời Chúa:** “Anh em hãy cầu nguyện như thế này : Lạy Cha chúng con là Đấng ngự trên trời …” (Mt 6, 9)
- **Hỏi–đáp:**
  - H. Nhờ ai mà ta dám đến gần Thiên Chúa là Cha ? (GLCG.475) — Nhờ Chúa Giê-su, Con Thiên Chúa làm người, mà ta dám đến với Thiên Chúa là Cha.
  - H. Khi nói “Cha chúng con”, ta phải hiểu và sống thế nào ? (GLCG.476) — Ta phải hiểu Thiên Chúa là Cha chung của tất cả mọi người và mọi người là anh em với nhau, do đó ta phải yêu thương phục vụ nhau.
  - H. Lời kinh “Lạy Cha chúng con ở trên trời” có ý nghĩa gì ? (GLCG.477) — Lời kinh ấy không có nghĩa là Thiên Chúa ngự một nơi nào đó trên không trung nhưng có nghĩa là Người đầy uy nghi cao cả và nơi Người ngự chính là nhà ta, là quê hương đích thực ta đang tiến về.
- **Thực hành (GA):** "Khi thức dậy buổi sáng, em đọc kinh Lạy Cha". Kèm câu chuyện thánh nữ Tê-rê-sa khi còn bé.
- **Bài làm ở nhà (GA):** "Em ghi lại và đóng khung thật đẹp câu : Lạy Cha chúng con ở trên trời."
- **Kinh cần thuộc:** Kinh Lạy Cha (nguyên văn trong mục "Những kinh cần thuộc" của thủ bản cấp I).

**Một tuần trong app:**

| Ngày | Phút Gặp Chúa (#80) | Học (≤ 5 phút) | Ngoài đời |
|---|---|---|---|
| CN (sau giờ giáo lý) | Lời Chúa tuần: Mt 6,9 kèm tranh Chúa Giêsu dạy các môn đệ | Truyện tranh có đọc (#57); nghe Kinh Lạy Cha theo cung kinh (#58) | Đi lễ, đọc Kinh Lạy Cha cùng cộng đoàn |
| T2 | Sáng: đọc Kinh Lạy Cha cùng phụ huynh (có chữ) | Chữ biến mất dần, lượt 1 (#69) | Đọc Kinh Lạy Cha khi thức dậy |
| T3 | Như trên | Lượt 2; tô màu khung chữ "Lạy Cha chúng con ở trên trời" (#65, bài làm của GA) | Treo tranh tô màu ở bàn thờ gia đình |
| T4 | Như trên | GLCG.475 gắn hình (#74); lượt 3 | — |
| T5 | Việc lành từ GLCG.476 ("Cha chung… anh em với nhau"): cho em mượn đồ chơi | Lượt 4 | Chia sẻ đồ chơi |
| T6 | Như trên | Nghe câu chuyện thánh Tê-rê-sa (giọng GLV thu sẵn) | — |
| T7 | Tối: 3 thẻ, trong đó có GLCG.477 kèm tranh "nhà ta, quê hương" | Lượt 5: đọc thuộc cho bố mẹ nghe; nếu phụ huynh bật thì ghi âm lại (#72) | Cả nhà nghe Na đọc thuộc |

Chi tiết 5 lượt chữ biến mất của Kinh Lạy Cha ở [03-ky-thuat-ghi-nho.md](03-ky-thuat-ghi-nho.md).

---

## 6. 🕊️ Chứng Nhân Nhỏ (9–11 tuổi)

### 6.1 Chân dung tâm lý

| Mặt | Đặc điểm | Hệ quả thiết kế |
|---|---|---|
| **Nhận thức** | Đọc tốt (lớp 4–6). Tư duy logic với sự vật cụ thể: phân loại, sắp xếp, so sánh. Thích luật chơi rõ ràng và công bằng. | Trò chơi có luật: hộp thẻ Leitner (#68), chơi nhanh 60 giây (#71), dòng thời gian (#60), bản đồ (#101). |
| **Động lực** | Thích **sưu tập**, thử thách, thấy mình tiến bộ ("mình làm được"). | Album Thẻ Các Thánh (#100), cấp bậc Hạt Cải (#102), huy hiệu cột mốc (#103). Mọi thứ mở bằng việc học hay việc làm, **không** ngẫu nhiên. |
| **So sánh** | Bắt đầu so mình với bạn; dễ tự ti hoặc khoe. | Chỉ thi đua **kiến thức theo đội** trên lớp (#104). Không bao giờ thi đua việc đạo đức. |
| **Xã hội** | Hiệp Thông ghi: tâm sinh lý chuyển **"từ hướng nội (7-9) chuyển sang hướng ngoại (10-12)"**, "phát triển tính xã hội". Thích nhóm, thích anh hùng. | Gương mẫu là các thánh trẻ. Nhiệm vụ làm chứng/phục vụ mỗi tuần. "Con làm GLV" (#66). |
| **Đức tin** | Thủ bản cấp II: chương trình giúp *"từng bước chuẩn bị lãnh nhận Bí tích Thêm sức để trở nên chứng nhân trung thành của Chúa Kitô"*. Hiệp Thông: phát triển "chiều kích cộng đoàn của đức tin hay hiệp thông huynh đệ trong Giáo Hội (10-12)". | Từ "được nhận" (cấp I) sang "được sai đi": mỗi tuần 1 việc làm chứng nhỏ. |
| **Thiết bị** | Thường dùng máy tính bảng chung hoặc máy cũ của bố mẹ; vài em 11 tuổi đã có máy riêng. | Tự làm Phút Gặp Chúa; nhắc gửi tới trẻ nhưng phụ huynh chỉnh giờ. |

### 6.2 Một ngày của em Tín

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.

**Tín**, 10 tuổi, tên thánh Giuse, anh của Na, học lớp Lớn Lên Trong Chúa Thánh Thần, còn 6 tuần nữa lãnh Bí tích Thêm Sức. Tín dùng máy tính bảng của gia đình.

- **6:20 sáng.** Tín tự mở Phút Gặp Chúa (4 phút). Lời Chúa hôm nay là Xh 20,12, kèm một câu hỏi: *"Hôm nay 'thờ kính' bố mẹ cụ thể là làm gì?"* Thiên Thần chỉ hiện một lần, giải thích chữ "thờ kính" (#54). Nhiệm vụ trong ngày: **"Vâng lời ngay lần đầu được nhờ."**
- **17:00, đi học về.** Tín mở app 8 phút: 5 thẻ trong hộp Leitner (7 ơn Chúa Thánh Thần), một ván chơi nhanh 60 giây, đọc hạnh thánh hôm nay để mở thẻ mới trong album. App báo: *"Đủ rồi, ra chơi thôi!"* Phiên tự đóng.
- **18:30, bữa cơm.** Thẻ trò chuyện (#107) mời Tín "làm GLV" (#66). Tín đố bố câu GLCG.397. Bố quên ý thứ ba, cả nhà cười.
- **19:00.** Mẹ nhờ Tín trông em Na. Tín đang muốn chơi, nhưng nhớ nhiệm vụ nên làm ngay.
- **20:15.** Phút Gặp Chúa tối: xét mình ngắn, đánh dấu nhiệm vụ đã làm. Một bông hoa thiêng vào giỏ, dành để dâng trong ngày Thêm Sức (#99). Ba thẻ trước giờ ngủ (#77).

### 6.3 Màn hình chính

```
┌──────────────────────────────────────┐
│ Tín · Giuse          Mầm -> Cây non  │
├──────────────────────────────────────┤
│  BẢN ĐỒ HÀNH HƯƠNG · CẤP II          │
│  Bêlem ●──●──● Nadarét ──○──○ ...    │
│         b.22 b.23 [b.24]             │
│  Chặng cuối: Thêm Sức (còn 6 tuần)   │
├──────────────────────────────────────┤
│  [ Phút Gặp Chúa · 4 phút ]          │
├──────────────────────────────────────┤
│  Hộp thẻ        5 thẻ chờ lên ngăn   │
│  Album thánh    37 thẻ               │
│  Nhiệm vụ tuần  Vâng lời ngay        │
│  Giỏ hoa        12 bông              │
├──────────────────────────────────────┤
│  [Chơi 60 giây] [Con làm GLV]        │
└──────────────────────────────────────┘
```

- Bản đồ hành hương (#101) là trục chính. Mỗi bài là một chặng; điểm cuối là Thêm Sức.
- Cấp bậc Hạt Cải (#102) ở góc trên: lên bậc theo **số câu đã thuộc và số tuần cầu nguyện**, không theo điểm thi.
- "Album thánh 37 thẻ" chỉ đếm số đã mở, không có "còn thiếu 80 thẻ" để tránh áp lực.
- Thiên Thần không có mặt thường trực ở màn hình chính; chỉ xuất hiện khi trẻ chạm vào từ khó hoặc lần đầu dùng một tính năng.

### 6.4 Lộ trình chuẩn bị Thêm Sức

Đếm ngược từ ngày Thêm Sức (T0). Cột cuối chép nguyên văn *Thực hành / Bài làm* trong giáo án cấp II.

| Tuần | Bài (Thủ bản · GA) | Hỏi–đáp trọng tâm | Trong app | Ngoài đời (GA cấp II) |
|---|---|---|---|---|
| T−10 | Bài mở đầu "Em lớn khôn"; ôn ơn Rửa Tội (Hiệp Thông HT6 buổi 1–3) | GLCG.372 | Kỷ niệm ngày Rửa Tội (#89); bản đồ hiện chặng cuối "Thêm Sức" | — |
| T−9 | Bài 09 Chúa Thánh Thần | GLCG.101, 106, **320** | 7 thẻ "7 ơn Chúa Thánh Thần" vào hộp Leitner (#68); chữ cái đầu (#70) | "Trước khi bắt đầu một công việc, em sốt sắng xin Chúa Thánh Thần thánh hóa." |
| T−8 | 7 ơn (phần 1): khôn ngoan, hiểu biết, thông minh, biết lo liệu | GLCG.320 | Mỗi ngày 1 ơn kèm 1 tình huống "ơn này trong đời con" (GLV soạn); chơi nhanh 60 giây (#71) | Nhiệm vụ làm chứng của tuần |
| T−7 | 7 ơn (phần 2): sức mạnh, đạo đức, biết kính sợ Thiên Chúa; **chọn thánh bổn mạng** | GLCG.320 | Album: mở thẻ đặc biệt của thánh bổn mạng (#100) | Hỏi bố mẹ vì sao đặt tên thánh cho con |
| T−6 | Bài 37 Bí tích Thêm sức · GA 36 | GLCG.215–219 | Sơ đồ nghi thức theo GLCG.217: đặt tay · xức dầu trên trán với lời “Hãy lãnh nhận ấn tín ơn Chúa Thánh Thần” · chúc bình an | Bài làm: trình bày thật đẹp câu “Lạy Chúa Thánh Thần, xin Ngài ngự đến” |
| T−5 | **Người đỡ đầu** (phụ trương B của GA cấp II: điều kiện, nhiệm vụ) | GLCG.219 ("cần có người đỡ đầu") | Thẻ gợi ý 3 câu hỏi để trò chuyện với người đỡ đầu | Gặp người đỡ đầu |
| T−4 | Bài 38 Sống Bí tích Thêm sức · GA 37 | GLCG.220, 333 | "Con sẽ làm gì?" (#62): tình huống làm chứng ở trường | "Em quyết tâm học tập chuyên chăm để xây dựng trần thế nên tốt đẹp hơn." |
| T−3 | Bài 39 Hoạt động tông đồ · GA 38 | GLCG.126 | Nhiệm vụ phục vụ (vd. dạy em nhỏ làm dấu thánh giá) | "Em quyết tâm động viên bạn em tham dự các giờ giáo lý để biết giới thiệu Chúa cho người khác." |
| T−2 | Bài 40–41 Việc cầu nguyện, Đời sống cầu nguyện | GLCG.442, 443, 461 | Thuộc **Kinh Đức Chúa Thánh Thần** (thủ bản cấp I) bằng #69/#70 | GA 40: "…luôn kết thúc ngày sống bằng kinh tối nhé." |
| T−1 | Tĩnh tâm khối Thêm Sức (phụ trương A); xưng tội; tập nghi thức (phụ trương C) | Ôn | Đếm ngược hằng ngày (#44) | — |
| **T0** | **Thánh lễ Thêm Sức** | — | Dâng Giỏ Hoa Thiêng (#99); chứng nhận nhỏ (#105) | — |
| Sau T0 | Tiếp tục "mỗi tuần 1 nhiệm vụ làm chứng/phục vụ" | — | Bản đồ mở phần "sau Thêm Sức" | — |

**Đối chiếu Hiệp Thông (HT6):** buổi 1 *Chúng ta được làm con Thiên Chúa nhờ Bí tích Rửa tội (Lc 3,21-22)* → buổi 2–3 về việc được tháp nhập vào Đức Kitô và vào Hội Thánh → buổi 4–6 về ơn Thêm Sức giúp sống trọn ơn làm con, gắn bó với Chúa Giêsu và Hội Thánh → buổi 7 *Chúng ta lãnh nhận Bí tích Thêm sức (Cv 19,1-6)*.

### 6.5 Ví dụ một bài thật: Bài 09 Chúa Thánh Thần (cấp II)

**Dữ liệu gốc** (Thủ bản cấp II, bài 09; GA cấp II, bài 9):

- **Lời Chúa:** “Ông Gio-an còn làm chứng :“Tôi đã thấy Thần Khí tựa chim bồ câu từ trời xuống và ngự trên Người” (Ga 1,32)
- **Hỏi–đáp:** GLCG.101, 106, 107, 108, 320, 109. Câu trọng tâm để học thuộc:
  - H. Ta còn được hưởng những ơn nào của Chúa Thánh Thần nữa không ? (GLCG.320) — Ta còn được nâng đỡ bởi bảy ơn Chúa Thánh Thần : – Một là ơn khôn ngoan, – Hai là ơn hiểu biết, – Ba là ơn thông minh, – Bốn là ơn biết lo liệu, – Năm là ơn sức mạnh, – Sáu là ơn đạo đức, – Bảy là ơn biết kính sợ Thiên Chúa.
  - H. Ta phải sống với Chúa Thánh Thần thế nào ? (GLCG.109) — Ta phải tin kính, thờ phượng, cầu xin Chúa Thánh Thần và vâng theo ơn Người soi sáng, cùng tôn trọng hồn xác ta là đền thờ của Người.
- **Thực hành (GA):** "Trước khi bắt đầu một công việc, em sốt sắng xin Chúa Thánh Thần thánh hóa." Dẫn bằng câu chuyện thánh Phanxicô Xaviê và em bé gặp chó dữ.
- **Bài làm ở nhà (GA):** "Em hãy vẽ hình mình đang đội mũ triều thiên."

**Một tuần trong app:**

| Ngày | Phút Gặp Chúa (#80) | Học (≤ 10 phút) | Ngoài đời |
|---|---|---|---|
| CN | Lời Chúa tuần: Ga 1,32 + câu hỏi "Chim bồ câu gợi cho con điều gì?" | Đố trước khi học (#76): 3 câu về Chúa Thánh Thần | Đi lễ; để ý lúc cả nhà thờ đọc "Tôi tin kính Đức Chúa Thánh Thần" |
| T2 | Sáng: thêm lời xin ngắn trước giờ học | 7 thẻ "7 ơn" vào ngăn 1 hộp Leitner (#68) | Trước khi làm bài tập, xin Chúa Thánh Thần (Thực hành GA) |
| T3 | Như trên | Chữ cái đầu cho danh sách 7 ơn (#70) | — |
| T4 | Nhiệm vụ: giúp một bạn hiểu bài | Chơi nhanh 60 giây: nối ơn với tình huống (#71) | Làm nhiệm vụ |
| T5 | Như trên | GLCG.109 với hình "đền thờ" (#74) | — |
| T6 | Tối: 3 thẻ | Vẽ "mình đang đội mũ triều thiên" (#65, bài làm GA); lưu trong máy, có thể gửi ảnh cho phụ huynh | — |
| T7 | Tối: 3 thẻ | "Con làm GLV" (#66): đố bố mẹ 7 ơn | Bữa cơm đố vui |

---

## 7. 🔥 Môn Đệ (12–18 tuổi)

### 7.1 Chân dung tâm lý

| Mặt | Đặc điểm | Hệ quả thiết kế |
|---|---|---|
| **Nhận thức** | Bắt đầu tư duy trừu tượng; hỏi "tại sao" và "có thật không". Tài liệu nghiên cứu Hồng Ân viết cấp III dành cho *"các học viên đang bước vào tuổi dậy thì, một giai đoạn của những thắc mắc và hình thành căn tính"*. | Hộp "Tại sao?" (#67) trả lời dựa trên GLHTCG và YouCat, có người duyệt. **Học để hiểu hơn là thuộc.** |
| **Bản sắc** | Tìm "mình là ai"; nhạy cảm với sự giả tạo; muốn được đối xử như người lớn. | Xưng "bạn". Giao diện tối giản, không nhân vật hoạt hình, không huy hiệu kiểu trẻ con. Ngôn ngữ thật, không giảng đạo. |
| **Tự chủ & riêng tư** | Cần không gian riêng; dễ phản kháng khi bị kiểm soát. | Tự đặt giờ nhắc. Nhật ký có khóa riêng (#84). Phụ huynh chỉ thấy *có làm hay không*, và chỉ khi bạn trẻ đồng ý. |
| **Xã hội** | Bạn bè và mạng xã hội ảnh hưởng mạnh; tình cảm tuổi mới lớn; căng thẳng với cha mẹ. | Tình huống khó (#62) về mạng xã hội, bạn bè, gia đình, tình cảm. Dự án phục vụ. |
| **Đức tin** | Cấp III là bước "chuyển dịch từ học đạo sang sống đạo" (tài liệu nghiên cứu). Thủ bản Sống Đạo nêu nhịp: **"Từ cuộc sống – Lên tới Chúa – Trở về cuộc sống"**; giáo án cấp III cũng chia mỗi bài theo ba phần đó. | Phút Gặp Chúa của 🔥 đi đúng nhịp này: Lectio buổi sáng (lên tới Chúa → sống), Examen buổi tối (nhìn lại cuộc sống dưới ánh sáng Lời Chúa). Gương mẫu: Chân phước Anrê Phú Yên, thầy giảng trẻ (xem [09](09-noi-dung-viet-nam.md)). |
| **Thiết bị** | Phần lớn có máy riêng. | Widget "Lời Chúa hôm nay" (#81) thay cho thông báo. |

### 7.2 Một ngày của bạn Vy

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.

**Vy**, 15 tuổi, tên thánh Anna, chị cả của Tín và Na, học lớp Sống Đạo, chuẩn bị Tuyên hứa Vào Đời. Vy có điện thoại riêng.

- **6:00, tắt báo thức.** Widget trên màn hình chính hiện: *"…trở về Na-da-rét và hằng vâng phục các ngài." (Lc 2,51)*. Không có thông báo nào.
- **6:40, trên xe buýt.** Vy đeo tai nghe, mở Lectio Divina 7 phút với nhạc nền (bỏ qua phần ôn thẻ): đọc, nghĩ, thưa, sống. Vy chọn việc của ngày: *"Thưa gửi khi ra khỏi nhà và khi về."*
- **Giờ học.** App im lặng.
- **17:30.** Vy cãi nhau với mẹ về giờ dùng điện thoại. Vào phòng, Vy mở Hộp "Tại sao?" và chọn câu *"Vâng lời cha mẹ có nghĩa là không được có ý kiến riêng?"*. Câu trả lời trích GLCG.397: *"tôn kính, biết ơn và vâng lời cha mẹ trong những điều chính đáng"*, gợi ý cách trò chuyện, và cuối cùng ghi: *"Nếu bạn muốn hỏi sâu hơn, hãy hỏi GLV hoặc cha xứ."*
- **19:00.** Vy chủ động nói chuyện lại với mẹ. App không biết chuyện này, và cũng không cần biết.
- **20:30.** Examen 7 phút. Vy viết hai dòng vào nhật ký (mở bằng vân tay). Thống kê riêng hiện *"Tuần này: 5/7 tối"*. Mẹ chỉ thấy *"Vy đã cầu nguyện 5 ngày tuần này"* vì Vy đã đồng ý chia sẻ. Mẹ không thấy nội dung.

### 7.3 Màn hình chính

```
┌──────────────────────────────────────┐
│ Thứ Ba · Mùa Thường Niên             │
│                                      │
│   "...trở về Na-da-rét và hằng       │
│    vâng phục các ngài."              │
│                         Lc 2,51      │
│                                      │
│   ( Sáng )  ( Tối )                  │
│   [ Bắt đầu · 7 phút ]               │
│                                      │
│   Tuần này: 4/7 ngày                 │
├──────────────────────────────────────┤
│   Nhật ký [khóa]   Tại sao?   Học    │
└──────────────────────────────────────┘
```

- Màu nền theo mùa phụng vụ (#97) ở dạng rất nhẹ (một vạch màu), có chế độ tối.
- Câu Lời Chúa là trung tâm. Không có nhân vật, không có điểm.
- "Tuần này: 4/7 ngày" chỉ bạn trẻ thấy, trừ khi bạn ấy bật chia sẻ.
- "Học" mở ngân hàng hỏi–đáp Tuyên hứa, Lectio, tình huống khó, ôn trộn.

### 7.4 Lộ trình chuẩn bị Tuyên hứa Vào Đời / Rước lễ Trọng Thể

Ngân hàng [data.json](../assets/raws/data.json) có 60 câu hỏi–đáp. Câu 1 định nghĩa (nguyên văn): *"Rước lễ Trọng Thể (hay còn gọi là Rước lễ Bao Đồng hay Tuyên hứa Dấn thân, Tuyên hứa vào đời) là một nghi thức cử hành việc Tuyên xưng Đức Tin chân thành cách trọng thể, qua đó thể hiện lòng trung thành với Thiên Chúa và Giáo Hội, sẵn sàng dấn thân, góp phần xây dựng Giáo Hội và làm chứng cho Thiên Chúa."* Câu 2 nhấn mạnh đây là dịp tuyên xưng *"cá vị do chính ta xác tín, không do bị ép buộc"*. Vì vậy lộ trình 🔥 đặt trọng tâm vào **hiểu và xác tín**, không chỉ thuộc.

| Tuần | Câu `data.json` | Bài Sống Đạo liên quan (ước lượng, GLV hiệu chỉnh) | Trong app |
|---|---|---|---|
| T−12 | 1–2: Ý nghĩa Rước lễ Trọng Thể | — | Viết riêng (nhật ký khóa): "Vì sao tôi muốn tuyên hứa?" |
| T−11 | 3–8: Nhận biết Thiên Chúa, mạc khải, Thánh Kinh | Bài 1–4 | Lectio mỗi sáng (#64); mỗi câu: "diễn đạt lại bằng lời của bạn" |
| T−10 | 9–13: Đức tin, quan phòng, con người, tội tổ tông | Bài 5–9 | Hộp "Tại sao?" (#67) theo chủ đề |
| T−9 | 14–19: Chúa Giêsu, mầu nhiệm Vượt Qua, Phục Sinh | Bài 10–13 | Dòng thời gian (#60) |
| T−8 | 20–26: Chúa Thánh Thần, Hội Thánh, hiệp thông các thánh | Bài 14–19 (bài 18: Lịch sử Hội Thánh tại Việt Nam, có thầy Anrê Phú Yên) | Truyện Anrê Phú Yên (#57 bản 🔥, xem [09](09-noi-dung-viet-nam.md)) |
| T−7 | 27–33: Phụng vụ, Rửa tội, Thêm sức, Thánh Thể | Bài 20–24 | Ôn trộn (#75) |
| T−6 | 34–39: Thống hối, Xức dầu, Truyền chức, Hôn phối, Á bí tích | Bài 25–29 (bài 28 Ơn kêu gọi) | Tìm hiểu ơn gọi. Bài làm GA 28: "Viết một lời cầu nguyện cho ơn gọi Tu trì, hay cho chính mình." |
| T−5 | 40–45: Phẩm giá, tự do, trách nhiệm, lương tâm | Bài 30–33 | Tình huống khó (#62): mạng xã hội, áp lực bạn bè |
| T−4 | 46–52: Nhân đức, tội, các tội nghịch đức tin–cậy–mến | Bài 34–36 | Examen tối đầy đủ |
| T−3 | 53–60: Cầu nguyện, Kinh Lạy Cha | Bài 53–54 | Thử 3 cách cầu nguyện (mục 7.5) |
| T−2 | Ôn trộn cả 60 câu | Bài 37–39 (con người và xã hội) | Chọn một **dự án phục vụ** nhỏ |
| T−1 | — | — | Tĩnh tâm, xưng tội; viết "lời tuyên xưng của tôi" (nhật ký khóa) |
| **T0** | **Tuyên hứa / Rước lễ Trọng Thể** | — | Chứng nhận nhỏ (#105), bản trang nhã |
| Sau T0 | — | — | Sống đạo giữa đời: dự án phục vụ hằng tháng; gương Anrê Phú Yên |

### 7.5 Ví dụ một bài thật: Bài 54 Đời sống cầu nguyện (cấp III)

**Dữ liệu gốc** (Thủ bản cấp III, bài 54; GA cấp III, bài 54):

- **Lời Chúa (thủ bản):** “Đức Giê-su đáp : chính Thầy là con đường, là sự thật và là sự sống. Không ai đến với Chúa Cha mà không qua Thầy” (Ga 14, 6). *Lưu ý: giáo án dùng câu khác (Mt 6,7-8). App cần chọn một câu chính (câu hỏi mở Q1/Q2 ở README).*
- **Hỏi–đáp:** GLCG.455, 460, 461, 462, 467, 468, 469. Ba câu gần với thắc mắc của tuổi teen:
  - H. Có mấy cách cầu nguyện ?(GLCG.462) — Có nhiều cách cầu nguyện nhưng người ta hay dùng những cách thức sau đây là khẩu nguyện, trí nguyện và tâm nguyện.
  - H. Khi cầu nguyện, ta thường gặp những khó khăn nào ?(GLCG.468) — Khi cầu nguyện, ta thường gặp sự khô khan, chia trí và nguội lạnh. Để chữa trị, ta cần phải có đức tin, lòng khiêm tốn, tỉnh thức và ước muốn trở về cùng Chúa.
  - H. Ta phải làm gì khi cầu nguyện mãi mà không được Chúa nhận lời ?(GLCG.469) — Ta phải đặt trọn niềm tín thác vào Chúa, và kiên trì cầu nguyện, như Chúa dạy :“Phải cầu nguyện luôn, không được nản chí” (Lc 18,1).
- **Gợi ý sống đạo (GA):** "Mỗi buổi sáng khi thức dậy, em dâng ngày sống cho Chúa, cám ơn Chúa trước khi đi ngủ và can đảm dành giờ cho Chúa, nhất là việc tham dự Thánh lễ."
- **Bài tập (GA):** "Viết 1 lời cầu nguyện cho gia đình em."

**Một tuần trong app:**

| Ngày | Phút Gặp Chúa (#80) | Học / đào sâu | Ngoài đời |
|---|---|---|---|
| CN | Lectio với Ga 14,6 | Hộp "Tại sao?": *"Cầu nguyện mãi mà không thấy Chúa nhận lời thì sao?"*, dẫn GLCG.469 | Đi lễ |
| T2 | Sáng: thử **khẩu nguyện** (đọc chậm một kinh) | GLCG.462 | — |
| T3 | Sáng: thử **trí nguyện** (suy niệm Tin Mừng trong ngày) | — | — |
| T4 | Sáng: thử **tâm nguyện** (2 phút thinh lặng, chỉ có đồng hồ) | GLCG.468: chia trí. Gợi ý bật chế độ "Không làm phiền" của điện thoại khi cầu nguyện | — |
| T5 | Tối: Examen | Ôn trộn (#75) với câu 53–57 của `data.json` | — |
| T6 | Tối: Examen | Viết lời cầu nguyện cho gia đình (bài tập GA) vào nhật ký | Nếu muốn, bạn trẻ đọc lời ấy trong giờ kinh gia đình (#106) |
| T7 | Sáng: dâng ngày (Gợi ý sống đạo của GA) | — | Tham dự Thánh lễ cuối tuần |

---

## 8. Chuyển cấp: "lễ lớn lên"

### 8.1 Khi nào chuyển

- **Đầu năm học** (năm học giáo lý thường bắt đầu tháng 9, theo HƯỚNG DẪN SỬ DỤNG): GLV cập nhật mã lớp mới (#48). App phát hiện `Level` mới → hồ sơ mới → mời làm "lễ lớn lên".
- **Phụ huynh tự chuyển** trong khu phụ huynh (học ở nhà, đổi giáo xứ).
- **Không** tự chuyển ngay sau ngày lãnh bí tích. Em vừa Rước Lễ Lần Đầu vẫn ở 🐑 đến hết năm học để còn bài 35–36 và thói quen đi lễ.

### 8.2 Kịch bản "lễ lớn lên" (5 màn hình, khoảng 3 phút)

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.

| Màn hình | 🐑 → 🕊️ | 🕊️ → 🔥 |
|---|---|---|
| **1. Nhìn lại** | "Năm qua con đã thuộc 5 kinh, 28 câu Lời Chúa, cầu nguyện 31 tuần." Kèm ảnh ngày Rước Lễ Lần Đầu (từ album trong máy). Không so sánh với ai. | "Năm qua: 41 câu Lời Chúa, 7 ơn Chúa Thánh Thần, ngày Thêm Sức." |
| **2. Lời Chúa** | Nguyên văn thủ bản cấp II, bài mở đầu "Em lớn khôn": “Còn Chúa Giê-su, càng thêm tuổi, càng thêm khôn ngoan và ơn phúc trước mặt Thiên Chúa và trước mặt mọi người” (Lc 2, 52) | Nguyên văn thủ bản cấp II, bài 38: “Chính anh em là muối cho đời… Chính anh em là ánh sáng cho trần gian” (Mt 5,13.14) |
| **3. Cây lớn lên** | Vườn Nho mở thêm một luống mới, cây cũ vẫn còn nguyên (#98). Hạt Cải lên bậc (#102). | Cây cải lớn thành nền tĩnh lặng của giao diện mới; album và giỏ hoa chuyển vào mục "Kỷ niệm". |
| **4. Gặp lại cách học mới** | Thiên Thần Nhỏ giới thiệu bản đồ hành hương cấp II rồi nói: "Từ nay mình chỉ ghé khi con cần." | Thiên Thần Nhỏ chào tạm biệt: "Từ nay app gọi bạn là «bạn». Thiên thần hộ thủ thật của bạn thì vẫn luôn ở bên bạn, không phải trong điện thoại đâu." Nhân vật tắt. |
| **5. Riêng tư** | — | Bạn trẻ tự đặt mã riêng, chọn có chia sẻ "có làm hay không" với bố mẹ hay không, chọn có khóa nhật ký cũ hay không (mục 9.3). |

Câu hỏi–đáp có thể dùng ở màn hình 2 cho 🐑 → 🕊️ (thủ bản cấp II, bài mở đầu): *"H. Để ngày càng lớn lên trong Đức tin, ta cần phải làm gì ? (GLCG.372) — Ta cần không ngừng đào sâu Giáo lý, siêng năng cầu nguyện và góp phần truyền bá đức tin."*

### 8.3 Cái gì giữ, cái gì đổi

| Dữ liệu / cài đặt | Khi chuyển cấp |
|---|---|
| Vườn Nho, Giỏ Hoa Thiêng, Album thánh | **Giữ nguyên.** Ở 🔥 chuyển vào mục "Kỷ niệm", không hiện ở màn hình chính |
| Câu đã thuộc (kinh, hỏi–đáp, câu Lời Chúa) | **Giữ nguyên**, tiếp tục ôn ở khoảng cách rất thưa |
| Hộp thẻ Leitner | Thẻ cấp cũ vào một ngăn "ôn thưa"; thẻ cấp mới bắt đầu ở ngăn 1 |
| Nhật ký, lọ biết ơn, ý cầu nguyện | **Giữ nguyên.** Sang 🔥 thì được hỏi có muốn khóa lại không |
| Streak theo tuần, thống kê | Giữ, nhưng cách hiển thị đổi theo hồ sơ |
| Giờ nhắc | **Hỏi trước** rồi mới đặt lại theo mặc định của hồ sơ mới ([05](05-loi-nhac-thanh-thien.md)) |
| Widget | Đổi sang bản Lời Chúa của hồ sơ mới |
| Quyền xem của phụ huynh | Sang 🔥 thì **mặc định tắt**, chờ bạn trẻ đồng ý |

### 8.4 Liên kết xoắn ốc (#3): "Bài này con đã học ở cấp I"

Hồng Ân là chương trình xoắn ốc: cùng một đề tài trở lại ở cả ba cấp, rộng hơn và sâu hơn. Ví dụ đề tài **Điều răn 4: Thảo kính cha mẹ** (cũng là đề tài của các kịch bản ở [04-phut-gap-chua.md](04-phut-gap-chua.md)):

| Cấp | Bài | Lời Chúa (nguyên văn thủ bản) | Hỏi–đáp (GLCG) |
|---|---|---|---|
| 🐑 Cấp I | Bài 21 (GA 22) | “Ngươi hãy thờ kính cha mẹ, để được sống lâu trên đất mà Đức Chúa, Thiên Chúa của ngươi, ban cho ngươi” (Xh 20, 12) | 395, 396, 400, 401 |
| 🕊️ Cấp II | Bài 24 | “Ngươi hãy thờ kính cha mẹ, như Đức Chúa, Thiên Chúa của ngươi, đã truyền cho ngươi” (Đnl 5,16) | 396, **397**, **399**, 400 |
| 🔥 Cấp III | Bài 46 | “Hỡi kẻ làm con, hãy vâng lời cha mẹ theo tinh thần của Chúa, vì đó là điều phải đạo. Hãy tôn kính cha mẹ. Đó là điều răn thứ nhất có kèm theo lời hứa : Để ngươi được hạnh phúc và hưởng thọ trên mặt đất này” (Ep 6,1-3) | **394**, 395, 396, 397, **398**, 399, 400, 401, **402**, **403** |
| Hiệp Thông | HT3 buổi 4 · Thiếu niên I năm 8 | *Con thảo kính cha mẹ (Lc 2,51-52)* · *Phúc được sống với cha mẹ (Ep 6,1-4; x. Lc 2,51)* | — |

*(Số in đậm = câu mới xuất hiện lần đầu ở cấp đó.)*

**Trong app:**

- Cả ba bài có chung `spiral_group_id` (vd. `dieu-ran-4`).
- Khi Tín (🕊️) mở bài 24, dưới tiêu đề có dòng: *"Bài này con đã học ở cấp I (bài 21). Con đã thuộc câu GLCG.396 từ tháng 3."* Dữ liệu "đã thuộc từ khi nào" lấy từ lịch sử ôn tập trong máy.
- Câu hỏi–đáp trùng nhau giữa các cấp (vd. GLCG.396, 400) **không bắt học lại từ đầu**: thẻ cũ được giữ ở ngăn cao, chỉ thêm câu mới.
- Ở 🔥, nút "Xem bài này ở cấp I/II" mở ở chế độ chỉ đọc. Có thể dùng làm tư liệu khi bạn trẻ dạy em nhỏ (dự án phục vụ).

---

## 9. Nhiều hồ sơ trên một máy

Trẻ 6–10 tuổi thường chưa có máy riêng; anh chị em dùng chung máy bố mẹ hoặc một máy tính bảng. Đây là yêu cầu **của GĐ1** (kế hoạch §11), không phải tính năng làm sau.

### 9.1 Màn hình chọn người dùng

```
┌──────────────────────────────────────┐
│ Ai đang dùng máy?                    │
│                                      │
│   ( Na )      ( Tín )     ( + )      │
│   Chiên Con   Chứng Nhân   thêm      │
│   chạm vào    chạm vào               │
│                                      │
│   ( Vy )                             │
│   Môn Đệ                             │
│   mã riêng                           │
│                                      │
├──────────────────────────────────────┤
│   [ Giờ kinh cả nhà ]                │
│   [ Khu phụ huynh · PIN ]            │
└──────────────────────────────────────┘
```

(Ví dụ này giả sử Vy cũng có hồ sơ trên máy chung; thực tế Vy dùng máy riêng, xem 9.5.)

### 9.2 Ai mở được gì

| | 🐑 | 🕊️ | 🔥 | Phụ huynh |
|---|---|---|---|---|
| **Vào hồ sơ** | Chạm ảnh đại diện | Chạm ảnh đại diện; tùy chọn "mã hình" (chọn 3 hình) | **Mã riêng hoặc vân tay** của bạn trẻ | PIN phụ huynh (#108) |
| **Xem tiến độ** | Phụ huynh xem tất cả | Phụ huynh xem số ngày, số câu thuộc, nhiệm vụ | Phụ huynh chỉ thấy *có làm hay không*, **nếu bạn trẻ đồng ý** | — |
| **Xem nhật ký / lọ biết ơn** | Làm cùng phụ huynh | Riêng của con; con có thể chọn "gửi cho bố mẹ xem" từng trang | **Chỉ bạn trẻ.** PIN phụ huynh **không** mở được | — |
| **Xét mình** | Không lưu | Không lưu | Không lưu (trừ khi bạn trẻ tự chép vào nhật ký khóa) | — |

### 9.3 Quy tắc dữ liệu

- **Nội dung tĩnh** (bài học, kinh, Lời Chúa 3 bản) chỉ có **một bản** trong máy, dùng chung.
- **Dữ liệu cá nhân** tách theo `ChildProfile.id`: `PrayerLog`, `FlowerEvent`, `Intention`, `Journal`, lịch sử ôn tập. Không hồ sơ nào đọc được dữ liệu của hồ sơ khác.
- Nhật ký 🔥 được **mã hóa bằng khóa gắn với mã riêng của bạn trẻ**. Quên mã thì phải xóa nhật ký; không có "cửa sau" cho phụ huynh. Màn hình đặt mã nói rõ điều này. *(Chi tiết kỹ thuật ở [11](11-ky-thuat-data-model.md).)*
- **Sao lưu vào Drive** (#52) theo từng hồ sơ. Nhật ký 🔥 **không** nằm trong bản sao lưu của phụ huynh, trừ khi bạn trẻ tự bật và đặt mật khẩu riêng.
- **Xóa hồ sơ:** cần PIN phụ huynh. Với hồ sơ 🔥, app báo rõ "nhật ký của bạn trẻ sẽ bị xóa và không ai đọc được".
- Đề xuất tối đa **6 hồ sơ** mỗi máy.

### 9.4 Thông báo, widget và giờ kinh trên máy chung

- **Gộp thông báo.** Nếu Na (🐑) và Tín (🕊️) cùng có nhắc lúc 20:00 trên một máy, chỉ hiện **một** thông báo: *"Đến giờ cả nhà đọc kinh tối: Na, Tín."* Giới hạn số lần nhắc tính **theo máy** khi có nhiều hồ sơ (chi tiết ở [05](05-loi-nhac-thanh-thien.md)).
- **Widget (#81):** phụ huynh chọn hồ sơ hiển thị. Mặc định là hồ sơ nhỏ tuổi nhất, vì bản 🐑 (1 câu + 1 tranh) cả nhà đều hiểu.
- **Giờ kinh cả nhà (#106):** chọn nhiều hồ sơ cùng tham gia; mỗi em đều được ghi nhận "đã cầu nguyện" (tưới cây, thêm hoa). Nếu có 🐑 tham gia, dùng bản 🐑 cho phần Lời Chúa.
- **Giới hạn thời gian** (#108) đặt riêng cho từng hồ sơ.

### 9.5 Khi trẻ có máy riêng

- Trong hồ sơ cũ chọn "Chuyển sang máy riêng" → app tạo **gói hồ sơ** (một file mã hóa, chuyển bằng QR + file qua Zalo/Bluetooth/cáp). Không qua server nào (P1–P4).
- Nhật ký 🔥 chỉ đi theo khi nhập đúng mã riêng của bạn trẻ.
- Sau khi chuyển xong, máy chung hỏi có xóa hồ sơ cũ không (mặc định: xóa).
- Phụ huynh muốn tiếp tục nhận nhắc cho em (🐑/🕊️) trên máy mình thì **ghép máy bằng QR**: chỉ sao chép lịch nhắc, không sao chép dữ liệu cá nhân.

---

## 10. Tóm tắt cho lập trình viên

Giá trị mặc định của `AgeProfile` (tên trường chính thức chốt ở [11-ky-thuat-data-model.md](11-ky-thuat-data-model.md)):

| Thuộc tính | 🐑 `cl` | 🕊️ `cn` | 🔥 `md` |
|---|---|---|---|
| Kiểu giao diện | `lon_am` (icon to, màu ấm) | `tro_choi` (bản đồ, album) | `toi_gian` (nhật ký/thiền, có chế độ tối) |
| App gọi trẻ là | "con" | "con" | "bạn" |
| Nhân vật Thiên Thần (#82) | Bật, dẫn từng bước | Bật, chỉ gợi ý khi cần | Tắt (không bật được) |
| Đọc to mọi chữ | Bật | Tùy chọn | Tắt |
| Nhập liệu | Chạm / kéo | Chạm / gõ ngắn | Gõ / ghi âm / vẽ |
| Độ dài phiên tối đa (đề xuất) | 5 phút | 10 phút | 15 phút |
| Giới hạn mỗi ngày (đề xuất) | 15 phút | 25 phút | Bạn trẻ tự đặt |
| Phút Gặp Chúa (#80) | 2–3 phút, cùng phụ huynh | 3–5 phút | 5–10 phút |
| Bản Lời Chúa (`variants`) | `cl`: 1 câu + 1 tranh | `cn`: 1 đoạn + 1 câu hỏi | `md`: bản văn đầy đủ + câu hỏi suy niệm |
| Người nhận nhắc | Máy phụ huynh | Trẻ (phụ huynh chỉnh) | Bạn trẻ tự đặt |
| Nhắc mặc định | 06:15 + 20:00 | 06:15 + 20:15 | 20:30 (sáng tắt, dùng widget) |
| Khóa nhật ký (#84) | Không | Tùy chọn | Bật, mã riêng |
| Phụ huynh thấy | Toàn bộ tiến độ | Tiến độ; nhật ký chỉ khi con chia sẻ | Chỉ "có làm hay không", nếu đồng ý |
| Khích lệ | Vườn Nho, cọng rơm, sticker | Album, Hạt Cải, huy hiệu, Giỏ Hoa | Thống kê riêng tư |
| Tính năng bật sẵn (GĐ1) | #69, #74, #78, #80, #81, #84, #85, #98 | #68, #70, #78, #80, #81, #84, #85 | #78, #80, #81, #84 (có khóa), #85 |

**Kiểm tra khi làm GĐ1:**

- [ ] Đổi hồ sơ trải nghiệm không làm đổi nội dung bài học (vd. bạn 13 tuổi học cấp I, giao diện 🔥).
- [ ] Hai hồ sơ trên một máy không đọc được dữ liệu của nhau.
- [ ] PIN phụ huynh không mở được nhật ký 🔥.
- [ ] Thông báo cùng giờ của nhiều hồ sơ được gộp thành một.
- [ ] Chuyển cấp giữ nguyên vườn, album, câu đã thuộc.
