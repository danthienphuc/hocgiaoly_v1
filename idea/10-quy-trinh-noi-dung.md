# 10 · Quy trình làm nội dung

> Thuộc thư mục [idea/](README.md). Viết đầy đủ cho phần "Đề xuất cách làm nội dung" ở §11 của kế hoạch.
> Liên quan: data model ([11-ky-thuat-data-model.md](11-ky-thuat-data-model.md), [../idea.md](../idea.md) §1.D), cập nhật OTA #49, lộ trình ([12-lo-trinh-do-luong.md](12-lo-trinh-do-luong.md)).
>
> **Hồ sơ và khóa `variants`:** 🐑 Chiên Con = `cl` · 🕊️ Chứng Nhân Nhỏ = `cn` · 🔥 Môn Đệ = `md`.
> **Chi phí:** 🟢 0 đ chạy trên máy · 🟡 0 đ nhưng dùng quota free-tier · 🔴 có nguy cơ phát sinh phí.

**Điểm nghẽn của dự án là nội dung, không phải code.** Phần lớn nội dung dùng chung cần viết 3 bản theo hồ sơ. Tài liệu này mô tả cách nhóm GLV làm việc đó **đều đặn, có kiểm soát, 0 đồng**:
- nội dung soạn ở đâu,
- ai soạn,
- ai duyệt,
- đưa vào app bằng cách nào,
- cần xin phép những gì,
- tổng khối lượng bao nhiêu và nên làm gì trước.

---

## 1. Dòng chảy tổng thể

```
 .ref/giao-ly/*.docx ──(1) tool/extract_content.py──▶ content/source/*.json   NỘI DUNG GỐC: nguyên văn, không sửa tay
                                                            │
                                                            ▼
 GLV soạn trên Google Sheet ──(2) duyệt 2 cấp──▶ dòng "da_duyet"              NỘI DUNG MỚI: 3 bản 🐑/🕊️/🔥
                                                            │
                                         (3) script xuất + kiểm tra
                                                            ▼
                 kho nội dung trên GitHub: content/v<N>/*.json + manifest.json  (gắn tag v<N>)
                                                            │
                                                (4) jsDelivr CDN 🟡
                                                            ▼
                         App: so version → tải phần thay đổi → kiểm hash → thay  (#49)
```

Có hai loại nội dung, xử lý khác hẳn nhau:

| | **A. Nội dung gốc** | **B. Nội dung mới** |
|---|---|---|
| Là gì | Hỏi–đáp, câu Lời Chúa của bài, kinh, "Thực hành / Bài làm ở nhà" trong thủ bản và giáo án | Lời Chúa hằng ngày cho trẻ, truyện thánh, câu nhắc, nhiệm vụ việc lành, kịch bản Phút Gặp Chúa, thẻ bữa cơm… |
| Ai làm | **Script** trích tự động; GLV chỉ **đối chiếu** | **GLV soạn** trên Sheet |
| Có sửa chữ không | **Không.** Nguyên tắc "trích nguyên văn" ([../idea.md](../idea.md) §6). Lỗi in ấn chỉ được *ghi chú*, sửa khi có quyết định của GLV trưởng | Có, qua quy trình duyệt |
| Có 3 bản không | Không. Mỗi bài vốn đã thuộc một cấp | **Có**: các cột `cl_*`, `cn_*`, `md_*` |

---

## 2. Vai trò và phân công GLV theo cấp

### 2.1 Các vai

| Vai | Ai | Việc chính | Thời gian gợi ý |
|---|---|---|---|
| **Điều phối nội dung** | Người khởi xướng | Chia việc hằng tuần (tab `PhanCong`), theo dõi tiến độ, giữ mẫu Sheet | 2 giờ/tuần |
| **GLV trưởng** (Ban Giáo lý xứ) | 1 người | Duyệt cấp 1: đúng tuổi, đúng bài, đúng định dạng, không bịa | 2–3 giờ/tuần |
| **Cha xứ** (hoặc linh mục được ủy quyền) | 1 người | Duyệt cấp 2: đúng giáo lý, đúng Lời Chúa; quyết định các câu hỏi mở | 1–2 giờ/tháng, duyệt theo lô |
| **GLV phụ trách 🐑** | 2–3 GLV cấp I / Thiếu nhi I | Soạn cột `cl_*`: câu ngắn, mô tả tranh, kịch bản đọc to | 2 giờ/tuần/người |
| **GLV phụ trách 🕊️** | 2–3 GLV cấp II / Thiếu nhi II | Soạn cột `cn_*`: đoạn ngắn, câu hỏi, truyện | 2 giờ/tuần/người |
| **GLV phụ trách 🔥** | 2–3 GLV cấp III / Thiếu niên | Soạn cột `md_*`: chọn bản văn, câu hỏi suy niệm, Hộp "Tại sao?" | 2 giờ/tuần/người |
| **Người kiểm chứng** | 1–2 tình nguyện viên | Tra nguồn cho dữ kiện lịch sử, các thánh (tab `KiemChung`, xem [09](09-noi-dung-viet-nam.md) §0) | Theo đợt |
| **Người vẽ / người thu âm** | Tình nguyện viên, ca đoàn | Tranh (tab `Tranh`), bản ghi (tab `ThuAm`) | Theo đợt |
| **Lập trình viên** | 1 người | Chạy script trích và xuất, xử lý lỗi kiểm tra, phát hành OTA | 1 giờ/tuần |

### 2.2 Thứ tự soạn ba bản trong cùng một dòng

Cùng một mục (vd. Tin Mừng Chúa Nhật) do **3 GLV của 3 cấp** soạn theo thứ tự cố định:

1. **🔥 trước.** GLV 🔥 chọn **bản văn đầy đủ** (ký hiệu) và viết câu hỏi suy niệm. Bản này gần nguyên văn nhất, nên là "mỏ neo" cho hai bản sau.
2. **🕊️ sau.** GLV 🕊️ rút thành đoạn ngắn 60–100 chữ và 1 câu hỏi. Đây là bản **tốn công nhất** (kế hoạch §2).
3. **🐑 cuối.** GLV 🐑 chọn 1 ý, viết 1 câu kể và mô tả tranh, hoặc chọn tranh có sẵn trong kho.

Với **truyện thánh** thì làm ngược lại: GLV 🕊️ viết trước (truyện vừa phải), rồi 🔥 mở rộng, 🐑 rút gọn.

Quy tắc chung: mỗi GLV chỉ sửa **cột của cấp mình**. Phát hiện lỗi ở cột khác thì ghi vào cột `ghi_chu`.

### 2.3 Nhịp làm việc hằng tuần

| Ngày | Việc |
|---|---|
| Thứ Hai | Điều phối ghi phân công tuần vào `PhanCong` (mỗi GLV khoảng 3–5 mục) |
| Thứ Hai → Chủ Nhật | GLV soạn, chuyển trạng thái sang `cho_glv_truong` |
| Tuần kế tiếp | GLV trưởng duyệt: `can_sua` hoặc `cho_cha_xu` |
| Tuần đầu mỗi tháng | Cha xứ duyệt **theo lô**. Script xuất các dòng `cho_cha_xu` thành 1 file PDF/Google Doc dễ đọc. Cha xứ ghi chú, GLV trưởng cập nhật lại Sheet |
| Sau khi cha xứ duyệt | Lập trình viên xuất bản (§7) |

---

## 3. `tool/extract_content.py`: trích nội dung gốc từ .docx

> Script **sẽ được thêm vào repo** tại `tool/extract_content.py`. Phần này là đặc tả để người viết script làm theo.

### 3.1 Cách chạy

- **Đầu vào:** các file trong [../.ref/giao-ly/](../.ref/giao-ly/): 3 thủ bản, 3 giáo án Hồng Ân, `bộ sách giáo lý hiệp thông.docx`, `GIÁO LÝ HÔN NHÂN.docx`, `tài liệu huấn luyện giáo lý viên.docx`. **Chỉ đọc, không sửa** file gốc.
- **Không cần cài thêm gì.** Python thuần: dùng `zipfile` đọc `word/document.xml`, rồi `xml.etree` lấy đoạn văn. Máy hiện chưa có `pandoc` hay `python-docx` (kế hoạch, bước 1). File .pdf dùng `pdftotext`.
- **Đầu ra:**
  - `content/source/hongan-cap1.json`, `hongan-cap2.json`, `hongan-cap3.json`: phần, bài, Lời Chúa của bài, hỏi–đáp (kèm số GLCG), kinh cần thuộc.
  - `content/source/hongan-giaoan-cap{1,2,3}.json`: Lời Chúa, ý chính, **Thực hành**, **Bài làm ở nhà** của từng bài. Đây là nguồn cho nhiệm vụ việc lành và thẻ bữa cơm.
  - `content/source/hiepthong-danhmuc.json`: danh mục bài và ký hiệu Kinh Thánh. Thư mục `.ref` chỉ có danh mục, chưa có toàn văn bộ Hiệp Thông.
  - `content/source/doi-chieu-so-bai.json`: bảng đối chiếu số bài giữa thủ bản và giáo án.
  - `content/source/bao-cao-bat-thuong.txt`: danh sách chỗ cần người xem (§3.3).

### 3.2 Quy tắc trích

- **Id bền vững** (bắt buộc, không bao giờ đổi):
  - bài: `ha1-b21` (Hồng Ân cấp 1, bài 21 theo **thủ bản**); bài mở đầu là `ha1-b00`.
  - câu hỏi–đáp: `ha1-b21-q02`.
  - kinh: `kinh-lay-cha`.
- **Mỗi câu hỏi–đáp** có các trường: `question`, `answer`, `glcg` (vd. `396`), `raw` (chuỗi gốc chưa chuẩn hóa).
- **Chuẩn hóa hiển thị** (chỉ ở trường hiển thị, `raw` giữ nguyên):
  - bỏ khoảng trắng trước `:` `;` `?` `!`
  - gộp khoảng trắng thừa
  - thống nhất dấu gạch đầu dòng `–`
  - **Không** đổi chữ, **không** đổi cách viết tên riêng (Giê-su / Giêsu) ở bước này. Việc đó do GLV trưởng quyết định sau.
- **Ký hiệu Kinh Thánh:** parse thành cấu trúc (`sach`, `chuong`, `cau_tu`, `cau_den`), dùng chung parser với #7. Ký hiệu không parse được thì ghi vào báo cáo.
- **Liên kết xoắn ốc (#3):** mục lục thủ bản có ghi chú dạng "(x. bài 12 cấp II)". Script đọc ghi chú này để **đề xuất** `spiral_group_id`. GLV trưởng xác nhận.

### 3.3 Những bất thường đã thấy khi đọc bản trích

Script phải phát hiện và **ghi vào báo cáo** những lỗi dưới đây. Không tự sửa.

| # | Chỗ | Bất thường | Đề xuất |
|---|---|---|---|
| 1 | Thủ bản cấp II, bài 05 | Ký hiệu "(Lc 2, 61)". Đoạn văn là Lc 2,51 | GLV trưởng xác nhận rồi sửa trong trường hiển thị |
| 2 | Thủ bản cấp II, bài 36 | "(Mc 10,13.13)". Giáo án ghi "(Mc 10,13.16)" | Như trên |
| 3 | Thủ bản cấp II, bài 20 | Câu hỏi GLCG.359 lặp 2 lần; chữ "T." dính vào dòng hỏi | Bỏ bản lặp |
| 4 | Thủ bản cấp II, bài 35 | Số "155" dính trước chữ "H." | Bỏ số thừa |
| 5 | Thủ bản cấp I | Tiêu đề "INH TIN KÍNH" thiếu chữ K | Sửa tiêu đề |
| 6 | Thủ bản cấp II, mục lục | "Bài 27: Điều răn 7: Giữ sự công bằng **Phụng vụ**" (thừa chữ) | Sửa tiêu đề |
| 7 | Thủ bản cấp II, III | Dòng "TÌM BÀI" kèm ký tự lạ (từ font biểu tượng) nằm giữa các bài | Bỏ |
| 8 | Giáo án cấp I so với thủ bản cấp I | Giáo án **không có bài 3–6**. Bài 17–30 lệch nhau, vì giáo án đặt "Tội lỗi" ở bài 17 còn thủ bản đặt ở bài 30. Ví dụ: Điều răn 4 là thủ bản bài 21 nhưng giáo án bài 22. Bài 31 được giáo án chia thành 31a–d. Từ bài 32 hai bên trùng số lại | Ghi vào `doi-chieu-so-bai.json` |
| 9 | Giáo án cấp II so với thủ bản cấp II | Bài 32–39 sắp xếp khác (vd. Thêm sức: thủ bản bài 37, giáo án bài 36) | Như trên |
| 10 | Thủ bản cấp III, mục lục | "Hiệp thông giữa các thánh (x. bài 15 cấp II)" và "Đức Maria-Mẹ Chúa Giê-su và Mẹ HT (x.bài 11 cấp I và b.14, c.II)". Thực tế ở cấp II: Hiệp thông là **bài 14**, Đức Maria là **bài 15** (bị đảo) | GLV trưởng xác nhận liên kết xoắn ốc |
| 11 | Thủ bản cấp III | Mục lục có 54 bài; [../idea.md](../idea.md) §1.A ghi "55 bài / 132 tiết" | Đối chiếu sách in |
| 12 | Giáo án cấp I so với thủ bản | Giáo án ghi ký hiệu Kinh Thánh "Theo Bản dịch của Phụng Vụ Giờ Kinh"; thủ bản ghi "Kinh Thánh (theo nhóm CGKPV)" | Ghi nhận cho phần bản quyền (§8) |
| 13 | Thủ bản cấp III | "Hiện nay Hội thánh Việt Nam có 25 Giáo phận" (GLCG.157). Số liệu theo thời điểm in | Không sửa nguyên văn. App có thể thêm chú thích "số liệu năm in sách" (cha xứ quyết định) |

---

## 4. Mẫu Google Sheet

### 4.1 Tổ chức chung

- **Một file Google Sheet** tên `NoiDung_HocGiaoLy`, thuộc **tài khoản Google của giáo xứ** (không dùng tài khoản cá nhân, để khi người khởi xướng nghỉ thì nội dung vẫn còn).
- **Quyền:**
  - GLV: quyền sửa.
  - Cột duyệt (`glv_truong_duyet`, `cha_xu_duyet`): **khóa bằng protected range**, chỉ GLV trưởng và cha xứ sửa được.
- **Không có dữ liệu cá nhân của trẻ** trong file này. Dữ liệu lớp học nằm ở Sheet khác ([../idea.md](../idea.md) §0).
- **Kiểm tra ngay khi gõ (data validation):** dropdown cho các cột danh sách; giới hạn độ dài; định dạng có điều kiện tô đỏ khi thiếu bản của một hồ sơ.
- Một Apps Script nhỏ (🟡 quota rất thấp) tự ghi ngày giờ khi đổi `trang_thai` sang tab `NhatKyDuyet`.

### 4.2 Các cột dùng chung (tab nội dung nào cũng có, đặt ở cuối)

| Cột | Kiểu | Ví dụ | Ghi chú |
|---|---|---|---|
| `id` | text, duy nhất | `LCN-TN15-CN-C` | Không đổi sau khi đã xuất bản |
| `trang_thai` | dropdown: `nhap` · `cho_glv_truong` · `can_sua` · `cho_cha_xu` · `da_duyet` · `da_xuat_ban` · `ngung` | `cho_glv_truong` | Xem §6 |
| `nguoi_soan` | text (tên viết tắt) | `cl:Hoa · cn:Minh · md:Tuấn` | Ghi người soạn từng cột |
| `glv_truong_duyet` | text "tên · YYYY-MM-DD" | `Lan · 2026-11-02` | Protected |
| `cha_xu_duyet` | text "tên · YYYY-MM-DD" | (trống) | Protected |
| `phien_ban` | số nguyên | `1` | Tăng mỗi lần sửa sau khi đã xuất bản |
| `nguon` | text | `Lectionary CN XV TN năm C` | Bắt buộc với dữ kiện lịch sử, các thánh |
| `ghi_chu` | text | | Trao đổi giữa các GLV |

### 4.3 Danh sách tab

| Tab | Dùng cho | Tính năng |
|---|---|---|
| `HuongDan` | Quy ước viết, giới hạn độ dài, danh sách câu cấm (§10) | — |
| `DanhMuc` | Các giá trị dropdown | — |
| `LoiChuaNgay` | Lời Chúa hằng ngày 3 bản (`DailyDevotion`) | #80, #81, #88, #64 |
| `CauLoiChuaTuan` | Câu Lời Chúa của tuần (`MemoryVerse`) | #78, #69, #70 |
| `NhiemVu` | Nhiệm vụ việc lành (`Mission`) | #80 bước 6 |
| `TheThanh` | Hạnh các thánh và thẻ Album (`SaintCard`) | #9, #100 |
| `Thanh117` | Dữ liệu kiểm chứng 117 Thánh Tử Đạo VN | [09](09-noi-dung-viet-nam.md) §2.3 |
| `CauNhac` | Câu nhắc (`ReminderMessage`) | #85–#90 |
| `TraiNghiemMua` | Trải nghiệm theo mùa (`SeasonalExperience`) | #91–#97 |
| `TheBuaCom` | Thẻ trò chuyện bữa cơm | #107 |
| `PhutGapChua` | Khung kịch bản Phút Gặp Chúa | #80 |
| `TaiSao` | Hộp "Tại sao?" | #67 |
| `Kinh` | Văn bản kinh đã thống nhất, có đánh dấu vai | #8, #106, #58 |
| `TuKho` | Từ khó Hán-Việt | #54 |
| `KiemChung` | Nguồn của từng dữ kiện | [09](09-noi-dung-viet-nam.md) |
| `Tranh` · `ThuAm` · `BanQuyen` | Sổ quản lý tranh, bản ghi âm, giấy phép | §8 |
| `PhanCong` · `NhatKyDuyet` | Quản lý công việc | §2.3, §6 |

### 4.4 Tab `LoiChuaNgay` (DailyDevotion): có 3 bản theo hồ sơ

| Cột | Kiểu | Ví dụ (1 dòng điền sẵn) |
|---|---|---|
| `id` | text | `LCN-TN15-CN-C` |
| `ngay_key` | text theo mẫu `<MÙA>-<tuần>-<thứ>`. Mùa: `VONG` · `GS` · `CHAY` · `TT` (Tuần Thánh) · `PS` · `TN` · `LE` (lễ theo ngày cố định) | `TN-15-CN` |
| `chu_ky` | dropdown: `A` · `B` · `C` (Chúa Nhật) · `*` (ngày thường: Tin Mừng giống nhau mọi năm) · `I` / `II` (chỉ khi dùng bài đọc 1) | `C` |
| `ten_ngay` | text | `Chúa Nhật XV Thường Niên` |
| `tin_mung_ref` | ký hiệu KT, phải parse được | `Lc 10,25-37` |
| `cl_loi_ke` 🐑 | text ≤ 25 chữ. **Câu kể**, không đặt trong ngoặc kép như lời Chúa | ✍️ `Chúa Giêsu kể chuyện một người tốt bụng dừng lại giúp người bị thương bên đường.` |
| `cl_cau_ref` 🐑 | ký hiệu 1 câu ngắn trích nguyên văn (chỉ dùng khi đã có phép bản dịch) | `Lc 10,37` |
| `cl_tranh_id` 🐑 | id trong tab `Tranh` | `TR-SAMARI-01` |
| `cn_doan` 🕊️ | text 60–100 chữ, kể lại bằng lời GLV | ✍️ `Một người bị cướp đánh, nằm bên đường. Có người đi qua mà không dừng lại. Rồi một người Samari, vốn bị người Do Thái coi là người ngoài, đã dừng lại, băng bó và đưa người ấy vào quán trọ. Chúa Giêsu bảo: hãy làm như thế.` |
| `cn_cau_hoi` 🕊️ | text ≤ 20 chữ | ✍️ `Tuần này con có thể "dừng lại" để giúp ai?` |
| `md_ref_day_du` 🔥 | ký hiệu bản văn đầy đủ (app hiện văn bản từ bản dịch đã có phép) | `Lc 10,25-37` |
| `md_cau_hoi_1` 🔥 | text ≤ 30 chữ | ✍️ `Bạn hay "đi ngang qua" ai: ở lớp, trên mạng, trong nhà?` |
| `md_cau_hoi_2` 🔥 | text ≤ 30 chữ | ✍️ `Điều gì làm bạn ngại dừng lại?` |
| `nhiem_vu_id` | id trong tab `NhiemVu` | `NV-TN15-CN-C` |
| (cột chung) | | `trang_thai = cho_glv_truong` · `nguon = Sách Bài đọc CN XV TN năm C` |

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi đưa vào app. (Áp dụng cho các ô có ký hiệu ✍️ trong mọi bảng ví dụ ở §4.)

**Quy tắc quan trọng:**
- **Không chép văn bản Kinh Thánh vào Sheet.** Sheet chỉ chứa *ký hiệu*. Văn bản lấy từ bản dịch nhúng trong app (#7) **sau khi có phép** (§8).
- Bản 🐑 và 🕊️ là **lời kể của GLV**, không đặt trong ngoặc kép như thể là lời Chúa.

### 4.5 Tab `CauLoiChuaTuan` (MemoryVerse)

| Cột | Kiểu | Ví dụ |
|---|---|---|
| `id` | text | `CLT-HA1-B17` |
| `lesson_id` | id bài (từ `content/source`) | `ha1-b17` |
| `nguon_loai` | dropdown: `thu_ban` · `hiep_thong` · `tin_mung_cn` | `thu_ban` |
| `ref` | ký hiệu KT | `Ga 15,5` |
| `cl_ref` 🐑 | ký hiệu đoạn ngắn (≤ 12 chữ) **cắt từ chính câu đó**, không diễn ý | `Ga 15,5` (câu thủ bản đã ngắn: "Không có Thầy, anh em chẳng làm gì được") |
| `cn_ref` 🕊️ | ký hiệu | `Ga 15,5` |
| `md_ref` 🔥 | ký hiệu (có thể dài hơn) | `Ga 15,4-5` |
| `bieu_tuong` | id icon (#74) | `ic-cay-nho` |
| `meo_nho` | text (#70 chữ cái đầu, #73 câu vè) | `K C T, A E C L G Đ` |

> Câu Lời Chúa của **mọi bài** Hồng Ân đã có nguyên văn trong thủ bản: 37 + 42 + 54 = **133 câu, không phải soạn**. Chỉ cần chọn đoạn ngắn cho 🐑.

### 4.6 Tab `NhiemVu` (Mission)

| Cột | Kiểu | Ví dụ |
|---|---|---|
| `id` | text | `NV-HA1-B21-1` |
| `gan_voi` | id bài **hoặc** `ngay_key` của mùa | `ha1-b21` |
| `loai` | dropdown: `gia_dinh` · `ban_be` · `nha_tho` · `ban_than` · `phuc_vu` | `gia_dinh` |
| `nguon_giao_an` | trích nguyên văn "Thực hành / Bài làm ở nhà" (từ `content/source`) | `Mỗi ngày em cố gắng giúp cha mẹ một việc nhỏ và ghi việc đó vào tập bài làm.` |
| `cl` 🐑 | text ≤ 15 chữ + icon | ✍️ `Hôm nay con dọn chén bát cùng mẹ nhé.` |
| `cn` 🕊️ | text ≤ 20 chữ | ✍️ `Hôm nay con tự nhận một việc nhà mà không cần ai nhắc.` |
| `md` 🔥 | text ≤ 25 chữ | ✍️ `Làm một việc cho bố mẹ mà không cần ai biết là bạn làm.` |
| `can_phu_huynh` | checkbox | ✅ (với 🐑) |

### 4.7 Tab `TheThanh` (SaintCard) và tab `Thanh117`

| Cột | Kiểu | Ví dụ |
|---|---|---|
| `id` | text | `TH-VN-TOMA-THIEN` |
| `ten` | text | `Thánh Tôma Trần Văn Thiện` |
| `nhom` | dropdown: `vn117` · `lich_chung` · `bon_mang_xu` · `chan_phuoc_vn` | `vn117` |
| `ngay_le` | `MM-DD` hoặc trống | (trống, chờ 🔎 trong `Thanh117`) |
| `kiem_chung_ids` | danh sách id trong `KiemChung` | `KC-0012, KC-0013` |
| `cl_truyen` 🐑 | text, 4–6 dòng (mỗi dòng 1 trang) | ✍️ xem [09](09-noi-dung-viet-nam.md) §2.5 |
| `cn_truyen` 🕊️ | text 250–400 chữ | ✍️ xem [09](09-noi-dung-viet-nam.md) §2.5 |
| `md_truyen` 🔥 | text 600–900 chữ + nguồn | ✍️ |
| `nhan_duc` | text 1–3 chữ | `Trung tín` |
| `trich_dan` | chỉ khi có nguồn | `“Tôi chỉ mong chức quyền trên trời, chứ không màng chi danh vọng trần thế”` (giáo án cấp II, bài 21) |
| `tranh_id` | id `Tranh` | `TR-TH-THIEN-01` |

Tab `Thanh117` có các cột dữ liệu kiểm chứng mô tả ở [09](09-noi-dung-viet-nam.md) §2.3: tên thánh, tên Việt, bậc sống, quốc tịch, năm và nơi chịu chết, quê, nguồn, người kiểm chứng.

### 4.8 Tab `CauNhac` (ReminderMessage)

| Cột | Kiểu | Ví dụ |
|---|---|---|
| `id` | text | `CN-0001` |
| `boi_canh` | dropdown: `sang` · `toi` · `sau_danh_rang_toi` · `truoc_bua_an` · `truoc_gio_hoc` · `toi_thu_bay` · `sau_le_cn` · `ngay_dac_biet` | `sau_danh_rang_toi` |
| `mua` | dropdown hoặc `*` | `*` |
| `cl` 🐑 (gửi máy phụ huynh) | text ≤ 80 ký tự | ✍️ `Bé đánh răng xong rồi! Cả nhà cùng nói "Con cảm ơn Chúa" nhé 🌙` |
| `cn` 🕊️ | text ≤ 80 ký tự | ✍️ `Trước khi ngủ: hôm nay con biết ơn Chúa điều gì?` |
| `md` 🔥 | text ≤ 80 ký tự | ✍️ `Một phút yên lặng với Chúa trước khi ngủ?` |

### 4.9 Tab `TraiNghiemMua` (SeasonalExperience)

| Cột | Kiểu | Ví dụ |
|---|---|---|
| `id` | text | `TNM-CHAY-D01` |
| `mua` · `ngay_tuong_doi` | dropdown · text | `CHAY` · `D01` (Thứ Tư Lễ Tro) |
| `loai` | dropdown: `cay_giese` · `rom_mang_co` · `hat_hy_sinh` · `dang_thanh_gia` · `alleluia` · `thang_kinh` · `loc_tet` | `hat_hy_sinh` |
| `cl` 🐑 | text | ✍️ `Hôm nay con nhường đồ chơi cho em, rồi bỏ 1 hạt vào lọ nhé.` |
| `cn` 🕊️ | text | ✍️ `Nhịn một món ăn vặt hôm nay, bỏ 1 hạt vào lọ hy sinh.` |
| `md` 🔥 | text | ✍️ `Thử một tối không mạng xã hội sau 20h. Dùng thời gian đó cho ai?` |
| `ref` | ký hiệu KT (nếu có) | |

### 4.10 Tab `TheBuaCom`

Các cột như [08](08-gia-dinh.md) §4.4: `lesson_id`, `kind`, `cl`/`cn`/`md`, `parent_ref_qa_id`, `alt_question`. Ví dụ là thẻ 7 ở [08](08-gia-dinh.md) §4.6: `lesson_id = ha1-b21`, `kind = nghi`, `parent_ref_qa_id = ha1-b21-q02` (GLCG.396).

### 4.11 Tab `PhutGapChua`

| Cột | Kiểu | Ví dụ |
|---|---|---|
| `id` | text | `PGC-TOI-TN-3` |
| `phien` · `mua` · `buoc` | `sang`/`toi` · mùa · số 1–7 (các bước của #80, xem [04](04-phut-gap-chua.md)) | `toi` · `TN` · `3` |
| `cl` · `cn` · `md` | text (khung lời dẫn; chỗ biến đổi để trong `{…}`) | ✍️ 🕊️ `Hôm nay Chúa nói với con: {cn_doan}. Con nghĩ gì?` |

### 4.12 Các tab còn lại (ví dụ rút gọn)

| Tab | Cột chính (kiểu) | Ví dụ 1 dòng |
|---|---|---|
| `TaiSao` | `cau_hoi` (text) · `tra_loi_md` (text ≤ 200 chữ) · `nguon_glhtcg` (số đoạn) · `nguon_khac` (text) · `cha_xu_duyet` (**bắt buộc**) | `Theo đạo Chúa có phải là bỏ ông bà không?` · (✍️ trả lời) · nguồn: GLCG.396–397, GLHN bài 19 |
| `Kinh` | `kinh_id` · `dong` (số) · `vai` (`xuong`/`thua`/`chung`) · `van_ban` · `an_ban` (sách kinh nguồn) | `kinh-truyen-tin` · `1` · `xuong` · "Đức Chúa Trời sai Thánh thiên thần truyền tin cho rất Thánh Đức Bà Ma-ri-a." · Thủ bản cấp II |
| `TuKho` | `tu` · `giai_thich_cl` · `giai_thich_cn` · `vi_du` | `quan phòng` · ✍️ `Chúa luôn chăm sóc mọi thứ` · … |
| `KiemChung` | `du_kien` · `nguon` · `trang` · `ngay_tra` · `nguoi_tra` · `ket_luan` (`dung`/`sai`/`chua_ro`) | `Anrê Phú Yên chịu chết 26/7/1644` · (tên sách) · … · `chua_ro` |
| `Tranh` | `mo_ta` · `tac_gia` · `giay_phep` (dropdown) · `file` · `dung_o` | `Người Samari nhân hậu` · `Nguyễn A.` · `CC BY-SA 4.0` · `TR-SAMARI-01.webp` |
| `ThuAm` | `loai` · `ref_id` · `nguoi_doc` · `ngay_thu` · `file` · `moc_thoi_gian` · `dong_y_id` | `kinh` · `kinh-kinh-mung` · `Nhóm hội các bà mẹ` · … |
| `BanQuyen` | `hang_muc` · `chu_so_huu` · `ngay_gui` · `ngay_tra_loi` · `pham_vi_cho_phep` · `file_van_ban` | `Thủ bản Hồng Ân` · `Ban Giáo lý GP Xuân Lộc` · … |
| `PhanCong` | `tuan` · `nguoi` · `tab` · `ids` · `han` | `2026-W46` · `Minh` · `LoiChuaNgay` · `LCN-VONG-1-CN-B…4-CN-B (cột cn)` · `2026-11-15` |
| `NhatKyDuyet` | `thoi_gian` · `id` · `nguoi` · `tu_trang_thai` · `sang_trang_thai` · `nhan_xet` | (Apps Script tự ghi) |

---

## 5. Từ Sheet ra JSON

Kết quả xuất cho **một dòng** `LoiChuaNgay`. Tên trường cuối cùng theo [11-ky-thuat-data-model.md](11-ky-thuat-data-model.md).

```json
{
  "id": "LCN-TN15-CN-C",
  "day_key": "TN-15-CN",
  "cycle": "C",
  "gospel_ref": "Lc 10,25-37",
  "variants": {
    "cl": { "narrative": "…", "verse_ref": "Lc 10,37", "image_id": "TR-SAMARI-01" },
    "cn": { "text": "…", "question": "…" },
    "md": { "ref": "Lc 10,25-37", "questions": ["…", "…"] }
  },
  "mission_id": "NV-TN15-CN-C",
  "version": 1
}
```

**Chỉ dòng `da_duyet` mới được xuất.** Dòng `ngung` được đưa vào danh sách `withdrawn_ids` của manifest, để app ẩn ngay cả khi máy đang giữ bản cũ.

---

## 6. Quy trình duyệt

### 6.1 Trạng thái

```
nhap ──▶ cho_glv_truong ──▶ cho_cha_xu ──▶ da_duyet ──▶ da_xuat_ban
              │    ▲              │    ▲
              ▼    │              ▼    │
             can_sua ◀────────────┘                  (bất cứ lúc nào) ──▶ ngung
```

| Chuyển | Ai làm | Điều kiện |
|---|---|---|
| `nhap` → `cho_glv_truong` | Người soạn | Đủ 3 bản, hoặc ghi rõ "không áp dụng" cho hồ sơ nào; script kiểm tra không báo lỗi (§10) |
| `cho_glv_truong` → `cho_cha_xu` / `can_sua` | GLV trưởng | Đạt checklist 6.2 |
| `cho_cha_xu` → `da_duyet` / `can_sua` | Cha xứ | Đạt checklist 6.3 |
| `da_duyet` → `da_xuat_ban` | Lập trình viên (script) | Đã nằm trong một bản phát hành OTA |
| bất kỳ → `ngung` | GLV trưởng hoặc cha xứ | Phát hiện sai. App ẩn ở lần cập nhật kế tiếp |

**Sửa sau khi đã xuất bản:**
- Lỗi chính tả, không đổi nghĩa: GLV trưởng duyệt là đủ, `phien_ban` +1.
- Mọi thay đổi về **nội dung**: đi lại từ `cho_glv_truong`.

### 6.2 Checklist của GLV trưởng

- [ ] Đúng **bài / ngày phụng vụ**; ký hiệu Kinh Thánh đúng
- [ ] Mỗi bản **vừa với tuổi**: độ dài, từ ngữ, xưng hô ("con" cho 🐑🕊️, "bạn" cho 🔥)
- [ ] Không có lời kể nào giả làm lời Chúa (không đặt trong ngoặc kép như lời Chúa)
- [ ] Nhân vật Thiên Thần **không nói thay Chúa** ([04](04-phut-gap-chua.md))
- [ ] Không gây mặc cảm: không có câu trong danh sách cấm (§10)
- [ ] Không có dữ kiện lịch sử nào thiếu nguồn trong `KiemChung`
- [ ] Tranh và bản ghi âm đã có giấy phép trong `BanQuyen`

### 6.3 Checklist của cha xứ

- [ ] Đúng giáo lý (đối chiếu thủ bản, Sách Giáo lý Hội Thánh Công giáo)
- [ ] Câu trả lời trong Hộp "Tại sao?" chính xác và đủ sắc thái
- [ ] Lời nguyện, lời chúc lành dùng cách diễn đạt phù hợp cho giáo dân ([08](08-gia-dinh.md) §6.3)
- [ ] Không có điều gì trái với hướng dẫn của giáo phận

---

## 7. Xuất JSON và cập nhật OTA (#49)

### 7.1 Các bước phát hành

1. Lập trình viên chạy script xuất. Đề xuất đặt ở `tool/` cạnh `extract_content.py`. Script đọc Sheet qua bản CSV "publish to web" chỉ đọc (cách 3 ở [../idea.md](../idea.md) §0), nên **không cần key nào**.
2. Script kiểm tra (§10). Có lỗi thì dừng.
3. Script ghi `content/v<N>/…json` và `manifest.json`:

   ```json
   {
     "content_version": 42,
     "min_app_version": "1.2.0",
     "published_at": "2026-11-20",
     "files": [
       { "path": "daily/sunday-B.json", "sha256": "…", "bytes": 81234 },
       { "path": "saints/vn117.json",   "sha256": "…", "bytes": 40211 }
     ],
     "withdrawn_ids": ["LCN-TN15-CN-C"]
   }
   ```
4. Commit vào **kho nội dung trên GitHub**, gắn tag `v42`.
5. App đọc `https://cdn.jsdelivr.net/gh/<tai-khoan-giao-xu>/<kho-noi-dung>@v42/manifest.json`.
   - Dùng **tag cố định**, không dùng tên nhánh, vì jsDelivr cache theo nhánh nên nội dung mới có thể chậm hiện ra.
   - App tìm phiên bản mới nhất qua một file nhỏ `latest.json`, ví dụ trên GitHub Pages (🟢).

### 7.2 Phía app

- Kiểm tra cập nhật **tối đa 1 lần/ngày**, chỉ khi có Wi-Fi (chế độ tiết kiệm dữ liệu #53).
- Chỉ tải file có `sha256` khác bản đang có. Kiểm tra hash xong mới **thay cả gói một lần**. Giữ lại bản trước để quay về nếu lỗi.
- Bản APK luôn **nhúng sẵn một gói nội dung nền**. Không có mạng app vẫn chạy (#47).
- `withdrawn_ids`: ẩn ngay các mục bị rút.

### 7.3 Lưu ý về tính công khai

jsDelivr chỉ phục vụ **kho GitHub công khai**. Đẩy nội dung lên đó tức là **công bố công khai** toàn bộ phần nhúng: hỏi–đáp thủ bản, câu Kinh Thánh, tranh. Do đó:
- **Trước khi có giấy phép** (§8): **không** đưa nội dung có bản quyền lên kho công khai. Bản thử nghiệm nội bộ giáo xứ **nhúng nội dung vào APK** và phát qua Zalo / Drive của giáo xứ. Giai đoạn này không có OTA. [../idea.md](../idea.md) §6 đã gợi ý "phát hành phiên bản nội bộ giáo xứ trước".
- **Nội dung tự soạn** của nhóm (truyện, câu nhắc, nhiệm vụ…) có thể công khai sớm, khi đã chọn giấy phép.
- Kho nội dung nên **tách khỏi kho mã nguồn**, để giấy phép và quyền truy cập được quản lý riêng.

---

## 8. Bản quyền

### 8.1 Bảng hạng mục

| Hạng mục | Chủ sở hữu (theo tài liệu hiện có) | Dùng trong app ở đâu | Việc cần làm | Trước khi có phép |
|---|---|---|---|---|
| **Bản dịch Kinh Thánh** | Nhóm Phiên dịch **CGKPV**. Thủ bản ghi "Kinh Thánh (theo nhóm CGKPV)"; giáo án cấp I lại ghi "Theo Bản dịch của Phụng Vụ Giờ Kinh" | Câu Lời Chúa của bài, bản 🔥 (gần nguyên văn), #7, #78, lộc Tết | **Xin phép bằng văn bản**: phạm vi (trích câu hay nhúng toàn văn), offline, công khai | Chỉ hiện **ký hiệu**, cùng các câu đã in trong thủ bản (nằm trong phạm vi xin phép bộ sách). Bản 🐑🕊️ dùng **lời kể của GLV** |
| **Thủ bản và giáo án Hồng Ân** (3 cấp) | **Ban Giáo lý GP Xuân Lộc**. Thủ bản Sống Đạo ghi nội dung hỏi–đáp "trích nguyên văn từ cuốn GIÁO LÝ CÔNG GIÁO của HĐGMVN phổ biến năm 1996" | Hỏi–đáp, kinh, Thực hành, Bài làm ở nhà | Xin phép Ban Giáo lý GP Xuân Lộc; hỏi rõ có cần xin thêm HĐGMVN cho phần GLCG 1996 không | Chỉ dùng trong bản nội bộ giáo xứ |
| **Bộ Hiệp Thông** | **Ban Giáo lý TGP TP.HCM** (tài liệu ghi "Ban giáo lý Tổng giáo phận Sài Gòn biên soạn") | Danh mục bài, ký hiệu KT, ý "Gia đình cùng theo Chúa" | Xin phép trước khi nhúng nội dung bài | Chỉ dùng danh mục |
| **Giáo lý Hôn nhân** | UB Giáo lý Đức tin HĐGMVN ([../idea.md](../idea.md) §1.C) | Trích trong [08](08-gia-dinh.md) và [09](09-noi-dung-viet-nam.md) (giờ kinh gia đình, Tết) | Xin phép nếu đưa nguyên văn vào app | Chỉ dùng làm tài liệu tham khảo cho GLV soạn |
| **Văn bản kinh** | Kinh truyền thống chung; ấn bản sách kinh cụ thể có thể có bản quyền trình bày | #8, #106, thu âm | Ghi rõ ấn bản trong tab `Kinh`; hỏi giáo phận | Dùng văn bản trong thủ bản |
| **Tranh minh họa** | Người vẽ | 🐑🕊️ khắp app | Thỏa thuận cấp phép, đề xuất **CC BY-SA 4.0** hoặc giao quyền sử dụng cho giáo xứ; ghi tên tác giả | **Không** lấy ảnh trên mạng |
| **Ảnh chân dung các thánh, ảnh Đức Mẹ La Vang** | Tác giả ảnh hoặc tranh | Album #100, [09](09-noi-dung-viet-nam.md) | Xin phép, hoặc vẽ mới | Dùng tranh vẽ mới |
| **Thu âm** (cung kinh, đọc truyện) | Người đọc | #58, #57, #69 | **Giấy đồng ý**; trẻ em thì cha mẹ ký | — |
| **Bài hát sinh hoạt, thánh ca** | Nhạc sĩ | #58, #106 | Xin phép từng bài | Chỉ dùng bài đã được phép |
| **Nội dung tự soạn của dự án** | Giáo xứ / nhóm dự án | Mọi cột `cl/cn/md` | Đề xuất **CC BY-NC-SA 4.0** (sau khi Ban Giáo lý đồng ý), để giáo xứ khác dùng lại được (#55) | — |

### 8.2 Mẫu thư xin phép

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi gửi.
>
> Kính gửi Ban Giáo lý Giáo phận …,
> Giáo xứ … đang thực hiện một ứng dụng **miễn phí, không quảng cáo, mã nguồn mở**, giúp các em thiếu nhi học giáo lý và cầu nguyện hằng ngày. Ứng dụng chạy hoàn toàn trên điện thoại, không thu thập dữ liệu của các em.
> Chúng con kính xin phép được sử dụng **[tên tài liệu]** trong phạm vi: **[trích nguyên văn hỏi–đáp / kinh / câu Lời Chúa]**, hiển thị trong ứng dụng, **không sửa đổi nội dung**, có ghi rõ nguồn.
> Giai đoạn đầu ứng dụng chỉ dùng nội bộ giáo xứ. Nếu được phép, chúng con mong được phát hành rộng hơn cho các giáo xứ khác.
> Chúng con xin gửi kèm bản mô tả ứng dụng và ảnh màn hình. Kính mong quý Ban xem xét.
> Cha xứ: … (ký) · Người liên hệ: …

### 8.3 Mẫu giấy đồng ý thu âm

> ✍️ Bản nháp — cần GLV / cha xứ duyệt trước khi dùng.
>
> Tôi là …, đồng ý cho Giáo xứ … sử dụng giọng đọc của tôi (hoặc của con tôi là …) trong các bản thu **[tên kinh / truyện]**, để phát trong ứng dụng học giáo lý miễn phí của giáo xứ và các phiên bản do giáo xứ khác phát triển tiếp. Tôi có thể yêu cầu gỡ bản thu bất cứ lúc nào. Ngày … Ký tên …

---

## 9. Ước lượng khối lượng nội dung

### 9.1 Giả định

- **Chúa Nhật và lễ trọng:** khoảng **60 mục/năm phụng vụ**. Một số lễ dùng chung bản văn giữa các năm, nên thực tế ít hơn một chút. Cần đủ 3 năm A/B/C, tức khoảng **180 mục**.
- **Ngày thường:** Tin Mừng ngày thường **giống nhau mọi năm**. Năm I/II chỉ khác ở bài đọc 1. Nếu app chỉ dùng Tin Mừng (đúng như #80), ngày thường cần **1 bộ dùng mãi**:
  - Thường Niên: 34 tuần × 6 ngày = 204
  - Mùa Vọng: khoảng 26
  - Mùa Giáng Sinh: khoảng 12
  - Mùa Chay và Tuần Thánh: khoảng 37
  - Mùa Phục Sinh: khoảng 42
  - Các lễ kính có Tin Mừng riêng: khoảng 45
  - **Tổng khoảng 365 mục.** Chỉ khi muốn thêm bài đọc 1 cho 🔥 mới cần thêm khoảng 204 mục cho năm I/II.
- **Thời gian soạn trung bình cho 1 bản** (gồm cả lần sửa sau góp ý):
  - Lời Chúa ngày: 🐑 10 phút · 🕊️ 30 phút · 🔥 15 phút.
  - Truyện 117 Thánh: 🐑 20 phút · 🕊️ 45 phút · 🔥 60 phút.
  - Hạnh các thánh theo lịch chung (ngắn hơn): 🐑 15 phút · 🕊️ 40 phút · 🔥 30 phút.
  - Duyệt: GLV trưởng khoảng 5 phút/mục, cha xứ khoảng 3 phút/mục.
- Số câu hỏi–đáp đếm trong bản trích: cấp I khoảng 150, cấp II khoảng 180, cấp III khoảng 320.

### 9.2 Bảng ước lượng

| Hạng mục | Tính năng | Số mục | × hồ sơ | Tổng bản | Giờ soạn (ước) | Có sẵn trong `.ref`? |
|---|---|---|---|---|---|---|
| Tin Mừng Chúa Nhật (A/B/C) | #80, #88 | ~180 | 3 | ~540 | ~165 | Chỉ ký hiệu (từ Sách Bài đọc) |
| Tin Mừng ngày thường (1 bộ) | #80, #81 | ~365 | 3 | ~1.095 | ~335 | Không |
| Câu Lời Chúa của tuần | #78 | 133 | (đã theo cấp) | 133 | ~10 (chọn đoạn ngắn 🐑, mẹo nhớ) | **Có nguyên văn trong thủ bản** |
| Nhiệm vụ việc lành theo bài | #80 bước 6 | 133 bài × 5 | (đã theo cấp) | ~665 | ~55 | **Có ý gốc** ("Thực hành / Bài làm ở nhà") |
| Nhiệm vụ theo mùa (Vọng, Chay, Phục Sinh) | #91–#94 | ~115 | 3 | ~345 | ~40 | Không |
| Hạnh các thánh theo lịch chung | #9, #100 | ~170 | 3 | ~510 | ~240 | Không |
| 117 Thánh Tử Đạo VN + kiểm chứng | #100, [09](09-noi-dung-viet-nam.md) | 117 | 3 | 351 | ~245 + ~60 kiểm chứng | 1 truyện (Tôma Thiện) |
| Câu nhắc | #90 | ~120 | 3 | ~360 | ~20 | Không |
| Khung kịch bản Phút Gặp Chúa | #80 | 2 phiên × 6 mùa | 3 | 36 khung + ~90 lời chúc kết + ~65 câu xét mình | ~40 | Không |
| Thẻ bữa cơm | #107 | 79 bài × 7 (cấp I, II) + 54 × 2 (cấp III) | (đã theo cấp) | ~660 | ~55 | **Có ý gốc** (giáo án, Hiệp Thông) |
| Truyện tranh theo bài | #57 | 79 (cấp I + II) | (đã theo cấp) | 79 truyện × 6–8 trang | ~80 lời + **~500 tranh** | Không |
| Trải nghiệm mùa (Cây Giêsê, lịch hy sinh, Đàng Thánh Giá, lộc Tết…) | #91–#96 | ~145 | 3 | ~435 | ~75 | Ngắm Mân Côi tắt **có trong thủ bản cấp II** |
| Hộp "Tại sao?" | #67 | ~80 | 1 (🔥) | 80 | ~80 + cha xứ duyệt | Không |
| Kinh thống nhất + đánh dấu vai | #8, #106 | ~30 | — | 30 | ~8 | **Có trong thủ bản** |
| Biểu tượng cho hỏi–đáp | #74 | ~330 (cấp I + II) | — | ~330 icon | ~12 (chọn từ bộ icon có giấy phép mở) | — |
| Từ khó | #54 | ~300 | 2 (🐑, 🕊️) | ~600 | ~25 | — |
| Thu âm | #58, #57 | 30 kinh × 2 giọng + 79 truyện | — | ~140 bản ghi | ~40 buổi thu | — |

**Tổng phần chữ: khoảng 1.550 giờ soạn của GLV.** Con số này chưa kể khoảng 300 giờ duyệt của GLV trưởng và cha xứ (khoảng 2.500 mục × 8 phút), chưa kể tranh và thu âm.
- Với **9 GLV × 2 giờ/tuần** (3 GLV mỗi cấp), tức 18 giờ/tuần, cần khoảng **85–90 tuần**.
- Vì vậy **không làm tất cả cùng lúc**. Phải soạn theo thứ tự §9.3 để mỗi giai đoạn chỉ cần một phần nhỏ.
- Hai hạng mục **đắt nhất** là **Tin Mừng ngày thường** (~335 giờ) và **tranh truyện** (~500 tranh). Cả hai có thể giảm:
  - **Ngày thường:** GĐ 2 có thể dùng **Câu Lời Chúa của tuần + Tin Mừng Chúa Nhật** cho cả tuần. Ngày thường viết dần theo mùa.
  - **Tranh:** dựng một **kho khoảng 150 tranh theo chủ đề** (Chúa Giêsu chữa bệnh, cầu nguyện, chia sẻ, Đức Mẹ, nhà thờ, gia đình…) rồi dùng lại nhiều lần, thay vì vẽ riêng cho từng ngày, từng trang.

### 9.3 Thứ tự soạn đề xuất (khớp với [12](12-lo-trinh-do-luong.md))

| Đợt | Gắn với | Nội dung | Ước lượng |
|---|---|---|---|
| **0** | Trước GĐ 1 | Chạy `tool/extract_content.py` cho 3 thủ bản và 3 giáo án. GLV trưởng đối chiếu `bao-cao-bat-thuong.txt` (§3.3). Thống nhất văn bản 5 kinh nền tảng. **Gửi thư xin phép** (§8). Thư phải đi sớm vì chờ trả lời lâu | ~25 giờ |
| **1** | GĐ 1 | Câu Lời Chúa của tuần (133, chọn đoạn ngắn 🐑); 1–2 nhiệm vụ mỗi bài từ giáo án; 6 khung Phút Gặp Chúa bản đơn giản (2 phiên × 3 hồ sơ); 30 câu nhắc mỗi hồ sơ; icon cho hỏi–đáp cấp I (#74); thu âm 5 kinh nền tảng | ~70 giờ |
| **2** | GĐ 2 | **Tin Mừng Chúa Nhật của năm phụng vụ sắp tới trước**: Năm B bắt đầu Mùa Vọng 2026, rồi Năm C (Mùa Vọng 2027), Năm A (Mùa Vọng 2028). Luôn viết trước khoảng 1 mùa. Song song: trải nghiệm mùa sắp tới, bảng kiểm chứng 117 Thánh và Anrê Phú Yên, đợt 1 truyện thánh (trước 24/11), câu nhắc đủ 120 mỗi hồ sơ | ~230 giờ năm đầu, rồi ~55 giờ/năm cho mỗi chu kỳ Chúa Nhật kế tiếp |
| **3** | GĐ 2–3 | Tin Mừng ngày thường **theo mùa gần nhất** (Vọng → Giáng Sinh → Chay → Phục Sinh → Thường Niên); thẻ bữa cơm cấp I, II | ~400 giờ, rải 1–2 năm |
| **4** | GĐ 4 | Truyện tranh theo bài (#57) và kho tranh; các trải nghiệm gia đình (#106, #109, #110); thu âm kinh P2–P4 | ~150 giờ + tranh |
| **5** | GĐ 5 | Hộp "Tại sao?", nội dung 🔥 đào sâu, hạnh các thánh lịch chung đầy đủ, các đợt truyện 117 Thánh còn lại | ~550 giờ |

---

## 10. Kiểm tra tự động trước khi xuất

Script xuất **từ chối** dòng nào không đạt:

| Kiểm tra | Chi tiết |
|---|---|
| Cột bắt buộc | `id`, `trang_thai`, cột nội dung của từng tab |
| Đủ 3 bản | Mỗi `cl` / `cn` / `md` phải có nội dung **hoặc** ghi `KHONG_AP_DUNG` |
| Độ dài | Theo giới hạn ở §4 (vd. `cl_loi_ke` ≤ 25 chữ, câu nhắc ≤ 80 ký tự) |
| Ký hiệu Kinh Thánh | Parse được bằng parser của #7 |
| Tham chiếu | `nhiem_vu_id`, `tranh_id`, `lesson_id`, `kiem_chung_ids` phải tồn tại |
| Id | Duy nhất. Không đổi id của dòng đã `da_xuat_ban` |
| Duyệt | Dòng xuất bản phải có đủ `glv_truong_duyet` và `cha_xu_duyet` (ngoại lệ: sửa chính tả, xem §6.1) |
| **Câu cấm** (nguyên tắc 3) | Danh sách trong tab `HuongDan`, vd. "Chúa buồn vì con", "Chúa phạt con", "con hư", "thua bạn"… Gặp là **báo lỗi**, không tự sửa |
| Ngoặc kép trong bản 🐑🕊️ | Cảnh báo khi có ngoặc kép đi kèm "Chúa nói / Chúa phán", để tránh lời kể giả làm Kinh Thánh |
| Giờ nhắc | Không có câu nhắc nào gắn với khung giờ sau 21h |

---

## 11. Câu hỏi mở cho người duyệt

1. **Ai là chủ tài khoản Google / GitHub** của giáo xứ cho Sheet và kho nội dung? Cần ít nhất 2 người có quyền quản trị.
2. Có **tách kho nội dung khỏi kho mã nguồn** như đề xuất ở §7.3 không?
3. Giấy phép cho nội dung tự soạn: **CC BY-NC-SA 4.0** có được Ban Giáo lý chấp nhận không?
4. Ngày thường ở GĐ 2: chấp nhận dùng Tin Mừng Chúa Nhật + Câu Lời Chúa của tuần cho cả tuần (§9.2) để giảm tải không?
5. Ước lượng giờ ở §9 là **giả định**. Cần đo lại sau 4 tuần làm thật (tab `PhanCong` ghi giờ thực tế).
