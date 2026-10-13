# Triển khai máy chủ giáo xứ cho app Hoa Thiêng (Google Sheet + Apps Script)

> Chi phí: **0 đồng**, không có gói trả phí, không cần thẻ. Thời gian làm lần đầu: khoảng 30–45 phút.
> Người làm: admin xứ đoàn (không cần biết lập trình — chỉ cần sao chép, dán, bấm nút).
> Thiết kế chi tiết: [`idea/13-dong-bo-glv-quan-tri.md`](../../idea/13-dong-bo-glv-quan-tri.md).

Máy chủ gồm **1 Google Sheet** (nơi lưu danh sách lớp, học sinh, điểm danh, điểm…) và **mã Apps Script gắn vào Sheet đó**,
được "triển khai" thành một **Web App** (một đường dẫn `https://script.google.com/macros/s/…/exec`). App trên điện thoại
của giáo lý viên và phụ huynh chỉ nói chuyện với đường dẫn này. **Không có mật khẩu hay khoá bí mật nào nằm trong app.**

---

## Mục lục
1. [Tạo tài khoản Google riêng của xứ đoàn](#1-tạo-tài-khoản-google-riêng-của-xứ-đoàn)
2. [Tạo Google Sheet](#2-tạo-google-sheet)
3. [Mở trình soạn thảo Apps Script và dán mã](#3-mở-trình-soạn-thảo-apps-script-và-dán-mã)
4. [Chạy `caiDatLanDau` và cấp quyền](#4-chạy-caidatlandau-và-cấp-quyền)
5. [Triển khai Web App, lấy URL](#5-triển-khai-web-app-lấy-url)
6. [Tạo trigger 15 phút](#6-tạo-trigger-15-phút)
7. [Nhập dữ liệu và đưa app cho giáo lý viên](#7-nhập-dữ-liệu-và-đưa-app-cho-giáo-lý-viên)
8. [Cập nhật mã mà vẫn giữ nguyên URL](#8-cập-nhật-mã-mà-vẫn-giữ-nguyên-url)
9. [Cuối năm học](#9-cuối-năm-học)
10. [Cảnh báo bảo mật](#10-cảnh-báo-bảo-mật--đọc-kỹ)
11. [Đồng ý của cha mẹ](#11-đồng-ý-của-cha-mẹ)
12. [Xử lý sự cố thường gặp](#12-xử-lý-sự-cố-thường-gặp)
13. [Giáo xứ mẫu (cho người duyệt Google Play / tập huấn GLV)](#13-giáo-xứ-mẫu-cho-người-duyệt-google-play--tập-huấn-glv)

---

## 1. Tạo tài khoản Google riêng của xứ đoàn

**Không dùng Gmail cá nhân.** Tạo một tài khoản mới, ví dụ `bangiaoly.giaoxu.thanhgiuse@gmail.com`:

1. Mở `https://accounts.google.com/signup` → chọn *Cho mục đích cá nhân*.
   *(Ảnh: trang "Tạo Tài khoản Google" nền trắng, ô Họ, Tên, nút "Tiếp theo" màu xanh.)*
2. Đặt tên "Ban Giáo Lý Giáo xứ …", chọn địa chỉ Gmail, mật khẩu mạnh (≥ 12 ký tự).
3. **Bật xác minh 2 bước**: *Quản lý Tài khoản Google → Bảo mật → Xác minh 2 bước → Bắt đầu*.
   *(Ảnh: thẻ "Xác minh 2 bước" có nút "Bắt đầu"; chọn nhận mã qua điện thoại.)*
4. Ghi mật khẩu + số điện thoại khôi phục vào sổ của ban giáo lý, cất ở văn phòng giáo xứ. Ít nhất **2 người** (vd. trưởng ban + cha xứ) biết cách vào tài khoản này.

> Vì sao? Web App chạy **bằng quyền của tài khoản này**. Nếu người phụ trách chuyển xứ / nghỉ, giáo xứ vẫn giữ được dữ liệu.

## 2. Tạo Google Sheet

1. Đăng nhập tài khoản xứ đoàn → mở `https://sheets.google.com` → *Trang tính trống*.
   *(Ảnh: lưới ô trắng, góc trái trên ghi "Bảng tính không có tiêu đề".)*
2. Đặt tên: `Hoa Thiêng — <tên giáo xứ>`.
3. *Tệp → Cài đặt → Múi giờ*: chọn **(GMT+07:00) Hồ Chí Minh** → *Lưu*.
4. **Không** chia sẻ Sheet cho ai khác ngoài admin (nút *Chia sẻ* góc phải giữ "Bị hạn chế").

Không cần tự tạo tab hay cột — bước 4 sẽ tạo tự động.

## 3. Mở trình soạn thảo Apps Script và dán mã

1. Trong Sheet: menu **Tiện ích mở rộng → Apps Script**. Một thẻ mới mở ra.
   *(Ảnh: trình soạn thảo nền trắng, bên trái có mục "Tệp", ở giữa là tệp `Mã.gs` với `function myFunction() {}`.)*
2. Đổi tên dự án (chữ "Dự án không có tiêu đề" ở trên cùng) thành `Hoc Giao Ly`.
3. **Dán mã** — chọn MỘT trong hai cách:
   - **Cách nhanh (khuyên dùng):** mở file [`dist/HocGiaoLy.gs`](dist/HocGiaoLy.gs), chọn tất cả (Ctrl+A), sao chép, rồi dán **thay toàn bộ** nội dung tệp `Mã.gs`.
   - **Cách từng file:** bấm dấu **+** cạnh "Tệp" → *Tập lệnh*, đặt tên đúng thứ tự `00_config`, `10_util`, `20_crypto`, `30_store`, `40_auth`, `50_public`, `51_teacher`, `52_admin`, `60_build`, `70_main`, `80_setup`; dán nội dung từng file trong thư mục [`src/`](src/) (xoá tệp `Mã.gs` mặc định).
4. **Tệp kê khai (manifest):** bấm biểu tượng ⚙️ *Cài đặt dự án* (thanh bên trái) → đánh dấu **"Hiển thị tệp kê khai 'appsscript.json' trong trình chỉnh sửa"**. Quay lại *Trình chỉnh sửa* → mở `appsscript.json` → dán nội dung file [`appsscript.json`](appsscript.json) (thay toàn bộ).
   *(Ảnh: trang Cài đặt dự án có ô đánh dấu "Hiển thị tệp kê khai…", bên dưới có mục Múi giờ.)*
5. Bấm 💾 **Lưu dự án** (Ctrl+S).

> Tệp kê khai giới hạn quyền của script: chỉ đọc/ghi **đúng Sheet này** (`spreadsheets.currentonly`) và tạo trigger (`script.scriptapp`). Script **không** đọc Drive, Gmail hay bất cứ thứ gì khác.

## 4. Chạy `caiDatLanDau` và cấp quyền

1. Trên thanh công cụ, ô chọn hàm (cạnh nút *Gỡ lỗi*) → chọn **`caiDatLanDau`** → bấm ▶ **Chạy**.
2. Hộp "Cần có quyền" hiện ra → *Xem xét quyền* → chọn tài khoản xứ đoàn.
3. Màn **"Google chưa xác minh ứng dụng này"** là **bình thường** (vì đây là script của chính bạn, không phát hành công khai):
   bấm **Nâng cao** (chữ nhỏ bên trái) → **Đi tới Hoc Giao Ly (không an toàn)** → **Cho phép**.
   *(Ảnh: trang cảnh báo nền trắng có biểu tượng tam giác; liên kết "Nâng cao" ở góc dưới trái.)*
4. Xem **Nhật ký thực thi** ở dưới cùng. Sẽ có dòng:
   ```
   🔑 Tài khoản admin: mã ADMIN1 · PIN 482916 — GHI LẠI NGAY, PIN này không hiện lại lần nữa.
   ```
   **Ghi lại mã ADMIN1 và PIN ngay.** (Mất PIN: xem mục 12.)
5. Quay lại Sheet: đã có các tab `CauHinh`, `Khoi`, `Lop`, `GLV`, `HocSinh`, `LichNamHoc`, `LichLe`, `BangTin`, `YNguyen`, `GiaoAn`, `SinhHoat`, `TaiNguyen`, `DiemDanh`, `Diem`, `GioHoa`, `NhatKy` (tab `_Snapshot`, `_HeThong` bị ẩn — đừng sửa).
6. Mở tab **CauHinh**, sửa cột `gia_tri`: `ten_xu`, `nam_hoc`, `ngay_bat_dau`, `ngay_ket_thuc` (dạng `2026-09-06`), `cha_xu`, `lien_he`…
7. Chạy hàm **`kiemTraCauHinh`** → Nhật ký thực thi liệt kê lỗi (nếu có) bằng tiếng Việt.

Chạy lại `caiDatLanDau` bao nhiêu lần cũng được: nó chỉ thêm tab/cột/khoá còn thiếu, **không** đổi PIN, không xoá dữ liệu.

## 5. Triển khai Web App, lấy URL

1. Nút xanh **Triển khai** (góc phải) → **Tùy chọn triển khai mới**.
2. Biểu tượng ⚙️ cạnh "Chọn loại" → **Ứng dụng web**.
   *(Ảnh: hộp thoại "Tùy chọn triển khai mới", bên trái có danh sách loại: Ứng dụng web, Tệp thực thi API, Tiện ích bổ sung, Thư viện.)*
3. Điền:
   - *Nội dung mô tả*: `v1`
   - *Thực thi dưới dạng*: **Tôi** (tài khoản xứ đoàn)
   - *Người có quyền truy cập*: **Bất kỳ ai**
4. **Triển khai** → sao chép **URL ứng dụng web** (dạng `https://script.google.com/macros/s/AKfy…/exec`).
   - Phải là URL kết thúc bằng **`/exec`**. URL `/dev` chỉ dùng thử, app sẽ báo lỗi.
5. Kiểm tra: dán URL vào trình duyệt, thêm `?a=ping` ở cuối → thấy `{"ok":true,"d":{"ten_xu":"…"}}` là xong.

## 6. Tạo trigger 15 phút

Phụ huynh/học sinh **không** đọc Sheet trực tiếp mà đọc "bản chụp" (snapshot) được dựng sẵn mỗi 15 phút — nhờ vậy cả nghìn phụ huynh cũng không tốn quota.

1. Trình soạn thảo → chọn hàm **`taoTrigger`** → ▶ **Chạy**.
2. Kiểm tra: biểu tượng ⏰ *Trình kích hoạt* (thanh bên trái) → thấy `capNhatSnapshot` · *Theo thời gian* · *Mỗi 15 phút*.

Trigger tự bỏ qua 22:00–5:00 và chỉ dựng lại khi có thay đổi. Muốn phụ huynh thấy ngay: chạy tay `capNhatSnapshot`, hoặc dùng nút "Dựng lại dữ liệu" trong app quản trị.

## 7. Nhập dữ liệu và đưa app cho giáo lý viên

1. Trên điện thoại admin: cài app → **Tôi là giáo lý viên** → *Kết nối máy chủ giáo xứ* → dán URL `/exec` → *Kiểm tra kết nối* (hiện tên giáo xứ, năm học) → *Lưu*.
2. Đăng nhập **ADMIN1** + PIN → *Quản trị xứ đoàn*: tạo khối, lớp (mã lớp 2–8 chữ in hoa/số, vd. `TS2A`), giáo lý viên (app hiện **PIN tạm** — đưa riêng cho từng người), dán danh sách học sinh (từ Excel), lịch năm học, giờ lễ, bảng tin.
   (Cũng có thể gõ thẳng vào Sheet; cột mã/ngày/điện thoại đã định dạng văn bản để không mất số 0 đầu.)
3. Mỗi giáo lý viên: mở app → quét **mã QR "Cài máy giáo lý viên"** do admin tạo (hoặc dán URL) → đăng nhập bằng mã GLV + PIN tạm → đổi PIN.
4. GLV in **phiếu liên kết** cho từng em (QR + mã lớp + mã cá nhân + lời đồng ý của cha mẹ) và **thẻ điểm danh QR**.

## 8. Cập nhật mã mà vẫn giữ nguyên URL

Khi có bản mã mới:

1. Dán mã mới (như bước 3) → 💾 Lưu.
2. **Triển khai → Quản lý các bản triển khai** → chọn bản đang dùng → ✏️ **Chỉnh sửa** → *Phiên bản*: **Phiên bản mới** → **Triển khai**.
   *(Ảnh: hộp "Quản lý các bản triển khai", cột trái là danh sách, nút bút chì ở góc trên phải.)*
3. **KHÔNG** bấm "Tùy chọn triển khai mới" — làm vậy sẽ ra URL khác, mọi máy phải cài lại.
4. Chạy lại `caiDatLanDau` (thêm cột/khoá mới nếu có) và `kiemTraCauHinh`.

## 9. Cuối năm học

Xoá dữ liệu cuối năm **chỉ làm được trong trình soạn thảo** (không mở qua app/web):

1. Trong app quản trị: **xuất sổ bộ** (CSV/PDF) và chứng nhận.
2. Sheet: **Tệp → Tạo bản sao** (lưu trữ năm cũ; chỉ chia sẻ cho cha xứ / trưởng ban).
3. Tab `CauHinh`, dòng `xac_nhan_xoa`: gõ đúng `XOA 2026-2027` (thay bằng năm học hiện tại) vào cột `gia_tri`.
4. Chạy **`ketThucNamHoc`**: xoá điểm danh, điểm, giỏ hoa, ý nguyện lớp; xoá hẳn học sinh đã nghỉ/chuyển; **đổi mã đọc của mọi lớp** (phiếu liên kết năm cũ hết hiệu lực); dọn ô xác nhận.
5. Cập nhật `nam_hoc`, `ngay_bat_dau`, `ngay_ket_thuc`; xếp lớp mới; in phiếu liên kết mới.

Nếu `xac_nhan_xoa` không khớp, hàm dừng và **không xoá gì**.

## 10. Cảnh báo bảo mật — đọc kỹ

- **"Bất kỳ ai" nghĩa là ai có URL cũng gọi được.** Mọi thao tác đọc/ghi dữ liệu GLV đều kiểm token đăng nhập; dữ liệu từng em trong snapshot được **niêm phong** bằng mã cá nhân (12 ký tự) — chỉ phụ huynh cầm phiếu của con mới mở được. Dù vậy, đừng đăng URL lên mạng xã hội.
- **Không bao giờ** dùng "service account" hay dán khoá JSON vào app — APK giải nén được trong 30 giây.
- Dùng **tài khoản Google riêng của xứ đoàn**, bật **xác minh 2 bước**; chỉ chia sẻ Sheet cho admin.
- PIN 6 số: sai 5 lần/15 phút bị khoá tạm; 20 lần/ngày bị khoá hẳn (admin đặt lại PIN trong app).
- Một GLV mất máy / nghỉ: admin **xoá** hoặc **đặt lại PIN** người đó → mọi phiên của người đó bị thu hồi ngay.
- Nghi ngờ lộ: chạy **`xoayVongBiMat`** → mọi GLV phải đăng nhập lại (PIN không đổi).
- Một em mất phiếu liên kết: admin bấm *Đổi mã cá nhân* → phiếu cũ vô hiệu. Lộ mã lớp: *Đổi mã đọc của lớp*.
- **Dữ liệu tối thiểu:** chỉ năm sinh (không ngày sinh đầy đủ nếu không cần sổ bộ), không số điện thoại của trẻ. Nhật ký, xét mình, ý nguyện riêng, tiến độ học của trẻ **không bao giờ rời khỏi máy** — app có lá chắn chặn và kiểm thử tự động.
- Tab `NhatKy` ghi thao tác admin/lỗi (không ghi PIN, mã cá nhân, tên trẻ), tự cắt còn 2.000 dòng.

## 11. Đồng ý của cha mẹ

Dữ liệu cá nhân của trẻ em thuộc nhóm cần bảo vệ đặc biệt theo **Luật Bảo vệ dữ liệu cá nhân số 91/2025/QH15** và
**Nghị định 356/2025/NĐ-CP** (cùng hiệu lực từ 01/01/2026, thay Nghị định 13/2023/NĐ-CP). Người triển khai cần
**đối chiếu văn bản gốc** (ví dụ quy định về đồng ý của trẻ từ đủ 7 tuổi và quyền rút lại sự đồng ý). Tối thiểu:

- In lời đồng ý trên **phiếu liên kết** (app in sẵn mẫu), ví dụ:
  > "Tôi là cha/mẹ (người giám hộ) của em …, đồng ý để Ban Giáo lý Giáo xứ … lưu họ tên, tên thánh, năm sinh, lớp,
  > điểm danh, điểm và số điện thoại của tôi nhằm mục đích tổ chức lớp giáo lý năm học …; dữ liệu được lưu trên
  > Google Sheet của giáo xứ, chỉ giáo lý viên phụ trách và ban quản trị xem được, và được xoá khi kết thúc năm học.
  > Tôi có thể yêu cầu xem, sửa hoặc xoá bất cứ lúc nào qua: …"  Ký tên, ngày …
- Lưu phiếu có chữ ký tại văn phòng giáo xứ.
- Giỏ hoa của lớp chỉ góp **số đếm ẩn danh** và chỉ khi phụ huynh **tự bật** trong app.
- Phụ huynh yêu cầu xoá: admin xoá em đó (xoá mềm), rồi chạy `ketThucNamHoc` cuối năm để xoá hẳn; hoặc xoá dòng thủ công trong Sheet.

## 12. Xử lý sự cố thường gặp

| Hiện tượng | Cách xử lý |
|---|---|
| App báo "Máy chủ trả dữ liệu không đúng định dạng" | URL sai (phải `/exec`) hoặc *Người có quyền truy cập* chưa là **Bất kỳ ai** → Quản lý các bản triển khai → Chỉnh sửa. |
| "Máy chủ giáo xứ chưa cài đặt xong" | Chưa chạy `caiDatLanDau` (bước 4). |
| "Tab … thiếu cột …" | Ai đó đổi tên cột ở hàng 1. Sửa lại đúng tên, hoặc chạy `caiDatLanDau` để thêm lại cột. Được phép **chèn thêm cột / đổi thứ tự cột**. |
| Phụ huynh chưa thấy điểm danh mới | Snapshot dựng mỗi 15 phút (trừ 22:00–5:00). Chạy tay `capNhatSnapshot` nếu cần ngay. |
| Mất PIN ADMIN1 | Nếu còn admin khác: dùng *Đặt lại PIN*. Nếu không còn admin nào: trong tab `GLV`, đổi `trang_thai` của dòng ADMIN1 thành `nghi`, rồi chạy lại `caiDatLanDau` → ADMIN1 được kích hoạt lại với PIN mới in trong Nhật ký thực thi (phiên cũ bị thu hồi). |
| "Đã dùng hết lượt miễn phí hôm nay" (QUOTA) | App tự gửi lại sau. Xứ > ~3.000 em: tách mỗi khối một Sheet/Web App riêng. |
| Muốn xem dữ liệu theo lớp trong Sheet | App quản trị → *Tạo tab xem theo lớp* (tạo tab `Xem_<lớp>` dùng QUERY). |

## 13. Giáo xứ mẫu (cho người duyệt Google Play / tập huấn GLV)

Người duyệt Google Play cần **tài khoản dùng thử** để vào được phần giáo lý viên / quản trị; buổi tập huấn GLV cũng cần một
giáo xứ có sẵn dữ liệu để bấm thử. Hãy dựng một **giáo xứ mẫu** riêng, với đúng dữ liệu của máy chủ mô phỏng
(1 giáo xứ, 2 khối, 3 lớp, 3 GLV, 25 em, lịch, giờ lễ, bảng tin, điểm danh, điểm, giỏ hoa — mọi tên, số điện thoại đều giả).

> ⚠️ **Không bao giờ** làm mục này trên Sheet / Apps Script của **giáo xứ thật**. PIN mẫu bên dưới là công khai.

1. Dùng **một tài khoản Google khác** (vd. `hoathieng.mau@gmail.com`, không phải tài khoản xứ đoàn) và **một Google Sheet mới**,
   đặt tên `Hoa Thiêng — Giáo xứ MẪU`. Làm bước 2–3 như trên (múi giờ, dán `dist/HocGiaoLy.gs` và `appsscript.json`).
2. Thêm **tệp mã thứ hai**: dấu **+** cạnh "Tệp" → *Tập lệnh* → đặt tên `DuLieuMau` → dán toàn bộ file
   [`dist/DuLieuMau.gs`](dist/DuLieuMau.gs) → 💾 Lưu.
3. Chạy **`caiDatLanDau`** (cấp quyền như bước 4), **rồi** chạy **`napDuLieuMau`**. Nhật ký thực thi in tài khoản, mã lớp:
   ```
   ✅ Đã nạp GIÁO XỨ MẪU vào Sheet "Hoa Thiêng — Giáo xứ MẪU" — CHỈ dùng cho người duyệt Google Play / tập huấn GLV…
   Giáo xứ: Giáo xứ Thánh Giuse (mẫu) · năm học 2026-2027 (2026-09-06 → 2027-05-30)
      ADMIN1  202601  admin — mọi lớp
      GLV01   246810  lớp TS2A
      GLV02   135790  lớp TS2B,XL1A
   Mã lớp cho phụ huynh / học sinh:
      XL1A-H3K9PZ  (Xưng Tội 1A)
      TS2A-K7M2QX  (Thêm Sức 2A)
      TS2B-R4T8WD  (Thêm Sức 2B)
   Ví dụ mã cá nhân: TABP5FP9V37E (Maria Nguyễn Thị An, lớp TS2A)
   ```
   PIN ngẫu nhiên của ADMIN1 mà `caiDatLanDau` vừa in ra **không còn dùng được** — đã thay bằng PIN mẫu `202601`.
4. **Triển khai Web App** (bước 5) → chạy **`taoTrigger`** (bước 6) → mở `…/exec?a=ping`, thấy tên xứ có chữ "(mẫu)" là xong.
5. Đưa cho người duyệt (Play Console → *Nội dung ứng dụng* → *Quyền truy cập vào ứng dụng*) hoặc học viên tập huấn:
   URL `/exec` (hoặc mã QR "Cài máy giáo lý viên" tạo trong app quản trị) và các tài khoản:

   | Vai trò | Mã GLV | PIN |
   |---|---|---|
   | Quản trị — mọi lớp | `ADMIN1` | `202601` |
   | Giáo lý viên lớp TS2A | `GLV01` | `246810` |
   | Giáo lý viên lớp TS2B, XL1A | `GLV02` | `135790` |

   Phần phụ huynh / học sinh: mã lớp `TS2A-K7M2QX` + mã cá nhân `TABP5FP9V37E`.

`napDuLieuMau` **tự từ chối và không ghi gì** nếu chưa chạy `caiDatLanDau`, hoặc Sheet đã có dữ liệu (khối, lớp, học sinh,
lịch, bảng tin, điểm danh, điểm, giỏ hoa…), đã có GLV ngoài ADMIN1, hay đã đặt tên giáo xứ — tức là chỉ chạy được trên
Sheet **vừa cài đặt xong**. Chạy lần hai cũng bị từ chối. (Nếu lỡ dán `DuLieuMau.gs` vào dự án của giáo xứ thật: xoá tệp đó đi.)

Lưu ý:
- Ngày trong dữ liệu mẫu được **dời vào năm học hiện tại lúc nạp** (buổi học gần nhất là Chúa Nhật vừa qua). Bảng tin,
  ý nguyện mẫu tự hết hạn sau vài tuần. Muốn làm mới mà **giữ nguyên URL**: trong Sheet mẫu, xoá hết các dòng dữ liệu
  (giữ hàng 1) ở các tab `Khoi`, `Lop`, `HocSinh`, `LichNamHoc`, `LichLe`, `BangTin`, `YNguyen`, `GiaoAn`, `SinhHoat`,
  `TaiNguyen`, `DiemDanh`, `Diem`, `GioHoa` và các dòng GLV khác ADMIN1, rồi chạy lại `napDuLieuMau`.
- Người duyệt / học viên có thể ghi điểm danh, điểm… — chỉ là dữ liệu giả, không sao.
- Sau khi sửa `dev/seed.json` hoặc `demo/du_lieu_mau.js`, sinh lại file để dán: `node backend/apps_script/tools/build_demo.mjs`
  (kiểm thử `test/demo.test.mjs` báo lỗi nếu quên).

---

**Thử trên máy tính trước khi triển khai thật:** xem [`dev/README.md`](dev/README.md) (máy chủ mô phỏng chạy đúng mã này bằng Node, không cần Google).
