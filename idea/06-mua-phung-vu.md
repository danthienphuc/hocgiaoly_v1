# 06. Mỗi mùa phụng vụ một trải nghiệm: #91–#97

> Thuộc thư mục [idea/](README.md). Dựa trên **#12 Lịch phụng vụ tính tại máy** ở [../idea.md](../idea.md) §3.1 (computus Phục Sinh + bảng lễ riêng Việt Nam, không phụ thuộc API nào). Ba hồ sơ 🐑🕊️🔥: [01-ho-so-lua-tuoi.md](01-ho-so-lua-tuoi.md). Lời Chúa hằng ngày theo mùa: [04-phut-gap-chua.md](04-phut-gap-chua.md). Lời nhắc theo mùa (#86, #88): [05-loi-nhac-thanh-thien.md](05-loi-nhac-thanh-thien.md). Tết, 117 Thánh Tử Đạo, cung kinh: [09-noi-dung-viet-nam.md](09-noi-dung-viet-nam.md).
>
> **Tài liệu gốc trích trong file này:** [Thủ bản cấp I](<../.ref/giao-ly/THỦ BẢN ĐẾN BÀN TIỆC THÁNH.docx>) · [Thủ bản cấp II](<../.ref/giao-ly/THỦ BẢN LỚN LÊN TRONG CHÚA THÁNH THẦN.docx>) (Phép lần hạt ngắm tắt, bài 30 Phụng vụ) · [Thủ bản cấp III](<../.ref/giao-ly/THỦ BẢN SỐNG ĐẠO.docx>) (bài 18 Lịch sử Hội Thánh Việt Nam, bài 43, Kinh Sáu Điều Răn) · [Bộ sách Hiệp Thông](<../.ref/giao-ly/bộ sách giáo lý hiệp thông.docx>) (ký hiệu Kinh Thánh cho Cây Giê-sê)

**Quy ước:** như [02](02-phuong-phap-hoc.md) đầu file. “…” là nguyên văn có ghi nguồn; «…» là câu tự soạn, luôn thuộc ghi chú ✍️ dưới đây. Câu Kinh Thánh không có trong tài liệu đã trích thì **chỉ ghi ký hiệu**, không chép lời.

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app. *(Ghi chú này áp dụng cho **mọi** câu trong «…» ở file này, kể cả câu ngắn trên giao diện như «Mừng con trở lại!». Kịch bản, truyện, câu trả lời dài còn có ghi chú ✍️ riêng ngay tại chỗ.)*

---

## 1. Tổng quan

| # | Mùa / dịp | Trải nghiệm chính | Hồ sơ | Chi phí | Giai đoạn |
|---|---|---|---|---|---|
| 91 | Mùa Vọng | Vòng nến ảo; **Cây Giê-sê** 24 ngày | 🐑🕊️🔥 | 🟢 | GĐ2 |
| 92 | Giáng Sinh | Hang đá: mỗi việc lành một cọng rơm cho máng cỏ; các nhân vật đến dần trong mùa Giáng Sinh | 🐑🕊️🔥 | 🟢 | GĐ2 |
| 93 | Mùa Chay 40 ngày | Lịch 40 hy sinh nhỏ; **lọ hạt hy sinh**; Đàng Thánh Giá thứ Sáu | 🐑🕊️🔥 | 🟢 | GĐ2 |
| 94 | Mùa Phục Sinh | Vườn nở hoa; 50 ngày "Alleluia"; 9 ngày chờ Chúa Thánh Thần | 🐑🕊️🔥 | 🟢 | GĐ2 |
| 95 | Các tháng kính | Tháng 3 Thánh Giuse · 5 Hoa · 6 Thánh Tâm · 10 Mân Côi · 11 Các Linh Hồn (và 24/11 Các Thánh Tử Đạo Việt Nam) | 🐑🕊️🔥 | 🟢 | GĐ2 |
| 96 | Tết | **Hái lộc Lời Chúa**; cầu cho ông bà tổ tiên ngày mồng Hai | 🐑🕊️🔥 | 🟢 | GĐ2 |
| 97 | Màu áo lễ | Giao diện đổi màu theo màu phụng vụ trong ngày | 🐑🕊️🔥 | 🟢 | GĐ2 |

Thủ bản cấp II bài 30 (GLCG.199–200) là nền giáo lý cho cả file này: “Năm Phụng vụ là thời gian Hội thánh cử hành các mầu nhiệm Chúa Ki-tô theo chu kỳ hằng năm (PV.103).” và “Năm Phụng vụ được tổ chức thành các mùa, là Mùa Vọng, mùa Giáng sinh, mùa Chay, mùa Phục sinh và mùa thường niên. Hội thánh cử hành năm Phụng vụ để giúp ta sống mầu nhiệm Chúa Ki-tô, hầu chuẩn bị đón Người trở lại vinh quang.”

---

## 2. Nguyên tắc chung

1. **Lịch tính trên máy** (#12). Mọi ngày trong file này tính từ ngày Phục Sinh và lễ Giáng Sinh, cộng bảng lễ riêng của Việt Nam. Không gọi API, chạy được cả khi mất mạng nhiều năm.
2. **Mỗi trải nghiệm có 3 bản** theo hồ sơ (`variants: {cl, cn, md}`): 🐑 1 câu + 1 tranh · 🕊️ một đoạn ngắn + một câu hỏi · 🔥 bản văn đầy đủ + câu hỏi suy niệm.
3. **Nằm gọn trong Phút Gặp Chúa** (#80) hoặc giờ kinh gia đình (#106). Không tạo thêm "nhiệm vụ mùa" làm dài phiên.
4. **Bỏ lỡ không mất gì.** Ngày nào chưa làm thì làm bù được, hoặc bỏ qua. Không có ô đỏ "ngày bị lỡ".
5. **Ra đời thật:** mỗi mùa có một việc gia đình làm cùng nhau ngoài màn hình (vòng nến thật, hang đá thật, lọ hạt thật, dâng hoa thật).
6. Vườn Nho (#98) và Giỏ Hoa Thiêng (#99) đổi dáng theo mùa ([07](07-khich-le-lanh-manh.md)).

---

## 3. Lịch cả năm phụng vụ

Ví dụ năm phụng vụ **2026–2027** (Chúa Nhật **năm B**, ngày thường **năm I**). Ngày tính bằng thuật toán computus; app tự tính cho mọi năm.

| Mùa / dịp | Quy tắc tính | Ví dụ 2026–2027 | Màu áo lễ | Trải nghiệm |
|---|---|---|---|---|
| **Mùa Vọng** | Bắt đầu Chúa Nhật thứ tư trước lễ Giáng Sinh (rơi trong 27/11–3/12), kết thúc chiều 24/12. Dài 22–28 ngày | 29/11 → 24/12/2026 (26 ngày) | Tím; Chúa Nhật III có thể hồng | #91 |
| **Mùa Giáng Sinh** | Chiều 24/12 → lễ Chúa Giêsu chịu phép rửa | 24/12/2026 → 10/1/2027 | Trắng | #92 |
| **Mùa Thường Niên (phần 1)** | Sau lễ Chúa chịu phép rửa → thứ Ba trước Lễ Tro | 11/1 → 9/2/2027 | Xanh lá | Tết rơi vào đây năm 2027 (#96) |
| **Mùa Chay** | Thứ Tư Lễ Tro (Phục Sinh − 46 ngày) → trước lễ Tiệc Ly chiều Thứ Năm Tuần Thánh | 10/2 → 25/3/2027 | Tím; Chúa Nhật IV có thể hồng; Chúa Nhật Lễ Lá đỏ | #93 |
| **Tam Nhật Vượt Qua** | Chiều Thứ Năm Tuần Thánh → chiều Chúa Nhật Phục Sinh | 25/3 → 28/3/2027 | Thứ Năm trắng · Thứ Sáu đỏ · Canh thức Phục Sinh trắng | #93 |
| **Mùa Phục Sinh** | 50 ngày: Chúa Nhật Phục Sinh → Chúa Nhật Hiện Xuống | 28/3 → 16/5/2027 | Trắng; Hiện Xuống đỏ | #94 |
| **Mùa Thường Niên (phần 2)** | Sau Hiện Xuống → trước Chúa Nhật I Mùa Vọng; kết bằng lễ Chúa Kitô Vua | 17/5 → 27/11/2027 (Chúa Kitô Vua 21/11/2027) | Xanh lá; Chúa Kitô Vua trắng | Mùa "hái nho" ở Vườn Nho (#98) |
| **Tháng 3: Thánh Giuse** | Lễ 19/3 | 19/3/2027 (thứ Sáu Mùa Chay) | Trắng | #95 |
| **Tháng 5: Tháng Hoa** | Cả tháng 5 | 5/2027 (phần lớn trong mùa Phục Sinh) | (theo mùa) | #95, #99 |
| **Tháng 6: Thánh Tâm** | Lễ Thánh Tâm: thứ Sáu sau Chúa Nhật II sau Hiện Xuống (Phục Sinh + 68 ngày) | 4/6/2027 | Trắng | #95 |
| **Tháng 10: Mân Côi** | Cả tháng; lễ Đức Mẹ Mân Côi 7/10 | 7/10/2027 | Trắng (lễ 7/10) | #95 |
| **Tháng 11: Các Linh Hồn** | 1/11 Các Thánh; 2/11 cầu cho các tín hữu đã qua đời | 1–2/11/2027 | 1/11 trắng; 2/11 tím (hoặc đen) | #95 |
| **24/11: Các Thánh Tử Đạo Việt Nam** | Lễ riêng của Việt Nam | 24/11/2026 và 24/11/2027 | Đỏ | #95, Album #100 |
| **Tết Nguyên Đán** | Theo âm lịch; Giao thừa, Mồng Một, Mồng Hai, Mồng Ba | Mồng Một ≈ 6/2/2027 (**cần đối chiếu âm lịch**) | Theo Lịch Công giáo Việt Nam năm đó (**cần tra**) | #96 |

**Vì sao phải tính, không gõ tay:** năm 2027, lễ Truyền Tin 25/3 trùng Thứ Năm Tuần Thánh nên được dời sang thứ Hai sau Chúa Nhật II Phục Sinh (5/4/2027). Những luật dời lễ như vậy phải nằm trong bộ lịch #12, tham khảo cách `romcal` xử lý.

**Một số ngày khác nên có trong lịch** (bổ sung dần): 2/2 Dâng Chúa Giêsu vào Đền Thánh (nến) · 25/3 Truyền Tin · 26/7 Chân phước Anrê Phú Yên ([09](09-noi-dung-viet-nam.md)) · 15/8 Đức Mẹ Lên Trời · 8/12 Đức Mẹ Vô Nhiễm · lễ quan thầy giáo xứ (GLV nhập).

---

## 4. #91 · Mùa Vọng

`🐑🕊️🔥 · 🟢 · GĐ2`

### Vòng nến ảo
- Vòng lá xanh có 4 nến: 3 tím, 1 hồng (Chúa Nhật III).
- Từ Chúa Nhật nào thì mới thắp được nến của Chúa Nhật đó. Nến đã thắp thì sáng suốt mùa.
- **Ra đời thật:** gợi ý cả nhà làm vòng nến thật, thắp trong giờ kinh tối Chúa Nhật (#106).

### Cây Giê-sê: 24 ngày
**Cơ chế:** mỗi ngày từ **1/12 đến 24/12**, trẻ nghe hoặc đọc một câu chuyện ngắn rồi **treo một biểu tượng** lên cây. Ngày 25/12, ngôi sao đặt lên đỉnh cây. Cây đi từ tạo dựng tới Chúa Giêsu, theo dòng tổ tiên và các ngôn sứ (Is 11,1: chồi non mọc lên từ gốc Giê-sê).
- Mùa Vọng thật dài 22–28 ngày. App chạy Cây Giê-sê **theo ngày dương lịch 1/12–24/12** cho đơn giản. Nếu Mùa Vọng bắt đầu trước 1/12 (như 29/11/2026), những ngày đầu dùng để "dựng cây" và làm vòng nến.
- Ngày nào lỡ thì treo bù. Không có ô trống màu đỏ.
- Bảng dưới chỉ ghi **nhân vật, biểu tượng và ký hiệu Kinh Thánh**. Truyện cho từng hồ sơ do GLV viết ([10-quy-trinh-noi-dung.md](10-quy-trinh-noi-dung.md)). Cột cuối cho biết bài nào trong hai bộ sách đã dùng đoạn này, để tái dùng tranh và truyện.

| Ngày | Nhân vật / biến cố | Biểu tượng treo | Ký hiệu Kinh Thánh | Đã có trong bài |
|---|---|---|---|---|
| 1 | Thiên Chúa sáng tạo | Mặt trời, mặt trăng và trái đất | St 1,1–2,4a | Cấp I bài 01; Hiệp Thông năm 1 buổi 3–6 |
| 2 | A-đam và E-va | Cây có trái | St 3,1-15 | Cấp I bài 03; cấp II bài 03 |
| 3 | Nô-ê | Con tàu và cầu vồng | St 6,5–9,17 | |
| 4 | Áp-ra-ham | Bầu trời đầy sao | St 12,1-5; 15,1-6 | HT4 buổi 2 |
| 5 | I-xa-ác | Bó củi và con chiên đực | St 22,1-14 | HT4 buổi 3 |
| 6 | Gia-cóp | Chiếc thang lên trời | St 28,10-16 | HT4 buổi 5 |
| 7 | Giu-se, con ông Gia-cóp | Áo nhiều màu | St 37,3-11; 45,3-7 | HT4 buổi 6 |
| 8 | Mô-sê | Bụi gai bốc cháy | Xh 3,1-12 | HT4 buổi 8 |
| 9 | Lễ Vượt Qua | Con chiên và khung cửa | Xh 12,1-14 | HT4 buổi 9 |
| 10 | Giao ước Xi-nai | Hai bia đá | Xh 19,1-8; 20,1-17 | HT4 buổi 10; cấp I bài 18 |
| 11 | Giô-suê | Chiếc kèn | Gs 6,1-20 | HT4 buổi 11 |
| 12 | Bà Rút | Bó lúa | R 1,16-17; 4,13-17 | |
| 13 | Sa-mu-en | Ngọn đèn | 1 Sm 3,1-10 | HT4 buổi 14 |
| 14 | Gốc Giê-sê | Gốc cây đâm chồi | Is 11,1-10 | (giáo án cấp II có trích đoạn này) |
| 15 | Vua Đa-vít | Cây đàn và vương miện | 1 Sm 16,1-13 | HT4 buổi 16 |
| 16 | Vua Sa-lô-môn | Đền thờ | 1 V 3,5-14 | HT4 buổi 17 (1 V 3,16-28) |
| 17 | Ngôn sứ Ê-li-a | Ngọn lửa trên bàn thờ | 1 V 18,20-39 | HT4 buổi 19 |
| 18 | Ngôn sứ I-sai-a | Viên than hồng | Is 6,6-8; 7,14; 9,1-6 | HT4 buổi 20 |
| 19 | Ngôn sứ Giê-rê-mi-a | Trái tim (giao ước mới ghi vào lòng) | Gr 31,31-34 | HT4 buổi 21 |
| 20 | Ngôn sứ Mi-kha | Làng Bê-lem nhỏ bé | Mk 5,1-4 (**cần đối chiếu cách đánh số câu của bản CGKPV**) | |
| 21 | Ông Da-ca-ri-a và bà Ê-li-sa-bét | Bình hương | Lc 1,5-25 | HT4 buổi 23 (Lc 1,8-25) |
| 22 | Gioan Tẩy Giả | Vỏ sò và dòng nước | Lc 3,1-18 | HT4 buổi 23 |
| 23 | Đức Ma-ri-a | Hoa huệ trắng | Lc 1,26-38 | Cấp I bài 11; cấp II bài 15 (Lc 1,28) |
| 24 | Thánh Giu-se | Dụng cụ thợ mộc | Mt 1,18-25 | |
| 25/12 | **Chúa Giê-su sinh ra** | Ngôi sao trên đỉnh cây | Lc 2,1-20 | Hiệp Thông năm 1 buổi 14; cấp I bài 04 |

### Bản trải nghiệm cho 3 hồ sơ

| | 🐑 | 🕊️ | 🔥 |
|---|---|---|---|
| Vòng nến | Bố mẹ cùng chạm thắp nến; bài hát Mùa Vọng ngắn | Tự thắp; đọc ý nghĩa nến tuần này | Một dòng nhỏ ở đầu màn hình: "Mùa Vọng · tuần 2"; không hoạt hình |
| Cây Giê-sê | Nghe truyện 1 phút, chạm treo biểu tượng, tô màu biểu tượng (#65) | Đọc truyện, tìm nhân vật trên dòng thời gian (#60), sưu tập đủ 24 biểu tượng | Đọc đoạn Kinh Thánh theo ký hiệu + một câu hỏi: «Nhân vật hôm nay báo trước điều gì về Chúa Giêsu?» Có thể dùng Lectio (#64) |
| Ra đời thật | Treo biểu tượng giấy lên một cành cây thật ở nhà | Cùng em nhỏ làm cây thật | Mỗi tuần làm một việc chuẩn bị đón Chúa (đi xưng tội trước Giáng Sinh, giúp xứ trang trí hang đá) |

**Phụ thuộc:** #12, #60, #64, #65, #80, #106; cọng rơm của #92 bắt đầu thu từ đầu Mùa Vọng.

---

## 5. #92 · Giáng Sinh

`🐑🕊️🔥 · 🟢 · GĐ2`

### Hang đá và cọng rơm
1. **Trong Mùa Vọng:** hang đá có máng cỏ **trống**. Mỗi "Việc lành hôm nay" (#80) đã làm, trẻ đặt **một cọng rơm** vào máng cỏ cho êm.
2. **Đêm 24/12:** Hài Nhi được đặt vào máng cỏ. **Hài Nhi luôn đến, dù máng cỏ có ít hay nhiều rơm.** Lời của app không bao giờ là "con chưa đủ rơm".
3. **Trong mùa Giáng Sinh**, các nhân vật đến dần: mục đồng (25/12) → Thánh Gia (Chúa Nhật lễ Thánh Gia) → Ba Vua (lễ Hiển Linh) → cảnh Chúa chịu phép rửa (ngày kết mùa).
4. **Ra đời thật:** cả nhà làm hang đá; trẻ bỏ một cọng rơm giấy cho mỗi việc lành, giống hệt trên app.

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.
>
> Lời đêm 24/12 cho 🐑: «Chúa Giêsu đến rồi! Chúa đến vì Chúa thương con, chứ không phải vì con giỏi. Mỗi cọng rơm là một lần con nói "Con thương Chúa".»

| | 🐑 | 🕊️ | 🔥 |
|---|---|---|---|
| Hang đá | Kéo cọng rơm vào máng cỏ; tiếng chuông nhỏ | Hang đá + nhân vật đến dần; mỗi nhân vật kèm một câu hỏi | Không có hang đá hoạt hình. Mỗi ngày trong tuần Bát Nhật một câu Lời Chúa và một việc bác ái mùa Giáng Sinh |
| Việc gia đình | Làm hang đá thật; hát một bài Giáng Sinh trong giờ kinh (#106) | Viết thiệp Giáng Sinh tặng ông bà (#65) | Đi thăm hoặc giúp một gia đình khó khăn cùng giới trẻ giáo xứ |

**Phụ thuộc:** #65, #80, #106; Vườn Nho mùa Giáng Sinh ([07](07-khich-le-lanh-manh.md)).

---

## 6. #93 · Mùa Chay 40 ngày

`🐑🕊️🔥 · 🟢 · GĐ2`

### Bốn mươi ngày được đếm thế nào
Từ Thứ Tư Lễ Tro tới hết Thứ Bảy Tuần Thánh là 46 ngày. Bỏ 6 Chúa Nhật (mỗi Chúa Nhật là một "Phục Sinh nhỏ", ngày mừng) còn đúng **40 ngày**. App đưa **một ý hy sinh** cho mỗi ngày trong 40 ngày ấy. **Chúa Nhật không có hy sinh.** Trẻ có thể đổi ý khác trong danh sách, hoặc tự nghĩ ra.

### Luật Hội Thánh về giữ chay và kiêng thịt

Kinh Sáu Điều Răn (thủ bản cấp III) có “Giữ chay những ngày Hội thánh buộc,” và “Kiêng thịt ngày thứ sáu cùng các ngày khác Hội thánh dạy.” Theo Giáo luật điều 1252: luật **kiêng thịt** buộc từ **đủ 14 tuổi**; luật **giữ chay** buộc từ **đủ 18 tuổi** đến đầu năm 60 tuổi. (Hội đồng Giám mục mỗi nước có thể quy định chi tiết; **cần đối chiếu quy định HĐGMVN hiện hành.**)

**Hệ quả cho app:**
- 🔥 từ 14 tuổi: app nhắc **kiêng thịt** Thứ Tư Lễ Tro và các thứ Sáu Mùa Chay như một **bổn phận**, không xếp chung với "hy sinh tự nguyện".
- 🐑🕊️: **không có ý hy sinh nào là nhịn ăn bữa chính, nhịn uống nước, hay làm đau thân thể.** Chỉ có "bớt quà vặt", "chọn món đơn giản cùng gia đình".

### 40 ý hy sinh nhỏ, phân theo tuổi

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.

| # | Ý hy sinh | Hồ sơ |
|---|---|---|
| 1 | Nhường em món đồ chơi con thích nhất trong một buổi | 🐑 |
| 2 | Tự dọn đồ chơi mà không cần ai nhắc | 🐑 |
| 3 | Ăn món con không thích mà không cằn nhằn | 🐑 |
| 4 | Xếp dép cả nhà ngay ngắn ở cửa | 🐑 |
| 5 | Nói «con cảm ơn» và «con xin lỗi» ít nhất 3 lần hôm nay | 🐑 |
| 6 | Tắt TV ngay lần đầu mẹ gọi | 🐑 |
| 7 | Ôm ông bà và nói «con thương ông bà» | 🐑 |
| 8 | Để dành một cái kẹo của hôm nay cho vào hộp quà tặng bạn nghèo | 🐑 |
| 9 | Cầu nguyện cho một bạn con chưa thích chơi cùng | 🐑 |
| 10 | Giúp mẹ bày chén đũa hoặc nhặt rau | 🐑 |
| 11 | Tưới cây trong nhà | 🐑 |
| 12 | Đi ngủ đúng giờ, không mè nheo | 🐑 |
| 13 | Bỏ một đồng tiền tiết kiệm vào ống heo bác ái Mùa Chay | 🐑🕊️ |
| 14 | Vẽ tặng một tấm thiệp cho người đang buồn | 🐑🕊️ |
| 15 | Không chơi game hoặc xem video hôm nay (hoặc bớt 30 phút) | 🕊️ |
| 16 | Nhịn nước ngọt, trà sữa cả tuần; góp số tiền đó vào ống bác ái | 🕊️🔥 |
| 17 | Làm xong bài tập rồi mới chơi, không cần ai nhắc | 🕊️ |
| 18 | Cả ngày không chê bạn nào | 🕊️ |
| 19 | Rủ một bạn hay ngồi một mình chơi cùng | 🕊️ |
| 20 | Rửa chén sau bữa tối | 🕊️ |
| 21 | Đọc một chục kinh Mân Côi cho một người bệnh | 🕊️ |
| 22 | Dậy ngay khi chuông báo thức reo | 🕊️🔥 |
| 23 | Viết thư cảm ơn thầy cô hoặc GLV | 🕊️ |
| 24 | Cùng gia đình giữ bữa cơm thứ Sáu đơn sơ | 🕊️ |
| 25 | Nhận lỗi trước khi bị phát hiện | 🕊️ |
| 26 | Gom quần áo, sách cũ còn tốt để tặng | 🕊️ |
| 27 | Cả ngày không phàn nàn (đeo một sợi dây ở tay để tự nhắc) | 🕊️🔥 |
| 28 | Một ngày không dùng mạng xã hội, hoặc tắt thông báo tới tối | 🔥 |
| 29 | Không dùng điện thoại trong bữa cơm gia đình cả tuần | 🔥 |
| 30 | Nhắn tin làm hòa với một người bạn đang giận | 🔥 |
| 31 | Đi đường không nghe nhạc, dành 10 phút thinh lặng với Chúa | 🔥 |
| 32 | Không bình luận tiêu cực trên mạng hôm nay | 🔥 |
| 33 | Kèm bài miễn phí cho một em nhỏ hoặc một bạn học yếu | 🔥 |
| 34 | 30 phút trò chuyện với ông bà hoặc bố mẹ, không màn hình | 🔥 |
| 35 | Đi lễ thêm một ngày thường trong tuần | 🔥 |
| 36 | Kiêng thịt đúng luật Hội Thánh (từ 14 tuổi); giữ chay đúng luật (từ 18 tuổi) | 🔥 |
| 37 | Bớt chi tiêu cho đồ ăn vặt và gửi số tiền đó vào quỹ bác ái giáo xứ | 🔥 |
| 38 | Dậy sớm 15 phút đọc Tin Mừng trong ngày (#64) | 🔥 |
| 39 | Viết ra 3 điều tốt của một người con đang khó chịu | 🔥 |
| 40 | Cùng người lớn đi thăm hoặc giúp một người già, người bệnh trong xóm đạo | 🔥 |

### Lọ hạt hy sinh
- Mỗi ngày làm một hy sinh, trẻ **bỏ một hạt** vào chiếc lọ thủy tinh trên màn hình. 🐑: bố mẹ cùng bấm. Hoàn toàn dựa trên lòng thật, **không kiểm tra, không đếm công khai**.
- Hạt có thể **dâng cho một ý cầu nguyện** trong danh sách #83 (vd. "cho ông nội đang bệnh").
- 🐑 không thấy con số, chỉ thấy lọ đầy dần. 🕊️ thấy số hạt nếu muốn. 🔥 không có lọ (dùng danh sách hy sinh dạng chữ).
- **Sáng Chúa Nhật Phục Sinh**, mọi hạt **nở thành hoa** trong Vườn Nho (#98). Lọ có 1 hạt hay 40 hạt thì đều nở; không so lọ của ai với ai.
- **Ra đời thật:** gợi ý gia đình làm lọ hạt thật (hạt đậu). Sáng Phục Sinh thay hạt bằng hoa thật dâng lên bàn thờ gia đình.
- **Lọ của lớp** (tùy chọn, 🟡 qua Sheet như giỏ hoa của lớp #99): chỉ cộng dồn số hạt cả lớp, không ghi tên ai ([07](07-khich-le-lanh-manh.md)).

### Đàng Thánh Giá mỗi thứ Sáu

Tên 14 chặng dưới đây là **tên gọi thông dụng**, chưa có trong tài liệu đã trích. Lời kinh mỗi chặng **lấy nguyên văn từ sách Đàng Thánh Giá mà giáo phận đang dùng**.

| Chặng | Tên chặng |
|---|---|
| 1 | Chúa Giêsu bị kết án tử hình |
| 2 | Chúa Giêsu vác thập giá |
| 3 | Chúa Giêsu ngã xuống lần thứ nhất |
| 4 | Chúa Giêsu gặp Đức Mẹ |
| 5 | Ông Simon vác đỡ thập giá Chúa |
| 6 | Bà Vêrônica lau mặt Chúa |
| 7 | Chúa Giêsu ngã xuống lần thứ hai |
| 8 | Chúa Giêsu an ủi các phụ nữ Giêrusalem |
| 9 | Chúa Giêsu ngã xuống lần thứ ba |
| 10 | Chúa Giêsu bị lột áo |
| 11 | Chúa Giêsu bị đóng đinh vào thập giá |
| 12 | Chúa Giêsu chết trên thập giá |
| 13 | Xác Chúa Giêsu được tháo xuống và trao cho Đức Mẹ |
| 14 | Xác Chúa Giêsu được mai táng trong mồ |

| | 🐑 | 🕊️ | 🔥 |
|---|---|---|---|
| Hình thức | Mỗi thứ Sáu đi **2–3 chặng** (14 chặng trong 6 thứ Sáu và Thứ Sáu Tuần Thánh), mỗi chặng 1 tranh + 1 câu + chắp tay. Bố mẹ dẫn | Mỗi thứ Sáu đủ 14 chặng (≈ 7 phút), mỗi chặng 1 tranh, 1 câu suy niệm, 1 "việc nhỏ" | 14 chặng với Lời Chúa và suy niệm đời thường (vd. chặng 6: lau mặt cho người bị chế giễu trên mạng). Có bản chỉ nghe |
| Ra đời thật | Đi Đàng Thánh Giá ở nhà thờ chiều thứ Sáu cùng gia đình; chạm vào 14 bức trên tường (#61) | Như 🐑, có thể đọc một chặng chung | Tham gia hoặc giúp tổ chức Đàng Thánh Giá giới trẻ |

**Tuần Thánh:** Chúa Nhật Lễ Lá (đỏ) · Thứ Năm Tuần Thánh (lễ Tiệc Ly, nối bài Thánh Thể cấp I bài 32: Chúa lập Bí tích Thánh Thể “trong bữa Tiệc sau hết, trước khi Người đi chịu chết.”) · Thứ Sáu Tuần Thánh (giữ chay, kiêng thịt theo tuổi; app chỉ hiện một màn hình tĩnh, thinh lặng, không có trò chơi) · Canh thức Phục Sinh.

**Phụ thuộc:** #12, #45 (nhắc Mùa Chay), #61, #64, #80, #83, #98, #99.

---

## 7. #94 · Mùa Phục Sinh

`🐑🕊️🔥 · 🟢 · GĐ2`

- **Vườn nở hoa:** sáng Phục Sinh, hạt trong lọ (#93) nở thành hoa trắng khắp Vườn Nho. Suốt 50 ngày, vườn có bướm và hoa trắng.
- **50 ngày "Alleluia":** mỗi ngày, trong Phút Gặp Chúa, trẻ ghi **một niềm vui** (vẽ, nói, hoặc viết một dòng) vào "chuỗi Alleluia" (nối lọ biết ơn #84). Cuối mùa xem lại cả chuỗi.
- **9 ngày chờ Chúa Thánh Thần** (từ sau lễ Thăng Thiên tới Hiện Xuống): mỗi ngày tìm hiểu một trong bảy ơn Chúa Thánh Thần (cấp II bài 09, GLCG.320), hai ngày cuối ôn lại cả bảy ơn và cầu cho những bạn sắp Thêm Sức. Rất hợp với 🕊️ đang dọn mình Thêm Sức ([01 mục 6.4](01-ho-so-lua-tuoi.md)).
- **Kinh trưa trong mùa Phục Sinh:** truyền thống đọc kinh *Lạy Nữ Vương Thiên Đàng* thay Kinh Truyền Tin. Kinh này **chưa có trong tài liệu đã trích** (thủ bản cấp I có "Kinh Lạy Nữ Vương" nhưng là một kinh khác). Cần nguyên văn từ sách kinh trước khi #86 đổi chuông 12h theo mùa.

| | 🐑 | 🕊️ | 🔥 |
|---|---|---|---|
| Alleluia | Chạm hình mặt cười + nói một câu, bố mẹ ghi | Viết hoặc vẽ | Một dòng trong nhật ký có khóa |
| Chúa Thánh Thần | Bảy ngọn lửa nhỏ, mỗi ngày thắp một ngọn | 9 ngày tìm hiểu bảy ơn, cây 7 ơn (#60) | Đọc Cv 2,1-11 ngày Hiện Xuống và tự hỏi: ơn nào mình đang cần nhất |
| Ra đời thật | Kể cho ông bà nghe Chúa sống lại | Mời một bạn đi lễ Hiện Xuống | Tham gia một việc phục vụ của giới trẻ giáo xứ |

**Phụ thuộc:** #60, #80, #84, #86, #98.

---

## 8. #95 · Các tháng kính

`🐑🕊️🔥 · 🟢 · GĐ2`

### Tháng 3: Thánh Giuse
- Gắn với lịch sử Hội Thánh Việt Nam. Thủ bản cấp III bài 18 (GLCG.151) ghi Công đồng Phố Hiến năm 1670: “Công đồng đã đưa ra một chương trình hoạt động : chia giáo xứ, chọn Thánh Giu-se làm Bổn mạng và ấn định việc đào tạo Chủng sinh qua tổ chức nhà Đức Chúa Trời.”
- Thủ bản cấp III có **Kinh Thánh Giu-se (Bổn mạng Giáo phận)** của Giáo phận Xuân Lộc. Giáo phận khác thay bằng kinh của mình.
- 🐑: tranh Thánh Giuse dạy Chúa Giêsu làm mộc; giúp bố một việc nhà. 🕊️: tìm hiểu Thánh Giuse là quan thầy Giáo hội Việt Nam. 🔥: cầu cho công ăn việc làm của bố mẹ; Lectio với Mt 1,18-25.

### Tháng 5: Tháng Hoa
- **Dâng hoa Đức Mẹ** là truyền thống rất Việt Nam. Trong app: mỗi ngày dâng một bông hoa thiêng vào giỏ (#99), cuối tháng dâng cả giỏ lên Mẹ ([07](07-khich-le-lanh-manh.md)).
- Câu hỏi–đáp nền: cấp I bài 11, GLCG.168: “Chúng ta phải đặc biệt tôn kính, mến yêu, cầu xin và trông cậy Đức Mẹ. Nhất là chúng ta bắt chước các nhân đức của Mẹ, đi theo con đường Mẹ đã đi để được đến nơi Mẹ đã đến.”
- 🐑: mỗi tối một Kinh Kính Mừng + chạm "dâng hoa". 🕊️: dâng hoa thiêng theo loại việc; tập dâng hoa ở giáo xứ. 🔥: một chục kinh Mân Côi mỗi tối, hoặc một nhân đức của Mẹ mỗi tuần.

### Tháng 6: Thánh Tâm Chúa Giêsu
- Lễ Thánh Tâm (ngày tính ở mục 3) và các thứ Sáu đầu tháng.
- Kinh nền: Kinh Dâng Mình Khi Thức Dậy (thủ bản cấp III) mở đầu “Lạy Trái Tim cực thánh Đức Chúa Giê-su, con nhờ Trái Tim cực sạch Đức Bà Ma-ri-a, mà dâng cho Trái Tim Chúa :”. Tháng 6 là dịp tốt để 🔥 thuộc kinh này.
- 🐑: tranh Thánh Tâm, «Trái tim Chúa thương con». 🕊️: mỗi ngày một việc tốt "dâng Trái Tim Chúa". 🔥: đọc Kinh Dâng Mình mỗi sáng trong tháng.

### Tháng 10: Tháng Mân Côi
**Cơ chế:** mỗi ngày đọc **một chục kinh** (1 Lạy Cha, 10 Kính Mừng, 1 Sáng Danh), ngắm một mầu nhiệm. Chuỗi hạt ảo: chạm từng hạt, máy rung nhẹ; không đếm thời gian.

**Bộ mầu nhiệm theo ngày trong tuần:** Thứ Hai và Thứ Bảy: **Vui** · Thứ Ba và Thứ Sáu: **Thương** · Thứ Tư và Chúa Nhật: **Mừng** · Thứ Năm: **Sáng**. Trong tháng 10, mỗi tuần lấy lần lượt mầu nhiệm thứ nhất, thứ hai… của bộ hôm đó.

**Lời ngắm** (nguyên văn thủ bản cấp II, mục "PHÉP LẦN HẠT NGẮM TẮT"):

| Sự | Thứ | Lời ngắm |
|---|---|---|
| **Vui** | 1 | “Thiên Thần truyền tin cho Đức Bà chịu thai. Ta hãy xin cho được ở khiêm nhường.” |
| | 2 | “Đức Bà đi viếng bà Thánh I-sa-ve. Ta hãy xin cho được lòng yêu người.” |
| | 3 | “Đức Bà sinh Đức Chúa Giê-su nơi hang đá. Ta hãy xin cho được lòng khó khăn.” |
| | 4 | “Đức Bà dâng Đức Chúa Giê-su trong Đền thánh. Ta hãy xin cho được vâng lời chịu lụy.” |
| | 5 | “Đức Bà tìm được Đức Chúa Giê-su trong Đền thánh. Ta hãy xin cho được giữ nghĩa cùng Chúa luôn.” |
| **Sáng** | 1 | “Đức Chúa Giêsu chịu phép Rửa tại sông Giođan. Ta hãy xin cho được sống đẹp lòng Đức Chúa Trời.” |
| | 2 | “Đức Ch. Giêsu làm phép lạ hóa nước thành rượu tại Cana. Ta hãy xin cho được vững tin vào quyền năng Đ.Chúa Trời.” |
| | 3 | “Đức Chúa Giêsu rao giảng Nước Trời và ơn thống hối. Ta hãy xin cho được ơn cải sửa tâm hồn.” |
| | 4 | “Đức Chúa Giêsu biến hình trên núi Tabor. Ta hãy xin cho được luôn lắng nghe Lời Người.” |
| | 5 | “Đức Chúa Giêsu lập phép Thánh Thể. Ta hãy xin cho được siêng năng rước Mình Máu Thánh Người.” |
| **Thương** | 1 | “Đức Chúa Giê-su lo buồn đổ mồ hôi máu. Ta hãy xin cho được ăn năn tội nên.” |
| | 2 | “Đức Chúa Giê-su chịu đánh đòn. Ta hãy xin cho được hãm mình chịu khó bằng lòng.” |
| | 3 | “Đức Chúa Giê-su chịu đội mão gai. Ta hãy xin cho được chịu mọi sự sỉ nhục bằng lòng.” |
| | 4 | “Đức Chúa Giê-su vác cây thánh giá. Ta hãy xin cho được vác thánh giá theo chân Chúa.” |
| | 5 | ⚠️ **Bản trích bị lỗi:** dòng này in “Đức Chúa Giê-su sống lại.”, trong khi mầu nhiệm Thương thứ năm là **Chúa Giêsu chịu chết trên thập giá**. **Không dùng dòng này.** Lấy nguyên văn từ sách kinh chính thức |
| **Mừng** | 1 | “Đức Chúa Giê-su sống lại. Ta hãy xin cho được sống lại thật về phần linh hồn.” |
| | 2 | “Đức Chúa Giê-su lên trời. Ta hãy xin cho được ái mộ những sự trên trời.” |
| | 3 | “Đức Chúa Thánh Thần hiện xuống. Ta hãy xin cho được đầy dẫy mọi ơn Đức Chúa Thánh Thần.” |
| | 4 | “Đức Chúa Trời cho Đức Mẹ lên trời. Ta hãy xin ơn chết lành trong tay Đức Mẹ.” |
| | 5 | “Đức Chúa Trời thưởng Đức Mẹ trên trời. Ta hãy xin Đức Mẹ phù hộ cho ta được thưởng cùng Đức Mẹ trên Nước Thiên đàng.” |

> Năm Sự Sáng trong thủ bản có chữ viết tắt ("Đức Ch. Giêsu", "Đ.Chúa Trời") và cách viết tên không gạch nối khác các sự còn lại. Khi nhập dữ liệu, GLV quyết định có viết đầy đủ không. App hiển thị **một** bản thống nhất.

| | 🐑 | 🕊️ | 🔥 |
|---|---|---|---|
| Hình thức | Một chục cùng bố mẹ; mỗi hạt một chấm sáng; tranh mầu nhiệm; có thể chỉ 5 Kính Mừng | Một chục tự đọc; tranh + lời ngắm; huy hiệu "Bông hồng tháng Mân Côi" khi đã ngắm cả bốn sự (#103) | Một chục hoặc trọn năm chục; thêm một câu Lời Chúa cho mỗi mầu nhiệm; chế độ chỉ nghe khi đi đường |
| Ra đời thật | Lần hạt cùng gia đình tối thứ Bảy | Đọc kinh Mân Côi ở nhà thờ hoặc ở xóm đạo | Dẫn một chục trong giờ kinh gia đình (#106) |

### Tháng 11: Các Linh Hồn
- 1/11 Các Thánh: mở thẻ "Các Thánh" trong album (#100). 2/11: cầu cho các tín hữu đã qua đời.
- Nền giáo lý: cấp II bài 14, GLCG.164: “Chúng ta dâng việc lành phúc đức cầu nguyện cho các linh hồn ấy sớm được giải thoát và chính chúng ta cũng được hưởng nhờ lời chuyển cầu của các Ngài.”
- **Danh sách ông bà tổ tiên của gia đình:** tên thánh, tên, ngày mất. Có thể nhập **ngày giỗ theo âm lịch**; app tự đổi sang dương lịch hằng năm (thuật toán âm lịch chạy trên máy, 🟢). Danh sách **chỉ lưu trong máy**, có thể sao lưu vào Drive của gia đình (#52).
- Mỗi ngày tháng 11, trong Phút Gặp Chúa có một dòng: «Hôm nay mình nhớ ông/bà…» (lấy lần lượt trong danh sách).
- 🐑: chạm vào ảnh ông bà và đọc một Kinh Kính Mừng. 🕊️: thêm "Viếng nghĩa trang cùng gia đình" làm nhiệm vụ. 🔥: cầu cho cả những người không ai nhớ tới.

### 24/11: Các Thánh Tử Đạo Việt Nam
- Thủ bản cấp III bài 18, GLCG.154: “Trong số hàng trăm ngàn người đổ máu đào minh chứng cho đức tin, đã có 117 vị được Đức Thánh Cha Gio-an Phao-lô II suy tôn lên bậc Hiển thánh ngày 19/6/1988.”
- Màu áo lễ **đỏ** (#97). Trong tháng 11, mỗi ngày giới thiệu vài vị (nối Album #100 và nội dung ở [09-noi-dung-viet-nam.md](09-noi-dung-viet-nam.md)).
- 🐑: thẻ hình một vị thánh nhỏ tuổi hoặc gần gũi, kể 1 phút. 🕊️: bản đồ Việt Nam đánh dấu nơi các thánh chịu chết, sưu tập thẻ. 🔥: đọc một bài ngắn về một vị, vd. Thánh Tôma Trần Văn Thiện, chàng thanh niên 18 tuổi đã từ chối lời dụ làm quan để giữ đạo (truyện mẫu ở [09 mục 2.5](09-noi-dung-viet-nam.md), chỉ dùng dữ kiện đã có nguồn), rồi tự hỏi: hôm nay "làm chứng" nghĩa là gì với mình.

**Phụ thuộc:** #9, #52, #80, #86, #99, #100, #103, #106.

---

## 9. #96 · Tết

`🐑🕊️🔥 · 🟢 · GĐ2`

Thánh lễ những ngày Tết theo lịch HĐGMVN: Giao thừa và Mồng Một cầu bình an năm mới · **Mồng Hai kính nhớ ông bà tổ tiên và cha mẹ** · Mồng Ba thánh hóa công ăn việc làm. (**Cần đối chiếu Lịch Công giáo Việt Nam năm đó**, nhất là khi Tết rơi vào Mùa Chay.)

### Hái lộc Lời Chúa

**Cơ chế:**
1. Từ Giao thừa tới hết Mồng Ba, màn hình chính có **cây mai** (hoặc cây đào, tùy miền chọn trong cài đặt) đầy nụ.
2. Mỗi người trong nhà, kể cả ông bà dùng chế độ "khách" ([01 mục 9](01-ho-so-lua-tuoi.md)), được **hái một lộc mỗi ngày trong 3 ngày Tết** (thống nhất với [09 mục 5.3](09-noi-dung-viet-nam.md)): chạm vào một nụ, nụ nở ra **một câu Lời Chúa** kèm tranh. Cả nhà có thể hái chung trên TV.
3. Lộc có 3 bản theo hồ sơ: 🐑 câu ngắn + tranh + giọng đọc; 🕊️ câu + một câu hỏi «Năm nay mình sống câu này thế nào?»; 🔥 câu đầy đủ + chọn theo **chủ đề** (bình an · can đảm · biết ơn · yêu thương · phục vụ) thay vì chạm nụ.
4. Hái xong, mở được **"Xem cả cây lộc"**: thấy hết mọi câu trên cây. **Câu nào cũng là quà**, không có câu "tốt hơn".
5. Câu vừa hái có thể chọn làm **Câu Lời Chúa của tuần đầu năm** (#78), in thành thiệp chúc Tết (#65), hoặc chia sẻ qua cổng phụ huynh.
6. **Ra đời thật:** nhiều giáo xứ có hái lộc Lời Chúa trong lễ Giao thừa. App gợi ý gia đình đọc lộc của từng người trong bữa cơm Mồng Một.

**Cần tránh để không bị hiểu như bói toán.** Thủ bản cấp III bài 43 (GLCG.381) liệt kê tội nghịch điều răn thứ nhất, trong đó có “– Một là mê tín dị đoan,” và “– Ba là bói toán và ma thuật,”. Vì vậy:

| Không làm | Làm |
|---|---|
| Gọi là "quẻ", "xăm", "vận may" | Gọi là **lộc Lời Chúa**: một món quà, một lời mời |
| Câu kiểu "năm nay con sẽ thi đỗ", "năm nay làm ăn phát đạt" | Câu Lời Chúa nói về tình thương, sự quan phòng, lời mời sống tốt |
| Phân loại "đại cát / hung", câu "xấu" | Mọi câu đều tích cực; không có câu đe dọa đặt ngoài văn mạch |
| Hái lại nhiều lần cho tới khi "trúng câu đẹp" | Mỗi người **một lộc mỗi ngày** trong 3 ngày Tết, không có cách hái thêm; sau khi hái thì xem được cả cây |
| Hái lộc được cộng điểm, mở thẻ, nở hoa trên vườn | Hái lộc **không gắn với khích lệ nào** ([07](07-khich-le-lanh-manh.md)): đây là phong tục, không phải phần thưởng |
| Dùng lộc để quyết định việc gì (thi cử, đi xa, làm ăn) | Màn hình giải thích cho phụ huynh: lộc là lời Chúa để suy niệm, không phải lời đoán tương lai |
| Kèm quảng cáo, mua thêm lượt hái | 0 đồng, không có gì để mua |

**Ví dụ câu cho cây lộc** (nguyên văn thủ bản; danh sách đầy đủ do GLV chọn và cha xứ duyệt):

| Câu (nguyên văn) | Nguồn |
|---|---|
| “Còn Chúa Giê-su, càng thêm tuổi, càng thêm khôn ngoan và ơn phúc trước mặt Thiên Chúa và trước mặt mọi người” (Lc 2, 52) | Thủ bản cấp II, Bài mở đầu "Em lớn khôn". Rất hợp ngày Tết, khi ai cũng "thêm tuổi" |
| “Hãy xem chim trời : chúng không gieo, không gặt, không thu tích vào kho; thế mà Cha anh em trên trời vẫn nuôi chúng. Anh em lại chẳng quí giá hơn chúng sao ?” (Mt 6,26) | Thủ bản cấp II bài 01 |
| “Thiên Chúa yêu thế gian đến nỗi đã ban Con Một, để ai tin vào Con của Người thì khỏi phải chết, nhưng được sống muôn đời” (Ga 3,16) | Thủ bản cấp II bài 04 |
| “Thầy là cây nho, anh em là cành. Ai ở lại trong Thầy và Thầy ở lại trong người ấy, thì người ấy sinh nhiều hoa trái” (Ga 15,5) | Thủ bản cấp II bài 11 |
| “Phúc cho kẻ nghe Lời Thiên Chúa và đem ra thực hành” (Lc 11,28) | Thủ bản cấp I, Bài mở đầu |
| “Chính anh em là muối cho đời… Chính anh em là ánh sáng cho trần gian” (Mt 5,13.14) | Thủ bản cấp II bài 38 |

### Mồng Hai: cầu cho ông bà tổ tiên
- Dùng danh sách ông bà tổ tiên của tháng 11 (lưu trong máy). Giờ kinh gia đình (#106) có một phần riêng ngày Mồng Hai: đọc tên từng người, rồi đọc kinh. Trình tự đầy đủ ở [09 mục 5.5](09-noi-dung-viet-nam.md).
- Lời kinh cầu cho ông bà tổ tiên **chưa có trong tài liệu đã trích**. Cần nguyên văn từ sách lễ Tết hoặc sách kinh của HĐGMVN.
- Nền giáo lý: cấp I bài 21, GLCG.396: “Dạy ta thảo kính đối với ông bà cha mẹ còn sống cũng như đã qua đời.”

| | 🐑 | 🕊️ | 🔥 |
|---|---|---|---|
| Hái lộc | Chạm nụ, nghe câu, tô màu thiệp lộc | Chạm nụ, đọc câu và câu hỏi; chép câu vào thiệp | Chọn lộc theo chủ đề; viết một quyết tâm năm mới |
| Mồng Hai | Nhìn ảnh ông bà, bố mẹ kể chuyện | Đọc tên ông bà trong giờ kinh | Hỏi chuyện ông bà về đức tin của gia đình, ghi âm làm kỷ niệm (#110) |

**Phụ thuộc:** #12 (cần thêm âm lịch), #65, #78, #106, #108 (cổng phụ huynh), #110; nội dung Tết ở [09-noi-dung-viet-nam.md](09-noi-dung-viet-nam.md).

---

## 10. Mùa Thường Niên (không có số tính năng riêng)

Mùa dài nhất trong năm, gồm hai đoạn (mục 3). Mùa này **cố ý** không có trải nghiệm "đặc biệt": đây là mùa **lớn lên đều đặn** theo Tin Mừng Chúa Nhật.

- Giao diện màu **xanh lá** (#97). Vườn Nho xanh tươi, các chùm nho lớn dần (#98).
- Phút Gặp Chúa đi theo Tin Mừng Chúa Nhật và ngày thường của chu kỳ năm A/B/C, I/II ([04](04-phut-gap-chua.md)). Câu Lời Chúa của tuần lấy từ bài học của tuần (#78).
- Các tháng kính (#95) phần lớn rơi vào mùa này.
- Năm phụng vụ **kết thúc bằng lễ Chúa Kitô Vua** (màu trắng): Vườn Nho vào "mùa hái nho", trẻ xem lại một năm của mình ([07](07-khich-le-lanh-manh.md)). Chúa Nhật sau đó là Chúa Nhật I Mùa Vọng, năm mới bắt đầu.

| | 🐑 | 🕊️ | 🔥 |
|---|---|---|---|
| Nhịp mùa | Mỗi Chúa Nhật một tranh Tin Mừng (diễn ý có nhãn) để bố mẹ kể lại sau lễ (#88) | Tối thứ Bảy đọc trước Tin Mừng Chúa Nhật; sau lễ ghi một câu mình nhớ | Lectio mỗi sáng với Tin Mừng ngày thường (#64) |
| Lễ Chúa Kitô Vua | Làm "vương miện giấy" đặt bên ảnh Chúa Giêsu trên bàn thờ gia đình | Xem lại bản đồ hành hương đã đi được bao xa (#101) | Viết một trang "một năm theo Chúa" trong nhật ký có khóa (#84) |

---

## 11. #97 · Màu áo lễ

`🐑🕊️🔥 · 🟢 · GĐ2`

### Cơ chế
- Mỗi ngày app hỏi lịch (#12): **màu phụng vụ hôm nay** là gì. Màu theo bậc lễ trong ngày (lễ trọng, lễ kính có màu riêng), nếu không thì theo mùa. Lễ nhớ không bắt buộc thì giữ màu mùa cho đơn giản.
- Màu chỉ đổi **màu nhấn** của giao diện (thanh trên cùng, nút chính, viền thẻ, dải vải nhỏ trên Vườn Nho), **không** đổi cả nền. Như vậy chữ luôn dễ đọc và chế độ tối vẫn đẹp.
- Trẻ quen màu phụng vụ mà không phải học riêng: thấy app tím thì biết đang mùa sám hối, thấy trắng là mùa vui.

### Bảng màu đề xuất (token cho lập trình viên)

| Màu phụng vụ | Dùng khi | Token sáng | Token tối | Ghi chú |
|---|---|---|---|---|
| Tím | Mùa Vọng, Mùa Chay, lễ cầu cho người đã qua đời | `#6A3D9A` | `#B39DDB` | |
| Hồng | Chúa Nhật III Mùa Vọng, Chúa Nhật IV Mùa Chay (nếu giáo xứ dùng) | `#C2185B` | `#F48FB1` | Tùy chọn; mặc định vẫn tím |
| Trắng | Mùa Giáng Sinh, Mùa Phục Sinh, lễ Chúa, lễ Đức Mẹ, các thánh không tử đạo | `#B8860B` (vàng kim) | `#E6C65C` | Trắng không thấy được trên nền trắng nên dùng vàng kim làm màu nhấn, kèm chữ "Trắng" |
| Đỏ | Lễ Lá, Thứ Sáu Tuần Thánh, Hiện Xuống, lễ Tông đồ, lễ tử đạo (24/11) | `#C62828` | `#EF9A9A` | |
| Xanh lá | Mùa Thường Niên | `#2E7D32` | `#81C784` | |
| Đen | Lễ cầu cho người đã qua đời (nơi còn dùng) | `#424242` | `#BDBDBD` | Tùy chọn; ở Việt Nam thường dùng tím |

**Trợ năng:** mọi chỗ có màu đều có **chữ** đi kèm (vd. "Mùa Chay · màu tím"), vì có trẻ khó phân biệt màu. Mã màu cần **kiểm tra tương phản theo WCAG AA** với nền thật trước khi chốt.

### Theo hồ sơ

| 🐑 | 🕊️ | 🔥 |
|---|---|---|
| Thanh trên cùng đổi màu. Thứ Bảy, Thiên Thần Nhỏ đố: «Mai cha mặc áo lễ màu gì?»; Chúa Nhật sau lễ, trẻ chạm đúng màu đã thấy (nối #61, #88) | Thanh màu + một dòng giải thích ý nghĩa màu; trò "đoán màu tuần sau" | Chỉ một vạch màu mảnh và tên mùa ở đầu màn hình |

**Phụ thuộc:** #12, #53 (chế độ tối, cỡ chữ), #61, #88; bảng màu chốt ở [11-ky-thuat-data-model.md](11-ky-thuat-data-model.md).

---

## 12. Gợi ý dữ liệu

```json
{
  "id": "season.advent.jesse.d14",
  "season": "advent",
  "date_rule": { "kind": "fixed", "month": 12, "day": 14 },
  "symbol": "jesse_stump.svg",
  "scripture_ref": "Is 11,1-10",
  "variants": {
    "cl": { "story_audio": "jesse14_cl.opus", "text": "…", "label": "dien-y" },
    "cn": { "story": "…", "question": "…" },
    "md": { "read_ref": "Is 11,1-10", "reflection": "…" }
  },
  "status": "draft | reviewed_glv | approved_priest"
}
```

Mỗi mục dùng chung kiểu `SeasonalExperience` với `variants: {cl, cn, md}` như kế hoạch §12. Ngày áp dụng là **quy tắc** (`fixed`, `easter_offset`, `advent_offset`, `lunar`), không phải ngày gõ tay.

---

## 13. Những điểm cần GLV / cha xứ duyệt

1. **Lỗi trong bản trích Năm Sự Thương thứ năm** (mục 8): cần nguyên văn đúng từ sách kinh.
2. Kinh *Lạy Nữ Vương Thiên Đàng* (mùa Phục Sinh), kinh cầu cho ông bà tổ tiên ngày Mồng Hai, lời kinh 14 chặng Đàng Thánh Giá: chưa có trong tài liệu đã trích.
3. Tên 14 chặng Đàng Thánh Giá: thống nhất theo sách giáo phận đang dùng.
4. Quy định HĐGMVN về giữ chay, kiêng thịt; cách cử hành khi Tết rơi vào Mùa Chay; màu áo lễ các ngày Tết; lễ Hiển Linh mừng vào Chúa Nhật nào.
5. Ký hiệu Kinh Thánh của Cây Giê-sê, nhất là Mk 5,1-4 (cách đánh số câu của bản CGKPV).
6. Toàn bộ khối ✍️: 40 ý hy sinh, lời đêm Giáng Sinh, các truyện Cây Giê-sê sẽ viết.
7. Danh sách câu cho cây Hái lộc Lời Chúa.
8. Ngày Tết năm 2027 (≈ 6/2/2027) cần đối chiếu âm lịch.
