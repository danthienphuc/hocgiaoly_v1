# App học giáo lý (Chương trình giáo lý Hồng Ân Huấn Giáo và chương trình giáo lý hiệp thông)

> 📂 **Phần học & gắn kết đức tin cho trẻ** (tính năng #57–#110: 3 hồ sơ lứa tuổi, học đa giác quan, Phút Gặp Chúa, lời nhắc, mùa phụng vụ, gia đình…) nằm ở thư mục [idea/](idea/README.md). File này giữ phần tổng quan: kiến trúc 0 đồng, phần GLV và quản trị.

## Bài toán:

- Tạo sách giáo lý cho các lớp học giáo lý, bao gồm các bài học, bài tập, và tài liệu tham khảo.

## Thực hiện

sử dụng google service account để truy cập vào google sheet đồng bộ thông tin quản lý lớp giáo lý, điểm danh, bài tập, bài học, tài liệu tham khảo. và nhiều tính năng khác hỗ trợ cho giáo lý viên và học sinh

Nhắc giờ đi lễ, nhắc ôn bài trước ngày học. Bài học trực tuyến

App có phần cho giáo lý viên và phần dành cho học sinh, giáo lý viên có thể tạo bài học, bài tập, tài liệu tham khảo và phân công cho học sinh. Học sinh có thể xem bài học, làm bài tập và tải tài liệu tham khảo về máy.

- Thiết kế giao diện người dùng cho ứng dụng học giáo lý.

---

# PHẦN BRAINSTORM: TÍNH NĂNG & KIẾN TRÚC "KHÔNG PHÍ DUY TRÌ"

> Tài liệu này là bản brainstorm mở rộng, dựa trên:
> - Bộ tài liệu thật trong [.ref/giao-ly/](.ref/giao-ly/) (giáo án + thủ bản 3 cấp Hồng Ân, bộ Hiệp Thông, giáo lý hôn nhân, tài liệu huấn luyện GLV)
> - Dữ liệu đã có sẵn trong repo: [assets/raws/data.json](assets/raws/data.json) (ngân hàng hỏi–đáp), font `UTMGodsWord` (font Kinh Thánh) trong [assets/fonts/](assets/fonts/)
> - Tra cứu các app tương tự tại Việt Nam và giới hạn free-tier của các nền tảng (2026)

---

## 0. RÀNG BUỘC SỐ 1: "KHÔNG PHÍ DUY TRÌ" — ĐIỀU NÀY QUYẾT ĐỊNH TOÀN BỘ THIẾT KẾ

Ràng buộc này không phải là "chọn hosting rẻ", mà là **nguyên tắc kiến trúc**: mọi tính năng phải chạy được vĩnh viễn mà không ai phải trả tiền hằng tháng/hằng năm. Nếu một ngày người khởi tạo dự án ngừng quan tâm, app vẫn phải chạy.

### 4 nguyên tắc bắt buộc

| Nguyên tắc | Nghĩa là | Hệ quả thiết kế |
|---|---|---|
| **P1. Offline-first / On-device-first** | Nội dung giáo lý nằm trong máy, không cần server | Toàn bộ bài học, kinh, Kinh Thánh, lịch phụng vụ **tính/đọc tại máy** |
| **P2. Không tự vận hành server** | Không VPS, không container, không DB trả phí | Google Sheets + Apps Script (miễn phí) làm backend, hoặc file JSON tĩnh trên GitHub |
| **P3. Không tự lưu trữ media** | Không trả phí storage/bandwidth | Video → YouTube (unlisted), file lớn → Google Drive, JSON/ảnh nhỏ → GitHub + jsDelivr CDN |
| **P4. Tránh mọi khoản phí định kỳ (recurring)** | Kể cả phí "nhỏ" | **Không làm iOS App Store** (99 USD/năm), **không mua domain** (dùng `*.github.io`), **không SMS gateway** |

### Bảng chi phí thật — cái gì miễn phí, cái gì KHÔNG

| Hạng mục | Chi phí | Kết luận |
|---|---|---|
| Google Sheets + Google Apps Script | **0 đ**, không có gói trả phí, chỉ có quota ngày | ✅ Dùng làm backend chính |
| Apps Script Web App (làm API) | 0 đ — giới hạn: 6 phút/lần chạy, ~90 phút tổng/ngày (tài khoản Gmail thường), 20 trigger | ✅ Đủ dùng cho 1 giáo xứ |
| GitHub repo + GitHub Pages | 0 đ — repo ≤1GB, ~100GB băng thông/tháng | ✅ Host nội dung tĩnh + bản web (PWA) |
| jsDelivr CDN (đọc file từ GitHub) | 0 đ, không giới hạn thực tế | ✅ Phát nội dung OTA |
| Cloudflare Workers/Pages (nếu cần proxy) | 0 đ — 100k request/ngày, KV 1GB | ✅ Dự phòng, giữ secret an toàn |
| Firebase Spark (nếu cần realtime) | 0 đ — 50k đọc/ngày, 20k ghi/ngày, 1GiB, **không cần thẻ**, vượt quota thì bị **chặn chứ không bị tính tiền** | ⚠️ Chỉ dùng nếu thật cần; Sheets đủ rồi |
| Thông báo trên máy (local notification) | 0 đ, **không cần server push** | ✅ Cách làm đúng cho "nhắc giờ lễ / nhắc ôn bài" |
| Google Play Console | **25 USD một lần**, không định kỳ | ✅ Chấp nhận được |
| **Apple Developer Program** | **99 USD/NĂM** | ❌ **VI PHẠM RÀNG BUỘC** → thay bằng PWA cho iPhone |
| Tên miền riêng | ~250–300k đ/năm | ❌ Bỏ, dùng subdomain miễn phí |
| SMS/Zalo ZNS gateway | tính theo tin | ❌ Bỏ, dùng deep link mở app Zalo/SMS có sẵn trên máy |
| LLM API (trợ lý AI) | tính theo token | ⚠️ Chỉ làm dạng "người dùng tự dán API key của mình" |
| VPS / DB có phí | từ 100k đ/tháng | ❌ Cấm |

### ⚠️ Cảnh báo bảo mật quan trọng về ý tưởng "dùng service account"

Ý tưởng ban đầu ghi *"sử dụng google service account để truy cập google sheet"*. **Không được nhúng file JSON key của service account vào app Flutter** — APK có thể bị giải nén trong 30 giây, ai lấy được key sẽ toàn quyền đọc/ghi/xóa toàn bộ Sheet (danh sách trẻ em, thông tin phụ huynh). Đây là rủi ro dữ liệu cá nhân của trẻ vị thành niên.

3 cách thay thế, đều 0 đ:

1. **Apps Script Web App làm proxy** (khuyến nghị): script chạy bằng quyền của chủ Sheet, app chỉ gọi HTTPS + token đơn giản. Không có key nào trong app.
2. **Cloudflare Worker giữ key**: key nằm trong biến môi trường Worker, app gọi Worker.
3. **Sheet "publish to web" ở chế độ chỉ đọc** cho dữ liệu công khai (bài học, lịch, bảng tin) — không cần xác thực gì cả.

### 🔑 Mẫu kiến trúc then chốt: "GLV ghi — Học sinh đọc file tĩnh"

Đây là mẹo giúp app phục vụ cả giáo xứ mà không bao giờ đụng quota:

```
GLV (ít người, ~20-50)  ──ghi──▶  Apps Script Web App  ──▶  Google Sheet
                                                              │
                                        trigger mỗi 15 phút ──┘
                                                              ▼
                                            xuất snapshot JSON (Drive/GitHub)
                                                              │
Học sinh + Phụ huynh (nhiều, ~500-2000) ──chỉ đọc file tĩnh───┘  (CDN, quota = 0)
```

Lý do: quota Apps Script bị đốt bởi **số lượt gọi**, mà 95% lượt gọi là "đọc". Chuyển toàn bộ lượt đọc sang file tĩnh trên CDN → chỉ còn vài trăm lượt ghi/ngày từ GLV → không bao giờ chạm giới hạn.

Ghi chú kỹ thuật: Sheets **ghi đồng thời rất kém**. Phải dùng `LockService` trong Apps Script, và **tách 1 sheet/lớp** thay vì 1 sheet chung cho toàn xứ để giảm tranh chấp.

---

## 1. HIỂU ĐÚNG 2 CHƯƠNG TRÌNH GIÁO LÝ (cơ sở để thiết kế data model)

### A. Hồng Ân Huấn Giáo (GP. Xuân Lộc) — 3 cấp, mô hình "xoắn ốc đi lên"

| Cấp | Tên | Lứa tuổi | Bí tích đích | Quy mô |
|---|---|---|---|---|
| I | **Đến Bàn Tiệc Thánh** | 6–8 tuổi (lớp 1–3) | Hòa Giải + Thánh Thể | 36 bài |
| II | **Lớn Lên Trong Chúa Thánh Thần** | 9–11 tuổi (lớp 4–6) | Thêm Sức | ~40 bài |
| III | **Sống Đạo** | thiếu niên | Trưởng thành đức tin, vào đời | **55 bài / 132 tiết** |

Cả 3 cấp dùng **cùng 4 phần** theo cấu trúc Sách GLHTCG:
1. Tuyên xưng Đức Tin
2. Sống trong Chúa Kitô
3. Cử hành Mầu nhiệm Kitô giáo
4. Kinh nguyện Kitô giáo

→ **Insight quan trọng cho app**: vì là "xoắn ốc" (cùng một đề tài, lặp lại rộng hơn – sâu hơn qua 3 cấp), app nên có **liên kết chéo giữa các cấp**. Ví dụ đang học "Sa ngã" cấp II → nút *"Xem bài này ở cấp I / cấp III"*. Không app nào hiện có làm việc này, và nó chính là điểm mạnh sư phạm của bộ sách.

### B. Giáo lý Hiệp Thông (TGP. TP.HCM) — 4 giai đoạn theo tâm sinh lý

| Giai đoạn | Tuổi | Trọng tâm |
|---|---|---|
| Thiếu nhi I | 7–9 | Xây tương quan cá nhân với Chúa Giêsu (7: nhận biết & yêu mến / 8: cầu nguyện & dự lễ / 9: giữ điều răn) |
| Thiếu nhi II | 10–12 | Chuyển từ hướng nội sang hướng ngoại, tính xã hội |
| Thiếu niên I | 13–15 | |
| Thiếu niên II | 16–18 | |

Đặc điểm: **mỗi bài gắn 1 bản văn Kinh Thánh cụ thể** (vd. *Chúa Giêsu muốn con đến với Chúa — Mc 10,13-16*). Mỗi năm học có chủ đề riêng.

### C. Các chương trình phụ (có sẵn tài liệu trong .ref)
- **Giáo lý Hôn Nhân** (UB Giáo Lý Đức Tin, HĐGMVN) — đối tượng người lớn, dự bị hôn nhân
- **Huấn luyện Giáo Lý Viên** (17 bài) — đào tạo GLV
- **Rước lễ Trọng Thể / Bao Đồng / Tuyên hứa vào đời** — đã có ngân hàng hỏi–đáp trong `data.json`

### D. Data model đề xuất (chốt sớm để không phải làm lại)

```
Program (Hồng Ân | Hiệp Thông | Hôn Nhân | Huấn luyện GLV)
 └── Level / Stage (cấp I-II-III | TN I-II, Tniên I-II)  ← có age_range, sacrament_goal
      ├── AgeProfile  ← 🐑 Chiên Con | 🕊️ Chứng Nhân Nhỏ | 🔥 Môn Đệ: ui_mode, xưng hô (con/bạn),
      │                  độ dài phiên, lời nhắc mặc định, tính năng bật  (xem idea/11-ky-thuat-data-model.md)
      └── Part (4 phần: Tuyên xưng / Sống trong / Cử hành / Kinh nguyện)
           └── Lesson  ← id bền vững, spiral_group_id (để liên kết chéo 3 cấp)
                ├── scripture_refs[]   "Mc 10,13-16"  (parse được)
                ├── QA[]               câu hỏi – đáp (học thuộc)
                ├── content_blocks[]   Lời Chúa / Bài học / Cầu nguyện / Sinh hoạt / Quyết tâm
                ├── media[]            YouTube id / Drive id (KHÔNG tự host)
                └── exercises[]         sinh tự động từ QA + do GLV thêm

Nội dung dùng chung (không thuộc riêng 1 bài) ← có variants {cl, cn, md} = 3 bản theo hồ sơ 🐑 / 🕊️ / 🔥
 ├── DailyDevotion   tra theo ngày phụng vụ + chu kỳ A/B/C, I/II
 └── MemoryVerse · Mission · SaintCard · ReminderMessage · SeasonalExperience
```

`spiral_group_id` là trường quan trọng nhất và dễ bị bỏ sót nhất.

---

## 2. ĐÃ CÓ GÌ TRÊN THỊ TRƯỜNG (để không làm lại cái đã có)

| App | Ai làm | Mạnh | Khoảng trống để mình khai thác |
|---|---|---|---|
| **Thông Tin Công Giáo (TTCG)** | Ban Truyền thông TGP Sài Gòn | Quản lý thiếu nhi, GLV, điểm danh học + điểm danh lễ | Nghiêng về **quản lý hành chính**, không phải công cụ **học** |
| **Học Giáo Lý** (iOS) | tư nhân | Điểm danh + điểm số, nhiều xứ/khối/lớp | Chủ yếu điểm danh/điểm, thiếu nội dung bài học & ôn tập |
| Điểm danh App, ClassFast, vnEdu | thương mại | Điểm danh chuyên nghiệp | Không có nội dung giáo lý, **có phí** |
| New City Catechism, Catechism Quiz | nước ngoài | Quiz, học thuộc tốt | Không có tiếng Việt, không theo chương trình VN |

**→ Định vị của app này:** *công cụ HỌC (nội dung + ôn tập + học thuộc) chạy hoàn toàn offline, cộng thêm phần quản lý lớp nhẹ nhàng qua Google Sheets.* Đây là khoảng trống rõ ràng: các app VN mạnh về điểm danh nhưng yếu về nội dung học; các app nước ngoài mạnh về học nhưng không có chương trình VN.

---

## 3. DANH SÁCH TÍNH NĂNG

Ký hiệu: 🟢 = 0 đ hoàn toàn (on-device/tĩnh) · 🟡 = 0 đ nhưng dùng quota free-tier · 🔴 = có nguy cơ phát sinh phí, cần xử lý riêng

### 3.1 Nội dung & Học tập (dành cho học sinh) — trái tim của app

| # | Tính năng | Cách làm không phí |
|---|---|---|
| 1 | 🟢 **Thư viện bài học 3 cấp Hồng Ân + 4 giai đoạn Hiệp Thông**, đọc offline 100% | JSON/SQLite nhúng trong app |
| 2 | 🟢 **Đúng cấu trúc giáo án 5 bước**: Lời Chúa → Bài học (hỏi-đáp) → Cầu nguyện → Sinh hoạt → Quyết tâm sống | render từ `content_blocks` |
| 3 | 🟢 **Liên kết xoắn ốc giữa các cấp** — "bài này ở cấp I/II/III" | `spiral_group_id` |
| 4 | 🟢 **Flashcard học thuộc hỏi–đáp + lặp lại giãn cách (SM-2/FSRS)** | thuật toán chạy trên máy, DB local |
| 5 | 🟢 **Chế độ che đáp án / đọc to** | `flutter_tts` dùng engine TTS của hệ điều hành — miễn phí |
| 6 | 🟢 **Quiz sinh tự động từ ngân hàng Q&A**: trắc nghiệm, điền khuyết, nối cột, sắp xếp câu | sinh tại máy, không cần soạn tay |
| 7 | 🟢 **Tra cứu Kinh Thánh offline + tự nhảy đến đúng đoạn** từ ký hiệu trong bài (`Mc 10,13-16`, `St 1,6-10`) | viết parser ký hiệu KT + bản Kinh Thánh nhúng, dùng font `UTMGodsWord` đã có |
| 8 | 🟢 **Bộ kinh nguyện đầy đủ** — gồm 3 nhóm: ① kinh thường đọc (sáng, tối, trước/sau khi ăn, dâng ngày) + kinh theo mùa (Vọng, Chay, Phục Sinh, tháng Mân Côi, tháng linh hồn); ② **phần Bổn** — *Kinh Mười Điều Răn, Kinh Sáu Điều Răn Hội Thánh, Kinh Bảy Phép Bí Tích, Kinh Tám Mối Phúc Thật, Kinh Mười Bốn Mối Thương Người, Kinh Cải Tội Bảy Mối, Bảy ơn Chúa Thánh Thần* — vừa để **đọc/học thuộc**, vừa dùng làm **bảng tra cứu** khi học bài (mở kèm bài Điều Răn 1–10, bài Bí Tích, bài Nhân Đức); ③ kinh–nghi thức có hướng dẫn từng bước: chuỗi Mân Côi (5 sự Vui/Thương/Mừng/Sáng, dẫn từng chục), 14 chặng Đàng Thánh Giá, Chuỗi Lòng Chúa Thương Xót | text tĩnh; phần Bổn gắn `tag` để tự liên kết vào đúng bài học; nạp chung vào FTS5 (#16) nên tra cứu là "miễn phí" theo nghĩa không cần code riêng |
| 9 | 🟢 **Hạnh các Thánh theo ngày** — mở đúng vị thánh của hôm nay từ lịch phụng vụ (#12); nhấn mạnh **117 Thánh Tử Đạo Việt Nam** và thánh bổn mạng của em / của giáo xứ | text tĩnh, tra theo ngày trong lịch tính tại máy |
| 10 | 🟢 **Bản xét mình theo lứa tuổi** (lấy từ phụ trương bài 31 cấp I) + hướng dẫn 4 bước xưng tội | checklist, **tuyệt đối lưu local, không đồng bộ** |
| 11 | 🟢 **Nhật ký "Quyết tâm sống"** hằng tuần theo bài học | DB local |
| 12 | 🟢 **Lịch phụng vụ + Lời Chúa hằng ngày** | **tính toán tại máy** (computus Phục Sinh + bảng lễ riêng VN: Các Thánh Tử Đạo VN 24/11, Tết…). Không phụ thuộc API nào → chạy được 50 năm nữa. Tham khảo thuật toán từ `romcal` |
| 13 | 🟢 **Học theo streak + huy hiệu** ("7 ngày đọc kinh liên tục", "học xong Phần I") | local |
| 14 | 🟢 **Chế độ trẻ em (6–9 tuổi)**: icon lớn, ít chữ, tô màu, ghép hình theo bài | asset tĩnh |
| 15 | 🟡 **Video bài học / bài hát sinh hoạt** | nhúng **YouTube unlisted** của xứ — băng thông YouTube trả, không phải mình |
| 16 | 🟢 **Tìm kiếm toàn văn** trong toàn bộ bài học, kinh, Kinh Thánh | SQLite **FTS5** — nhanh, offline, 0 đ |

### 3.2 Dành cho Giáo Lý Viên

| # | Tính năng | Cách làm không phí |
|---|---|---|
| 17 | 🟡 **Điểm danh siêu nhanh**: lưới ô vuông, tap 1 lần/em, mặc định "có mặt" chỉ đánh vắng | ghi hàng loạt 1 lần lên Sheet |
| 18 | 🟢 **Điểm danh offline có hàng đợi** — mất mạng vẫn điểm danh, tự đồng bộ sau | queue local + retry |
| 19 | 🟢 **Điểm danh bằng QR** — mỗi em 1 thẻ QR in giấy (in 1 lần, dùng cả năm) | sinh QR tại máy, quét bằng camera |
| 20 | 🟡 **Điểm danh Thánh Lễ Chúa Nhật** — QR dán ở cửa nhà thờ hoặc GLV xác nhận | 1 lượt ghi/em/tuần |
| 21 | 🟡 **Sổ điểm**: điểm miệng, 15 phút, kiểm tra học kỳ, hạnh kiểm | Sheet, mỗi lớp 1 tab |
| 22 | 🟢 **Soạn giáo án theo mẫu 5 bước** có sẵn gợi ý từ giáo án gốc | template local |
| 23 | 🟡 **Kho giáo án dùng chung của xứ đoàn** — GLV chia sẻ cho nhau | 1 Sheet + Drive folder |
| 24 | 🟢 **Tạo đề kiểm tra + in ra PDF** — chọn bài, chọn số câu, app tự trộn đề (nhiều mã đề) | render PDF trên máy (`pdf` package) |
| 25 | 🟢 **Chế độ trình chiếu bài học** (chiếu lên TV/máy chiếu, chữ lớn, 1 ý/slide) | offline |
| 26 | 🟢 **Kho sinh hoạt vòng tròn**: trò chơi, băng reo, cử điệu, bài hát — lọc theo lứa tuổi & chủ đề bài | nội dung tĩnh, lấy từ tài liệu huấn luyện GLV |
| 27 | 🟢 **Sơ đồ chỗ ngồi** + ghi chú riêng từng em | local |
| 28 | 🟢 **Liên lạc phụ huynh** — nút mở sẵn Zalo/SMS/gọi điện với nội dung soạn trước | **deep link app có sẵn trên máy** → 0 đ, tránh hoàn toàn phí SMS gateway |
| 29 | 🟡 **Thống kê chuyên cần + cảnh báo em vắng nhiều** (vd. vắng 3 tuần liên tiếp) | tính tại máy từ snapshot |
| 30 | 🟢 **Tài liệu huấn luyện GLV** (17 bài) ngay trong app | tĩnh |

### 3.3 Quản trị Xứ đoàn / Ban Giáo Lý

| # | Tính năng | Cách làm không phí |
|---|---|---|
| 31 | 🟡 **Cây tổ chức**: Giáo xứ → Khối → Lớp → GLV → Học sinh | Sheet |
| 32 | 🟡 **Lịch năm học**: ngày học, ngày nghỉ, ngày thi, lễ trọng, ngày trại | Sheet, app cache lại |
| 33 | 🟢 **Danh sách xét đủ điều kiện lãnh bí tích** — tự chấm theo 3 tiêu chí: điểm + chuyên cần lớp + tham dự Thánh Lễ | tính tại máy |
| 34 | 🟢 **Xuất sổ bộ / báo cáo cho văn phòng giáo xứ** (Excel/PDF) | sinh file trên máy, chia sẻ qua Zalo/Drive |
| 35 | 🟢 **Giấy chứng nhận hoàn thành cấp giáo lý** — render PDF, in tại xứ | `pdf` package |
| 36 | 🟡 **Bảng tin xứ đoàn** (thông báo, ảnh hoạt động) | đọc 1 Sheet công khai; ảnh để trên Drive/Facebook, chỉ lưu link |

### 3.4 Dành cho Phụ huynh

| # | Tính năng | Cách làm không phí |
|---|---|---|
| 37 | 🟡 **Xem điểm danh & điểm của con** (chỉ đọc) | đọc snapshot JSON tĩnh |
| 38 | 🟢 **Nhắc lịch**: giờ lễ, giờ học giáo lý, hạn nộp bài | local notification |
| 39 | 🟢 **Kinh gia đình** — bộ kinh đọc chung buổi tối, hẹn giờ nhắc | tĩnh + local notification |
| 40 | 🟢 **Xem con đang học bài nào tuần này** để hỏi bài ở nhà | từ lịch năm học |

### 3.5 Nhắc nhở & Đời sống thiêng liêng (yêu cầu gốc: "nhắc giờ đi lễ, nhắc ôn bài")

**Điểm cốt lõi: dùng local notification, KHÔNG dùng push server.** Toàn bộ hẹn giờ tính trên máy → 0 đ, không cần Firebase, chạy cả khi mất mạng.

| # | Tính năng | Cách làm không phí |
|---|---|---|
| 41 | 🟢 **Nhắc giờ đi lễ** theo lịch lễ thật của giáo xứ (cấu hình 1 lần trong Sheet, app tải về rồi hẹn giờ cục bộ) | `flutter_local_notifications` |
| 42 | 🟢 **Nhắc ôn bài trước ngày học** (vd. 19h tối hôm trước, kèm 5 câu hỏi ôn nhanh ngay trên thông báo) | local, sinh câu hỏi từ bài sắp học |
| 43 | 🟢 **Nhắc lễ buộc / lễ trọng** (Giáng Sinh, Phục Sinh, Đức Mẹ Lên Trời, Các Thánh…) | từ lịch phụng vụ tính tại máy |
| 44 | 🟢 **Đếm ngược đến ngày lãnh bí tích** + lộ trình chuẩn bị theo tuần | local |
| 45 | 🟢 **Nhắc Mùa Chay / Mùa Vọng**: giữ chay, ăn chay, hy sinh, việc lành mỗi ngày | lịch phụng vụ |
| 46 | 🟡 **Ý cầu nguyện của lớp** — GLV đăng, cả lớp cùng cầu nguyện | Sheet |

### 3.6 Kỹ thuật & Trải nghiệm

| # | Tính năng | Cách làm không phí |
|---|---|---|
| 47 | 🟢 **Offline-first tuyệt đối** — phần học dùng được không cần mạng lần nào (quan trọng với xứ vùng quê, trẻ dùng máy cũ không có 4G) | asset nhúng |
| 48 | 🟢 **Không cần đăng ký/đăng nhập cho học sinh** — chỉ nhập *mã lớp + mã cá nhân*. Giảm rủi ro dữ liệu trẻ vị thành niên và bỏ luôn chi phí hệ thống auth | Sheet lưu danh sách mã |
| 49 | 🟡 **Cập nhật nội dung OTA (không cần cập nhật app)** — JSON có version trên GitHub, phát qua jsDelivr CDN | app so version, chỉ tải phần thay đổi |
| 50 | 🟢 **Android APK tải trực tiếp từ GitHub Releases** — không cần Google Play cũng phát hành được | 0 đ |
| 51 | 🟢 **Bản web/PWA trên GitHub Pages** — giải pháp cho iPhone, thay thế cho phí Apple 99 USD/năm. Flutter build web sẵn có, repo đã có thư mục [web/](web/) | 0 đ |
| 52 | 🟢 **Sao lưu/khôi phục vào Drive của chính người dùng** (không phải Drive của mình) | quota của người dùng |
| 53 | 🟢 **Cỡ chữ lớn, chế độ tối, chế độ tiết kiệm dữ liệu** — GLV nhiều người lớn tuổi | Flutter theme |
| 54 | 🟢 **Song ngữ thuật ngữ Hán-Việt** (giải thích từ khó: *quan phòng, thánh hóa, hiệp thông, phụng vụ, nhân đức*) — trẻ 7–12 tuổi không hiểu | từ điển tĩnh, tap vào từ để xem |
| 55 | 🟢 **Nguồn mở trên GitHub** — nếu người khởi tạo dừng, xứ khác vẫn fork và tự chạy được. Đây là "bảo hiểm không phí duy trì" tốt nhất | 0 đ |
| 56 | 🔴 **Trợ lý AI hỏi–đáp giáo lý** | Có phí theo token → **chỉ làm dạng người dùng tự dán API key của mình (BYO key)**, hoặc bỏ. Rủi ro thần học: AI có thể trả lời sai giáo lý → nếu làm, phải giới hạn cứng trong phạm vi văn bản đã có (RAG trên nội dung bộ sách), kèm cảnh báo "hỏi lại GLV/cha xứ" |

---

## 4. KIẾN TRÚC ĐỀ XUẤT (tổng hợp)

```
┌──────────────────── APP FLUTTER (Android + Web/PWA) ────────────────────┐
│                                                                         │
│  NỘI DUNG (nhúng, offline 100%)     ⟵ OTA update từ jsDelivr/GitHub    │
│  ├─ 3 cấp Hồng Ân + 4 giai đoạn Hiệp Thông + Hôn Nhân + HL GLV         │
│  ├─ Kinh Thánh + bộ kinh nguyện (kinh mùa + phần Bổn + Mân Côi/Đàng TG) │
│  └─ SQLite FTS5 (tìm kiếm toàn văn)                                    │
│                                                                         │
│  TÍNH TOÁN TẠI MÁY (không cần mạng)                                    │
│  ├─ Lịch phụng vụ (computus + bảng lễ VN)                              │
│  ├─ Lặp lại giãn cách (SM-2/FSRS)                                      │
│  ├─ Sinh quiz / trộn đề                                                │
│  ├─ Render PDF (đề thi, phiếu điểm, chứng nhận)                        │
│  └─ Local notification (nhắc lễ / nhắc ôn bài)                         │
│                                                                         │
│  DỮ LIỆU CÁ NHÂN → chỉ ở máy (nhật ký, xét mình, tiến độ học)          │
└─────────────────────────────────────────────────────────────────────────┘
        │ ĐỌC (nhiều lượt)                    │ GHI (ít lượt, chỉ GLV)
        ▼                                     ▼
  snapshot JSON tĩnh                   Apps Script Web App
  (GitHub/Drive + CDN)                 (không nhúng key vào app)
        ▲                                     │
        └────── trigger 15 phút xuất ◀── Google Sheet (1 tab/lớp + LockService)
```

**Chi phí vận hành hằng năm: 0 đ.** Chi phí một lần: 25 USD Google Play (tùy chọn — có thể phát APK qua GitHub Releases là 0 đ).

---

## 5. LỘ TRÌNH ĐỀ XUẤT (ưu tiên theo giá trị / công sức)

### Giai đoạn 1 — "Sách giáo lý trong túi" (đúng bài toán gốc, giá trị cao nhất, không cần backend)
Tính năng 1, 2, 4, 5, 6, 8, 16, 42, 47, 53 + đưa nội dung 3 cấp Hồng Ân vào app.
→ App đã dùng được thật, hoàn toàn offline, không cần Sheet, không cần mạng. **Nên ra mắt ở mốc này.**

→ Xem thêm phần cho trẻ: [idea/12-lo-trinh-do-luong.md](idea/12-lo-trinh-do-luong.md). **Khung 3 hồ sơ lứa tuổi (🐑 Chiên Con · 🕊️ Chứng Nhân Nhỏ · 🔥 Môn Đệ) thuộc GĐ 1**, phải làm ngay từ đầu.

### Giai đoạn 2 — Lịch phụng vụ & nhắc nhở
Tính năng 12, 41, 43, 44, 45 + 9 (hạnh các Thánh — phụ thuộc 12) + 7 (tra cứu Kinh Thánh) + 10, 11.
→ Vẫn 0 backend. Đây là phần khiến người dùng mở app hằng ngày, không chỉ trước ngày học.

→ Xem thêm phần cho trẻ: [idea/12-lo-trinh-do-luong.md](idea/12-lo-trinh-do-luong.md)

### Giai đoạn 3 — Phần Giáo Lý Viên (bắt đầu dùng Sheet)
Tính năng 17, 18, 19, 21, 24, 25, 26, 31, 32 + Apps Script proxy + snapshot JSON.
→ Nên thử nghiệm ở **1 lớp** trước, rồi 1 khối, rồi cả xứ.

→ Xem thêm phần cho trẻ: [idea/12-lo-trinh-do-luong.md](idea/12-lo-trinh-do-luong.md)

### Giai đoạn 4 — Phụ huynh, quản trị, mở rộng
Tính năng 33–40, 46, 3 (liên kết xoắn ốc), 54 + bản PWA cho iPhone (51) + mã nguồn mở (55).

→ Xem thêm phần cho trẻ: [idea/12-lo-trinh-do-luong.md](idea/12-lo-trinh-do-luong.md)

### Giai đoạn 5 — Mở rộng chương trình
Giáo lý Hôn Nhân, Huấn luyện GLV, Rước lễ Trọng Thể (dữ liệu `data.json` hiện có), bộ Hiệp Thông đầy đủ.

→ Xem thêm phần cho trẻ: [idea/12-lo-trinh-do-luong.md](idea/12-lo-trinh-do-luong.md)

---

## 6. RỦI RO & GIỚI HẠN CẦN BIẾT TRƯỚC

| Rủi ro | Mức | Cách giảm |
|---|---|---|
| **Quota Apps Script** (~90 phút chạy/ngày với Gmail thường) | Trung bình | Mẫu "GLV ghi – học sinh đọc file tĩnh"; ghi theo lô; nếu xứ lớn thì tách nhiều Sheet/nhiều tài khoản theo khối |
| **Sheets ghi đồng thời gây xung đột** | Cao | `LockService`, 1 tab/lớp, ghi lô cuối buổi thay vì từng em |
| **Rò rỉ service account key nếu nhúng vào app** | **Rất cao** | Không bao giờ nhúng; dùng Apps Script proxy |
| **Dữ liệu cá nhân trẻ vị thành niên** | Cao | Chỉ lưu tối thiểu (tên, lớp, mã); không thu số điện thoại trẻ; nhật ký/xét mình **chỉ ở máy**; có xác nhận của cha xứ/ban giáo lý |
| **Người tạo app ngừng bảo trì** | Cao | Nguồn mở + nội dung tĩnh nhúng sẵn → app vẫn chạy vô hạn dù không ai bảo trì |
| **Bản quyền nội dung bộ sách** | Cao | **Phải xin phép** Ban Giáo Lý GP. Xuân Lộc / TGP. TP.HCM trước khi phát hành công khai. Có thể phát hành phiên bản nội bộ giáo xứ trước |
| **Chính xác thần học** | Cao | Nội dung trích **nguyên văn** thủ bản, không diễn giải lại; có cha xứ/GLV cấp trên duyệt; hạn chế tối đa AI sinh nội dung |
| **iOS không có App Store** | Trung bình | PWA (Thêm vào màn hình chính trên Safari) — mất push notification trên iOS nhưng miễn phí. Nếu xứ nào muốn app iOS thật thì xứ đó tự trả 99 USD/năm |
| **Nội dung nhúng làm app nặng** | Thấp | Nén JSON, tách bản Kinh Thánh thành gói tải thêm (optional download) |

---

## 7. GHI CHÚ TỪ REPO HIỆN TẠI

- `pubspec.yaml` đang ở SDK `>=2.17.6 <3.0.0` (Dart 2) — **cần nâng lên Dart 3 / Flutter mới** trước khi làm thêm tính năng.
- `lib/models.dart` hiện chỉ có `ListItem`/`Items` với 2 field `question`/`answer` — cần mở rộng theo data model ở §1.D.
- `lib/data.dart` (424 dòng) đang nhúng JSON dưới dạng **chuỗi Dart hardcode** — nên chuyển sang đọc từ `assets/raws/*.json` (đã có `Assets.rawsData` trong `lib/generated/assets.dart` nhưng đang bị comment).
- Font `UTMGodsWord` đã có trong `assets/fonts/` nhưng **đang bị comment trong pubspec** — bật lại để dùng cho phần Kinh Thánh.
- Có 2 file rác cần xóa khỏi repo: `Git-2.37.1-64-bit.exe` (49MB) và `appiconmaker.co_ios.zip` (1.6MB).
- Nội dung nguồn đầy đủ đã có trong [.ref/giao-ly/](.ref/giao-ly/) → cần viết script chuyển `.docx` → JSON có cấu trúc (một lần, không tốn phí).

---

## Nguồn tra cứu

- [Giáo lý cấp I: Đến Bàn Tiệc Thánh — Giáo phận Hưng Hóa](https://giaophanhunghoa.org/vi/giao-ly-duc-tin/giao-ly-cap-1/giao-ly-cap-i-den-ban-tiec-thanh-o81E2032C.html)
- [Giáo án Lớn Lên Trong Chúa Thánh Thần — Giáo phận Hưng Hóa](https://giaophanhunghoa.org/vi/giao-ly-duc-tin/giao-ly-cap-2/giao-an-chuong-trinh-giao-ly-lon-len-trong-chua-thanh-than-o81E2034A.html)
- [Lớn Lên Trong Chúa Thánh Thần – Sách GLV — Ban Giáo lý Giáo xứ Hàng Bột](https://bangiaolyhangbot.wordpress.com/2017/07/13/lon-len-trong-chua-thanh-than-sach-giao-ly-vien/)
- [Ứng dụng Thông Tin Công Giáo — App Store](https://apps.apple.com/vn/app/th%C3%B4ng-tin-c%C3%B4ng-gi%C3%A1o/id6474611124?l=vi)
- [Học Giáo Lý — App Store](https://apps.apple.com/us/app/h%E1%BB%8Dc-gi%C3%A1o-l%C3%BD/id1481241177)
- [Google Apps Script Quotas & Limits 2026 — ModelMonkey](https://modelmonkey.io/blog/apps-script-quotas-official)
- [Firebase Pricing](https://firebase.google.com/pricing)
- [Cloudflare Workers Pricing](https://developers.cloudflare.com/workers/platform/pricing/)
- [romcal — thư viện lịch phụng vụ nguồn mở](https://github.com/romcal/romcal)
- [awesome-church-calendar — danh sách thư viện lịch phụng vụ](https://github.com/calendarium-romanum/awesome-church-calendar)
- [Lịch Phụng Vụ Việt Nam 2026 — GCatholic](https://gcatholic.org/calendar/2026/VN-H-vi)
- [Lời Chúa hằng ngày — HĐGMVN](https://hdgmvietnam.com/tin-tuc/loi-chua-hang-ngay)
