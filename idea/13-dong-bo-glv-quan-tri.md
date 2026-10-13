# 13 — Thiết kế phần Giáo lý viên, Quản trị & Đồng bộ lớp (#17–#46, #48, #49, #99, #15, #7, #54)

> Quay về [README.md](README.md) · Phần 1: [../idea.md](../idea.md) §0 (P1–P4, cảnh báo service account), §3.2–§3.5, §4.
> Trạng thái: **đã triển khai** (13/10/2026) — Apps Script + lõi đồng bộ + khu GLV + quản trị + phần gia đình; kiểm chứng bằng test Node, test Dart và máy chủ mô phỏng, **chưa chạy trên Google thật**. Mọi chi phí vẫn là 0 đồng.

## 0. Quyết định chính

1. **Backend = 1 Google Sheet + Apps Script gắn sẵn (container-bound)**, deploy Web App *Execute as: Me*, *Who has access: Anyone*. Chỉ xin `spreadsheets.currentonly` + `script.scriptapp`. **Không dùng Drive**; snapshot lưu bền trong tab ẩn `_Snapshot`.
2. **Ghi kiểu nhật ký chỉ-thêm (append-only), tách tab theo loại dữ liệu** (không tách 1 tab/lớp); mỗi lô ghi giữ `ScriptLock` ngắn; chống trùng bằng `cid`.
3. **Đọc (học sinh/phụ huynh, rất nhiều lượt)**: trigger 15 phút dựng snapshot JSON (chỉ khi có thay đổi) → app đọc qua `doGet` (trả từ `CacheService`), kèm `v` để server trả `{"nm":true}` khi không đổi.
4. **Dữ liệu từng em được niêm phong** (HMAC-SHA256 CTR + thẻ HMAC), khoá suy ra từ **mã cá nhân 60-bit** → phụ huynh chỉ mở được của con mình; snapshot lộ ra ngoài vẫn an toàn.
5. **Client**: lõi đồng bộ `lib/core/sync/` (giao diện + DTO + triển khai), các module chỉ dùng `Sync.i` và điểm cắm `lib/core/hooks.dart`.
6. **Không có khoá/bí mật nào trong APK.** Mọi kiểm soát quyền nằm trong script.

**Lưu ý kỹ thuật bắt buộc**
- Apps Script không đặt được HTTP status → lỗi nằm trong body.
- POST trả **302** sang `script.googleusercontent.com`; Android (`dart:io`) không tự theo redirect với POST → client tự `GET` tới `Location`. Web tự theo.
- **CORS (web/PWA)**: POST dùng `Content-Type: text/plain`, không header tuỳ biến; token nằm trong body.
- Sheets tự đổi kiểu dữ liệu ("2026-10-12", "0912…") → cột ngày/mã/điện thoại định dạng `@`; khi đọc chuẩn hoá Date bằng `Utilities.formatDate`.
- Test widget: binding `flutter_test` chặn HTTP → test e2e đặt `HttpOverrides.global = null`, không dùng binding.

## 1. Mô hình dữ liệu Google Sheet

Hàng 1 mỗi tab = khoá máy đọc (ASCII snake_case); script ánh xạ cột **theo tên** (admin được chèn/đổi thứ tự cột).

### 1.1 Cấu hình & tổ chức (ít ghi)

| Tab | Khoá | Cột |
|---|---|---|
| `CauHinh` | khoa | khoa, gia_tri, ghi_chu — ten_xu, nam_hoc, ngay_bat_dau, ngay_ket_thuc, cha_xu, truong_ban, nguong_chuyen_can (0.8), nguong_diem_tb (5), nguong_le (0.7), trong_so_phep (0.5), he_so_diem ("mieng:1,15p:1,1t:2,hk:3"), canh_bao_vang (3), phu_huynh_xem_diem (TRUE), qr_cua_nha_tho (FALSE), le_buoc ("12-25,08-15,11-01"), pwa_url, nguon_noi_dung, bible_url_template, app_toi_thieu, lien_he, xac_nhan_xoa |
| `Khoi` | ma_khoi | ten_khoi, chuong_trinh (hongAn/hiepThong), level_id, bi_tich, thu_tu, trang_thai |
| `Lop` | ma_lop (`[A-Z0-9]{2,8}`) | ten_lop, ma_khoi, level_id, lich_hoc ("CN 08:00-09:15"), phong, ngay_bi_tich, ma_doc (6 ký tự bí mật), hien_ten_glv, trang_thai |
| `GLV` | ma_glv | ten_thanh, ho_ten, vai_tro (admin/glv), lop ("TS2A,TS2B"), dien_thoai, pin_hash, pin_salt, epoch, khoa, dang_nhap_cuoi, trang_thai |
| `HocSinh` | ma_hs | ma_lop, ten_thanh, ho_ten, nam_sinh, ma_qr (5 ký tự, không bí mật), ma_ca_nhan (12 ký tự Crockford, bí mật), ph_ten, ph_dt, trang_thai (hoc/chuyen/nghi), ngay_vao; tuỳ chọn sổ bộ: ngay_sinh, ten_cha, ten_me, ngay_rua_toi, noi_rua_toi |
| `LichNamHoc` | (ngay, loai, pham_vi) | loai (hoc/nghi/thi/le_trong/trai/bi_tich/han_nop/khac), tieu_de, pham_vi (all/ma_khoi/ma_lop), bai (lessonId hoặc văn bản), ghi_chu |
| `LichLe` | (thu, gio) | thu (CN/T2…T7 hoặc yyyy-mm-dd), gio, ten, doi_tuong, dia_diem, trang_thai |
| `BangTin` | id | ngay, het_han, pham_vi, tieu_de, noi_dung, link, anh, ghim, tac_gia, trang_thai |
| `YNguyen` | id | ma_lop, ngay, noi_dung, het_han, tac_gia, trang_thai |
| `GiaoAn` | id | level_id, bai, tieu_de, buoc_json, link, tac_gia, ngay, chia_se, duyet |
| `SinhHoat` | id | loai (tro_choi/bang_reo/cu_dieu/bai_hat), ten, lua_tuoi, chu_de, mo_ta, link, tac_gia, duyet |
| `TaiNguyen` | id | bai, loai (youtube), ma, tieu_de, lua_tuoi, duyet |

### 1.2 Nhật ký (ghi nhiều, chỉ-thêm)

| Tab | Cột | Khoá logic (dòng mới nhất thắng) |
|---|---|---|
| `DiemDanh` (gộp điểm lễ, `buoi=le`) | seq, ts, cid, ma_lop, ngay, buoi (hoc/le/khac), ma_hs, tt (C/V/P/T), cach (tay/qr/cua), ma_glv, ts_may | (ma_lop, ngay, buoi, ma_hs) |
| `Diem` | seq, ts, cid, ma_lop, ma_hs, loai (mieng/15p/1t/hk/hanh_kiem), dot, diem (0–10 hoặc T/K/TB/Y; trống = xoá), ghi_chu, ma_glv, ts_may | (ma_lop, ma_hs, loai, dot) |
| `GioHoa` (#99) | seq, ts, cid, ma_lop, tuan ("2026-W42"), loai_hoa, so | cộng dồn, bỏ trùng theo cid |
| `NhatKy` | ts, muc, action, actor, chi_tiet | lỗi + thao tác admin; cắt còn 2.000 dòng |

### 1.3 Hệ thống & bí mật
Tab ẩn có bảo vệ: `_Snapshot` (khoa, ver, phan, json ≤45.000 ký tự/ô), `_HeThong`. Bí mật trong **Script Properties**: `SECRET`, `PEPPER`, `SEQ`, `DIRTY`, `LAST_BUILD`.

**Vì sao không "1 tab/lớp":** khoá đã xếp hàng mọi lượt ghi; chỉ-thêm làm phần trong khoá còn ~100–300 ms/lô; không phải tạo tab khi mở lớp; giữ lịch sử ai sửa gì; xem theo lớp bằng Filter view hoặc tab `Xem_<lop>` (QUERY). Xứ > ~3.000 em: tách mỗi khối 1 Sheet/Web App.

## 2. API Apps Script

- **GET** (đọc công khai): `?a=ping|pub|snap&c=<classCode>&v=<ver>`
- **POST** (text/plain JSON): `{"api":1,"app":"2.1.0","a":"<action>","t":"<token?>","p":{…}}`
- **Phản hồi**: `{"ok":true,"d":{…},"sv":<seq>,"nt":"<token mới>"}` · `{"ok":true,"nm":true}` · `{"ok":false,"err":{"code","msg","retry"}}`
- **Mã lỗi**: BAD_REQUEST, VALIDATION, AUTH_REQUIRED, AUTH_EXPIRED, AUTH_REVOKED, FORBIDDEN, NOT_FOUND, VERSION_UNSUPPORTED, SETUP_REQUIRED; thử lại được: RATE_LIMITED, LOCK_TIMEOUT, QUOTA, SERVER, NETWORK (client tự sinh).

### 2.1 Vai trò & xác thực
| Vai trò | Cách vào | Quyền |
|---|---|---|
| Admin xứ đoàn | `ma_glv` (vai_tro=admin) + PIN 6 số | mọi lớp, tổ chức, xuất dữ liệu, xét điều kiện, bảng tin |
| GLV | `ma_glv` + PIN 6 số | đọc/ghi **chỉ các lớp trong cột `lop`** (server kiểm) |
| Phụ huynh/học sinh | không đăng nhập; mã lớp `MALOP-MADOC` + mã cá nhân | chỉ đọc snapshot, chỉ mở được dữ liệu của con; ghi ẩn danh giỏ hoa |

- PIN: `pin_hash = sha256^500(pin_salt|pin|PEPPER)`; sai 5 lần/15 phút khoá tạm; 20 lần/ngày đặt `khoa=TRUE`.
- Token không trạng thái: `b64url(JSON{m,r,e,x}).b64url(HMAC(SECRET,payload))[0..32]`, hạn 60 ngày, còn <15 ngày thì gửi `nt`. Thu hồi 1 người: tăng `epoch`; thu hồi tất cả: `xoayVongBiMat()`.
- `caiDatLanDau()` tạo tab + bí mật + dòng `ADMIN1` với PIN ngẫu nhiên in ra Execution log.

### 2.2 Action
| Action | Vai trò | `p` | `d` |
|---|---|---|---|
| `ping` (GET) | — | — | ten_xu, nam_hoc, schema, app_toi_thieu |
| `pub` (GET) | — | v | PublicSnapshot |
| `snap` (GET) | mã lớp | c, v | ClassSnapshot |
| `basket.add` | mã lớp, ẩn danh | c, tuan, counts{prayer:3,…}, cid | {seq} |
| `mass.checkin` (tuỳ chọn) | ẩn danh | c, id16, ngay, door, proof | {seq} |
| `auth.login` | — | ma, pin, device | token, exp, me{ma,ten,vaiTro,lop[]} |
| `auth.changePin` | glv | old, new | — |
| `teacher.pull` | glv (lớp mình)/admin | lop, v, fresh? | TeacherClassData |
| `teacher.shared` | glv | v | giáo án chia sẻ + sinh hoạt đã duyệt |
| `teacher.linkSlips` | glv (lớp mình) | lop | [{ma_hs, ten, ma_ca_nhan}] (không lưu xuống máy, ghi NhatKy) |
| `batch` | glv/admin | ops:[{cid,a,p}] (≤100 op) | results:[{cid, ok, seq?, dup?, err?}] |
| op trong batch | glv | `att.put` (lop, ngay, buoi, items[{hs,tt,cach}]) · `score.put` (items[{hs,loai,dot,diem,ghiChu}]) · `intention.put/del` · `plan.put` · `activity.put` | |
| `admin.pull` | admin | — | OrgData |
| `admin.upsert`/`admin.delete` | admin | tab, rows[]/keys[] (xoá mềm) | |
| `admin.importStudents` | admin | lop, rows[{tenThanh,hoTen,namSinh,phTen,phDt}] | sinh ma_hs, ma_qr, ma_ca_nhan |
| `admin.genCodes` · `admin.rotateClassKey` · `admin.resetPin` | admin | ma_hs[] · lop · ma_glv | mã mới / PIN tạm |
| `admin.rebuild` · `admin.health` · `admin.makeViews` | admin | lop? | trạng thái |

Xoá dữ liệu cuối năm **không mở qua web** — chỉ chạy `ketThucNamHoc()` trong trình soạn thảo.

### 2.3 Chống trùng, gom lô, xung đột
- `cid` 16 ký tự ngẫu nhiên, sinh lúc vào hàng đợi, giữ nguyên khi gửi lại; server trả `dup:true` nếu đã nhận (cache 6 giờ); trình dựng snapshot cũng bỏ trùng theo `cid`.
- "Mới nhất thắng" theo `ts_may`; lệch giờ server >48 giờ thì dùng `ts`.
- Kiểm từng op: lớp thuộc quyền, em thuộc lớp, giá trị hợp lệ, ngày trong năm học ±7 ngày, điểm 0–10. Op sai → `VALIDATION` riêng, không hỏng cả lô.

### 2.4 Quota (Gmail thường, giữ dưới 1/3 giới hạn ~90 phút/ngày)
Đọc snapshot ≤4 lượt/máy/ngày; GLV pull ≤1 lần/5 phút; trigger 15 phút bỏ qua 22:00–5:00; gặp `RATE_LIMITED`/`LOCK_TIMEOUT` thì lùi lại.

### 2.5 Mã Apps Script (`backend/apps_script/`)
`appsscript.json` (Asia/Ho_Chi_Minh, V8, 2 scope, webapp USER_DEPLOYING/ANYONE_ANONYMOUS) + `src/`: `00_config.js`, `10_util.js`, `20_crypto.js`, `30_store.js`, `40_auth.js`, `50_public.js`, `51_teacher.js`, `52_admin.js`, `60_build.js`, `70_main.js`, `80_setup.js`. Cấp cao nhất chỉ khai báo `function` + hằng literal để chạy được cả GAS lẫn Node (test).

## 3. Snapshot & niêm phong

- Trigger `capNhatSnapshot` 15 phút: đọc `DIRTY`, so dấu vân tay tab cấu hình, 6 giờ dựng lại toàn bộ; lưu `CacheService` (`pub`, `c:<lop>`) + bản bền `_Snapshot`.
- **PublicSnapshot**: ver, ten_xu, nam_hoc, lichLe[], lich[], bangTin[] còn hạn, taiNguyen[] đã duyệt, congKhai{…}.
- **ClassSnapshot**: ver, lop{ma, ten, level_id, lich_hoc, ngay_bi_tich, glv?}, lich[], yNguyen[], gioHoa{tong, theoLoai, nguoiGop4Tuan, hien}, buoi[], `hs{"<id16>":"<blob niêm phong>"}` — **không có tên em ở dạng đọc được**.
- Blob mỗi em (trước niêm phong): `{"n":"Maria Nguyễn An","a":"CCVPC-C","m":["2026-10-11"],"s":[["mieng","2026-10-05",8]],"hk":"T"}`.

```
norm(code): viết hoa, bỏ '-'/space, O→0, I/L→1; ^[0-9A-HJKMNP-TV-Z]{12}$ (Crockford, 60 bit)
K(p)  = HMAC_SHA256(key=utf8(norm), msg="hgl1|"+p+"|"+ma_lop)
id16  = hex(K("id"))[0..16]
seal: nonce 12B; ks_i = HMAC(K("enc"), nonce‖u32be(i)); ct = utf8(pt) XOR ks
      tag = HMAC(K("mac"), nonce‖ct)[0..16]; out = "1."+b64url(nonce)+"."+b64url(ct)+"."+b64url(tag)
```
Vector kiểm thử sinh bằng `node:crypto` (`backend/apps_script/tools/gen_vectors.mjs` → `contract/seal_vectors.json`); Dart và GAS phải khớp.

**QR**: thẻ điểm danh `HGL1|S|<ma_lop>|<ma_qr>` · phiếu liên kết `HGL1|L|<b64url(url)>|<MALOP-MADOC>|<ma_ca_nhan>` (hoặc `https://<pwa>/#link=…`) · cài máy GLV `HGL1|G|<b64url(url)>|<ma_glv>` · cửa nhà thờ `HGL1|M|<yyyymm>|<HMAC[0..6]>`.

## 4. Client Flutter

- Gói: `http`, `crypto`, `url_launcher`, `mobile_scanner`, `share_plus`, `barcode` (vẽ QR).
- Lõi: `lib/core/sync/` — `api_contract.dart`, `models.dart` (DTO), `sync.dart` (`Sync.i` + giao diện `SyncApi`, `SyncWriter`, `SnapshotSource`, `TeacherAuth`, `TeacherData`, `AdminData`, `ClassLinks`; mặc định "chưa cấu hình" → app chạy như cũ), `seal.dart`, `codes.dart`, `records.dart`, `http_sync_api.dart`, `offline_queue.dart` (hàng đợi `sync_queue_v1`, gộp theo mergeKey, lùi lại có nhiễu, PrivacyGuard), `snapshot_cache.dart`, `teacher_session.dart`, `teacher_repo.dart`, `class_links.dart`.
- Điểm cắm: `lib/core/hooks.dart` (homeCards, menuEntries, prayCards, learnTiles, exploreTiles, parentSections, onboardingExtras, teacherHomeTiles, lessonExtras, childDetail, classBasketPanel, noProfileHome, rootListenables, onResume).
- PDF dùng chung: `lib/core/pdf_kit.dart` (phông tiếng Việt, in, chia sẻ, CSV có BOM).
- Vai trò máy: **gia đình** (mặc định; liên kết lớp trong khu phụ huynh) · **GLV** (mã GLV + PIN 6 số, mở khoá cục bộ, tự khoá sau 10 phút) · **admin** (như GLV + "Quản trị xứ đoàn"). Dữ liệu GLV ở khoá `sync_*`/`teacher_*`, không vào bản sao lưu gia đình.

## 5. Tính năng

| # | Màn / luồng | Module |
|---|---|---|
| 17 | Điểm danh lưới tên, mặc định có mặt, chạm đổi C↔V, giữ để P/T, Lưu = 1 op `att.put` | GLV |
| 18 | Hoàn toàn offline + SyncBadge + màn hàng đợi | Lõi + GLV |
| 19 | Quét QR liên tục (mobile_scanner) + in thẻ QR A4 3×4 (`pw.BarcodeWidget`) | GLV |
| 20 | GLV điểm danh lễ (`buoi=le`); tuỳ chọn QR cửa nhà thờ | GLV, gia đình, admin |
| 21 | Sổ điểm (cột loại+đợt, bàn phím số, hạnh kiểm chip) | GLV |
| 22–23 | Soạn giáo án 5 bước điền sẵn từ lessons.json, xuất PDF; kho giáo án chung (chờ admin duyệt) | GLV |
| 24 | Đề kiểm tra trộn mã đề → PDF đề + đáp án | GLV |
| 25 | Trình chiếu bài 1 ý/slide (ngang, phím ←/→) + chiếu giỏ hoa/ý nguyện lớp | GLV |
| 26 | Kho sinh hoạt (activities.json bản nháp + mục đã duyệt) | GLV |
| 27 | Sơ đồ chỗ ngồi (chỉ lưu trên máy) | GLV |
| 28 | Liên lạc phụ huynh: `tel:`, `sms:`, `zalo.me` (chép nội dung trước) | GLV |
| 29 | Thống kê chuyên cần + "em cần quan tâm" (vắng ≥ `canh_bao_vang` buổi liên tiếp) | GLV |
| 30 | 17 bài huấn luyện GLV (trích từ .ref) | GLV |
| 31–35 | Cây tổ chức, nhập học sinh (dán TSV), lịch năm học, giờ lễ, xét đủ điều kiện ("Đủ"/"Cần xem xét", không bao giờ "trượt"), xuất sổ bộ CSV/PDF, chứng nhận hàng loạt | Admin |
| 36 | Soạn bảng tin (admin) · đọc bảng tin (gia đình) | Admin, gia đình |
| 37 | "Lớp của con": điểm danh, điểm (nếu xứ cho), lễ — **giao diện của trẻ không hiện điểm/vắng** | Gia đình |
| 38, 41–45 | Nhắc giờ học, hạn nộp, giờ lễ xứ, lễ buộc, Mùa Vọng/Chay (mở rộng `planReminders`) | Gia đình |
| 39–40 | Kinh gia đình; "tuần này lớp học bài…" | Gia đình |
| 46 | Ý cầu nguyện của lớp (GLV đăng; trẻ cầu nguyện, chỉ cộng hoa cục bộ) | GLV, gia đình |
| 48 | Phiếu liên kết (QR + mã + lời đồng ý của cha mẹ); quét/nhập để liên kết hồ sơ con | Admin, GLV, gia đình |
| 49 | Cập nhật nội dung OTA qua jsDelivr (manifest + sha256, kiểm id bài không mất) | Gia đình |
| 99 | Giỏ hoa của lớp: ẩn danh, phụ huynh bật, hiện khi ≥5 người góp/4 tuần, không so sánh | Gia đình, GLV |
| 15 | Video YouTube đã duyệt — mở ứng dụng YouTube ngoài, 🐑🕊️ qua cổng phụ huynh | Gia đình |

## 6. Kiểm thử không cần Google thật
- Node (`node --test backend/apps_script/test/`): nạp mã GAS thật vào `vm` với fake SpreadsheetApp/LockService/CacheService/PropertiesService/ContentService/Utilities; test niêm phong, token, PIN, định tuyến, chỉ-thêm + chống trùng, mới nhất thắng, snapshot không lộ tên, giỏ hoa ≥5, ma trận quyền, cột đổi thứ tự, `ketThucNamHoc`, khớp `contract/*.json`.
- Máy chủ mô phỏng `backend/apps_script/dev/server.mjs` (giả lập 302) — chạy app thật: `--dart-define=HGL_DEV_API=http://10.0.2.2:8787`.
- Dart: unit test lõi (seal khớp vector, hàng đợi, HttpSyncApi với MockClient), widget test 390×844 / 360×740, e2e với Node (tự bỏ qua nếu không có node).

## 7. Bảo mật & riêng tư
Không khoá trong app · dữ liệu học sinh tối thiểu (năm sinh, không điện thoại của trẻ) · phụ huynh chỉ thấy con mình (blob niêm phong) · GLV chỉ thấy lớp mình · admin giữ dữ liệu tổng trong bộ nhớ · **nhật ký, xét mình, ý nguyện riêng, tiến độ học không bao giờ đồng bộ** (PrivacyGuard + test quét mã nguồn) · máy GLV khoá PIN, tự khoá 10 phút, đăng xuất xoá dữ liệu lớp · cuối năm: xuất sổ bộ → tạo bản sao Sheet → `xac_nhan_xoa` → `ketThucNamHoc()`.

**Cảnh báo khi deploy**: "Anyone" nghĩa là ai có URL cũng gọi được → mọi action đọc dữ liệu đều phải kiểm token; dùng **tài khoản Google riêng của xứ đoàn** (bật 2 bước); chỉ chia sẻ Sheet cho admin; mỗi lần sửa mã: *Manage deployments → Edit → New version* (giữ URL); lấy **đồng ý của cha mẹ** (mẫu trên phiếu liên kết) theo Luật BVDLCN 91/2025/QH15 và NĐ 356/2025/NĐ-CP (thay NĐ 13/2023 từ 01/01/2026) — người triển khai cần đối chiếu văn bản gốc.
