# 05. Lời nhắc thánh thiện (#85–#90)

> Thuộc thư mục [idea/](README.md). Kế hoạch §6. Mở rộng các tính năng nhắc của [../idea.md](../idea.md): #38, #41 (giờ lễ), #42 (ôn bài), #43 (lễ buộc), #44 (đếm ngược bí tích), #45 (Mùa Chay/Mùa Vọng).
> Lời nhắc chỉ là **cánh cửa** dẫn vào Phút Gặp Chúa ([04](04-phut-gap-chua.md)) và đời sống đạo ngoài đời. Nhắc càng ít, càng đúng lúc, càng hiệu quả.

| # | Tính năng | Hồ sơ | 🟢/🟡 | Giai đoạn |
|---|---|---|---|---|
| 85 | Nhắc theo thói quen có sẵn | 🐑🕊️🔥 | 🟢 | GĐ1 |
| 86 | Chuông Kinh Truyền Tin 6h–12h–18h, Giờ Lòng Thương Xót 15h, kinh trước và sau bữa ăn | 🐑🕊️🔥 | 🟢 | GĐ2 |
| 87 | Kinh trước giờ học, kinh trước khi thi | 🕊️🔥 (🐑) | 🟢 | GĐ2 |
| 88 | Chuẩn bị lễ Chúa Nhật | 🐑🕊️🔥 | 🟢 | GĐ2 |
| 89 | Ngày đặc biệt của con | 🐑🕊️🔥 | 🟢 | GĐ2 |
| 90 | Kho vài trăm câu nhắc dịu dàng | 🐑🕊️🔥 | 🟢 | GĐ2 (GĐ1 dùng bộ ~20 câu/hồ sơ ở mục 6) |

---

## 1. Nguyên tắc

1. **0 đồng, không server.** Toàn bộ là **thông báo cục bộ** (`flutter_local_notifications`), hẹn giờ tính trên máy, chạy cả khi mất mạng (P1, P2, P4).
2. **Mặc định tối đa 2 lời nhắc mỗi ngày** cho mỗi hồ sơ. Phụ huynh (với 🔥: chính bạn trẻ) chỉnh được 0–3.
3. **Giờ yên lặng:** không gửi sau **21:00**, trước **06:00**, trong **giờ học**, trong **giờ học giáo lý** và **giờ lễ**.
4. **Không nhắc việc đã làm.** Trẻ đã làm Phút Gặp Chúa trước giờ nhắc thì lời nhắc tự hủy.
5. **Không nhắc lại, không đếm lỗi.** Mỗi khe giờ chỉ một thông báo. Bỏ qua thì thôi, không có thông báo thứ hai, không có câu "bạn đã bỏ lỡ".
6. **Widget trước, thông báo sau.** Với 🔥, cách nhắc mặc định là widget "Lời Chúa hôm nay" (#81), không phải thông báo.
7. **Phụ huynh bật/tắt được mọi thứ** trong khu phụ huynh (#108). Riêng 🔥 do bạn trẻ tự đặt.
8. **Giọng văn theo hồ sơ** (mục 2) và **không bao giờ trách móc** (mục 7).

---

## 2. Ai nhận, giọng văn ra sao

| | 🐑 Chiên Con | 🕊️ Chứng Nhân Nhỏ | 🔥 Môn Đệ |
|---|---|---|---|
| **Người nhận** | **Máy phụ huynh** | Trẻ (máy chung hoặc máy riêng); phụ huynh chỉnh giờ | Bạn trẻ, trên máy riêng |
| **Ai đặt giờ** | Phụ huynh | Phụ huynh (trẻ đề xuất được) | Bạn trẻ |
| **Viết cho ai** | Viết cho **phụ huynh**; nhắc tới trẻ bằng tên `{ten}` và chữ "con" | Viết cho **trẻ**, gọi "con" | Viết cho **bạn trẻ**, gọi "bạn" |
| **Giọng** | Ấm, mời cả nhà cùng làm | Vui, có chút phiêu lưu, một nhiệm vụ nhỏ | Tôn trọng, gợi ý, không ra lệnh ("nếu bạn muốn…", "khi bạn sẵn sàng…") |
| **Âm thanh** | Nhẹ; chuông nhà thờ ngắn cho Truyền Tin | Nhẹ | **Im lặng** mặc định |
| **Màn hình khóa** | Hiện đầy đủ | Hiện đầy đủ | **Ẩn nội dung** mặc định ("Học Giáo Lý: 1 lời nhắc") |

**Cách gọi cha mẹ** khác nhau theo vùng miền. Khu phụ huynh có lựa chọn `{bo_me}`: *bố mẹ · ba mẹ · ba má · cha mẹ*. Mọi câu nhắc dùng biến này thay vì viết cứng.

---

## 3. Lịch nhắc mặc định

Mỗi hồ sơ có **2 khe chính** (sáng, tối). Các dịp đặc biệt **thay nội dung** của khe chính, không thêm thông báo (mục 4.3). Các loại chuông (#86) **tắt mặc định**, phụ huynh hoặc bạn trẻ tự bật.

### 3.1 🐑 Chiên Con (gửi tới máy phụ huynh)

| Khe | Giờ mặc định | Gắn vào thói quen (#85) | Mặc định | Chạm vào sẽ mở |
|---|---|---|---|---|
| **Sáng** | 06:15 (T7–CN: 07:30) | "Sau khi con đánh răng buổi sáng" | **Bật** | Phút Gặp Chúa sáng 🐑 |
| **Tối** | 20:00 | "Sau khi con đánh răng tối" | **Bật** | Phút Gặp Chúa tối 🐑 hoặc Giờ kinh gia đình (#106) |
| Trước bữa cơm tối | 18:30 | "Khi cả nhà ngồi vào mâm" | Tắt | Kinh trước bữa ăn, chữ to |
| Chuông Truyền Tin | 06:00 · 12:00 · 18:00 (chọn từng giờ) | — | Tắt | Kinh Truyền Tin |
| Giờ Lòng Thương Xót | 15:00, **chỉ ngày nghỉ** | — | Tắt | Lời nguyện ngắn |

### 3.2 🕊️ Chứng Nhân Nhỏ (gửi tới trẻ, phụ huynh chỉnh giờ)

| Khe | Giờ mặc định | Gắn vào thói quen (#85) | Mặc định | Chạm vào sẽ mở |
|---|---|---|---|---|
| **Sáng** | 06:15 (T7–CN: 07:30) | "Sau khi ăn sáng, trước khi đi học" | **Bật** | Phút Gặp Chúa sáng 🕊️ (ngày đi học có thêm Kinh Sáng Soi, #87) |
| **Tối** | 20:15 | "Sau khi soạn cặp sách" | **Bật** | Phút Gặp Chúa tối 🕊️ |
| Bữa cơm | 18:30 | "Khi cả nhà ngồi vào mâm" | Tắt | Thẻ trò chuyện bữa cơm (#107) |
| Chuông Truyền Tin | 12:00 (ngày nghỉ) · 18:00 | — | Tắt | Kinh Truyền Tin |
| Giờ Lòng Thương Xót | 15:00, chỉ ngày nghỉ | — | Tắt | Lời nguyện ngắn |

### 3.3 🔥 Môn Đệ (bạn trẻ tự đặt)

| Khe | Giờ gợi ý | Gắn vào thói quen (#85) | Mặc định | Chạm vào sẽ mở |
|---|---|---|---|---|
| Sáng | 06:00 | "Khi tắt báo thức" | **Tắt** (widget #81 thay thế) | Lectio Divina |
| **Tối** | 20:30 | "Trước khi cắm sạc điện thoại" | **Bật** | Examen |
| Chuông Truyền Tin | 18:00 | — | Tắt | Kinh Truyền Tin |
| Giờ Lòng Thương Xót | 15:00, chỉ ngày nghỉ | — | Tắt | Lời nguyện ngắn |
| Hộp "Tại sao?" có câu mới | Thứ Năm 19:00 | — | Tắt | #67 |

### 3.4 Nhắc theo thói quen có sẵn (#85): làm sao app biết trẻ "vừa đánh răng"?

App **không** đoán được. #85 hoạt động như sau:

- Phụ huynh (hoặc bạn trẻ) chọn **một thói quen làm mốc** từ danh sách, rồi đặt **giờ thường làm việc đó**. Thông báo hiện tên thói quen: *"Sau khi đánh răng tối: đến giờ kinh tối cả nhà."* Người nhận tự gắn hai việc với nhau trong đầu.
- **Mốc vật lý (tùy chọn, 0 đồng):** in một tấm thẻ nhỏ có mã QR "Phút Gặp Chúa", dán cạnh bồn rửa mặt hay bàn thờ gia đình. Quét mã là mở thẳng phiên của hồ sơ đó. Dùng lại công nghệ QR của #19. Sau vài tuần, chính tấm thẻ trở thành lời nhắc và có thể tắt thông báo.
- Danh sách mốc gợi ý: *đánh răng sáng/tối · ăn sáng xong · soạn cặp · ngồi vào mâm cơm · tắt báo thức · cắm sạc điện thoại · về đến nhà · tắt ti vi*.

---

## 4. Giờ yên lặng và "ngân sách nhắc"

### 4.1 Giờ yên lặng

| Loại | Mặc định | Ai sửa | Cứng hay mềm |
|---|---|---|---|
| Ban đêm | 21:00 → 06:00 (06:00 được phép) | Không ai | **Cứng** (nguyên tắc 7 của kế hoạch). *Riêng bạn trẻ 16–18 tuổi: câu hỏi mở Q5 ở [README](README.md)* |
| Giờ học | T2–T6, 07:00–11:30 và 13:30–17:00 | Phụ huynh / bạn trẻ; có nút "Đang nghỉ hè / nghỉ Tết" để tắt | Cứng khi bật |
| Giờ học giáo lý | Lấy từ lịch lớp (#32) | Tự động | Cứng |
| Giờ lễ | Giờ lễ gia đình chọn (#41), từ trước lễ 15 phút đến sau lễ 75 phút | Tự động | Cứng |
| "Không làm phiền" của điện thoại | Tôn trọng | Hệ điều hành | Cứng |

**Khi lời nhắc rơi vào giờ yên lặng:**

- **Lời nhắc linh hoạt** (Phút Gặp Chúa, ôn bài, chuẩn bị lễ Chúa Nhật): dời tới giờ được phép gần nhất, nhưng **không** dời quá 2 tiếng. Quá 2 tiếng thì bỏ.
- **Lời nhắc theo giờ cố định** (chuông Truyền Tin, 15:00): **bỏ**, không dời. Vì vậy chuông 15:00 ngày thường gần như luôn bị bỏ, nên mặc định chỉ bật cho ngày nghỉ.

### 4.2 Ngân sách nhắc

- **Mỗi hồ sơ: tối đa 2 lời nhắc/ngày** (mặc định). Đặt 3 thì khu phụ huynh hiện một dòng lưu ý nhẹ; không cho đặt quá 3.
- **Máy dùng chung** (nhiều hồ sơ 🐑/🕊️): các lời nhắc cùng giờ được **gộp** thành một ("Đến giờ cả nhà đọc kinh tối: Na, Tín"). Đề xuất trần **3 thông báo/ngày cho cả máy** sau khi gộp.
- **Cách nhau tối thiểu 3 tiếng** giữa hai thông báo của cùng một hồ sơ.
- Lời nhắc giờ lễ của idea.md (#41, #43) **cũng tính vào ngân sách**: ngày Chúa Nhật, nhắc giờ lễ chiếm khe sáng.

### 4.3 Một khe, một thông báo: thứ tự ưu tiên

Khi nhiều dịp rơi vào cùng một ngày, app **thay nội dung** của khe chính theo thứ tự (cao nhất trước). Nếu hai dịp hợp nhau thì **gộp** vào một câu.

| Ưu tiên | Dịp | Thường chiếm khe |
|---|---|---|
| 1 | Ngày lãnh bí tích, ngày trước đó; ngày đặc biệt (#89, #44) | Sáng (ngày lễ), tối (ngày trước) |
| 2 | Lễ buộc, giờ lễ (#41, #43) | Sáng |
| 3 | Chuẩn bị lễ Chúa Nhật (#88): tối thứ Bảy; câu hỏi sau lễ: tối Chúa Nhật | Tối |
| 4 | Ôn bài trước ngày học giáo lý (#42) | Tối hôm trước (gộp được với 3) |
| 5 | Mốc đếm ngược bí tích: 30 · 14 · 7 · 3 ngày (#44) | Tối |
| 6 | Phút Gặp Chúa thường ngày (#80, #85) | Sáng, tối |
| — | Chuông (#86) | Khe riêng, chỉ khi đã bật, vẫn trong ngân sách |
| — | Mùa phụng vụ (#91–#97) | Không có khe riêng; chỉ đổi giọng văn của câu nhắc (mục 5.6) |

### 4.4 Các hành vi bắt buộc

- **Hủy khi đã làm:** xong Phút Gặp Chúa sáng (qua bước 4) thì hủy thông báo khe sáng đang chờ.
- **Không có thông báo thứ hai** cho cùng một việc.
- **Tự giảm khi bị bỏ qua:** một loại nhắc bị bỏ qua 5 ngày liền thì tự giãn ra cách ngày, và khu phụ huynh hiện gợi ý "Thử đổi giờ nhắc?" (với 🔥: gợi ý hiện cho chính bạn trẻ). Trẻ **không bao giờ** nhận câu nào về việc này.
- **Tạm dừng:** nút "Tạm dừng nhắc 1 · 3 · 7 ngày" (ốm, đi xa, mùa thi).
- **Không chấm đỏ:** không đếm số trên biểu tượng app, không dấu chấm đỏ trong app.
- **Quay lại sau nhiều ngày:** ngày đầu tiên trẻ được nhắc lại sau ≥ 3 ngày không mở app, khe đó dùng câu "chào mừng quay lại" (mã `*.quaylai.*`). Câu này **không nhắc số ngày vắng** và không phải thông báo thêm.

### 4.5 Thuật toán lập lịch (giả mã)

```
mỗi lần: mở app · khởi động lại máy · đổi múi giờ · đổi cài đặt
  xóa lịch cũ của 14 ngày tới
  với mỗi ngày d trong 14 ngày tới:
    với mỗi hồ sơ p trên máy:
      ứng_viên = các quy tắc nhắc của p áp dụng cho ngày d
      với mỗi u trong ứng_viên:
        nếu u rơi vào giờ yên lặng:
          nếu u linh hoạt: dời tới giờ được phép gần nhất (≤ 2 tiếng) hoặc bỏ
          ngược lại: bỏ
      thay nội dung khe chính theo thứ tự ưu tiên (4.3), gộp nếu được
      giữ tối đa N = ngân sách(p), cách nhau ≥ 3 tiếng
    gộp các thông báo cùng giờ của nhiều hồ sơ 🐑/🕊️ thành một
    áp trần cả máy (đề xuất 3)
    chọn câu nhắc từ kho (5.6), điền biến {ten}, {bo_me}...
    hẹn giờ (inexact, sai số ≤ 10 phút)
khi một phiên hoàn tất: hủy thông báo đang chờ của khe đó
```

---

## 5. Từng loại nhắc

### 5.1 #85 Nhắc theo thói quen có sẵn

Xem mục 3.4. Đây là **khe sáng và khe tối** của mọi hồ sơ. Câu nhắc lấy từ kho (#90), nhóm `sang` và `toi`.

### 5.2 #86 Chuông Kinh Truyền Tin, Giờ Lòng Thương Xót, kinh bữa ăn

| Loại | Giờ | Ghi chú |
|---|---|---|
| **Chuông Truyền Tin** | 06:00 · 12:00 · 18:00, chọn từng giờ | Âm thanh: tiếng chuông nhà thờ ngắn (khoảng 3 giây, nhúng sẵn). Chạm vào mở **Kinh Truyền Tin** (nguyên văn trong "Những kinh cần thuộc" của thủ bản cấp II), có chế độ xướng–đáp cho cả nhà. Gợi ý gộp chuông 18:00 với kinh trước bữa tối |
| **Giờ Lòng Chúa Thương Xót** | 15:00 | Hầu như luôn rơi vào giờ học → mặc định chỉ ngày nghỉ. Nội dung lời nguyện cần GLV chọn từ sách kinh đã được phép (tài liệu trong `.ref` chưa có bản văn này) |
| **Kinh trước và sau bữa ăn** | Giờ bữa cơm gia đình | Gắn vào thói quen "ngồi vào mâm". Màn hình chữ to để cả nhà cùng đọc. Bản văn kinh bữa ăn chưa có trong thủ bản; GLV bổ sung từ sách kinh của giáo phận |

### 5.3 #87 Kinh trước giờ học, kinh trước khi thi

- **Trước giờ học:** không cần thông báo riêng. Ngày đi học, bản sáng của Phút Gặp Chúa (🕊️🔥) thêm **Kinh Sáng Soi** ở bước 7. Nguyên văn thủ bản cấp II: *"Cúi xin Chúa sáng soi cho chúng con được biết việc phải làm, cùng khi làm, xin Chúa giúp đỡ cho mỗi kinh mỗi việc chúng con, từ khởi sự cho đến hoàn thành, đều nhờ bởi ơn Chúa. A-men."*
- **Trước khi thi:** trẻ (hoặc phụ huynh) thêm ngày thi vào **Ý cầu nguyện** (#83). Sáng hôm đó, khe sáng đổi sang câu nhắc nhóm `thi`. Không thêm thông báo.
- 🐑 hiếm khi có thi; phụ huynh vẫn bật được.

### 5.4 #88 Chuẩn bị lễ Chúa Nhật

| Lúc | Nội dung | Khe |
|---|---|---|
| **Tối thứ Bảy** | Đọc trước Tin Mừng Chúa Nhật **theo bản của hồ sơ** (🐑 1 câu + 1 tranh, 🕊️ 1 đoạn + 1 câu hỏi, 🔥 bản văn đầy đủ). Nếu Chúa Nhật có học giáo lý thì gộp luôn "ôn 3 câu bài tuần này" (#42) | Tối |
| **Sáng Chúa Nhật** | Nhắc giờ lễ (#41) | Sáng |
| **Tối Chúa Nhật** | "Hôm nay con nhớ được điều gì?" → mở Phút Gặp Chúa tối, ở bước 3 hỏi câu này và mời **ghi 1 câu vào nhật ký** (#84) | Tối |

Câu hỏi sau lễ nằm **trong** Phút Gặp Chúa tối, nên không tốn thêm thông báo.

### 5.5 #89 Ngày đặc biệt của con

| Ngày | Nguồn dữ liệu | Khe | Mở ra |
|---|---|---|---|
| **Kỷ niệm ngày Rửa Tội** | Phụ huynh nhập (tùy chọn) | Sáng | Ảnh ngày Rửa Tội (nếu có trong máy); câu hỏi–đáp về Bí tích Rửa tội của cấp đang học |
| **Lễ thánh bổn mạng** | Tên thánh → ngày lễ trong lịch các thánh (#9) | Sáng | Hạnh thánh; mở thẻ đặc biệt trong album bằng việc đọc (#100) |
| **Sinh nhật** | Phụ huynh nhập (tùy chọn) | Tối | Lời tạ ơn của cả nhà |
| **Đếm ngược bí tích** (#44) | Ngày do GLV/phụ huynh nhập | Tối, ở các mốc 30 · 14 · 7 · 3 · 1 ngày; sáng ngày lễ | Lộ trình tuần ([01](01-ho-so-lua-tuoi.md) mục 5.4, 6.4, 7.4) |

Không thu ngày sinh đầy đủ nếu phụ huynh không muốn: chỉ cần ngày và tháng.

### 5.6 #90 Kho vài trăm câu nhắc dịu dàng

- **Khối lượng mục tiêu:** mỗi hồ sơ ≥ 30 câu cho mỗi nhóm chính (`sang`, `toi`) và ≥ 8 câu cho mỗi nhóm phụ (`t7`, `cn`, `onbai`, `thi`, `truyentin`, `ltx`, `buaan`, `demnguoc`, `ruatoi`, `bonmang`, `sinhnhat`, `quaylai`, theo mùa). Khoảng 100 câu × 3 hồ sơ = **vài trăm câu**. GĐ1 khởi đầu với bộ mẫu ở mục 6.
- **Xoay vòng không lặp:** mỗi (hồ sơ, nhóm) có một "túi xáo trộn". Rút lần lượt; hết túi thì xáo lại, tránh 3 câu vừa dùng ở chỗ nối.
- **Theo mùa:** câu có nhãn mùa (Vọng, Giáng Sinh, Chay, Phục Sinh, tháng Hoa, tháng Mân Côi, tháng Các Linh Hồn) được ưu tiên 1/3 số lần trong mùa đó (lịch phụng vụ #12, xem [06](06-mua-phung-vu.md)).
- **Có người duyệt:** mỗi câu có trường `reviewedBy`. Câu chưa duyệt không được xuất ra app (quy trình ở [10](10-quy-trinh-noi-dung.md)).

---

## 6. Câu nhắc mẫu

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app.
>
> Biến: `{ten}` tên gọi của trẻ · `{ten_thanh}` tên thánh · `{bo_me}` cách gọi cha mẹ · `{n}` số năm. Những chữ trong « » là trích nguyên văn kinh, có nguồn ghi ở cuối bảng.

### 6.1 🐑 Chiên Con: gửi tới phụ huynh, nhắc tới trẻ là "con"

| Mã | Dịp | Tiêu đề | Nội dung |
|---|---|---|---|
| `cl.sang.01` | Sáng | Phút Gặp Chúa buổi sáng | {ten} và {bo_me} cùng làm dấu thánh giá, dâng ngày mới cho Chúa nhé. Chỉ 2 phút thôi. |
| `cl.sang.02` | Sáng | Chào buổi sáng! | Trước khi con đi học, cả nhà cùng chọn một việc lành nhỏ cho hôm nay nhé. |
| `cl.sang.03` | Sáng | Một ngày mới | Sáng nay con muốn cảm ơn Chúa vì ai? {bo_me} thử hỏi con nhé. |
| `cl.sang.04` | Sáng Chúa Nhật | Chúa Nhật vui vẻ | Hôm nay cả nhà đi lễ. {ten} thử đoán xem áo lễ hôm nay màu gì nhé! |
| `cl.toi.01` | Tối | Giờ kinh tối cả nhà | Đến giờ cả nhà đọc kinh tối rồi. {ten} đang chờ {bo_me} đó. |
| `cl.toi.02` | Tối | Trước giờ ngủ | Đánh răng xong, {bo_me} cùng {ten} ôn 3 thẻ và thưa chuyện với Chúa nhé. |
| `cl.toi.03` | Tối | Một ngày đã qua | Hôm nay con vui vì điều gì? Mời {bo_me} cùng con kể với Chúa. |
| `cl.toi.04` | Tối | Chúc lành cho con | Tối nay {bo_me} vẽ dấu thánh giá trên trán {ten} trước khi con ngủ nhé. |
| `cl.toi.05` | Tối | Hạt giống đang chờ | Sáng nay {ten} đã chọn một việc lành. Tối nay cùng con kể lại cho Chúa nghe nhé. |
| `cl.buaan.01` | Trước bữa cơm | Trước bữa cơm | Cả nhà dừng một chút đọc kinh trước bữa ăn. Hôm nay để {ten} xướng kinh nhé. |
| `cl.truyentin.18` | 18:00 | Chuông Truyền Tin | Đến giờ Kinh Truyền Tin. Cả nhà cùng nhớ lúc Đức Mẹ thưa «xin vâng» nhé. |
| `cl.ltx.15` | 15:00 ngày nghỉ | Giờ Lòng Chúa Thương Xót | Ba giờ chiều. Cả nhà dừng một phút, nhớ Chúa Giêsu đã chịu chết vì yêu thương chúng ta. |
| `cl.t7.01` | Tối thứ Bảy | Mai là Chúa Nhật | Tối nay {bo_me} cùng {ten} xem trước tranh Tin Mừng ngày mai nhé. Mai con sẽ dễ nghe hơn trong Thánh lễ. |
| `cl.cn.01` | Tối Chúa Nhật | Sau Thánh lễ | Hôm nay {ten} nhớ được điều gì trong Thánh lễ? Một câu thôi cũng quý lắm. |
| `cl.demnguoc.30` | Còn 30 ngày | Còn 30 ngày | Còn 30 ngày nữa {ten} được Rước Lễ Lần Đầu. Mỗi tối cả nhà cùng con dọn lòng một chút nhé. |
| `cl.demnguoc.07` | Còn 7 ngày | Còn một tuần | Một tuần nữa là ngày vui của {ten}. {bo_me} nhớ xem lịch tĩnh tâm và xưng tội của giáo xứ nhé. |
| `cl.demnguoc.01` | Còn 1 ngày | Ngày mai là ngày trọng đại | Ngày mai Chúa Giêsu đến ở trong lòng {ten}. Tối nay cả nhà cùng cầu nguyện cho con nhé. |
| `cl.ruatoi.01` | Kỷ niệm Rửa Tội | Ngày con được làm con Chúa | Hôm nay tròn {n} năm {ten} được Rửa Tội. Cả nhà cùng xem ảnh ngày ấy và cảm ơn Chúa nhé. |
| `cl.bonmang.01` | Lễ bổn mạng | Mừng thánh {ten_thanh} | Hôm nay mừng thánh bổn mạng của {ten}. {bo_me} kể cho con nghe một chuyện về thánh nhé. |
| `cl.sinhnhat.01` | Sinh nhật | Sinh nhật {ten} | Cảm ơn Chúa đã ban {ten} cho gia đình. Tối nay cả nhà cùng đọc một kinh Sáng Danh tạ ơn nhé. |
| `cl.quaylai.01` | Quay lại sau vài ngày | Vườn nho vẫn xanh | Cây nho của {ten} vẫn xanh và đang chờ con. Lúc nào tiện, cả nhà lại cùng gặp Chúa nhé. |

*Nguồn trích: «xin vâng» trong Kinh Truyền Tin ("Tôi xin vâng như lời Thánh thiên thần truyền"), thủ bản cấp II. Câu `cl.demnguoc.01` theo ý GA cấp I bài 32 ("Chúa Giê-su sắp đến ở trong lòng mình").*

### 6.2 🕊️ Chứng Nhân Nhỏ: gửi tới trẻ, gọi "con"

| Mã | Dịp | Tiêu đề | Nội dung |
|---|---|---|---|
| `cn.sang.01` | Sáng | Chào {ten}! | Phút Gặp Chúa buổi sáng đã sẵn sàng: 4 phút và một nhiệm vụ nhỏ cho hôm nay. |
| `cn.sang.02` | Sáng | Nhiệm vụ hôm nay | Câu Lời Chúa tuần này đang chờ con. Mở ra xem nhiệm vụ của con là gì nhé! |
| `cn.sang.03` | Sáng ngày đi học | Trước giờ học | Trước khi đi học, con đọc Kinh Sáng Soi, xin Chúa giúp con học tốt nhé. |
| `cn.thi.01` | Sáng ngày thi | Hôm nay con thi | Con đã chuẩn bị rồi. Đọc Kinh Sáng Soi, thở chậm, rồi làm bài thật bình tĩnh nhé. |
| `cn.toi.01` | Tối | Một ngày đã qua | Dành 4 phút nhìn lại hôm nay với Chúa nhé: vui vì…, chưa ngoan khi…, ngày mai con muốn… |
| `cn.toi.02` | Tối | 3 thẻ trước giờ ngủ | 3 thẻ thôi rồi đi ngủ. Ngủ ngon giúp con nhớ lâu hơn đó! |
| `cn.toi.03` | Tối | Hộp thẻ của con | Có vài thẻ đang chờ nhảy lên ngăn tiếp theo. Con giúp chúng nhé? |
| `cn.toi.04` | Tối | Nhiệm vụ hôm nay | Hôm nay con có dịp làm nhiệm vụ chưa? Kể cho Chúa nghe trong Phút Gặp Chúa tối nhé. |
| `cn.onbai.01` | Tối trước ngày học giáo lý | Mai học giáo lý | Ôn nhanh 3 câu của bài tuần này để mai con trả lời thật tự tin nhé. |
| `cn.buaan.01` | Bữa cơm | Câu hỏi bữa cơm | Hôm nay con thử làm giáo lý viên: đố {bo_me} một câu trong bài tuần này nhé! |
| `cn.t7.01` | Tối thứ Bảy | Ngày mai Chúa Nhật | Con đọc trước bài Tin Mừng ngày mai nhé, chỉ 2 phút. Mai nghe trong Thánh lễ sẽ thấy quen hơn. |
| `cn.cn.01` | Tối Chúa Nhật | Sau Thánh lễ | Hôm nay trong Thánh lễ, con nhớ được câu nào? Ghi một câu vào nhật ký nhé. |
| `cn.truyentin.12` | 12:00 ngày nghỉ | Chuông Truyền Tin | 12 giờ trưa. Cùng Đức Mẹ thưa «xin vâng» với Chúa trong một phút nhé. |
| `cn.ltx.15` | 15:00 ngày nghỉ | Giờ Lòng Chúa Thương Xót | 3 giờ chiều. Con dừng lại một chút, nhớ Chúa Giêsu đã yêu thương con đến cùng. |
| `cn.thanh.01` | Có thánh trong ngày | Vị thánh hôm nay | Hôm nay Hội Thánh mừng một vị thánh. Đọc hạnh thánh để mở thẻ mới trong album nhé. |
| `cn.demnguoc.42` | Còn 6 tuần | Còn 6 tuần đến Thêm Sức | Tuần này con tìm hiểu ơn nào của Chúa Thánh Thần? Mở bản đồ xem chặng tiếp theo nhé. |
| `cn.demnguoc.07` | Còn 7 ngày | Còn một tuần | Một tuần nữa con lãnh Bí tích Thêm Sức. Mỗi ngày con thưa: «Lạy Chúa Thánh Thần, xin Ngài ngự đến». |
| `cn.ruatoi.01` | Kỷ niệm Rửa Tội | Ngày con được làm con Chúa | Hôm nay là kỷ niệm ngày Rửa Tội của con. Hỏi {bo_me} xem hôm ấy có gì đặc biệt nhé! |
| `cn.bonmang.01` | Lễ bổn mạng | Mừng thánh {ten_thanh} | Hôm nay là lễ thánh bổn mạng của con. Đọc hạnh thánh {ten_thanh} để mở thẻ đặc biệt trong album nhé! |
| `cn.quaylai.01` | Quay lại sau vài ngày | Bản đồ vẫn chờ con | Bản đồ hành hương vẫn giữ nguyên chỗ con dừng. Mình đi tiếp từ đó nhé. |
| `cn.chay.01` | Mùa Chay | Lọ hạt hy sinh | Hôm nay con chọn một hy sinh nhỏ nào? Mỗi hạt sẽ nở hoa vào sáng Phục Sinh. |

*Nguồn trích: Kinh Sáng Soi và Kinh Truyền Tin, thủ bản cấp II; «Lạy Chúa Thánh Thần, xin Ngài ngự đến», bài làm ở nhà GA cấp II bài 36.*

### 6.3 🔥 Môn Đệ: gửi tới bạn trẻ, gọi "bạn"

| Mã | Dịp | Tiêu đề | Nội dung |
|---|---|---|---|
| `md.sang.01` | Sáng | Lời Chúa hôm nay | Tin Mừng hôm nay đã sẵn sàng khi bạn muốn. 5 phút yên lặng trước khi bắt đầu ngày mới? |
| `md.sang.02` | Sáng | Một ngày mới | Nếu tiện, bạn có thể dâng ngày hôm nay cho Chúa trước khi ra khỏi nhà. |
| `md.sang.03` | Sáng | Một câu cho hôm nay | Câu Lời Chúa hôm nay đang ở màn hình chính. Mang nó theo bạn nhé. |
| `md.toi.01` | Tối | Examen | Khi bạn sẵn sàng: 7 phút nhìn lại ngày hôm nay cùng Chúa. |
| `md.toi.02` | Tối | Nhìn lại một ngày | Hôm nay có điều gì bạn muốn cảm ơn? Điều gì bạn muốn trao lại cho Chúa? |
| `md.toi.03` | Tối | Trước khi tắt đèn | Nhật ký của bạn chỉ nằm trong máy này. Một dòng thôi cũng đủ. |
| `md.onbai.01` | Tối trước ngày học giáo lý | Mai có giờ giáo lý | Bạn muốn xem lại 3 câu của bài tuần này không? Khoảng 2 phút. |
| `md.thi.01` | Sáng ngày thi | Chúc bạn thi tốt | Bạn đã chuẩn bị nhiều rồi. Một hơi thở chậm và Kinh Sáng Soi trước khi vào phòng thi? |
| `md.t7.01` | Tối thứ Bảy | Chúa Nhật ngày mai | Bài Tin Mừng ngày mai đã có trong app. Đọc trước một lần, mai bạn sẽ nghe khác đi. |
| `md.cn.01` | Tối Chúa Nhật | Sau Thánh lễ | Hôm nay có câu nào trong Thánh lễ còn ở lại với bạn không? Ghi lại nếu bạn muốn. |
| `md.truyentin.18` | 18:00 | Kinh Truyền Tin | 18 giờ. Một phút cùng Đức Mẹ: «Tôi xin vâng như lời Thánh thiên thần truyền.» |
| `md.ltx.15` | 15:00 ngày nghỉ | Giờ Lòng Chúa Thương Xót | 3 giờ chiều. Nếu bạn đang rảnh, một phút nhớ đến lòng thương xót của Chúa. |
| `md.taisao.01` | Thứ Năm (tắt mặc định) | Một câu hỏi hay | Có một câu mới trong Hộp «Tại sao?». Biết đâu đúng điều bạn đang thắc mắc. |
| `md.demnguoc.56` | Còn 8 tuần | Còn 8 tuần đến ngày Tuyên hứa | Tuần này: 5 câu hỏi–đáp về các Bí tích. Bạn học theo nhịp của mình. |
| `md.demnguoc.07` | Còn 7 ngày | Còn một tuần | Một tuần nữa bạn tuyên xưng đức tin trước cộng đoàn. Lời tuyên xưng ấy là của chính bạn. |
| `md.ruatoi.01` | Kỷ niệm Rửa Tội | Sinh nhật đức tin | {n} năm trước, bạn được chính thức có tên trong Hội Thánh. Chúc mừng sinh nhật đức tin! |
| `md.bonmang.01` | Lễ bổn mạng | Lễ thánh {ten_thanh} | Hôm nay Hội Thánh mừng thánh bổn mạng của bạn. Đọc một chút về ngài? |
| `md.anre.01` | Lễ Chân phước Anrê Phú Yên (theo lịch phụng vụ #12) | Thầy giảng 18 tuổi | Hôm nay mừng Chân phước Anrê Phú Yên, chết vì đức tin năm 1644 khi mới 18 tuổi. Đọc câu chuyện của thầy? |
| `md.quaylai.01` | Quay lại sau vài ngày | Chào bạn | Mọi thứ vẫn ở nguyên chỗ cũ. Bất cứ lúc nào bạn muốn, Chúa vẫn chờ bạn. |
| `md.chay.01` | Thứ Sáu Mùa Chay | Đàng Thánh Giá | 14 chặng Đàng Thánh Giá đã có trong app, khoảng 15 phút, nếu tối nay bạn có thời gian. |
| `md.phucvu.01` | Đầu tháng | Dự án tháng này | Tháng này bạn muốn phục vụ ai? Không cần lớn, chỉ cần thật. |

*Nguồn trích: Kinh Truyền Tin, thủ bản cấp II. `md.ruatoi.01` theo GLCG.386 (thủ bản cấp I: "ta được chính thức có tên trong Hội thánh"). `md.demnguoc.07` theo câu 2 của `data.json` (tuyên xưng "cá vị do chính ta xác tín"). Tuổi và năm của thầy Anrê Phú Yên theo GA cấp III ("…chém đầu năm 1644 lúc mới 18 tuổi"); ngày lễ lấy từ lịch phụng vụ, cần đối chiếu.*

### 6.4 Ví dụ: một tuần nhắc của em Tín (🕊️)

Giả định: lễ thiếu nhi Chúa Nhật 7:00, học giáo lý 8:15 sau lễ; thứ Năm Tín thi Toán (đã thêm vào Ý cầu nguyện); chuông Truyền Tin tắt.

| Ngày | Khe sáng | Khe tối | Ghi chú |
|---|---|---|---|
| T2 | 06:15 `cn.sang.01` | 20:15 `cn.toi.01` | Ngày thường |
| T3 | ~~06:15~~ hủy | 20:15 `cn.toi.03` | 06:05 Tín đã tự mở Phút Gặp Chúa → hủy khe sáng |
| T4 | 06:15 `cn.sang.03` | 20:15 `cn.toi.02` | Ngày đi học: Kinh Sáng Soi |
| T5 | 06:15 `cn.thi.01` | 20:15 `cn.toi.04` | Ngày thi thay nội dung khe sáng (ưu tiên 1) |
| T6 | 06:15 `cn.sang.02` | 20:15 `cn.toi.01` | — |
| T7 | 07:30 `cn.sang.01` | 20:15 **gộp** `cn.t7.01` + `cn.onbai.01`: «Ngày mai Chúa Nhật: đọc trước Tin Mừng 2 phút và ôn 3 câu bài giáo lý nhé.» | Cuối tuần dời giờ sáng; ưu tiên 3 + 4 gộp làm một |
| CN | 06:00 nhắc giờ lễ (#41) | 20:15 `cn.cn.01` | 07:00–09:30 giờ lễ + giờ giáo lý: yên lặng |

Tổng: 13 thông báo trong tuần (tối đa có thể là 14); không ngày nào quá 2.

---

## 7. Những câu KHÔNG BAO GIỜ dùng

| Kiểu câu | Ví dụ | Vì sao cấm |
|---|---|---|
| Gán cảm xúc cho Chúa để gây áp lực | "Chúa buồn vì con không cầu nguyện." · "Chúa đợi con mãi mà con không đến." | Gây mặc cảm (nguyên tắc 3); dùng hình ảnh Thiên Chúa để thao túng; trái với hình ảnh Thiên Chúa là Cha "hằng tỏ lòng từ bi thương xót" (GLCG.329) |
| Đếm lỗi, dọa mất chuỗi | "Con đã bỏ lỡ 3 ngày!" · "Đừng để mất chuỗi 10 ngày!" | Streak tính theo tuần, có ngày ân sủng; lỡ một ngày không mất gì |
| Dọa héo, dọa mất | "Cây của con sắp héo rồi." | Cây không bao giờ héo, chỉ "chờ con" (#98) |
| So sánh | "Bạn Lan đã cầu nguyện xong." · "Cả lớp đã làm, còn mình con." | Không xếp hạng lòng đạo đức |
| Ra lệnh, gây gấp | "Phải cầu nguyện NGAY!!!" · chữ IN HOA, nhiều dấu chấm than | Mất tự nguyện; với 🔥 còn phản tác dụng |
| Mua chuộc, gây tò mò | "Mở app để nhận quà bất ngờ!" | Phần thưởng để mừng, không để mua chuộc; không có hộp quà ngẫu nhiên (nguyên tắc 4) |
| Nhân vật buồn, khóc | "Thiên Thần đang khóc vì nhớ con." | Nhân vật không bao giờ buồn hay trách (#82) |
| Dọa phạt thiêng liêng | "Không cầu nguyện thì Chúa sẽ không giúp con thi." | Sai thần học, gieo sợ hãi; hứa hẹn hay đe dọa kết quả là cấm |
| Lộ thông tin riêng | Nhắc đến nội dung nhật ký, ý cầu nguyện, tên người được cầu cho | Màn hình khóa ai cũng thấy; nhật ký và ý nguyện chỉ ở trong máy (nguyên tắc 7) |
| Thông báo lần hai | "Bạn vẫn chưa mở Phút Gặp Chúa…" | Không nhắc lại việc đã bỏ qua |

Script kiểm tra nội dung (khi xuất JSON, xem [10](10-quy-trinh-noi-dung.md)) chặn các cụm: "buồn vì con", "bỏ lỡ", "mất chuỗi", "héo", "NGAY", "!!", "quà", "đang khóc", "không giúp con".

---

## 8. Hướng dẫn GLV viết câu nhắc mới

- [ ] Tiêu đề ≤ 40 ký tự, nội dung ≤ 100 ký tự (để hiện trọn trên thông báo thu gọn).
- [ ] Một ý, một hành động nhỏ, nói rõ thời lượng nếu được ("2 phút").
- [ ] Mở đầu bằng **lời mời**, không phải mệnh lệnh.
- [ ] Đúng người nhận: 🐑 viết cho phụ huynh; 🕊️ gọi "con"; 🔥 gọi "bạn".
- [ ] Dùng biến `{ten}`, `{bo_me}`… thay vì viết cứng tên hay cách gọi.
- [ ] Không trích Kinh Thánh hay kinh, **trừ khi** chép nguyên văn từ nguồn đã chốt và ghi nguồn.
- [ ] Không có cụm nào trong mục 7.
- [ ] Gắn nhãn: hồ sơ, nhóm, mùa (nếu có), người duyệt.

---

## 9. Kỹ thuật (tóm tắt)

Chi tiết ở [11-ky-thuat-data-model.md](11-ky-thuat-data-model.md).

| Vấn đề | Cách làm 0 đồng |
|---|---|
| Hẹn giờ | `flutter_local_notifications` + `timezone` (Asia/Ho_Chi_Minh), `zonedSchedule` |
| Độ chính xác | Dùng **báo thức không chính xác** (inexact, sai số ≤ 10 phút) cho mọi loại, kể cả chuông Truyền Tin, để khỏi xin quyền báo thức chính xác (Android 12+ hạn chế quyền này) |
| Giới hạn số lịch hẹn | Chỉ hẹn trước **14 ngày**, lập lại khi mở app, khởi động lại máy, đổi múi giờ, đổi cài đặt. 6 hồ sơ × 4 thông báo × 14 ngày = 336, dưới mức trần khoảng 500 lịch hẹn mỗi app của Android |
| Quyền thông báo | Android 13+ cần xin quyền. Xin ở **khu phụ huynh** (🐑🕊️) hoặc do bạn trẻ tự bật (🔥), có màn giải thích trước. **Không** xin ngay lần mở app đầu tiên của trẻ |
| Kênh thông báo Android | 4 kênh: "Phút Gặp Chúa" · "Chuông kinh" · "Lễ & ngày đặc biệt" · "Ôn bài". Người dùng tắt từng kênh trong cài đặt máy |
| Màn hình khóa | Kênh của 🔥 đặt chế độ riêng tư (ẩn nội dung) |
| iPhone (PWA, #51) | PWA không có thông báo cục bộ nếu không có server push. Thay thế 0 đồng: nút **"Thêm lịch kinh vào Lịch của iPhone"** tạo file `.ics` ngay trên máy (sự kiện lặp lại + báo thức), ứng dụng Lịch tự nhắc. Nội dung `.ics` chung chung, không chứa dữ liệu riêng |

**Dữ liệu:**

| Bảng | Trường chính | Lưu ở đâu |
|---|---|---|
| `ReminderRule` | `profileId`, `kind` (sang, toi, truyentin_6/12/18, ltx_15, buaan, thi, le_cn, dacbiet, demnguoc, onbai), `anchorLabel` (mốc thói quen), `time`, `days`, `enabled`, `flexible`, `priority`, `recipient` | Trong máy, theo hồ sơ |
| `ReminderMessage` | `id` (vd. `cn.toi.03`), `profile` (`cl`/`cn`/`md`), `category`, `title`, `body`, `season?`, `reviewedBy` | Gói nội dung (OTA #49) |
| `ReminderBag` | `profileId`, `category`, hàng đợi id đã xáo, 3 id dùng gần nhất | Trong máy |

---

## 10. Tiêu chí kiểm tra

- [ ] Không thông báo nào được hẹn trong khoảng 21:00–06:00, kể cả sau khi đổi múi giờ hay khởi động lại máy.
- [ ] Bật giờ học: không thông báo nào rơi vào giờ học; chuông 15:00 ngày thường bị bỏ, không bị dời.
- [ ] Mặc định không hồ sơ nào nhận quá 2 thông báo/ngày; hai thông báo cách nhau ≥ 3 tiếng.
- [ ] Làm Phút Gặp Chúa trước giờ nhắc thì thông báo của khe đó bị hủy.
- [ ] Máy có 2 hồ sơ 🐑/🕊️ cùng giờ: chỉ hiện 1 thông báo có tên cả hai.
- [ ] Bộ câu nhắc không chứa cụm nào trong danh sách cấm (script chạy xanh).
- [ ] 🔥: không có âm thanh mặc định; màn hình khóa không hiện nội dung.
- [ ] Bỏ qua 5 ngày liền: tần suất tự giảm, trẻ không nhận câu nào về việc này.
- [ ] Mỗi nhóm câu xoay vòng hết một lượt mới lặp lại.
