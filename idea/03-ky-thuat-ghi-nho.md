# 03. Kỹ thuật ghi nhớ: #68–#79

> Thuộc thư mục [idea/](README.md). File này **bổ sung cho #4** (flashcard + lặp lại giãn cách SM-2/FSRS) và **#6** (quiz tự sinh) ở [../idea.md](../idea.md) §3.1: thuật toán vẫn chạy bên dưới; các kỹ thuật ở đây là **lớp nhìn thấy được và chơi được** đặt lên trên. Ba hồ sơ 🐑🕊️🔥: [01-ho-so-lua-tuoi.md](01-ho-so-lua-tuoi.md). Phương pháp học (truyện, bài hát, sơ đồ…): [02-phuong-phap-hoc.md](02-phuong-phap-hoc.md).
>
> **Tài liệu gốc trích trong file này:** [Thủ bản cấp I](<../.ref/giao-ly/THỦ BẢN ĐẾN BÀN TIỆC THÁNH.docx>) (Kinh Lạy Cha, Mười Điều Răn bài 18) · [Thủ bản cấp II](<../.ref/giao-ly/THỦ BẢN LỚN LÊN TRONG CHÚA THÁNH THẦN.docx>) · [Thủ bản cấp III](<../.ref/giao-ly/THỦ BẢN SỐNG ĐẠO.docx>) · [GA cấp I](<../.ref/giao-ly/GIÁO ÁN ĐẾN BÀN TIỆC THÁNH.docx>) · [Tài liệu huấn luyện GLV](<../.ref/giao-ly/tài liệu huấn luyện giáo lý viên.docx>) (Bài 17, mục 8: học thuộc lòng)

**Quy ước:** như [02](02-phuong-phap-hoc.md) đầu file. “…” là nguyên văn có ghi nguồn; «…» là câu tự soạn, luôn thuộc ghi chú ✍️ dưới đây. GLCG.n là số câu in trong thủ bản. Trong các khối chữ biến mất, `___` là **một âm tiết bị ẩn**. Khoảng trắng trước dấu `:` trong danh sách điều răn đã được dồn lại cho gọn; chữ giữ nguyên.

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app. *(Ghi chú này áp dụng cho **mọi** câu trong «…» ở file này, kể cả câu ngắn trên giao diện như «Mừng con trở lại!». Kịch bản, truyện, câu trả lời dài còn có ghi chú ✍️ riêng ngay tại chỗ.)*

---

## 1. Tổng quan 12 kỹ thuật

| # | Kỹ thuật | Hồ sơ | Chi phí | Giai đoạn | Cơ sở (xem mục 20) |
|---|---|---|---|---|---|
| 68 | Hộp thẻ Leitner nhìn thấy được | 🕊️ (🔥) | 🟢 | GĐ1 | Lặp lại giãn cách |
| 69 | Chữ biến mất dần | 🐑 (🕊️🔥) | 🟢 | GĐ1 | Gợi ý mờ dần; đọc to |
| 70 | Chỉ hiện chữ cái đầu | 🕊️ (🔥) | 🟢 | GĐ1 | Hiệu ứng tự tạo ra |
| 71 | Chơi nhanh 60 giây | 🕊️ (🔥) | 🟢 | GĐ2 (đề xuất) | Luyện truy xuất |
| 72 | Tự ghi âm & nghe lại | 🕊️🔥 (🐑) | 🟢 | Ghi âm GĐ4 (đề xuất) · nhận dạng giọng GĐ5 | Đọc to; tự kiểm |
| 73 | Mẹo nhớ bằng ngón tay & câu vè | 🕊️ (🐑) | 🟢 | GĐ2 (đề xuất) | Móc nhớ, vần điệu |
| 74 | Mỗi câu một hình | 🐑 (🕊️) | 🟢 | GĐ1 | Mã hóa kép chữ + hình |
| 75 | Ôn trộn bài | 🔥 (🕊️) | 🟢 | GĐ1 (đề xuất) | Học xen kẽ |
| 76 | Đố trước khi học | 🕊️🔥 | 🟢 | GĐ2 (đề xuất) | Kiểm tra trước |
| 77 | 3 thẻ trước giờ ngủ | 🐑🕊️🔥 | 🟢 | GĐ2 (đề xuất, cùng bản tối của #80) | Giấc ngủ củng cố trí nhớ |
| 78 | Câu Lời Chúa của tuần | 🐑🕊️🔥 | 🟢 | GĐ1 | Tổng hợp các kỹ thuật trên |
| 79 | Ngôi nhà thờ trí nhớ | 🔥 | 🟢 | GĐ5 | Phương pháp "lộ trình" (loci) |

Giai đoạn chốt ở [12-lo-trinh-do-luong.md](12-lo-trinh-do-luong.md). Cả 12 kỹ thuật chạy hoàn toàn trên máy, không cần mạng.

---

## 2. Tinh thần: học thuộc đúng cách

Tài liệu huấn luyện GLV (Bài 17, mục 8) nói rõ cả hai thái cực đều sai: “có người bắt học thuộc lòng mọi thứ, có người không cho học thuôc lòng điều gì cả, chỉ cần hiểu thôi.” Bốn lời dặn của tài liệu (mục 8.3) trở thành bốn quy tắc thiết kế của file này:

| Lời dặn (nguyên văn) | Cách app làm |
|---|---|
| “Chỉ học thuộc lòng những gì có ý nghĩa.” | Câu chỉ vào hộp học thuộc **sau khi** trẻ đã nghe bài hoặc truyện (#57) và đố trước (#76). Mỗi câu có hình (#74) và nút "nghĩa là gì?" (#54) |
| “Chia nhỏ ra.” | Kinh và câu dài được cắt thành **cụm** theo nhịp đọc (mục 6). Tài liệu còn gợi ý chia Kinh Tin Kính theo “Chúa Cha, Chúa con, Chúa Thánh Thần, Hội thánh và sự sống đời sau.” |
| “Tạo sự phấn khởi” | Chơi nhanh (#71), bài hát (#58), "đố bố mẹ" (#66) |
| “Lập lại một cách sáng tạo” | Cùng một câu nhưng mỗi lần ôn một kiểu: chữ biến mất → chữ cái đầu → điền chỗ trống → xếp câu → đọc cho bố mẹ nghe |

---

## 3. Một câu đi qua các kỹ thuật như thế nào

```text
 Đố trước (#76) → Nghe bài / truyện (#57) → Chữ biến mất 5 lượt (#69) → Chữ cái đầu (#70)
        │                                                                     │
        └──────────────────────────► vào HỘP LEITNER (#68), ngăn 1 ◄───────────┘
                                         │  lịch ôn do thuật toán #4 quyết định
          ┌──────────────────────────────┼──────────────────────────────┐
     Phút Gặp Chúa (#80)          Ôn trộn / Chơi nhanh            3 thẻ trước giờ ngủ (#77)
     đọc kinh = tự tính 1 lần ôn   (#75, #71)                      
          └──────────────────────────────┼──────────────────────────────┘
                                         ▼
                         Ngăn 5 "thuộc lòng" → ôn duy trì thưa dần
```

**Dữ liệu chung** (tên trường chốt ở [11-ky-thuat-data-model.md](11-ky-thuat-data-model.md)):

```json
{
  "id": "kinh.lay-cha",
  "kind": "kinh | hoi-dap | loi-chua | phan-bon",
  "text": "…nguyên văn…",
  "source": { "book": "thuban.c1", "section": "nhung-kinh-can-thuoc", "glcg": null },
  "chunks": ["Lạy Cha chúng con ở trên trời,", "…"],
  "images": ["lc_01.webp", "…"],
  "audio": { "cl": "laycha_cungkinh_mien_nam.opus" },
  "required_for": ["cl"],
  "review_state": { "algo": "leitner | fsrs | sm2", "box": 1, "due": "2026-10-13", "stability": 1.2, "difficulty": 5.0 }
}
```

Trạng thái ôn (`review_state`) là **dữ liệu cá nhân, chỉ lưu trong máy**, mỗi hồ sơ một bản.

---

## 4. Học thuộc cái gì ở cấp nào

Cột "Nguồn nguyên văn" là nơi app lấy chữ. **Thuộc** = vào hộp Leitner và phải đạt ngăn 4. **Làm quen** = nghe, đọc theo, không bắt thuộc. **Hiểu** = diễn đạt lại bằng lời mình, thuộc câu then chốt.

| Nội dung | Nguồn nguyên văn | 🐑 Chiên Con | 🕊️ Chứng Nhân Nhỏ | 🔥 Môn Đệ | Kỹ thuật chính |
|---|---|---|---|---|---|
| **Kinh nền tảng** | | | | | |
| Dấu Thánh Giá | Thủ bản cấp I, "Những kinh cần thuộc" | **Thuộc** (ưu tiên 1) | Ôn | Ôn | #59, #69 |
| Kinh Lạy Cha | như trên | **Thuộc** | Ôn | Ôn | #69, #70, #74 |
| Kinh Kính Mừng | như trên | **Thuộc** | Ôn | Ôn | #69, #74 |
| Kinh Sáng Danh | như trên | **Thuộc** | Ôn | Ôn | #69 |
| Kinh Ăn Năn Tội | như trên | **Thuộc** (trước xưng tội lần đầu) | Ôn | Ôn | #69, #74 |
| Kinh Cáo Mình, Kinh Tin, Kinh Cậy, Kinh Mến, Kinh Tin Kính, Kinh Đức Chúa Thánh Thần, Kinh Lạy Nữ Vương | như trên | Làm quen | **Thuộc** (Tin Kính trước Thêm Sức) | Hiểu | #69, #70 |
| Kinh Sấp Mình, Vì Dấu, Truyền Tin, Thờ Lạy, Đội Ơn, Phù Hộ, Sáng Soi, Hãy Nhớ, Xét Mình; Phép lần hạt ngắm tắt | Thủ bản cấp II, "Những kinh cần thuộc" | Không | **Thuộc dần** (kinh sáng, kinh tối) | Ôn | #69, #70, #77 |
| Kinh Dâng Mình Khi Thức Dậy, Phó Dâng, Cám Ơn, Trông Cậy; kinh bổn mạng giáo phận | Thủ bản cấp III, "Những kinh cần thuộc" | Không | Làm quen | **Thuộc** | #70, #75 |
| **Phần Bổn** | | | | | |
| Mười Điều Răn | Cấp I bài 18 (GLCG.368) và Kinh Mười Điều Răn (cấp III). **Hai bản khác chữ**, xem bảng ngay dưới | Làm quen (vè, ngón tay #73) | **Thuộc** | Hiểu + Ngôi nhà thờ trí nhớ (#79) | #73, #75, #79 |
| Bảy Bí tích | Cấp I bài 27 / cấp II bài 31 (GLCG.190) | Làm quen | **Thuộc** | Hiểu (3 nhóm, xem [02](02-phuong-phap-hoc.md) #60) | #60, #71, #73 |
| Bảy ơn Chúa Thánh Thần | Cấp II bài 09 (GLCG.320); cấp III bài 35 | Không | **Thuộc** (trước Thêm Sức) | Hiểu | #60, #71 |
| Tám Mối Phúc | Cấp I bài 14 (GLCG.291) và Kinh Tám Mối Phúc Thật (cấp III) | Không | **Thuộc** | Hiểu, áp dụng (#62) | #69, #70 |
| Ba nhân đức đối thần, bốn nhân đức chính | Cấp II bài 18 (GLCG.310, 316) | Không | **Thuộc** | Hiểu | #71 |
| Bảy mối tội đầu + Kinh Cải Tội Bảy Mối | Cấp I bài 30 (GLCG.327); kinh ở cấp III | Không | **Thuộc** (dùng khi xét mình) | Hiểu | #71, #75 |
| Sáu Điều Răn Hội Thánh | Kinh Sáu Điều Răn (cấp III) | Không | Làm quen | **Thuộc**, hiểu (giữ chay, kiêng thịt theo tuổi) | #70 |
| Bốn đặc tính Hội Thánh | Cấp II bài 12 (GLCG.119) | Không | **Thuộc** | Hiểu | #71 |
| Kinh Mười Bốn Mối Thương Người | **Chưa có trong tài liệu đã trích** | Không | Làm quen | Thuộc | Cần bổ sung nguyên văn từ sách kinh giáo phận |
| **Hỏi–đáp và Lời Chúa** | | | | | |
| Câu hỏi–đáp của bài | Thủ bản từng cấp | 1–2 câu ngắn mỗi bài, học bằng nghe và lặp lại | **Thuộc** theo bài | Hiểu; thuộc câu then chốt | #68, #69, #74, #75 |
| Câu Lời Chúa của tuần | Câu Lời Chúa đầu bài trong thủ bản | Câu ≤ 12 âm tiết | Câu 15–30 âm tiết | Câu đầy đủ | #78 |
| Ngân hàng Tuyên hứa (60 câu) | [data.json](../assets/raws/data.json) | Không | Không | **Thuộc** trước Tuyên hứa | #68, #75 |

**Hai bản Mười Điều Răn trong tài liệu** (GLV cần chọn bản nào cho trẻ thuộc ở từng cấp, tránh trẻ học lẫn hai bản):

| Điều | Bản hỏi–đáp (thủ bản cấp I bài 18, GLCG.368) | Bản "Kinh Mười Điều Răn" (thủ bản cấp III) |
|---|---|---|
| 1 | “Thờ phượng một mình Thiên Chúa và kính mến Người trên hết mọi sự.” | “Thờ phượng một Đức Chúa Trời và kính mến Người trên hết mọi sự.” |
| 2 | “Chớ kêu tên Thiên Chúa cách bất kính.” | “Chớ kêu tên Đức Chúa Trời vô cớ.” |
| 3 | “Dành ngày Chúa nhật để thờ phượng Thiên Chúa.” | “Giữ ngày Chúa nhật.” |
| 4, 5 | Giống nhau: “Thảo kính cha mẹ.” · “Chớ giết người.” | (giống) |
| 6 | “Chớ làm điều tà dâm.” | “Chớ làm sự dâm dục.” |
| 7–10 | Giống nhau: “Chớ lấy của người.” · “Chớ làm chứng dối.” · “Chớ muốn vợ chồng người.” · “Chớ tham của người.” | (giống) |

Bản kinh còn có câu mở “Đạo Đức Chúa Trời có Mười Điều răn :” và câu kết “Mười Điều răn ấy tóm về hai điều này mà chớ : trước kính mến một Đức Chúa Trời trên hết mọi sự, sau là yêu người như mình ta vậy. A-men.”

> **Đề xuất (chờ GLV quyết):** 🕊️ thuộc **bản hỏi–đáp** vì nằm trong bài học; bản kinh dùng khi đọc kinh chung. 🔥 thuộc **bản kinh** (đúng mục "Những kinh cần thuộc" của cấp III) và hiểu bản hỏi–đáp.

---

## 5. #68 · Hộp thẻ Leitner nhìn thấy được

`🕊️ (🔥) · 🟢 · GĐ1`

### Cơ chế
- Hộp có **5 ngăn**. Câu mới học vào **ngăn 1**.
- Ôn đúng: thẻ **lên một ngăn**. Ngăn càng cao, càng lâu mới phải ôn lại.
- Ôn chưa đúng: thẻ **xuống một ngăn** (🐑🕊️). Không bao giờ bị đẩy về "số 0".
- Ngăn 5 là **"thuộc lòng"**. Thẻ ở ngăn 5 vẫn được ôn duy trì, thưa dần.
- Trẻ **nhìn thấy** thẻ đi lên. Đó là cảm giác tiến bộ (nhu cầu "thấy mình làm được", xem [07](07-khich-le-lanh-manh.md)).

### (c) Bảng khoảng cách ôn và cách ánh xạ với thuật toán #4

| Ngăn | Leitner thuần (chế độ A) | FSRS (chế độ B) | SM-2 (dự phòng) | 🐑 thấy | 🕊️ thấy | 🔥 thấy |
|---|---|---|---|---|---|---|
| 1 | ôn sau **1 ngày** | khoảng ôn kế tiếp I < 2 ngày | lần ôn đầu: I = 1 | ⭐ ngôi sao ở mây thứ 1 | Ngăn 1 (hộp gỗ) | *Mới* |
| 2 | **2 ngày** | 2 ≤ I < 4 | (SM-2 nhảy thẳng từ 1 lên 6 ngày, xem ghi chú) | mây thứ 2 | Ngăn 2 | *Đang học* |
| 3 | **4 ngày** | 4 ≤ I < 8 | lần ôn thứ hai: I = 6 | mây thứ 3 | Ngăn 3 | *Đang học* |
| 4 | **8 ngày** | 8 ≤ I < 16 | I = I trước × EF | mây thứ 4 | Ngăn 4 = **"đã thuộc"** | *Vững* |
| 5 | **16 ngày**, sau 2 lần đúng ở ngăn 5 thì ôn duy trì mỗi ~30 ngày | I ≥ 16 | I ≥ 16 | ⭐ tới "nhà" | Ngăn 5 = **"thuộc lòng"** | *Thuộc lòng* |

**Một nguồn sự thật:** lịch ôn chỉ do **một** thuật toán quyết định. "Ngăn" luôn **tính ra từ khoảng ôn kế tiếp** (cột FSRS / SM-2), không lưu riêng. Nhờ vậy giao diện và lịch ôn không bao giờ lệch nhau.

- **Chế độ A, Leitner thuần**, mặc định cho 🐑: khoảng ôn lấy đúng bảng 1–2–4–8–16 ngày. Dễ giải thích cho phụ huynh, chạy được trên máy rất yếu.
- **Chế độ B, FSRS**, mặc định cho 🕊️🔥: FSRS ước lượng *độ bền trí nhớ* S (stability) của từng thẻ. Với mức ghi nhớ mong muốn 90% (mặc định), khoảng ôn kế tiếp xấp xỉ bằng S (FSRS-4.5/5: R(t) = (1 + 19/81 · t/S)^−0,5, nên R = 0,9 khi t = S). Ngăn hiển thị = khoảng chứa I trong bảng trên.
- **SM-2**, dự phòng nếu chưa tích hợp được FSRS: I₁ = 1, I₂ = 6, Iₙ = Iₙ₋₁ × EF; EF ban đầu 2,5, tối thiểu 1,3, cập nhật theo điểm q (0–5): EF' = EF + 0,1 − (5 − q)(0,08 + (5 − q)·0,02). Ôn sai (q < 3) thì bắt đầu lại từ I = 1. **Ghi chú:** với SM-2, thẻ đúng lần hai nhảy từ ngăn 1 lên ngăn 3. Có thể thêm các bước học 1 → 2 ngày trước khi giao thẻ cho SM-2, để trẻ thấy thẻ đi qua ngăn 2.
- **Khi ôn sai với FSRS (🕊️):** FSRS có thể làm khoảng ôn rút ngắn về < 2 ngày, tức thẻ rơi xuống ngăn 1. Để không làm trẻ nản, **chỉ phần hiển thị** được làm mềm: ngăn hiển thị = max(ngăn tính được, ngăn cũ − 1). Lịch ôn thật vẫn theo FSRS. 🔥 không làm mềm.
- Thư viện Dart cho FSRS: có bản port của dự án open-spaced-repetition trên pub.dev. **Cần kiểm tra phiên bản và giấy phép trước khi dùng.**

### Cách trẻ tự chấm

| Hồ sơ | Nút | Ánh xạ FSRS | Ánh xạ SM-2 (q) |
|---|---|---|---|
| 🐑 | 🙂 *Con nhớ rồi* · 🤔 *Con chưa nhớ* (phụ huynh xác nhận) | Good · Again | 4 · 1 |
| 🕊️ | *Chưa nhớ* · *Nhớ nhưng khó* · *Nhớ ngay* | Again · Hard · Good | 1 · 3 · 4 |
| 🔥 | *Quên* · *Khó* · *Được* · *Dễ* | Again · Hard · Good · Easy | 1 · 3 · 4 · 5 |

**Đọc kinh hằng ngày tự tính là một lần ôn:** trong Phút Gặp Chúa (#80), nếu trẻ chọn "Con đọc thuộc" (chữ ẩn, chỉ hiện khi chạm) và đọc trọn kinh mà không chạm gợi ý, app ghi một lần ôn *Good*. Đọc theo chữ hiện sẵn (karaoke) thì **không** tính là ôn, vì đó là đọc theo chứ chưa phải nhớ lại. Nhờ vậy trẻ không phải "ôn kinh" riêng cho những kinh đã đọc thuộc mỗi ngày.

### Giới hạn mỗi ngày (chống quá tải)

| | 🐑 | 🕊️ | 🔥 |
|---|---|---|---|
| Thẻ mới / ngày | 1–2 | ≤ 3 | ≤ 5 |
| Thẻ ôn / ngày | ≤ 5 | ≤ 10 | ≤ 20 |
| Khi thẻ ôn bị dồn (nghỉ vài ngày) | Chỉ lấy 5 thẻ quá hạn lâu nhất. **Không** hiện con số "còn 37 thẻ chưa ôn". Thông điệp: «Mừng con trở lại!» | như 🐑, tối đa 10 | Hiện số thẻ đến hạn, có nút "chỉ ôn 10 thẻ hôm nay" |

### Giao diện theo hồ sơ
- **🐑:** thẻ là ngôi sao bay qua 5 tầng mây về "nhà Chúa". Không có số liệu.
- **🕊️:** hộp gỗ 5 ngăn giống hộp Leitner bằng giấy, mỗi ngăn hiện số thẻ. Chạm vào ngăn xem các câu trong đó.
- **🔥:** một thanh tiến độ 4 trạng thái (*Mới · Đang học · Vững · Thuộc lòng*) và lịch ôn 7 ngày tới.
- **Bản giấy cho lớp:** GLV in thẻ hỏi–đáp ra PDF (dùng chung bộ in PDF của #24) để cả lớp làm hộp Leitner bằng hộp giày. App và hộp giấy dùng cùng quy tắc.

**Định nghĩa "đã thuộc"** (dùng chung cho Hạt Cải #102 và huy hiệu #103 ở [07](07-khich-le-lanh-manh.md)): một câu **đã từng** lên tới ngăn 4. Sau đó nếu quên và rơi xuống, câu vẫn được tính là "đã thuộc" (không ai bị "trừ thành tích").

**Phụ thuộc:** #4, #6, #24, #42 (nhắc ôn bài), #80, #102, #103.

---

## 6. #69 · Chữ biến mất dần

`🐑 (🕊️🔥) · 🟢 · GĐ1` · **Kỹ thuật học thuộc mạnh nhất**

### Cơ chế
1. Kinh hoặc câu được cắt thành **cụm** theo nhịp đọc kinh của cộng đoàn.
2. Trẻ **đọc to** cả bài. Mỗi lượt sau, một phần chữ biến thành ô trống.
3. Ẩn **từ cuối cụm về đầu cụm**: chữ đầu mỗi cụm còn lại lâu nhất, làm "mồi" cho trí nhớ.
4. Chạm vào ô trống thì chữ hiện lại (tính là một lần gợi ý).
5. **Qua lượt** khi đọc trọn mà không cần gợi ý. 🐑: phụ huynh bấm xác nhận. 🕊️🔥: tự xác nhận, hoặc dùng nhận dạng giọng nói (#72) nếu máy hỗ trợ.

| Lượt | Phần ẩn | Quy tắc |
|---|---|---|
| 1 | 0% | Đọc theo cả bài, có giọng mẫu (cung kinh, #58) |
| 2 | khoảng 25% | Ẩn ¼ số âm tiết cuối mỗi cụm (làm tròn lên); "A-men" giữ nguyên |
| 3 | khoảng 50% | Ẩn ½ số âm tiết cuối mỗi cụm |
| 4 | khoảng 88% | Chỉ còn **âm tiết đầu** của mỗi cụm |
| 5 | 100% | Trống hoàn toàn; chỉ còn số ô và chỗ ngắt cụm (🐑 có hình gợi ý #74 cho từng cụm) |

**Nhịp học:** 🐑 mỗi ngày một lượt (5 lượt ≈ một tuần, khớp nhịp "một bài một tuần"; kinh dài chia nhiều khúc). 🕊️ 2–3 lượt mỗi phiên. 🔥 có thể làm cả 5 lượt trong một phiên, hoặc chọn **gõ lại** thay vì đọc.

**Khi nào coi là thuộc:** qua lượt 5 không cần gợi ý ở **2 ngày khác nhau**. Khi đó câu vào hộp Leitner (#68) ở ngăn 2.

### (a) Ví dụ: Kinh Lạy Cha qua 5 lượt

Nguyên văn (thủ bản cấp I, mục "Những kinh cần thuộc"), 72 âm tiết:

> “Lạy Cha chúng con ở trên trời, chúng con nguyện danh Cha cả sáng, nước Cha trị đến, ý Cha thể hiện dưới đất cũng như trên trời. Xin Cha cho chúng con hôm nay lương thực hàng ngày và tha nợ chúng con như chúng con cũng tha kẻ có nợ chúng con. Xin chớ để chúng con sa chước cám dỗ, nhưng cứu chúng con cho khỏi sự dữ. A-men.”

**Lượt 1:** đọc theo, ẩn 0/72.

```text
Lạy Cha chúng con ở trên trời,
chúng con nguyện danh Cha cả sáng,
nước Cha trị đến,
ý Cha thể hiện dưới đất cũng như trên trời.
Xin Cha cho chúng con hôm nay lương thực hàng ngày
và tha nợ chúng con như chúng con cũng tha kẻ có nợ chúng con.
Xin chớ để chúng con sa chước cám dỗ,
nhưng cứu chúng con cho khỏi sự dữ.
A-men.
```

**Lượt 2:** ẩn 20/72 (28%).

```text
Lạy Cha chúng con ở ___ ___,
chúng con nguyện danh Cha ___ ___,
nước Cha trị ___,
ý Cha thể hiện dưới đất cũng ___ ___ ___.
Xin Cha cho chúng con hôm nay lương ___ ___ ___
và tha nợ chúng con như chúng con cũng tha kẻ ___ ___ ___ ___.
Xin chớ để chúng con sa ___ ___ ___,
nhưng cứu chúng con cho khỏi ___ ___.
A-men.
```

**Lượt 3:** ẩn 38/72 (53%).

```text
Lạy Cha chúng ___ ___ ___ ___,
chúng con nguyện ___ ___ ___ ___,
nước Cha ___ ___,
ý Cha thể hiện dưới ___ ___ ___ ___ ___.
Xin Cha cho chúng con ___ ___ ___ ___ ___ ___
và tha nợ chúng con như chúng ___ ___ ___ ___ ___ ___ ___ ___.
Xin chớ để chúng ___ ___ ___ ___ ___,
nhưng cứu chúng con ___ ___ ___ ___.
A-men.
```

**Lượt 4:** chỉ còn âm tiết đầu mỗi cụm, ẩn 63/72 (88%).

```text
Lạy ___ ___ ___ ___ ___ ___,
chúng ___ ___ ___ ___ ___ ___,
nước ___ ___ ___,
ý ___ ___ ___ ___ ___ ___ ___ ___ ___.
Xin ___ ___ ___ ___ ___ ___ ___ ___ ___ ___
và ___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___.
Xin ___ ___ ___ ___ ___ ___ ___ ___,
nhưng ___ ___ ___ ___ ___ ___ ___.
A-men.
```

**Lượt 5:** trống hoàn toàn, ẩn 72/72. Với 🐑, mỗi dòng có một hình nhỏ ở đầu dòng (bảng ở #74).

```text
___ ___ ___ ___ ___ ___ ___,
___ ___ ___ ___ ___ ___ ___,
___ ___ ___ ___,
___ ___ ___ ___ ___ ___ ___ ___ ___ ___.
___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___
___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___ ___.
___ ___ ___ ___ ___ ___ ___ ___ ___,
___ ___ ___ ___ ___ ___ ___ ___.
___.
```

> **Cần cha xứ xác nhận văn bản chuẩn trước khi khóa dữ liệu:**
> - Kinh trong thủ bản ghi “lương thực hàng ngày”, nhưng câu hỏi GLCG.481 cùng thủ bản cấp I bài 36 trích “Xin Cha cho chúng con hôm nay lương thực hằng ngày”.
> - Thủ bản ghi “cứu chúng con cho khỏi sự dữ”, còn phần "Thánh hóa" của GA cấp I bài 30 ghi “nhưng cứu chúng con cho khỏi mọi sự dữ”.
> - App dùng **đúng một** văn bản, theo bản kinh chính thức HĐGMVN mà giáo phận đang dùng.

### Khác nhau ở 3 hồ sơ

| 🐑 (hồ sơ chính) | 🕊️ | 🔥 |
|---|---|---|
| Có giọng mẫu, hình cho từng cụm, phụ huynh xác nhận; kinh dài chia thành 2–3 khúc học trong 2–3 tuần | Tự đọc, tự xác nhận; thấy số lần đã chạm gợi ý | Đọc hoặc gõ lại; dùng cho kinh cấp III và ngân hàng Tuyên hứa |

**Phụ thuộc:** #5, #58 (giọng mẫu cung kinh), #68, #72, #74, #80.

---

## 7. #70 · Chỉ hiện chữ cái đầu

`🕊️ (🔥) · 🟢 · GĐ1`

### Cơ chế
Mỗi âm tiết chỉ còn **chữ cái đầu**, giữ nguyên dấu câu và chỗ ngắt cụm. Trẻ phải **tự tạo lại** chữ đầy đủ trong đầu, mạnh hơn đọc theo nhưng nhẹ hơn trống hoàn toàn. Đây là bước nối giữa lượt 3 và lượt 5 của #69, và là cách ôn nhanh thẻ đã ở ngăn cao.

Âm tiết bắt đầu bằng nguyên âm thì giữ cả dấu (vd. "ở" → `ở`, "ý" → `ý`). Âm tiết có gạch nối giữ cả hai đầu ("A-men" → `A-m`).

### (b) Ví dụ: Kinh Lạy Cha dạng chữ cái đầu

```text
L C c c ở t t,
c c n d C c s,
n C t đ,
ý C t h d đ c n t t.
X C c c c h n l t h n
v t n c c n c c c t k c n c c.
X c đ c c s c c d,
n c c c c k s d.
A-m.
```

Chạm vào một chữ cái thì hiện âm tiết đó (tính là gợi ý). Ôn xong, app hỏi «Con thấy dễ hay khó?» và ghi vào hộp Leitner (#68).

**Biến thể dễ hơn:** hiện **phụ âm đầu** thay cho chữ cái đầu ("chúng" → `ch`, "trời" → `tr`), gần với âm đọc hơn, hợp với trẻ mới chuyển từ 🐑 lên 🕊️.

| 🐑 | 🕊️ (hồ sơ chính) | 🔥 |
|---|---|---|
| Không dùng (trẻ chưa đọc thạo); thay bằng hình gợi ý #74 | Dùng cho mọi kinh và câu Lời Chúa sau lượt 3 | Dùng để ôn nhanh; có thể bật mặc định cho thẻ ở ngăn 4–5 |

**Phụ thuộc:** #68, #69.

---

## 8. #71 · Chơi nhanh 60 giây

`🕊️ (🔥) · 🟢 · GĐ2 (đề xuất)`

### Cơ chế
Dùng lại bộ sinh câu hỏi của #6, nhưng đóng gói thành ván chơi 60 giây.

| Kiểu | Ví dụ bài thật |
|---|---|
| **Xếp câu** | Kéo 7 thẻ thành đúng thứ tự Bảy Bí tích theo GLCG.190 (cấp II bài 31): “– Một là Bí tích Rửa tội,” … “– Bảy là Bí tích Hôn phối.” |
| **Điền chỗ trống** | Câu Lời Chúa của tuần (#78), vd. `Thầy là cây nho, anh em là ___` |
| **Nối cột** | Nối số thứ tự với tên Bảy ơn Chúa Thánh Thần (cấp II bài 09, GLCG.320) |
| **Đúng / chưa đúng** | «Bí tích Hòa giải chỉ được lãnh nhận một lần.» → chưa đúng; mở GLCG.191 để xem ba bí tích nào chỉ lãnh một lần |

### Luật chơi lành mạnh
- **Đối thủ là "con của hôm qua"**: chỉ so với kỷ lục của chính mình, không có bảng xếp hạng ([07](07-khich-le-lanh-manh.md)).
- Sai thì hiện ngay đáp án đúng, không trừ điểm, không âm thanh chê.
- **Tối đa 3 ván mỗi ngày** (🕊️). Hết ván, app gợi ý «Ra chơi thôi!».
- Kết quả mỗi câu cập nhật hộp Leitner như một lần ôn.
- 🐑 (nếu phụ huynh bật): chế độ **thong thả**, không đồng hồ, ít thẻ, có hình.
- 🔥: có thêm chế độ "Ôn trộn 60 giây" lấy câu từ nhiều bài (#75).

**Phụ thuộc:** #6, #68, #75, #78.

---

## 9. #72 · Tự ghi âm & nghe lại

`🕊️🔥 (🐑) · 🟢 · ghi âm GĐ4 (đề xuất) · nhận dạng giọng GĐ5`

### Cơ chế
1. Trẻ bấm ghi âm và đọc thuộc lòng (không nhìn chữ).
2. Nghe lại giọng mình, đối chiếu với chữ hiện ra từng cụm. Tự đánh dấu cụm còn sai.
3. **Tùy chọn:** nhận dạng giọng nói trên máy (`speech_to_text`) so khớp từng âm tiết với nguyên văn. Đạt ≥ 90% âm tiết đúng thứ tự thì tính là qua; cụm thiếu được tô màu.

### Ví dụ: Kinh Kính Mừng (em 🕊️)

Nguyên văn (thủ bản cấp I, "Những kinh cần thuộc"): “Kính mừng Ma-ri-a đầy ơn phước, Đức Chúa Trời ở cùng Bà, Bà có phước lạ hơn mọi người nữ và Giê-su con lòng Bà gồm phước lạ.” và “Thánh Ma-ri-a Đức Mẹ Chúa Trời, cầu cho chúng con là kẻ có tội khi này và trong giờ lâm tử. A-men.”

1. Em bấm 🎙️, đọc thuộc cả kinh không nhìn chữ, bấm dừng (khoảng 25 giây).
2. App phát lại. Cùng lúc, chữ hiện dần theo **từng cụm**: *Kính mừng Ma-ri-a đầy ơn phước, / Đức Chúa Trời ở cùng Bà, / …*
3. Em nghe thấy mình đọc *"Bà có phúc lạ"* thay cho đúng chữ *"Bà có phước lạ"*, liền chạm vào cụm đó để đánh dấu.
4. Nếu máy có nhận dạng giọng offline: cụm đọc lệch được tô vàng ngay, em không phải tự dò.
5. App ghi một lần ôn cho thẻ "Kinh Kính Mừng" (#68): đúng hết là *Good*, có cụm lệch là *Hard*. Lần sau, cụm đã đánh dấu được ôn bằng chữ biến mất (#69).

### Ràng buộc kỹ thuật và riêng tư
- Nhận dạng giọng **offline** cho tiếng Việt tùy máy (Android cần gói ngôn ngữ trên máy; iOS tùy phiên bản). **Phải thử trên máy thật của phụ huynh trong giáo xứ.** Máy không hỗ trợ offline thì **tắt** tính năng này, không gửi giọng lên mạng.
- File ghi âm **chỉ lưu trong máy**, tự xóa sau 30 ngày, trừ khi trẻ bấm "giữ lại" (vd. lần đầu đọc thuộc Kinh Lạy Cha để làm kỷ niệm, nối #110 Giọng ông bà).
- 🐑: chỉ "ghi và nghe lại cùng bố mẹ", không chấm.

**Phụ thuộc:** #69, #110, [11-ky-thuat-data-model.md](11-ky-thuat-data-model.md) (quyền micro, lưu trữ).

---

## 10. #73 · Mẹo nhớ bằng ngón tay & câu vè

`🕊️ (🐑) · 🟢 · GĐ2 (đề xuất)`

### (e) "Kinh nguyện năm ngón tay"

Thường được giới thiệu là cách cầu nguyện ĐTC Phanxicô gợi ý từ khi còn là Tổng Giám mục Buenos Aires. **Cần dẫn nguồn chính thức trước khi phát hành.** Đây là một *cách cầu nguyện*, không phải một kinh có lời cố định, nên app không "bắt thuộc" mà dạy nhớ thứ tự.

| Ngón | Cầu cho ai | Vì sao dễ nhớ |
|---|---|---|
| 👍 Ngón cái | Những người **gần con nhất**: bố mẹ, ông bà, anh chị em, bạn thân | Ngón cái nằm sát người mình nhất |
| ☝️ Ngón trỏ | Những người **dạy dỗ, chỉ đường**: thầy cô, GLV, linh mục, bác sĩ | Ngón trỏ dùng để chỉ đường |
| 🖕 Ngón giữa | Những người **lãnh đạo**: Đức Giáo Hoàng, giám mục, người có trách nhiệm trong xã hội | Ngón giữa cao nhất |
| 💍 Ngón áp út | Những người **yếu đuối**: người bệnh, người nghèo, người gặp khó khăn | Ngón yếu nhất, khó cử động riêng |
| 🤙 Ngón út | **Chính con** | Ngón nhỏ nhất, đứng cuối |

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.
>
> Lời mẫu cho 🐑, mỗi ngón một câu: «Ngón cái: Chúa ơi, xin thương bố mẹ con. Ngón trỏ: xin giúp cô giáo con. Ngón giữa: xin giữ gìn Đức Giáo Hoàng. Ngón áp út: xin chữa bà ngoại khỏi bệnh. Ngón út: xin cho con ngoan.»

**Trong app:** một bàn tay lớn trên màn hình, chạm từng ngón. 🐑: mỗi ngón hiện tranh và tên người thân trong danh sách ý cầu nguyện (#83, lưu trong máy). 🕊️: tự gõ tên. Rất hợp với kinh tối cả nhà (#106).

### Câu vè Bảy Bí tích

Thứ tự đúng theo GLCG.190. Thể lục bát để dễ thuộc.

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.
>
> «Rửa tội sinh lại làm con,
> Thêm sức vững mạnh sắt son chứng nhân.
> Thánh Thể Mình Chúa ban ân,
> Hòa giải Chúa đón lại gần thứ tha.
> Xức dầu nâng đỡ ốm già,
> Truyền chức mục tử đi ra chăn đoàn.
> Hôn phối nên nghĩa vẹn toàn,
> Bảy nguồn ân sủng Chúa ban cho mình.»

### Câu vè Mười Điều Răn

Mỗi dòng mở đầu bằng số thứ tự. Vè là **móc nhớ**, không thay cho nguyên văn phải thuộc (bảng mục 4).

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.
>
> «Một: thờ một Chúa trên trời,
> Hai: Danh Thánh Chúa, miệng lời kính tôn.
> Ba: Chúa nhật dự lễ luôn,
> Bốn: thảo cha mẹ, lớn khôn vâng lời.
> Năm: quý sự sống con người,
> Sáu: thân trong sạch như lời Chúa ban.
> Bảy: của ai chớ lấy gian,
> Tám: luôn nói thật, chẳng toan dối lừa.
> Chín: vợ chồng người chớ ưa,
> Mười: lòng biết đủ, chớ đua tham giàu.»

### Mẹo hai bàn tay: 3 + 7

Kinh Mười Điều Răn kết bằng câu “Mười Điều răn ấy tóm về hai điều này mà chớ : trước kính mến một Đức Chúa Trời trên hết mọi sự, sau là yêu người như mình ta vậy.” Mẹo tay theo đúng ý ấy:
- **Ba ngón đầu tay trái** (cái, trỏ, giữa) giơ lên trời = điều 1–3, **kính mến Chúa**.
- **Bảy ngón còn lại** (2 ngón tay trái + 5 ngón tay phải) mở ra phía trước = điều 4–10, **yêu người**.
- Trẻ đếm ngón và đọc từng điều; hình động hướng dẫn trên màn hình.

| 🐑 | 🕊️ (hồ sơ chính) | 🔥 |
|---|---|---|
| Năm ngón tay; vè hát theo nhạc (#58) | Cả hai câu vè, mẹo 3 + 7, tự đặt vè mới cho phần Bổn khác | Không dùng vè; dùng Ngôi nhà thờ trí nhớ (#79) |

**Phụ thuộc:** #58, #83, #106.

---

## 11. #74 · Mỗi câu một hình

`🐑 (🕊️) · 🟢 · GĐ1`

### Cơ chế
Mỗi cụm kinh và mỗi câu hỏi–đáp gắn **một biểu tượng hoặc tranh nhỏ**. Trẻ nhớ bằng cả chữ lẫn hình. Ở lượt 5 của #69, hình là gợi ý duy nhất còn lại.

### Ví dụ: 9 cụm Kinh Lạy Cha

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.

| Cụm | Hình gợi ý |
|---|---|
| Lạy Cha chúng con ở trên trời, | Bầu trời rộng, một gia đình nắm tay nhìn lên |
| chúng con nguyện danh Cha cả sáng, | Ánh sáng tỏa ra từ một cuốn Kinh Thánh mở |
| nước Cha trị đến, | Một vương miện nhỏ trên ngọn đồi xanh |
| ý Cha thể hiện dưới đất cũng như trên trời. | Trời và đất nối bằng cầu vồng |
| Xin Cha cho chúng con hôm nay lương thực hàng ngày | Bát cơm và đôi đũa trên mâm |
| và tha nợ chúng con như chúng con cũng tha kẻ có nợ chúng con. | Hai bạn nhỏ bắt tay làm hòa |
| Xin chớ để chúng con sa chước cám dỗ, | Ngã ba đường, một mũi tên sáng chỉ đường đúng |
| nhưng cứu chúng con cho khỏi sự dữ. | Một tấm khiên che chở em bé |
| A-men. | Hai bàn tay chắp lại |

### Quy tắc vẽ
- Hình **không** vẽ Chúa Giêsu đang nói một câu mới (quy tắc #82). Ưu tiên biểu tượng đơn giản.
- Cùng một khái niệm dùng cùng một hình ở mọi bài (vd. "tha thứ" luôn là hai bạn bắt tay), để hình thành "bộ chữ hình" nhất quán.
- Hình luôn có chữ chú thích bên dưới và đủ tương phản (người khiếm thị màu, chế độ tối #53).
- Hình cho bài có tranh của bộ sách (giáo án ghi "Chuẩn bị: Tranh 28 ĐBTT cũ") thì ưu tiên xin dùng tranh gốc.

**Phụ thuộc:** #53, #57, #69, #82, bản quyền tranh ([10-quy-trinh-noi-dung.md](10-quy-trinh-noi-dung.md)).

---

## 12. #75 · Ôn trộn bài

`🔥 (🕊️) · 🟢 · GĐ1 (đề xuất)`

### Cơ chế
Mặc định, hàng đợi ôn của #68 đã gồm câu của nhiều bài. #75 làm thêm hai việc:
1. **Xen kẽ:** khi có thể, không để hai thẻ liên tiếp cùng một bài.
2. **Trộn các câu dễ nhầm:** ưu tiên xếp gần nhau những câu có mẫu hỏi giống nhau, để trẻ học **phân biệt**.

### Ví dụ bài thật: các điều răn ở cấp I (thủ bản bài 18–26)
Các câu cùng mẫu "Điều răn thứ … dạy ta những gì?" rất dễ lẫn. Một buổi ôn trộn:

| Thứ tự | Câu hỏi (nguyên văn) | Bài |
|---|---|---|
| 1 | *H. Điều răn thứ tám dạy ta những gì ?* (GLCG.425) | 25 |
| 2 | *H. Bí tích Hòa Giải là gì ?* (GLCG.237) | 29 |
| 3 | *H. Điều răn thứ bảy dạy ta những gì ?* (GLCG.416) | 24 |
| 4 | *H. Nhân đức là gì ?* (GLCG.308) | 16 |
| 5 | *H. Điều răn thứ ba dạy ta những gì ?* (GLCG.388) | 20 |

**Theo hồ sơ:** 🔥 bật mặc định, có thêm "Ôn trộn trước Tuyên hứa" với 60 câu trong `data.json`. 🕊️ bật từ học kỳ hai (khi đã có đủ bài). 🐑 không dùng.

**Phụ thuộc:** #4, #68, #71.

---

## 13. #76 · Đố trước khi học

`🕊️🔥 · 🟢 · GĐ2 (đề xuất)`

### Cơ chế
Trước khi vào bài mới, app hỏi **3 câu**. Trẻ đoán, kể cả đoán sai. **Không chấm điểm, không hiện đúng sai ngay.** Học xong bài, app hỏi lại đúng 3 câu ấy và cho xem hai lần trả lời cạnh nhau: «Con đã biết thêm 2 điều mới!» Việc thử đoán trước làm trẻ tò mò và nhớ đáp án lâu hơn.

### Ví dụ bài thật: Cấp II · bài 31 "Bí tích"

| Câu đố trước (lấy từ hỏi–đáp của bài) | Đáp án sau bài (nguyên văn) |
|---|---|
| *H. Có mấy Bí tích ?* | GLCG.190: “Có bảy Bí tích :” … |
| *H. Những Bí tích nào đuợc lãnh nhận một lần mà thôi ?* | GLCG.191: “Có ba Bí tích này, một là Bí tích Rửa tội, hai là Bí tích Thêm sức, ba là Bí tích Truyền chức thánh ; vì ba Bí tích ấy in vào linh hồn dấu ấn thiêng liêng không thể xóa được.” |
| *H. Bí tích là gì ?* | GLCG.189: “Bí tích là những dấu chỉ hữu hiệu của ân sủng do Chúa Giê-su thiết lập và được trao lại cho Hội Thánh để ban sự sống thần linh cho chúng ta.” |

GLV có thể chiếu 3 câu này đầu giờ học (#25), đúng vào bước "Giới thiệu bài mới" của giáo án.

**Phụ thuộc:** #6, #25, #57.

---

## 14. #77 · 3 thẻ trước giờ ngủ

`🐑🕊️🔥 · 🟢 · GĐ2 (đề xuất, cùng bản tối của #80)`

### Cơ chế
- Là **bước 5 của bản tối Phút Gặp Chúa** (#80): sau xét mình và thưa chuyện, trước việc lành và kinh tối ([04 mục 1.2](04-phut-gap-chua.md)).
- Chỉ **3 thẻ**, chọn trong số thẻ đến hạn, ưu tiên câu học trong ngày. Giấc ngủ giúp củng cố điều vừa ôn.
- **Không quá 1 phút**, giao diện tối, chữ to.

### Ví dụ: tối thứ Tư của một em 🕊️ đang học cấp II bài 09

| Thẻ | Vì sao được chọn | Cách hỏi |
|---|---|---|
| *H. Ta còn được hưởng những ơn nào của Chúa Thánh Thần nữa không ?* (GLCG.320) | Học sáng nay, còn nhầm một ơn | Dạng chữ cái đầu (#70) |
| Câu Lời Chúa của tuần, Ga 15,5 (cấp II bài 11) | Đang ở lượt 4 của #69 | Chữ biến mất, lượt 4 |
| *H. Chúa Thánh Thần là Đấng nào ?* (GLCG.101) | Đến hạn hôm nay trong hộp Leitner | Hỏi–đáp thường, lật thẻ |

Xong 3 thẻ, màn hình chuyển sang việc lành và kinh tối (bước 6 của #80).

### Theo hồ sơ
| 🐑 | 🕊️ | 🔥 |
|---|---|---|
| Bố mẹ cầm máy đọc câu hỏi, con trả lời bằng lời (có thể đã nằm trên giường; màn hình úp xuống, chỉ có tiếng) | Con tự làm, giao diện tối | Tự bật; có thể dùng bản chỉ có tiếng |

**Ràng buộc:** không gửi thông báo sau 21h ([README](README.md) nguyên tắc 7). Nếu trẻ mở app sau 21h để làm Phút Gặp Chúa tối thì vẫn hiện 3 thẻ, nhưng app không chủ động nhắc. Giờ ngủ cụ thể theo lịch nhắc ở [05](05-loi-nhac-thanh-thien.md).

**Phụ thuộc:** #68, #80, #85.

---

## 15. #78 · Câu Lời Chúa của tuần

`🐑🕊️🔥 · 🟢 · GĐ1`

### Cơ chế
- Mỗi tuần thuộc **một câu Lời Chúa**.
- **Trong năm học:** dùng câu Lời Chúa **in ở đầu bài** của tuần đó trong thủ bản. Mỗi bài thủ bản đều mở bằng một câu Lời Chúa, nên có sẵn khoảng 37–56 câu mỗi cấp.
- **Nghỉ hè, nghỉ lễ:** dùng một câu trong Tin Mừng Chúa Nhật (theo lịch #12).
- **Độ dài theo hồ sơ:** 🐑 câu ≤ 12 âm tiết (câu dài thì GLV chọn một vế, ghi rõ là trích một phần) · 🕊️ 15–30 âm tiết · 🔥 câu đầy đủ như thủ bản.
- **Cuối năm:** sổ "Những câu Lời Chúa con đã thuộc", in được thành chứng nhận nhỏ (#105). Mục tiêu tham khảo: 🐑 20 câu, 🕊️🔥 40 câu.

### (f) Ví dụ lấy từ câu Lời Chúa đầu bài (nguyên văn thủ bản)

| Hồ sơ | Bài | Câu Lời Chúa của tuần |
|---|---|---|
| 🐑 | Cấp I · bài 17 "Ơn Chúa" (9 âm tiết) | “Không có Thầy, anh em chẳng làm gì được” (Ga 15,5) |
| 🐑 | Cấp I · Bài mở đầu (12 âm tiết) | “Phúc cho kẻ nghe Lời Thiên Chúa và đem ra thực hành” (Lc 11,28) |
| 🕊️ | Cấp II · bài 11 "Hội thánh trong chương trình cứu độ" | “Thầy là cây nho, anh em là cành. Ai ở lại trong Thầy và Thầy ở lại trong người ấy, thì người ấy sinh nhiều hoa trái” (Ga 15,5) |
| 🕊️ | Cấp II · Thủ bản bài 38 · GA bài 37 "Sống Bí tích Thêm sức" | “Chính anh em là muối cho đời… Chính anh em là ánh sáng cho trần gian” (Mt 5,13.14) |
| 🔥 | Cấp III · bài 54 "Đời sống cầu nguyện" | “Đức Giê-su đáp : chính Thầy là con đường, là sự thật và là sự sống. Không ai đến với Chúa Cha mà không qua Thầy” (Ga 14, 6) |
| 🔥 | Cấp III · bài 53 "Việc cầu nguyện" | “Chúng ta không biết cầu nguyện thế nào cho phải ; nhưng chính Thánh Thần cầu thay nguyện giúp chúng ta, bằng những tiếng rên siết khôn tả” (Rm 8, 26) |

> Cùng ký hiệu Ga 15,5 nhưng thủ bản cấp I và cấp II trích **hai vế khác nhau**. Đây là cơ hội nối xoắn ốc (#3): lên cấp II, trẻ thấy câu mình thuộc ở cấp I là vế sau của một câu dài hơn.

### Lịch một tuần, ví dụ 🕊️ với Ga 15,5 (cấp II bài 11)

Cụm: *Thầy là cây nho, / anh em là cành. / Ai ở lại trong Thầy / và Thầy ở lại trong người ấy, / thì người ấy sinh nhiều hoa trái* (27 âm tiết).

| Ngày | Việc (≤ 3 phút, nằm trong Phút Gặp Chúa #80) | Kỹ thuật |
|---|---|---|
| Chúa Nhật | Học bài ở lớp. Tối: nghe câu, xem hình cây nho có cành (#74) | #57, #74 |
| Thứ Hai | Lượt 1–2 | #69 |
| Thứ Ba | Lượt 3 | #69 |
| Thứ Tư | Lượt 4, rồi dạng chữ cái đầu: `T l c n, / a e l c. / A ở l t T / v T ở l t n ấ, / t n ấ s n h t` | #69, #70 |
| Thứ Năm | Lượt 5 | #69 |
| Thứ Sáu | Điền chỗ trống 60 giây | #71 |
| Thứ Bảy | Đọc thuộc cho bố mẹ nghe | #66 |
| Chúa Nhật kế tiếp | Câu vào hộp Leitner ngăn 2; tuần mới bắt đầu câu mới | #68 |

**Phụ thuộc:** #3, #12, #66, #68–#71, #74, #80, #81 (widget hiện câu của tuần), #105.

---

## 16. #79 · Ngôi nhà thờ trí nhớ

`🔥 · 🟢 · GĐ5`

### Cơ chế
Phương pháp "lộ trình" (method of loci): đặt từng ý cần nhớ vào **một chỗ quen thuộc theo thứ tự đi**, rồi "đi một vòng trong đầu" để nhớ lại. Ở đây lộ trình là **nhà thờ giáo xứ của chính bạn trẻ**, nơi bạn đi qua mỗi Chúa Nhật. Mỗi lần đi lễ thật là một lần ôn.

### (g) Ví dụ: Mười Điều Răn

Nguyên văn thủ bản cấp I bài 18 (GLCG.368). Lộ trình đi từ ngoài vào trong.

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app. (Cột "Chỗ" và "Móc nối" là tự soạn; cột "Điều răn" là nguyên văn.)

| Thứ tự đi | Chỗ trong nhà thờ | Điều răn (nguyên văn) | Móc nối để nhớ |
|---|---|---|---|
| 1 | Thánh Giá trên đỉnh tháp chuông, thấy từ xa | Thứ nhất: “Thờ phượng một mình Thiên Chúa và kính mến Người trên hết mọi sự.” | Cao hơn mọi mái nhà: Chúa trên hết mọi sự |
| 2 | Bình nước thánh ở cửa | Thứ hai: “Chớ kêu tên Thiên Chúa cách bất kính.” | Chấm nước thánh, làm dấu "Nhân danh…": gọi Danh Chúa cách kính cẩn |
| 3 | Bảng giờ lễ Chúa Nhật dán ở cửa | Thứ ba: “Dành ngày Chúa nhật để thờ phượng Thiên Chúa.” | Giờ lễ Chúa Nhật |
| 4 | Hàng ghế gia đình bạn hay ngồi | Thứ bốn: “Thảo kính cha mẹ.” | Chỗ ngồi cạnh bố mẹ |
| 5 | Giếng rửa tội | Thứ năm: “Chớ giết người.” | Nơi sự sống mới bắt đầu: mọi sự sống là quà của Chúa |
| 6 | Bàn thờ hoặc tượng Đức Mẹ | Thứ sáu: “Chớ làm điều tà dâm.” | Gương Đức Trinh Nữ: sống trong sạch |
| 7 | Thùng dâng cúng, thùng bác ái | Thứ bảy: “Chớ lấy của người.” | Ở đây ta *cho*, không *lấy* |
| 8 | Tòa giải tội | Thứ tám: “Chớ làm chứng dối.” | Nơi ta nói thật hoàn toàn |
| 9 | Bậc cung thánh, nơi đôi tân hôn trao lời hứa | Thứ chín: “Chớ muốn vợ chồng người.” | Lời hứa chung thủy cần được tôn trọng |
| 10 | Nhà Tạm | Thứ mười: “Chớ tham của người.” | Kho báu thật ở đây rồi, không cần thèm của ai |

Vòng kết: đứng trước Nhà Tạm, đọc câu kết của Kinh Mười Điều Răn (đã chép nguyên văn ở mục 4): 3 chỗ đầu là *kính mến Chúa*, 7 chỗ sau là *yêu người*.

### Các bước màn hình
1. **Dựng lộ trình:** chọn 10 chỗ từ danh sách điểm nóng của #61, sắp theo đúng thứ tự bạn đi trong nhà thờ giáo xứ. Có thể chụp ảnh từng chỗ (ảnh **chỉ lưu trong máy**).
2. **Đặt ý:** mỗi chỗ một thẻ, đọc nguyên văn và móc nối.
3. **Đi một vòng:** app chiếu lần lượt ảnh 10 chỗ, bạn đọc điều răn tương ứng (có thể dùng #70 hoặc #72).
4. **Đi ngược và hỏi nhảy:** «Chỗ thứ 7 là gì?», «Tòa giải tội gắn với điều nào?»
5. **Ngoài đời:** Chúa Nhật tới, đi lễ, nhìn từng chỗ và nhẩm thầm. Sau lễ đánh dấu "Đã đi một vòng thật".

### Khác nhau ở 3 hồ sơ

| 🐑 | 🕊️ | 🔥 (hồ sơ chính) |
|---|---|---|
| Không dùng | Bản đơn giản: "ngôi nhà của con" (10 chỗ trong nhà mình), chỉ dùng cho 10 Điều Răn | Dùng cho 10 Điều Răn, 8 Mối Phúc, 6 Điều Răn Hội Thánh; tự tạo lộ trình mới |

**Phụ thuộc:** #61, #68, #70, #72, #88.

---

## 17. Những điều KHÔNG làm khi dạy thuộc

| Không làm | Lý do |
|---|---|
| Bắt thuộc như vẹt điều chưa được giải thích | Trái lời dặn “Chỉ học thuộc lòng những gì có ý nghĩa.” (tài liệu huấn luyện GLV) |
| Chấm điểm công khai, so sánh số câu thuộc giữa các em | Thuộc là để sống và cầu nguyện, không để hơn người ([07](07-khich-le-lanh-manh.md)) |
| Hiện con số "còn 37 thẻ chưa ôn" làm trẻ ngại mở app | Gây mặc cảm (nguyên tắc 3) |
| Âm thanh "sai rồi", rung máy khi trả lời chưa đúng | Trẻ sợ sai sẽ không dám thử |
| Đếm "số lần đọc kinh" như thành tích | Kinh là lời cầu nguyện, không phải bài tập thể lực ([07](07-khich-le-lanh-manh.md)) |
| Sửa nguyên văn cho "dễ thuộc hơn" | Vè, hình, chữ cái đầu chỉ là **móc nhớ**; thứ trẻ thuộc cuối cùng luôn là nguyên văn |

---

## 18. Kiểm tra khi làm

- [ ] Ngăn Leitner luôn tính ra từ khoảng ôn của thuật toán (không lưu riêng, không lệch).
- [ ] Chữ hiện ở lượt 1 của #69 trùng từng ký tự với nguyên văn trong dữ liệu kinh.
- [ ] Đọc Kinh Lạy Cha trong #80 không cần gợi ý thì hộp Leitner ghi một lần ôn.
- [ ] Không có thông báo nào gửi sau 21h vì #77.
- [ ] File ghi âm (#72) không rời khỏi máy.

---

## 19. Những điểm cần GLV / cha xứ duyệt

1. **Văn bản chuẩn của Kinh Lạy Cha**: "hàng ngày" hay "hằng ngày"; "khỏi sự dữ" hay "khỏi mọi sự dữ" (mục 6).
2. **Bản Mười Điều Răn nào cho cấp nào** (mục 4).
3. Hai câu vè và lời mẫu "năm ngón tay" (mục 10); nguồn chính thức của "Kinh nguyện năm ngón tay".
4. Bảng hình cho Kinh Lạy Cha (mục 11) và lộ trình nhà thờ trí nhớ (mục 16).
5. Kinh Mười Bốn Mối Thương Người chưa có trong tài liệu đã trích: cần nguyên văn từ sách kinh giáo phận.
6. Kinh Thánh Giuse trong thủ bản cấp III là kinh bổn mạng **Giáo phận Xuân Lộc**. Giáo phận khác cần thay bằng kinh bổn mạng của mình.
7. Mục tiêu "40 câu Lời Chúa mỗi năm" và giới hạn thẻ mỗi ngày có hợp với lớp thật không: chốt sau đợt thử nghiệm ([12-lo-trinh-do-luong.md](12-lo-trinh-do-luong.md)).

---

## 20. Cơ sở khoa học (cho người muốn đọc thêm)

| Kỹ thuật | Hiện tượng | Tài liệu tham khảo |
|---|---|---|
| #68, #75 | Hiệu ứng giãn cách; hộp Leitner; SM-2; FSRS | Ebbinghaus (1885); Cepeda và cộng sự (2006), phân tích gộp về giãn cách; Leitner, *So lernt man lernen* (1972); Woźniak, SuperMemo SM-2; dự án mã nguồn mở FSRS (open-spaced-repetition), dùng trong Anki từ bản 23.10 |
| #69, #71, #72 | Luyện truy xuất (tự nhớ lại mạnh hơn đọc lại) | Roediger & Karpicke (2006) |
| #69 | Gợi ý mờ dần (vanishing cues) | Glisky, Schacter & Tulving (1986) |
| #69, #72 | Hiệu ứng đọc to (production effect) | MacLeod và cộng sự (2010) |
| #70 | Hiệu ứng tự tạo ra (generation effect) | Slamecka & Graf (1978) |
| #74 | Mã hóa kép chữ + hình | Paivio (1971, 1986) |
| #75 | Học xen kẽ (interleaving) | Rohrer & Taylor (2007) |
| #76 | Kiểm tra trước khi học (pretesting) | Richland, Kornell & Kao (2009) |
| #77 | Giấc ngủ củng cố trí nhớ | Diekelmann & Born (2010) |
| #79 | Phương pháp lộ trình (method of loci) | Kỹ thuật cổ điển; Bower (1970) |
| #66 (ở [02](02-phuong-phap-hoc.md)) | Học bằng cách dạy lại | Fiorella & Mayer (2013) |
