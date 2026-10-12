# 08 · Gia đình là Hội Thánh tại gia (#106–#110)

> Thuộc thư mục [idea/](README.md): phần học và gắn kết đức tin cho trẻ. Kiến trúc chung, phần GLV và quản trị nằm ở [../idea.md](../idea.md).
>
> **Ký hiệu chi phí:** 🟢 0 đ, chạy trên máy · 🟡 0 đ nhưng dùng quota free-tier · 🔴 có nguy cơ phát sinh phí.
> **Hồ sơ lứa tuổi:** 🐑 Chiên Con (6–8) · 🕊️ Chứng Nhân Nhỏ (9–11) · 🔥 Môn Đệ (12–18). Chi tiết ở [01-ho-so-lua-tuoi.md](01-ho-so-lua-tuoi.md).
>
> Các đoạn có ghi chú ✍️ là câu chữ do nhóm thiết kế tự soạn. Mọi đoạn đặt trong ngoặc kép và ghi nguồn (thủ bản, giáo án, Giáo lý Hôn nhân) là **chép nguyên văn** từ tài liệu trong [../.ref/giao-ly/](../.ref/giao-ly/). Khi chép chỉ chỉnh hai thứ: bỏ khoảng trắng thừa trước dấu `:` `;` `?`, và ngắt dòng lại chỗ bản trích bị dính dòng. Không đổi chữ nào.

---

## Tóm tắt

| # | Tính năng | Hồ sơ | Chi phí | Giai đoạn (xem [12](12-lo-trinh-do-luong.md)) | Dựa trên tính năng cũ |
|---|---|---|---|---|---|
| 106 | **Giờ kinh gia đình**: chia vai, chiếu TV, kinh theo mùa | 🐑🕊️🔥 | 🟢 | GĐ 4 | #8 bộ kinh, #25 trình chiếu, #39 kinh gia đình, #12 lịch phụng vụ |
| 107 | **Thẻ trò chuyện bữa cơm**: mỗi ngày 1 câu theo bài của tuần | 🐑🕊️ (🔥 tùy chọn) | 🟢 (cập nhật thẻ mới qua OTA #49 🟡) | GĐ 3 | #40 con học bài nào, #32 lịch năm học |
| 108 | **Khu phụ huynh có mã PIN**: nhiều hồ sơ con, quyền xem theo hồ sơ | 🐑🕊️🔥 | 🟢 | Phần lõi (chọn hồ sơ, PIN để thêm/sửa hồ sơ): GĐ 1. Bản đầy đủ: GĐ 4 | #48 mã lớp, #37 xem điểm, #38 nhắc lịch, #52 sao lưu |
| 109 | **Chúc lành cho con trước khi ngủ** | 🐑🕊️ (🔥 khi bạn trẻ muốn) | 🟢 | GĐ 4 | #77 3 thẻ trước giờ ngủ |
| 110 | **Giọng ông bà** | 🐑🕊️🔥 | 🟢 | GĐ 4 | #52 sao lưu, #58 cung kinh |

> Kế hoạch đặt #108 ở GĐ 4, nhưng GĐ 1 đã có "nhiều hồ sơ trên một máy". Vì vậy tài liệu này tách #108 thành **phần lõi** (GĐ 1) và **bản đầy đủ** (GĐ 4). Cách tách này cần người khởi xướng xác nhận.

---

## 1. Cơ sở trong tài liệu giáo lý

Gia đình không phải "người dùng phụ" của app. Cả hai bộ giáo lý đều coi cha mẹ là người dạy đức tin đầu tiên:

- **Thủ bản cấp II, bài 34 (Bí tích Hôn phối)**, nguyên văn:
  > H. Tại sao gia đình Công giáo được gọi là "Hội thánh tại gia"? (GLCG.276)
  > Vì cũng như Hội thánh, gia đình là cộng đoàn ân sủng và cầu nguyện, là trường dạy các đức tính nhân bản và siêu nhiên, là cộng đoàn truyền giáo.
- **Bộ Hiệp Thông** (Tổng quát về bộ sách), nguyên văn: "Điểm mới mẻ là sự liên kết với gia đình: Cha mẹ trở thành cộng tác viên đích thực trong việc giáo dục Đức Tin." Sách học viên có hẳn một phần **"Gia đình cùng theo Chúa"** (Suy nghĩ – Trao đổi – Cầu nguyện – Thực hành; cha mẹ cùng đồng hành).
- **Hướng dẫn sử dụng bộ Hiệp Thông**, nguyên văn: "Mỗi đề tài còn được chia sẻ với cha mẹ của các em, để họ góp phần vào việc giáo dục đức tin cho con cái ngay trong gia đình."
- **Giáo án Hồng Ân**: bài nào cũng kết thúc bằng "Thực hành" và "Bài làm ở nhà". Nhiều bài làm cần cha mẹ, ví dụ giáo án cấp I bài 16: "Em nhờ ba má, anh chị tìm đọc tiểu sử thánh quan thầy của em…"
- **Giáo lý Hôn nhân, bài 16 (Cầu nguyện trong gia đình)**, nguyên văn: "Gia đình Kitô hữu là nơi đầu tiên để học cầu nguyện."

**Hệ quả cho thiết kế:** app không làm thay cha mẹ. App chỉ đưa **đúng một việc nhỏ** cho **đúng người**, **đúng lúc** (bữa cơm, giờ kinh tối, lúc con lên giường), rồi lùi lại. Việc thật diễn ra ngoài màn hình. Đây là nguyên tắc 1 và 5 trong [README](README.md).

---

## 2. Vai trò phụ huynh theo 3 hồ sơ

| | 🐑 Chiên Con (6–8) | 🕊️ Chứng Nhân Nhỏ (9–11) | 🔥 Môn Đệ (12–18) |
|---|---|---|---|
| **Mức đồng hành** | 100%: làm cùng con | Một phần: khởi động cùng con rồi lùi dần | Tôn trọng riêng tư: mời chứ không kiểm tra |
| **Máy dùng** | Thường là máy của bố mẹ, hồ sơ con nằm trong máy bố mẹ | Máy bố mẹ hoặc máy chung; một số em có máy riêng | Thường có máy riêng; hồ sơ có khóa riêng |
| **Lời nhắc gửi tới** | Máy phụ huynh ("Đến giờ cả nhà đọc kinh tối") | Trẻ; phụ huynh chỉnh giờ | Bạn trẻ tự đặt |
| **Phút Gặp Chúa (#80)** | Phụ huynh làm cùng, đọc to giúp con | Con tự làm. Tối thứ Bảy cả nhà cùng đọc Tin Mừng Chúa Nhật (#88) | Bạn trẻ tự làm. Phụ huynh không xem nội dung |
| **Giờ kinh gia đình (#106)** | Con giữ 1 vai nhỏ: làm dấu, thắp nến, xướng câu đầu Kinh Kính Mừng | Con xướng 1 kinh hoặc đọc Lời Chúa | Được *mời* (không bắt) dẫn giờ kinh 1 tối/tuần hoặc chọn bài hát |
| **Thẻ bữa cơm (#107)** | Câu hỏi có hình, bố mẹ đọc | Con đọc câu hỏi cho cả nhà; "Con làm GLV" (#66) | Tùy chọn. Câu hỏi mở, người lớn trả lời trước |
| **Chúc lành tối (#109)** | Mỗi tối | Mỗi tối, hoặc khi con muốn | Chỉ khi bạn trẻ muốn; có thể thay bằng một tin nhắn |
| **Giọng ông bà (#110)** | Nghe ông bà đọc kinh, kể chuyện | Con phỏng vấn ông bà theo bộ câu hỏi | Dự án "gia phả đức tin": tự ghi âm, tự biên tập |
| **Phụ huynh thấy gì (#108)** | Toàn bộ tiến độ. Riêng nội dung xét mình thì không lưu | Tiến độ, cùng tranh vẽ hay trang nhật ký mà **con chọn gửi** | Chỉ thấy "có làm hay không" theo tuần, **nếu bạn trẻ đồng ý**. Không bao giờ thấy nội dung |
| **Câu nên tránh** | "Không đọc kinh là Chúa buồn đấy" | So sánh con với anh chị em hay bạn cùng lớp | Tra hỏi, kiểm tra máy, đọc trộm nhật ký |

### Mỗi ngày phụ huynh làm gì (khoảng 5 phút)

- **🐑:** (1) ngồi cạnh con làm Phút Gặp Chúa buổi tối; (2) hỏi 1 thẻ bữa cơm; (3) chúc lành cho con trước khi con ngủ.
- **🕊️:** (1) hỏi 1 thẻ bữa cơm, hoặc để con đố lại bố mẹ (#66); (2) nhận việc trong giờ kinh gia đình; (3) khen con vì việc lành *con kể*, không khen vì điểm số trong app.
- **🔥:** (1) tự mình giữ thói quen cầu nguyện. Gương của bố mẹ là bài học mạnh nhất với tuổi này; (2) thỉnh thoảng mời con dẫn giờ kinh hoặc chọn bài hát; (3) chúc lành bằng lời hoặc tin nhắn khi con có việc lớn (thi cử, đi xa), và hỏi ý con trước.

---

## 3. #106 Giờ kinh gia đình 🟢

### 3.1 Mục tiêu

Giúp cả nhà *ngồi lại cùng nhau* mỗi tối, có chương trình sẵn, mỗi người giữ một vai, không ai phải loay hoay chọn kinh. Giáo lý Hôn nhân chỉ ra đúng chỗ khó này (bài 16, nguyên văn):

> "Trước giờ kinh, nên dành một phút xem thử sẽ dùng những kinh nào, chứ đừng vừa cầu nguyện vừa chọn kinh."

> "Để vượt qua những cản trở cho việc cầu nguyện chung trong gia đình, vào buổi tối, cần thu xếp giờ kinh thật sớm để tiện cho mọi người, nhất là trẻ em có thể tỉnh táo."

### 3.2 Năm yếu tố của một giờ kinh, làm thành các bước trên màn hình

Giáo lý Hôn nhân bài 16, phần Ghi nhớ, nguyên văn:

> 7. H. Mỗi giờ kinh chung trong gia đình thường gồm mấy yếu tố?
> T. Mỗi giờ kinh chung trong gia đình thường gồm năm yếu tố này:
> – Một là Lời Chúa
> – Hai là lời ca.
> – Ba là lời kinh.
> – Bốn là lời cầu.
> – Năm là sự thinh lặng.

App giữ đúng 5 yếu tố này. Thứ tự đề xuất:

| Bước | Yếu tố | Nội dung lấy từ đâu | Ai giữ vai (gợi ý) |
|---|---|---|---|
| 1 | Mở đầu | Dấu Thánh Giá (thủ bản cấp I: "Nhân danh Chúa Cha và Chúa Con và Chúa Thánh Thần.") | Con nhỏ nhất 🐑 |
| 2 | **Lời Chúa** | Tin Mừng Chúa Nhật tới hoặc của ngày mai (#12, #88), dùng **bản của hồ sơ nhỏ nhất đang có mặt**. Hoặc Câu Lời Chúa của tuần (#78) | Con 🕊️ hoặc 🔥 |
| 3 | **Thinh lặng** | Đồng hồ cát 30 giây (🐑) đến 2 phút (🔥) trên màn hình | Cả nhà |
| 4 | **Lời ca** | 1 bài hát (#58), có thể bỏ qua | Ai thích hát |
| 5 | **Lời kinh** | Chương trình kinh tối của gia đình + kinh theo mùa (§3.5) | Xướng/thưa theo vai (§3.3) |
| 6 | **Lời cầu** | Mỗi người 1 ý ngắn, có thể lấy từ "Ý cầu nguyện của con" (#83). Được phép "con xin cầu thầm" | Lần lượt từng người |
| 7 | Kết | Tùy chọn 1 chục Mân Côi (Giáo lý Hôn nhân gợi ý: "Mỗi giờ kinh nên có một chục kinh Mân Côi đọc chung"), rồi chúc lành cho con (#109) | Bố hoặc mẹ |

**Độ dài mặc định:** 10 phút khi nhà có 🐑, 15 phút khi con lớn nhất là 🕊️, 15–20 phút khi chỉ có 🔥 và người lớn. Con số 15–20 phút lấy từ gợi ý của Giáo lý Hôn nhân bài 16: "Lên chương trình một giờ kinh tối cho gia đình dài khoảng 15-20 phút." Gia đình tự chỉnh được.

### 3.3 Chia vai

- **Các vai:** Người xướng (–) · Cả nhà thưa (+) · Người đọc Lời Chúa · Người dẫn lời cầu · Người thắp nến / người lật trang trên TV.
- **Danh sách người trong nhà** chỉ gồm *tên gọi* và năm sinh (để gợi ý vai vừa sức), lưu trong máy. Không cần tên thật đầy đủ.
- **Xoay vòng:** mỗi tối app gợi ý người giữ vai khác. Nút "Đổi vai" có sẵn, vì không ai bị bắt.
- **Vai vừa sức:** 🐑 không phải đọc đoạn dài; câu của con có nút 🔊 để nghe trước. 🔥 có thể nhận vai dẫn cả giờ kinh.
- **Dữ liệu:** mỗi dòng kinh có trường `role: xuong | thua | chung`. Nhiều kinh trong thủ bản **đã đánh dấu sẵn** xướng (–) và thưa (+). Ví dụ Kinh Truyền Tin (thủ bản cấp II, nguyên văn đoạn đầu):

  > – Đức Chúa Trời sai Thánh thiên thần truyền tin cho rất Thánh Đức Bà Ma-ri-a.
  > + Và rất Thánh Đức Bà chịu thai bởi phép Đức Chúa Thánh Thần.
  > – Kính mừng… + Thánh Ma-ri-a…

  Kinh nào chưa đánh dấu thì GLV đánh dấu vai trong Sheet (tab `Kinh`, xem [10-quy-trinh-noi-dung.md](10-quy-trinh-noi-dung.md)).

- **Kinh gia đình đọc luân phiên:** lời nguyện cuối bài 20 Giáo lý Hôn nhân rất hợp để chia vai, mỗi người đọc một dòng. Nguyên văn (bản trích bị mất dấu ngắt dòng; ở đây chỉ ngắt dòng lại, giữ nguyên chữ):

  > Lạy Chúa, Cha đã làm cho chúng con thành một gia đình.
  > Chúng con cần đến nhau. Chúng con yêu thương nhau. Chúng con tha thứ cho nhau.
  > Chúng con làm việc với nhau. Chúng con vui đùa có nhau. Chúng con cầu nguyện bên nhau.
  > Cùng với nhau chúng con lắng nghe Lời Chúa. Cùng với nhau chúng con lớn lên trong Đức Kitô.
  > Cùng với nhau chúng con yêu thương mọi người chung quanh. Cùng với nhau chúng con phụng thờ Chúa.
  > Cùng với nhau chúng con hy vọng Nước Trời.
  > Lạy Chúa, đó là những điều chúng con ước nguyện, xin giúp chúng con đạt tới nhờ Đức Giêsu Kitô, Chúa chúng con. Amen.

### 3.4 Chiếu lên TV (kế thừa chế độ trình chiếu #25)

**Cách làm 0 đồng, không cần server:**
1. Phản chiếu màn hình có sẵn của Android (Cast / Smart View) hoặc cắm cáp HDMI.
2. Hoặc mở bản PWA (#51) bằng trình duyệt của smart TV. Khi đó điện thoại dùng như điều khiển (bấm "câu tiếp").
3. Không có TV thì in "tờ kinh gia đình của tuần" ra giấy (PDF render trên máy, như #24/#35).

**Màn hình TV:**
- Chữ rất lớn (khoảng 48pt trở lên). Mỗi màn chỉ 1–2 dòng kinh.
- **Dòng xướng** một màu, **dòng thưa** màu khác và chữ đậm, để cả nhà biết khi nào đến lượt mình.
- Góc màn hình ghi tên người đang giữ vai ("Bé An xướng").
- Nền theo màu mùa phụng vụ (#97). Không có hoạt hình chuyển động gây xao nhãng.
- Chạy offline hoàn toàn.

### 3.5 Kinh theo mùa

| Mùa / dịp | Thêm vào giờ kinh | Tính năng liên quan | Văn bản kinh |
|---|---|---|---|
| Mùa Vọng | Thắp thêm 1 nến mỗi tuần; Cây Giêsê | #91 | Cần lấy từ sách kinh của giáo phận |
| Giáng Sinh | Cả nhà quanh hang đá; đặt cọng rơm | #92 | Cần nguồn |
| Mùa Chay | Đàng Thánh Giá tối thứ Sáu; Kinh Ăn Năn Tội | #93 | Kinh Ăn Năn Tội **có trong thủ bản cấp I**. Đàng Thánh Giá cần nguồn |
| Mùa Phục Sinh | Kinh Lạy Nữ Vương Thiên Đàng thay Kinh Truyền Tin | #94 | Cần nguồn |
| Tháng 3 (Thánh Giuse) | Kinh Thánh Giu-se | #95 | **Có trong thủ bản cấp III**, nhưng là kinh "Bổn mạng Giáo phận" của GP Xuân Lộc. Giáo phận khác thay bằng kinh của mình |
| Tháng 5, tháng 10 | 1 chục Mân Côi mỗi tối; dâng hoa | #95, #99 | **Phép lần hạt ngắm tắt** (Vui · Sáng · Thương · Mừng) **có trong thủ bản cấp II** |
| Tháng 11 | Đọc tên ông bà tổ tiên đã qua đời (danh sách lưu trong máy) | #95, #110 | Kinh Vực Sâu (bộ Hiệp Thông xếp vào kinh cần thuộc của Thiếu nhi II). Văn bản cần nguồn |
| Tết | Giao thừa, mồng Một, mồng Hai | #96 | Xem [09-noi-dung-viet-nam.md](09-noi-dung-viet-nam.md) §5 |
| Ngày riêng của gia đình | Sinh nhật, bổn mạng, kỷ niệm Rửa tội, ngày cưới, ngày giỗ | #89 | Lời nguyện tự soạn (✍️) |

Về "ngày riêng của gia đình", Giáo lý Hôn nhân bài 20 viết (nguyên văn): "Đầu năm, mỗi gia đình nên ghi các ngày lễ của gia đình mình vào cuốn lịch Công giáo để dễ nhớ." App có **Lịch gia đình** lưu trong máy để làm việc này, và tự gợi ý ý cầu nguyện vào đúng ngày.

> **Quy tắc văn bản:** kinh nào chưa có trong `.ref` thì **không gõ theo trí nhớ**. Phải lấy từ sách kinh của giáo phận, ghi nguồn vào Sheet, cha xứ duyệt (xem [10](10-quy-trinh-noi-dung.md)).

### 3.6 Ví dụ một tối, ngày thường Mùa Thường Niên

Gia đình có bố, mẹ, Bé An 🐑 (7 tuổi, đang học cấp I), Bình 🕊️ (10 tuổi, cấp II), Chi 🔥 (14 tuổi). Giờ kinh lúc 20h00, dài 12 phút.

| Phút | Bước | Ai | Nội dung |
|---|---|---|---|
| 0:00 | Mở đầu | Bé An | Làm Dấu Thánh Giá, thắp nến |
| 0:30 | Lời Chúa | Bình | Đọc bản 🐑 của Tin Mừng ngày mai (1 câu), vì Bé An có mặt. TV hiện tranh minh họa |
| 1:30 | Thinh lặng | Cả nhà | Đồng hồ cát 45 giây |
| 2:15 | Lời ca | Chi chọn bài | 1 bài hát ngắn |
| 4:00 | Lời kinh | Mẹ xướng, cả nhà thưa | Kinh Lạy Cha, Kính Mừng, Sáng Danh; Kinh Ăn Năn Tội. Bé An xướng câu đầu Kinh Kính Mừng |
| 8:00 | Lời cầu | Lần lượt | Mỗi người 1 ý. Bình cầu cho bạn đi thi (lấy từ #83) |
| 10:00 | Kết | Bố | Đọc luân phiên lời nguyện gia đình (§3.3), rồi chúc lành cho hai con nhỏ (#109) |

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.
>
> Lời dẫn mở đầu trên màn hình: "Cả nhà mình cùng ngồi lại bên Chúa nhé. Hôm nay **Bé An** làm dấu, **Bình** đọc Lời Chúa, **Mẹ** xướng kinh."
> Lời kết: "Cảm ơn cả nhà. Chúc cả nhà ngủ ngon trong bình an của Chúa."

### 3.7 Lời nhắc và đo lường

- Mỗi ngày **1 lời nhắc** tới máy phụ huynh, giờ do gia đình chọn. Khuyến nghị trước 20h30, theo lời khuyên "thu xếp giờ kinh thật sớm". Không gửi sau 21h. Không nhắc nếu đã bấm "Xong" (xem [05-loi-nhac-thanh-thien.md](05-loi-nhac-thanh-thien.md)).
- Chỉ đếm **số tối có giờ kinh gia đình trong tuần**, do phụ huynh bấm "Xong". Không chấm điểm, không xếp hạng gia đình (xem [12-lo-trinh-do-luong.md](12-lo-trinh-do-luong.md)).

---

## 4. #107 Thẻ trò chuyện bữa cơm 🟢

### 4.1 Nguyên tắc

1. **Không phải kiểm tra bài.** Đây là trò chuyện, nên **người lớn trả lời trước**.
2. **Mỗi ngày 1 thẻ, khoảng 2 phút.** Thẻ gắn với **bài giáo lý của tuần**.
3. Có 3 loại câu:
   - 🧠 **Nhớ:** gợi lại một câu hỏi–đáp. Phụ huynh có sẵn đáp án **nguyên văn thủ bản** để tham khảo.
   - 💭 **Nghĩ:** hỏi cảm nhận, không có đáp án đúng/sai.
   - 🤲 **Làm:** một việc cả nhà làm trong tuần, lấy từ "Thực hành / Bài làm ở nhà" của giáo án (Hồng Ân) hoặc phần "Gia đình cùng theo Chúa" (Hiệp Thông).
4. **Câu hỏi không giả định gia đình đủ cha mẹ.** Thẻ nào hỏi về bố mẹ, ông bà thì có **câu thay thế**. Chính giáo án cấp I (bài Điều răn 4) đã lưu ý: "Có người thì ba mẹ còn sống, có người thì không may mất cha mất mẹ."
5. Tuyệt đối không hỏi về **tội** hay **xét mình** của con trên bàn ăn.

### 4.2 Lịch trong tuần (7 ô cho 1 bài)

| T2 | T3 | T4 | T5 | T6 | T7 | CN |
|---|---|---|---|---|---|---|
| 🧠 Nhớ | 💭 Nghĩ | 🤲 Làm | 🧠 Nhớ (con đố bố mẹ, #66) | 💭 Nghĩ | Chuẩn bị Tin Mừng Chúa Nhật (#88) | "Hôm nay ở nhà thờ, mỗi người nhớ được điều gì?" |

### 4.3 App biết "bài tuần này" bằng cách nào

1. Theo **lịch năm học** của lớp, lấy từ Sheet (#32, #40) 🟡 qua mã lớp (#48).
2. Không có mã lớp thì **phụ huynh tự chọn bài** 🟢.
3. Nhà có nhiều con khác cấp: mỗi ngày luân phiên thẻ của từng con. Hoặc chọn "thẻ chung": câu 💭 dùng được cho mọi tuổi.

### 4.4 Định dạng một thẻ (dữ liệu)

`TableTalkCard`: `id`, `program` (hong_an | hiep_thong), `level`, `lesson_id` (id bền vững của bài, xem [11](11-ky-thuat-data-model.md)), `kind` (nho | nghi | lam), `variants.cl` / `variants.cn` / `variants.md` (câu hỏi theo hồ sơ), `parent_ref_qa_id` (câu hỏi–đáp nguyên văn để phụ huynh tham khảo), `alt_question` (câu thay thế cho gia đình hoàn cảnh khác), `image_id` (cho 🐑), `status`.

### 4.5 Lưu ý đánh số bài

Đánh số trong **thủ bản** và **giáo án** Hồng Ân **không trùng nhau** ở một số bài. Ví dụ cấp I: Điều răn 4 là bài 21 trong thủ bản nhưng là bài 22 trong giáo án. Bí tích Hòa giải là bài 29 trong thủ bản nhưng là bài 30 trong giáo án. Cấp II lệch từ bài 32 đến 39. Tài liệu này **lấy số bài theo thủ bản** (sách các em cầm) và ghi số giáo án trong ngoặc. Script trích nội dung phải ghi lại bảng đối chiếu này (xem [10](10-quy-trinh-noi-dung.md) §3).

### 4.6 Hai mươi thẻ mẫu

Mỗi thẻ có 4 phần:
- **Câu hỏi bữa cơm:** câu do nhóm tự soạn.
- **Cha mẹ tham khảo:** chép nguyên văn từ thủ bản.
- **Việc tuần này:** chép nguyên văn từ giáo án nếu có ngoặc kép; tóm tắt nếu không có ngoặc kép.
- **Hồ sơ:** hồ sơ dùng thẻ.

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app. (Áp dụng cho mọi dòng "💬 Câu hỏi" và "Câu thay thế" bên dưới.)

#### Cấp I: Đến Bàn Tiệc Thánh (🐑)

**Thẻ 1. Cấp I, bài 01 "Thiên Chúa sáng tạo trời đất muôn vật"** (giáo án bài 1) · Lời Chúa: St 1,1 · 💭 Nghĩ
- 💬 Câu hỏi: "Hôm nay mỗi người đã thấy một điều gì đẹp do Chúa dựng nên? Bố mẹ kể trước nhé."
- 📖 Cha mẹ tham khảo (GLCG.40): "Thiên Chúa đã dùng Lời quyền năng của Người mà sáng tạo mọi sự từ hư không. Chỉ một mình Thiên Chúa mới làm được như vậy."
- 🤲 Việc tuần này (giáo án): "Mỗi khi nhìn cảnh vật thiên nhiên em ca tụng Chúa."

**Thẻ 2. Cấp I, bài 07 "Chúa Thánh Thần"** (giáo án bài 7) · Lời Chúa: Lc 3,22 · 🤲 Làm
- 💬 Câu hỏi: "Trước khi làm bài ở trường, mình có thể thưa gì với Chúa Thánh Thần? Mỗi người nghĩ một câu thật ngắn."
- 📖 Cha mẹ tham khảo (GLCG.109): "Ta phải tin kính, thờ phượng, cầu xin Chúa Thánh Thần và vâng theo ơn Người soi sáng, cùng tôn trọng hồn xác ta là đền thờ của Người."
- 🤲 Việc tuần này (giáo án): "Em sốt sắng cầu xin Chúa Thánh Thần trước khi học bài."

**Thẻ 3. Cấp I, bài 08 "Thiên Chúa Ba Ngôi"** (giáo án bài 8) · Lời Chúa: 2 Cr 13,13 · 🧠 Nhớ
- 💬 Câu hỏi: "Cả nhà cùng làm dấu Thánh Giá thật chậm trước bữa ăn. Con chỉ cho bố mẹ: khi chạm lên trán là mình gọi tên Ngôi nào?"
- 📖 Cha mẹ tham khảo (GLCG.37): "Ba Ngôi cùng hoạt động trong mọi công trình, nhưng mỗi Ngôi biểu lộ nét riêng biệt: Chúa Cha tạo dựng, Chúa Con cứu chuộc và Chúa Thánh Thần thánh hoá."
- 🤲 Việc tuần này (giáo án): "Em luôn kính cẩn mỗi khi làm dấu thánh giá."

**Thẻ 4. Cấp I, bài 11 "Đức Ma-ri-a: Mẹ Chúa Giê-su và Mẹ Hội thánh"** (giáo án bài 11) · Lời Chúa: Cv 1,14 · 💭 Nghĩ
- 💬 Câu hỏi: "Nếu được kể cho Đức Mẹ nghe một chuyện hôm nay, con sẽ kể chuyện gì?"
- 📖 Cha mẹ tham khảo (GLCG.168): "Chúng ta phải đặc biệt tôn kính, mến yêu, cầu xin và trông cậy Đức Mẹ. Nhất là chúng ta bắt chước các nhân đức của Mẹ, đi theo con đường Mẹ đã đi để được đến nơi Mẹ đã đến."
- 🤲 Việc tuần này (giáo án): "Em lau sạch chuỗi Mân côi và treo vào chỗ xứng đáng."

**Thẻ 5. Cấp I, bài 19 "Điều răn 2: Tôn kính Danh Chúa"** (giáo án bài 20) · Lời Chúa: Xh 20,7 · 💭 Nghĩ
- 💬 Câu hỏi: "Tên thánh của mỗi người trong nhà là gì? Bố mẹ kể vì sao chọn tên thánh ấy cho con."
- Câu thay thế: "Con biết vị thánh nào có tên giống tên thánh của con không?"
- 📖 Cha mẹ tham khảo (GLCG.386): "Có hai ý nghĩa này: – Một là ta được chính thức có tên trong Hội thánh. – Hai là ta có ý xin Đức Mẹ hoặc các Thánh bảo trợ, đồng thời cố gắng noi gương sáng nhân đức của các Ngài."
- 🤲 Việc tuần này (tóm tắt bài làm ở nhà trong giáo án): tìm và ghi lại nhân đức nổi bật của thánh bổn mạng. Nối với Album Thẻ Các Thánh (#100).

**Thẻ 6. Cấp I, bài 20 "Điều răn 3: Thánh hoá ngày Chúa nhật"** (giáo án bài 21) · Lời Chúa: Xh 20,8-10 · 🤲 Làm
- 💬 Câu hỏi: "Chúa Nhật này cả nhà mình cùng làm một việc lành gì? Mình có thể đến thăm ai?"
- 📖 Cha mẹ tham khảo (GLCG.390): "Ta phải dự thánh lễ, nghỉ việc xác và nên làm thêm các việc lành, như tham dự các giờ kinh chung, làm các việc bác ái và tông đồ."
- 🤲 Việc tuần này (giáo án): "Ngày Chúa nhật tới đây, em tranh thủ giờ đến thăm một người bệnh gần nhà em và ghi vào tập bài làm tên của người đó."

**Thẻ 7. Cấp I, bài 21 "Điều răn 4: Thảo kính cha mẹ"** (giáo án bài 22) · Lời Chúa: Xh 20,12 · 💭 Nghĩ
- 💬 Câu hỏi: "Hồi bằng tuổi con, bố mẹ giúp ông bà việc gì? Hôm nay con muốn giúp nhà mình việc nhỏ nào?"
- Câu thay thế: "Hôm nay con muốn giúp người chăm sóc con việc nhỏ nào?"
- 📖 Cha mẹ tham khảo (GLCG.396): "Dạy ta thảo kính đối với ông bà cha mẹ còn sống cũng như đã qua đời."
- 🤲 Việc tuần này (giáo án): "Mỗi ngày em cố gắng giúp cha mẹ một việc nhỏ và ghi việc đó vào tập bài làm."

**Thẻ 8. Cấp I, bài 22 "Điều răn 5: Tôn trọng sự sống"** (giáo án bài 23) · Lời Chúa: Xh 20,13 · 💭 Nghĩ
- 💬 Câu hỏi: "Khi hai người trong nhà giận nhau, mình làm hòa bằng cách nào? Mỗi người nghĩ ra một cách."
- 📖 Cha mẹ tham khảo (GLCG.408): "Mỗi người cần phải bỏ tính ích kỷ, nóng giận, trả thù. Cần luyện tập sự dịu hiền và biết quan tâm đến người khác, đồng thời phải cố gắng hết sức để loại trừ chiến tranh và xây dựng hòa bình đích thực."
- 🤲 Việc tuần này (giáo án): "Em luôn tha thứ chứ không cãi cọ, giận hờn."

**Thẻ 9. Cấp I, bài 29 "Bí tích Hòa giải"** (giáo án bài 30) · Lời Chúa: Lc 15,21 · 💭 Nghĩ
- 💬 Câu hỏi: "Trong chuyện người con trở về nhà, người cha đã làm gì khi thấy con? Con nghĩ Chúa đón mình như thế nào?"
- Gợi ý cho bố mẹ: hãy kể một lần chính bố mẹ đã xin lỗi ai đó. Không hỏi con đã phạm lỗi gì.
- 📖 Cha mẹ tham khảo (GLCG.237): "Là Bí tích Chúa Giê-su đã lập để tha các tội ta phạm từ khi lãnh nhận Bí tích Rửa tội về sau, cùng giao hòa ta với Chúa và Hội thánh. Bí tích này còn được gọi là Giải tội hay Sám hối."
- 🤲 Việc tuần này (giáo án): "Khi lỡ phạm tội, em biết nhận lỗi."

**Thẻ 10. Cấp I, bài 35 "Kinh Lạy Cha"** (giáo án bài 35) · Lời Chúa: Mt 6,9 · 💭 Nghĩ
- 💬 Câu hỏi: "Trong Kinh Lạy Cha, câu nào con thích nhất? Bố mẹ thích câu nào?"
- 📖 Cha mẹ tham khảo (GLCG.476): "Ta phải hiểu Thiên Chúa là Cha chung của tất cả mọi người và mọi người là anh em với nhau, do đó ta phải yêu thương phục vụ nhau."
- 🤲 Việc tuần này (giáo án): "Khi thức dậy buổi sáng, em đọc kinh Lạy Cha."

#### Cấp II: Lớn Lên Trong Chúa Thánh Thần (🕊️)

**Thẻ 11. Cấp II, bài 01 "Thiên Chúa sáng tạo và quan phòng"** (giáo án bài 1) · Lời Chúa: Mt 6,26 · 💭 Nghĩ
- 💬 Câu hỏi: "Tuần này có lúc nào con thấy Chúa đang chăm sóc nhà mình không? Mỗi người kể một chuyện nhỏ."
- 📖 Cha mẹ tham khảo (GLCG.44): "Thiên Chúa vẫn tiếp tục chăm sóc và hướng dẫn mọi loài thụ tạo, để vũ trụ tiến dần đến mức hoàn hảo như Chúa muốn. Đó là sự quan phòng."
- 🤲 Việc tuần này (giáo án): "Em viết lại vào vở bài làm 3 khám phá khi tìm hiểu về công cuộc sáng tạo trời đất muôn vật."

**Thẻ 12. Cấp II, bài 05 "Cuộc sống trần thế của Chúa Giê-su"** (giáo án bài 5) · Lời Chúa: thủ bản in "Lc 2, 61", đúng phải là Lc 2,51 (cần sửa khi trích) · 💭 Nghĩ
- 💬 Câu hỏi: "Theo con, một ngày của Chúa Giêsu ở Nadarét có những việc gì? Việc nào giống việc ở nhà mình?"
- 📖 Cha mẹ tham khảo (GLCG.68): "Đời sống ẩn dật của Chúa Giê-su có những ý nghĩa này: – Một là nêu gương hiếu thảo, vâng phục cha mẹ, – Hai là nêu gương nên thánh trong cuộc sống gia đình và lao động thường ngày."
- 🤲 Việc tuần này: mỗi người nhận một việc nhà và làm cho thật tốt. (Gợi ý của nhóm, giáo án bài này không có việc gia đình.)

**Thẻ 13. Cấp II, bài 14 "Hiệp thông giữa các thánh"** (giáo án bài 14) · Lời Chúa: Ep 4,15-16 · 🤲 Làm
- 💬 Câu hỏi: "Tối nay nhà mình cầu cho ai đã qua đời? Bố mẹ kể về một người thân đã mất mà bố mẹ còn nhớ."
- 📖 Cha mẹ tham khảo (GLCG.164): "Chúng ta dâng việc lành phúc đức cầu nguyện cho các linh hồn ấy sớm được giải thoát và chính chúng ta cũng được hưởng nhờ lời chuyển cầu của các Ngài."
- 🤲 Việc tuần này (giáo án): "Tìm hiểu một vị thánh mà em yêu mến, và ghi lại vắn gọn trên tập bài làm."

**Thẻ 14. Cấp II, bài 15 "Đức Ma-ri-a: Mẹ Chúa Giê-su và Mẹ Hội thánh"** (giáo án bài 15) · Lời Chúa: Lc 1,28 · 🤲 Làm
- 💬 Câu hỏi: "Bàn thờ nhà mình cần thêm hay bớt gì cho đẹp và đơn sơ? Cuối tuần ai làm việc gì?"
- 📖 Cha mẹ tham khảo (GLCG.167): "Đức Ma-ri-a là chi thể trổi vượt và là gương mẫu sáng ngời của Hội thánh, vì Người đã là Mẹ của Đầu là Chúa Ki-tô thì cũng là Mẹ của toàn thân là Hội thánh."
- 🤲 Việc tuần này (giáo án): "Quét dọn và trang trí lại bàn thờ gia đình cho xứng hợp."

**Thẻ 15. Cấp II, bài 18 "Nhân đức"** (giáo án bài 18) · Lời Chúa: Gc 1,26 · 🤲 Làm
- 💬 Câu hỏi: "Tuần này mỗi người chọn tập một thói quen tốt. Ai chọn gì? Cả nhà giúp nhau thế nào?" (Bố mẹ cũng chọn.)
- 📖 Cha mẹ tham khảo (GLCG.308): "Nhân đức là thói quen tốt và bền vững giúp ta làm sự thiện cách dễ dàng hơn."
- 🤲 Việc tuần này (giáo án): "Em vẽ ô tập bài làm và ghi kiểm điểm hàng ngày trong tuần này về việc tập luyện một nhân đức em muốn."

**Thẻ 16. Cấp II, bài 24 "Điều răn 4: Thảo kính cha mẹ"** (giáo án bài 24) · Lời Chúa: Đnl 5,16 · 🧠 Nhớ + 🤲 Làm
- 💬 Câu hỏi: "Ông bà nội ngoại của con tên gì, tên thánh gì, quê ở đâu? Tuần này mình gọi điện hoặc ghé thăm ông bà nhé?" Nối với Giọng ông bà (#110).
- Câu thay thế: "Trong họ hàng, con muốn tuần này cầu nguyện cho ai?"
- 📖 Cha mẹ tham khảo (GLCG.399): "Ta có bổn phận tỏ lòng biết ơn, kính trọng, yêu mến, giúp đỡ và cầu nguyện cho mọi người trong gia tộc còn sống cũng như qua đời."
- 🤲 Việc tuần này (giáo án): "Cắt dán chữ: “Vâng Lời”. Một việc làm cụ thể về việc vâng lời cha mẹ."

**Thẻ 17. Cấp II, bài 28 "Điều răn 8: Tôn trọng sự thật"** (giáo án bài 28) · Lời Chúa: Ep 4,25 · 💭 Nghĩ
- 💬 Câu hỏi: "Nếu có người gửi cho con một tin đồn hay ảnh chế về một bạn trong lớp, con sẽ làm gì? Bố mẹ gặp chuyện như vậy trên Facebook, Zalo thì làm gì?"
- 📖 Cha mẹ tham khảo (GLCG.426): "Ta cần sống thành thật vì ba lẽ này: – Một là vì Thiên Chúa là Đấng Chân thật và là chính sự thật, – Hai là vì sự thành thật làm tăng giá trị con người, – Ba là vì sự thành thật rất cần cho đời sống chung."
- 🤲 Việc tuần này (giáo án, phần thực hành): "…quyết tâm suy nghĩ và nói đúng sự thật."

**Thẻ 18. Cấp II, bài 34 "Bí tích Hôn phối"** (giáo án bài 35) · Lời Chúa: Lc 2,51-52 · 💭 Nghĩ
- 💬 Câu hỏi: "Nhà mình giống một 'Hội Thánh tại gia' ở điểm nào? Điểm nào mình muốn làm tốt hơn?"
- Câu thêm, chỉ dùng khi hợp hoàn cảnh: "Bố mẹ kể về ngày cưới, hoặc ngày con được rửa tội."
- 📖 Cha mẹ tham khảo (GLCG.276): "Vì cũng như Hội thánh, gia đình là cộng đoàn ân sủng và cầu nguyện, là trường dạy các đức tính nhân bản và siêu nhiên, là cộng đoàn truyền giáo."
- 🤲 Việc tuần này (tóm tắt bài làm ở nhà trong giáo án): ghi tên thánh, họ và tên gọi của mọi người trong gia đình.

**Thẻ 19. Cấp II, bài 37 "Bí tích Thêm sức"** (giáo án bài 36) · Lời Chúa: Cv 19,6 · 💭 Nghĩ
- 💬 Câu hỏi: "Người đỡ đầu Rửa tội của con là ai? Con muốn mời ai làm người đỡ đầu Thêm Sức, vì sao?"
- 📖 Cha mẹ tham khảo (GLCG.219): "Những người đã được rửa tội và đến tuổi khôn, sạch tội trọng, học giáo lý đầy đủ và quyết sống đúng bổn phận Ki-tô hữu. Ngoài ra, cần có người đỡ đầu."
- 🤲 Việc tuần này (giáo án): "Trình bày thật đẹp câu: “Lạy Chúa Thánh Thần, xin Ngài ngự đến” vào tập bài làm."

**Thẻ 20. Cấp II, bài 41 "Đời sống cầu nguyện"** (giáo án bài 41) · Lời Chúa: Mt 26,41 · 🤲 Làm
- 💬 Câu hỏi: "Trước bữa ăn tối nay, ai muốn tự nói một lời cảm ơn Chúa bằng lời của mình?"
- 📖 Cha mẹ tham khảo (GLCG.461): "Hội thánh khuyên ta thực hiện nhịp độ cầu nguyện trong ngày như ban sáng, ban tối, trước các bữa ăn; nhất là tham dự Thánh lễ."
- 🤲 Việc tuần này (giáo án, phần thực hành): "…quyết tâm luôn cầu nguyện mỗi khi làm việc."

### 4.7 Thẻ cho 🔥 (tùy chọn)

Bạn trẻ 🔥 thường không thích bị hỏi bài trên bàn ăn. Vì vậy thẻ 🔥 là **câu hỏi mở cho cả nhà** về đời sống, gắn với bài cấp III. Ví dụ bài 46 "Điều răn 04: Thảo kính cha mẹ": "Theo mỗi người, cha mẹ và con cái nợ nhau điều gì?" Thẻ chỉ hiện khi bạn trẻ bật "Thẻ gia đình". Bạn trẻ có thể bấm "Đổi câu" mà không cần giải thích.

---

## 5. #108 Khu phụ huynh có mã PIN 🟢

### 5.1 Mục tiêu và giới hạn

- PIN để **trẻ nhỏ không tự đổi cài đặt** (giờ nhắc, giới hạn thời gian, hồ sơ). PIN **không** nhằm bảo mật cao.
- **Không cần tài khoản, không cần email, không có server.** Mọi thứ nằm trong máy (P1–P4 ở [../idea.md](../idea.md) §0).
- Quên PIN: trả lời câu hỏi kiểm tra dành cho người lớn và chờ 60 giây, rồi đặt PIN mới. Việc này **không xóa** dữ liệu của con. Không có khôi phục qua email, để không phát sinh hệ thống tài khoản.

### 5.2 Nhiều hồ sơ con trên một máy

- **Màn hình chọn hồ sơ** khi mở app: mỗi con một hình đại diện và một tên gọi. Bố mẹ cũng có hồ sơ "người lớn" để dùng giờ kinh gia đình và Phút Gặp Chúa.
- Mỗi hồ sơ con có **dữ liệu riêng**: tiến độ học thuộc, Vườn Nho, Album, nhật ký, ý cầu nguyện. Schema `ChildProfile` ở [11-ky-thuat-data-model.md](11-ky-thuat-data-model.md).
- **Hồ sơ lứa tuổi** được chọn theo mã lớp (#48) hoặc năm sinh. Phụ huynh sửa được.
- **Lên cấp** (vd. 🐑 lên 🕊️ sau Rước Lễ Lần Đầu): giữ nguyên dữ liệu, chỉ đổi giao diện (xem [01](01-ho-so-lua-tuoi.md)).
- **Hồ sơ 🔥** có thể đặt **khóa riêng của bạn trẻ** (PIN hoặc vân tay của máy). **PIN phụ huynh không mở được khóa này.**
- Thông báo hiển thị tên hồ sơ ("Bình ơi, đến giờ Phút Gặp Chúa") để anh chị em dùng chung máy không nhầm.

### 5.3 Các màn hình trong khu phụ huynh

```
Khu phụ huynh (PIN)
├── Hồ sơ các con        thêm · sửa · lên cấp · xóa (xóa phải xác nhận 2 lần)
├── Lời nhắc             giờ nhắc theo hồ sơ · giờ yên lặng (mặc định 21h–6h30) · giờ học ở trường
├── Thời gian dùng       giới hạn phút/ngày theo hồ sơ (§5.5)
├── Tiến độ              theo ma trận quyền xem (§5.4)
├── Gia đình             thành viên (tên gọi) · lịch gia đình · giờ kinh gia đình (#106)
├── Giọng ông bà         danh sách bản ghi (#110)
├── Sao lưu              vào Google Drive của chính gia đình (#52)
└── Quyền riêng tư       giải thích bằng lời dễ hiểu: app lưu gì, ai xem được gì
```

### 5.4 Ma trận quyền xem theo hồ sơ

| Dữ liệu | 🐑 Chiên Con | 🕊️ Chứng Nhân Nhỏ | 🔥 Môn Đệ |
|---|---|---|---|
| Số ngày làm Phút Gặp Chúa/tuần | ✅ Xem | ✅ Xem | ⚪ Chỉ khi bạn trẻ bật chia sẻ |
| Số câu đã thuộc, tiến độ hộp Leitner | ✅ | ✅ | ⚪ Chỉ khi bạn trẻ bật chia sẻ |
| Số tuần đi lễ, số việc lành | ✅ | ✅ | ⚪ Chỉ khi bạn trẻ bật chia sẻ |
| Vườn Nho, Album, huy hiệu | ✅ | ✅ | ⛔ Hồ sơ 🔥 không dùng các thứ này |
| Tranh vẽ, thiệp (#65) | ✅ | 🟡 Chỉ tranh con chọn "gửi bố mẹ" | 🟡 Chỉ khi bạn trẻ chọn gửi |
| Nhật ký với Chúa, lọ biết ơn (#84) | 🟡 Thường là làm cùng bố mẹ | 🟡 Chỉ trang con chọn chia sẻ | ⛔ **Không bao giờ.** Khóa riêng |
| Ý cầu nguyện (#83) | ✅ | 🟡 Con chọn ý nào chia sẻ | ⛔ Không, trừ khi bạn trẻ tự chia sẻ |
| Xét mình (#10, bản tối của #80) | ⛔ **Không lưu nội dung** | ⛔ Không lưu nội dung | ⛔ Không lưu nội dung |

Ghi chú:
- **Xét mình không bao giờ được lưu**: danh sách chỉ dùng trong phiên rồi xóa. Với 🐑, bố mẹ ngồi cùng *khi con muốn*. App không ghi lại con đã chọn gì. Điều này khớp với #10 ở [../idea.md](../idea.md): "tuyệt đối lưu local, không đồng bộ".
- ⚪ nghĩa là **mặc định tắt**. Bạn trẻ 🔥 có thể bật trong *hồ sơ của mình*, không phải trong khu phụ huynh.

### 5.5 Sự đồng ý của bạn trẻ 🔥

1. Lần đầu mở hồ sơ 🔥, app giải thích cho bạn trẻ: bố mẹ **có thể** được thấy gì và **không bao giờ** thấy gì.
2. Có 3 mức, bạn trẻ đổi bất cứ lúc nào:
   - **Không chia sẻ:** phụ huynh chỉ thấy dòng "Bạn ấy chưa chọn chia sẻ". Không có cảnh báo hay biểu tượng gây áp lực.
   - **Chia sẻ "có làm hay không"**, vd. "Tuần này: 5/7 ngày cầu nguyện · đã đi lễ Chúa Nhật".
   - **Chia sẻ thêm thống kê**: số câu Lời Chúa đã thuộc, số việc phục vụ.
   - Không có mức nào cho phép xem **nội dung**.
3. Đổi mức chia sẻ thì **không gửi thông báo** cho phụ huynh. Phụ huynh chỉ thấy trạng thái mới khi mở khu phụ huynh.
4. **Khóa nhật ký 🔥:** quên khóa thì bạn trẻ chọn "xóa nhật ký và đặt khóa mới". **Không có cửa sau cho phụ huynh.** Phải nói rõ điều này với phụ huynh khi cài đặt.
5. **Giới hạn trung thực:** app không thể ngăn người lớn cầm máy của con. App chỉ cam kết **không thiết kế cổng nào** để xem nội dung riêng tư. Màn hình "Quyền riêng tư" viết đúng như vậy, không hứa quá mức.

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.
>
> Lời giải thích cho bạn trẻ 🔥 khi tạo hồ sơ: "Nhật ký và xét mình của bạn là chuyện giữa bạn với Chúa. Bố mẹ không xem được, kể cả khi biết mã PIN của khu phụ huynh. Nếu muốn, bạn có thể cho bố mẹ thấy bạn *có* cầu nguyện hay không. Chỉ vậy thôi, và bạn đổi ý lúc nào cũng được."
>
> Lời giải thích cho phụ huynh: "Ở tuổi này, các con cần được tin tưởng để tự lớn lên trong đức tin. App sẽ không cho anh chị đọc nhật ký hay xét mình của con. Cách đồng hành tốt nhất là anh chị cầu nguyện đều đặn, và thỉnh thoảng mời con cùng cầu nguyện."

### 5.6 Giới hạn thời gian dùng

- Phiên Phút Gặp Chúa vốn đã **tự kết thúc** (nguyên tắc 2). Giới hạn phút/ngày là lớp bảo vệ thứ hai.
- Mặc định đề xuất (cần thử nghiệm): 🐑 15 phút/ngày · 🕊️ 20 phút/ngày · 🔥 không đặt mặc định (bạn trẻ tự đặt; phụ huynh chỉ đặt được khi bạn trẻ đồng ý).
- Hết giờ thì app hiện "Hôm nay đủ rồi, con ra chơi nhé!", không đếm ngược gây áp lực. Giờ kinh gia đình (#106) và chúc lành (#109) **không tính** vào giới hạn.

### 5.7 Dữ liệu

`ParentSettings` (pin_hash, câu hỏi kiểm tra, giờ yên lặng, giới hạn thời gian theo hồ sơ), `ChildProfile.sharing_level` (none | done_or_not | stats), `ChildProfile.journal_lock` (khóa riêng của 🔥). Tất cả **chỉ ở trong máy**. Sao lưu dùng Drive của gia đình (#52), file sao lưu được mã hóa bằng mật khẩu gia đình tự đặt. Nhật ký 🔥 chỉ được sao lưu khi chính bạn trẻ bật. Schema chi tiết ở [11](11-ky-thuat-data-model.md).

---

## 6. #109 Chúc lành cho con trước khi ngủ 🟢

### 6.1 Cơ sở trong tài liệu

- **Mc 10,13-16.** Giáo án cấp II, bài Các phụ tích, nguyên văn câu kết: "Rồi Người ôm lấy các trẻ em và đặt tay chúc lành cho chúng."
- **Ông bà chúc lành cho cháu.** Cùng giáo án kể chuyện Giacóp đặt tay trên đầu hai cháu và chúc (nguyên văn như giáo án trích): "Ước gì Thiên Chúa, Đấng mà trước nhan Người, cha ông ta, Abraham và Isaác hằng đi đứng, chúc lành cho các trẻ này" (x. St 48,1-16).
- **Truyền thống Việt Nam.** Cùng giáo án, nguyên văn: "Đây cũng là thói quen của truyền thống dân tộc Việt Nam, đặc biệt trong dịp tết: vào lúc giao thừa, ông bà cha mẹ thường có thói quen chúc lành cho con cháu."
- **Thủ bản cấp II, bài 36 "Các phụ tích"** (GLCG.284), nguyên văn: "Có ba thứ: – Một là việc chúc lành cho người, đồ dùng hoặc nơi chốn, …"
- **Thói quen trước khi ngủ.** Giáo án cấp I bài 1, nguyên văn: "Tối trước khi đi ngủ, em nhớ xin thiên thần bản mệnh gìn giữ em được ngủ an lành."

### 6.2 Hướng dẫn từng bước (màn hình dành cho cha mẹ)

1. Ngồi cạnh giường con. Tắt đèn lớn, giọng nhỏ lại.
2. (Tùy chọn) Con ôn **3 thẻ trước giờ ngủ** (#77). Cha mẹ đố, con trả lời.
3. Đặt tay nhẹ lên đầu con, **hoặc** dùng ngón cái vạch một dấu thánh giá nhỏ trên trán con.
4. Đọc lời chúc (§6.3). App có chữ to, có thể đọc theo.
5. Con thưa "A-men". (Tùy chọn) Con chúc lại bố mẹ.
6. Tắt máy. **App không phát âm thanh hay hiện gì thêm sau bước này.**

### 6.3 Lời chúc mẫu

> ⚠️ **Cần cha xứ xác nhận cách diễn đạt.** Cha mẹ là giáo dân nên lời chúc dùng dạng **cầu xin** ("Xin Chúa chúc lành cho con…"), không dùng công thức ban phép lành dành cho linh mục.

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.

**Theo hồ sơ (dùng hằng ngày):**
- 🐑 "Con yêu, xin Chúa chúc lành cho con và gìn giữ con đêm nay. Xin thiên thần bản mệnh ở bên con. Nhân danh Cha và Con và Thánh Thần." Con: "A-men."
- 🕊️ "Xin Chúa chúc lành cho con. Xin Chúa Thánh Thần ở với con trong giấc ngủ và giúp con ngày mai sống tốt. Nhân danh Cha và Con và Thánh Thần."
- 🔥 Chỉ khi bạn trẻ muốn. Có thể nói khi con đã lên giường, hoặc nhắn tin: "Bố/mẹ cầu cho con tối nay. Xin Chúa giữ gìn con và soi sáng con."

**Theo dịp:**
- *Trước ngày thi:* "Xin Chúa ban cho con sáng suốt và bình tĩnh. Con đã cố gắng; phần còn lại mình phó thác cho Chúa."
- *Khi con ốm:* "Xin Chúa chữa lành con và cho con ngủ ngon. Bố mẹ ở ngay đây."
- *Sau khi cả nhà vừa giận nhau:* "Bố/mẹ xin lỗi con vì lúc chiều. Xin Chúa cho nhà mình biết tha thứ cho nhau."
- *Sinh nhật / lễ bổn mạng:* "Cảm ơn Chúa đã ban con cho bố mẹ. Xin thánh [tên thánh] cầu cho con."
- *Đêm trước Rước Lễ Lần Đầu (🐑):* "Ngày mai Chúa Giêsu sẽ ngự vào lòng con. Xin Chúa chuẩn bị lòng con thật sạch và thật vui."
- *Đêm trước Thêm Sức (🕊️):* "Xin Chúa Thánh Thần đến với con thật mạnh mẽ. Bố mẹ tự hào vì con."
- *Giao thừa (nhiều thế hệ):* ông bà chúc lành cho con cháu trước khi mừng tuổi. Xem [09](09-noi-dung-viet-nam.md) §5.

### 6.4 Kinh tối ngắn kèm theo

- 🐑: Dấu Thánh Giá + Kinh Kính Mừng (thủ bản cấp I).
- 🕊️🔥: thêm **Kinh Phó Dâng** (thủ bản cấp III, nguyên văn):
  > Lạy Chúa, con xin phó dâng linh hồn và xác con ở trong tay Chúa; Chúa đã phù hộ con ban ngày, thì xin Chúa cũng gìn giữ con ban đêm, kẻo sa phạm tội mất lòng Chúa, hay là chết tươi ăn năn tội chẳng kịp. Chớ gì sống chết, con được giữ một lòng kính mến Chúa luôn. A-men.

  Lưu ý sư phạm: cụm "chết tươi" có thể làm trẻ nhỏ sợ. Vì vậy không đặt kinh này làm mặc định cho 🐑. Khi dùng cho 🕊️ thì có giải thích từ khó (#54).

### 6.5 Lời nhắc

- Gửi tới **máy phụ huynh**, khoảng 20h30–20h45 (trước giờ yên lặng 21h). Bật mặc định cho 🐑, hỏi ý khi tạo hồ sơ 🕊️, **tắt** với 🔥.
- Không tính điểm, không đếm chuỗi ngày cho phụ huynh. Đây là việc của tình yêu, không phải nhiệm vụ.

---

## 7. #110 Giọng ông bà 🟢

### 7.1 Mục tiêu

Giữ lại giọng ông bà **đọc kinh** (với cung kinh của quê mình), **kể chuyện đức tin** và **chúc lành cho cháu**, làm kỷ niệm cho cả gia đình. Giáo lý Hôn nhân bài 19 "Đạo hiếu" nói đến chính việc này (nguyên văn):

> "Cũng cần nâng cao ý thức lịch sử về gia đình: Quan tâm bảo tồn gia phả và những kỷ vật của ông bà cha mẹ đã qua đời. Gia đình nào đã thất lạc gia phả, nên tìm cách dựng lại những gì còn biết được, nên làm càng sớm càng tốt khi những bậc cao niên trong dòng họ còn đủ minh mẫn để cung cấp các dữ liệu họ nắm được."

### 7.2 Ghi những gì

| Loại bản ghi | Ví dụ | Dùng ở đâu trong app |
|---|---|---|
| Ông bà đọc kinh | Kinh Lạy Cha, Kính Mừng, Kinh Sáng Soi theo cung kinh của giáo xứ quê | Tùy chọn "đọc theo giọng bà" trong #69 (chữ biến mất) và #106 |
| Kể chuyện đức tin | Ngày ông được rửa tội; hồi xưa đi lễ thế nào; ông bà giữ đạo trong lúc khó khăn ra sao | Album gia đình; thẻ bữa cơm (#107, thẻ 16) |
| Chúc lành cho cháu | Lời chúc đầu năm, chúc ngày Rước Lễ Lần Đầu | Mở lại đúng dịp (#89, Tết) |
| Bài hát | Bài hát đạo ông bà hay hát | Mục "Bài hát của nhà mình" |

### 7.3 Bộ câu hỏi phỏng vấn ông bà (cho 🕊️ và 🔥)

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.

1. Ông/bà được rửa tội ở đâu, khi nào? Tên thánh của ông/bà là gì?
2. Hồi nhỏ, nhà ông/bà đọc kinh tối thế nào? Ai xướng kinh?
3. Ông/bà còn nhớ ngày Rước Lễ Lần Đầu của mình không?
4. Ngày xưa đi lễ Chúa Nhật có xa không, đi bằng gì?
5. Có lần nào ông/bà thấy Chúa giúp mình rõ nhất?
6. Ông/bà thích kinh nào nhất? Ông/bà đọc cho cháu nghe được không?
7. Ông/bà học giáo lý với ai? Hồi đó học thuộc thế nào?
8. Nhà mình có truyền thống gì vào ngày Tết, ngày giỗ?
9. Ông/bà muốn dặn các cháu điều gì về đức tin?
10. Ông/bà chúc lành cho cháu một câu được không?

### 7.4 Kỹ thuật và quyền riêng tư

- Ghi âm bằng micro của máy, lưu **trong máy** (âm thanh nén, mono). Khoảng 1 MB cho 1–2 phút. Phát lại bằng `just_audio` (đã có trong danh sách package của kế hoạch). Package ghi âm cụ thể chọn ở [11](11-ky-thuat-data-model.md).
- **Hỏi ý ông bà trước khi ghi.** Bản ghi có nút xóa. Không tự đăng đi đâu.
- **Không bao giờ tải lên kho của dự án.** Muốn giữ lâu dài thì sao lưu vào Drive của gia đình (#52). Muốn chia sẻ thì gia đình tự gửi qua Zalo (deep link #28).
- **Khi ông bà đã qua đời:** app **không tự phát** giọng ông bà bất ngờ. Chỉ phát khi người dùng chọn. Ngày giỗ (lịch gia đình) chỉ gợi ý nhẹ: "Hôm nay là ngày giỗ bà. Cả nhà có muốn nghe lại bà đọc kinh không?" Có nút "Không nhắc nữa".

---

## 8. Những điều KHÔNG làm

| Không làm | Lý do |
|---|---|
| Chấm điểm hay xếp hạng gia đình, so sánh gia đình này với gia đình khác | Trái nguyên tắc 4 (không xếp hạng lòng đạo đức); gây mặc cảm cho gia đình khó khăn |
| Gửi tiến độ của con cho GLV mà phụ huynh không bấm gửi | Dữ liệu trẻ vị thành niên ([../idea.md](../idea.md) §6). Trong thử nghiệm, phụ huynh *chủ động* gửi bản tổng kết ([12](12-lo-trinh-do-luong.md)) |
| Cổng cho phụ huynh xem nhật ký hay xét mình của 🔥 | Phá vỡ niềm tin, và nhiều khả năng bạn trẻ sẽ bỏ app |
| Lưu nội dung xét mình | Xét mình là chuẩn bị cho bí tích, không phải hồ sơ |
| Thông báo trách móc ("Hôm qua nhà bạn chưa đọc kinh") | Nguyên tắc 3: không gây mặc cảm |
| Mặc định mọi gia đình có đủ cha và mẹ | Trẻ mồ côi, cha mẹ ly thân, cha mẹ đi làm xa: luôn có câu thay thế, dùng cách gọi "người chăm sóc con" khi cần |

---

## 9. Câu hỏi mở cần người duyệt quyết định

1. Có nên đưa **phần lõi #108** (PIN + quản lý nhiều hồ sơ) lên GĐ 1 như đề xuất ở đầu tài liệu không?
2. Cách diễn đạt **lời chúc lành của cha mẹ** (§6.3): cha xứ chọn một công thức chuẩn để cả giáo xứ dùng chung.
3. Văn bản các kinh theo mùa chưa có trong `.ref` (Lạy Nữ Vương Thiên Đàng, Vực Sâu, Đàng Thánh Giá…): lấy từ **sách kinh nào** của giáo phận?
4. Mức giới hạn thời gian mặc định (§5.6): cần số liệu từ đợt thử nghiệm.
5. Khi **giáo án và thủ bản đánh số bài khác nhau** (§4.5), app hiển thị số bài theo sách nào cho phụ huynh? Đề xuất: theo thủ bản.
