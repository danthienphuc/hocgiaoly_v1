# Lõi đồng bộ (`lib/core/sync/`) — hướng dẫn cho module GLV (B), admin (C), gia đình (D)

Một điểm vào duy nhất: **`Sync.i`** (`import 'package:hocgiaoly_v1/core/sync/sync.dart';` — file này export luôn
`api_contract`, `codes`, `models`, `records`, `seal`, `PrivacyGuard`). Máy chủ: Google Sheet + Apps Script
(`backend/apps_script/`, hợp đồng JSON mẫu ở `backend/apps_script/contract/*.json`, thiết kế `idea/13-dong-bo-glv-quan-tri.md`).

Mặc định **chưa cấu hình** (`Sync.i.configured == false`): app chạy như cũ, không gọi mạng; `SyncBadge` tự ẩn.
`registerSyncModule()` (main.dart) đã: nạp cấu hình/phiên/hàng đợi, cắm `Hooks.onResume` (gửi hàng đợi + làm mới dữ liệu cũ),
cắm `Sync.i.revision` vào `Hooks.rootListenables` (gốc app dựng lại khi kết nối/đăng nhập/khoá đổi), tự khoá GLV sau 10 phút ở nền.

## Thành phần
| Getter | Giao diện | Việc |
|---|---|---|
| `Sync.i.config / configured / configure() / disconnect() / ping(url)` | — | máy chủ giáo xứ của máy này (GLV/admin) |
| `Sync.i.auth` | `TeacherAuth` | đăng nhập mã GLV + PIN 6 số, khoá/mở khoá cục bộ, đăng xuất |
| `Sync.i.teacher` | `TeacherData` | dữ liệu lớp (đệm + lớp phủ thay đổi chưa gửi), ghi điểm danh/điểm/ý nguyện… |
| `Sync.i.admin` | `AdminData` | quản trị (gọi thẳng, cần mạng, dữ liệu tổng chỉ trong bộ nhớ) |
| `Sync.i.links` | `ClassLinks` | gia đình: liên kết hồ sơ con ↔ lớp, "Lớp của con", giỏ hoa |
| `Sync.i.snapshots` | `SnapshotSource` | snapshot công khai / lớp (đệm, ≤ 4 lượt/ngày) |
| `Sync.i.writer` | `SyncWriter` | hàng đợi ngoại tuyến `sync_queue_v1` |
| `Sync.i.status` | `SyncStatus` | trạng thái cho `SyncBadge` (`lib/ui/sync_badge.dart`) |

Mọi lỗi là `SyncError(code, message)` — `message` là tiếng Việt, hiện thẳng cho người dùng được.
`e.retryable` (mạng, bận, quota: hàng đợi tự gửi lại) · `e.isAuth` (cần đăng nhập lại) · mã đầy đủ ở `ErrCode`.

## B — Giáo lý viên
```dart
// Kết nối máy (một lần): pushPage(context, const SyncSetupScreen());   // dán URL /exec hoặc quét QR "HGL1|G|…"
// Gốc app: Sync.i.auth.state == signedOut → màn đăng nhập; locked → PinPad gọi Sync.i.auth.unlock(pin).
await Sync.i.auth.login('GLV01', '246810');        // ném SyncError (sai PIN: AUTH_REQUIRED, khoá: FORBIDDEN/RATE_LIMITED)
final lops = Sync.i.teacher.myClasses;              // ['TS2A']
final d = await Sync.i.teacher.pull('TS2A');        // fresh: true khi người dùng kéo làm mới; mất mạng → trả đệm
final cached = Sync.i.teacher.classData('TS2A');    // đọc đồng bộ trong build(); đã phủ các thay đổi chưa gửi
await Sync.i.teacher.putAttendance('TS2A', '2026-10-18', 'hoc', [AttItem('HS0001', 'C'), AttItem('HS0002', 'V', cach: 'qr')]);
await Sync.i.teacher.putScores('TS2A', [ScoreItem(hs: 'HS0001', loai: 'mieng', dot: '2026-10-18', diem: '8.5')]);
await Sync.i.teacher.putIntention('TS2A', noiDung: 'Cầu cho…', hetHan: '2026-10-31');   // deleteIntention(lop, id)
await Sync.i.teacher.putPlan({'levelId': 'cap2', 'bai': 'cap2_b06', 'tieuDe': '…', 'buoc': [...], 'chiaSe': true});
final slips = await Sync.i.teacher.linkSlips('TS2A');   // CHỈ trong bộ nhớ để in; slips.payloadFor(slip, Sync.i.config!.server)
final lib = await Sync.i.teacher.shared();              // giáo án đã duyệt + của tôi, sinh hoạt, tài nguyên
await Sync.i.auth.logout();                             // xoá dữ liệu lớp + thay đổi GLV chưa gửi (cảnh báo nếu writer.pendingCount > 0)
```
- Ghi = đưa vào hàng đợi rồi trả về ngay (`PendingOp`); hàng đợi tự gửi (lô ≤ 100), gộp cùng buổi, lùi lại khi lỗi mạng.
- Tính toán: `d.attendanceString(hs)`, `d.sessions(buoi: 'hoc')`, `d.attendanceOf(ngay, buoi)`, `d.byQr(maQr)`,
  `needsCare(d)` (vắng ≥ `canh_bao_vang` buổi liên tiếp), `attendanceRate`, `weightedAverageRows(d.scoresOf(hs), parseWeights(d.cfg.heSoDiem))`.
- QR: thẻ điểm danh `student.qrPayload(lop)`; vẽ `QrView(data: …)`; quét `QrScanView(continuous: true, onCode: …)`
  rồi `LinkPayload.parse(code)` (kind `studentCard` → `lop`, `maQr`).
- Màn hàng đợi có sẵn: `QueueScreen` (`lib/features/sync_setup/queue_screen.dart`); badge: `const SyncBadge()`.

## C — Admin (khi `Sync.i.auth.isAdmin`)
```dart
final org = await Sync.i.admin.pull();               // OrgData: dòng Sheet nguyên tên cột snake_case, tk[ma_hs] (a, m, s, hk), buoi[lop]
await Sync.i.admin.upsert('BangTin', [{'ngay': '2026-10-13', 'pham_vi': 'all', 'tieu_de': '…', 'noi_dung': '…'}]);
await Sync.i.admin.delete('LichLe', [['CN', '05:30']]);   // xoá mềm; khoá đơn: ['ma'], khoá ghép: [[...]]
final r = await Sync.i.admin.importStudents('TS2A', [{'tenThanh': 'Maria', 'hoTen': '…', 'namSinh': '2015', 'phTen': '…', 'phDt': '09…'}]);
await Sync.i.admin.genCodes(['HS0001']);  await Sync.i.admin.rotateClassKey('TS2A');
final pin = await Sync.i.admin.resetPin('GLV02');     // PIN tạm — chỉ hiện một lần
await Sync.i.admin.rebuild(); await Sync.i.admin.health(); await Sync.i.admin.makeViews();
```
- GLV mới qua `upsert('GLV', …)` → `created[i]['pin']` (PIN tạm). Lớp mới → `created[i]['code']` (MALOP-MADOC).
- Xét điều kiện: `evaluate(a:, m:, s:, cfg: org.config, expectedMasses:)` → `Eligibility.label` là "Đủ" / "Cần xem xét" (không bao giờ "trượt").
- QR cài máy GLV: `LinkPayload.teacherSetup(Sync.i.config!.server, 'GLV03').encode()`.
- Không có xoá cuối năm qua app (chỉ `ketThucNamHoc()` trong trình soạn thảo).

## D — Gia đình
```dart
final payload = LinkPayload.parse(scannedText);       // phiếu "HGL1|L|…" hoặc "https://<pwa>/#link=…"
final view = await Sync.i.links.link(profile, payload!);   // lưu classCode/personalCode/classServer vào hồ sơ
final v = Sync.i.links.view(profile);                 // MyClassView? (đồng bộ, từ đệm) — dùng trong build()
v?.record  // MyRecord: name, a (C/V/P/T/-, khớp v.snap.buoi), m (ngày dự lễ), s (điểm, nếu v.snap.xemDiem), hk
v?.calendar; v?.bulletins; v?.massTimes; v?.snap.yNguyen; v?.snap.gioHoa  // BasketSummary (chỉ hiện khi hien == true)
await Sync.i.links.refresh(profile, force: true);     // kéo làm mới (tối đa 1 lần/10 phút; tự làm mới ≤ 4 lần/ngày)
await Sync.i.links.contributeFlowers(profile, {'prayer': 3, 'mass': 1});   // null nếu phụ huynh chưa bật profile.classFlowers
await Sync.i.links.unlink(profile);
```
- `record == null` dù đã liên kết → mã đã đổi / em chuyển lớp: nhắc xin phiếu mới. **Giao diện của trẻ không hiện điểm/vắng.**
- Nhập tay: `LinkPayload.link(server: …, classCode: ClassCode.parse('TS2A-K7M2QX')!, personalCode: 'TABP-5FP9-V37E')`
  (cần URL máy chủ: lấy từ hồ sơ anh/chị em đã liên kết hoặc `Sync.i.config`).
- Giờ lễ / lịch chung không cần liên kết lớp: `await Sync.i.snapshots.publicSnapshot(server)`.

## Riêng tư (bắt buộc)
Nhật ký, xét mình, ý nguyện riêng, người đã khuất, PIN nhật ký, tiến độ học **không bao giờ đồng bộ**. `PrivacyGuard` chặn
mọi payload chứa các khoá đó và mọi action ngoài danh sách trắng `Act.queueable`; `test/sync/privacy_test.dart` quét mã nguồn
lõi. Module của bạn **không** được đưa dữ liệu `AppState.progress` vào bất kỳ op nào.

## Kiểm thử (dùng lại `test/support/`)
```dart
import '../support/scripted_sync_api.dart';   // ScriptedSyncApi: bảng action → xử lý, ghi lượt gọi, .offline; gasLikeClient (giả 302)
import '../support/fake_teacher_auth.dart';   // FakeTeacherAuth.signedIn(lop: ['TS2A'], admin: false)
import '../support/fake_scan_source.dart';    // FakeScanSource: .emit(code), .fail(ScanFailure.permissionDenied)
import '../support/sync_env.dart';            // setUpSync(api:, configured:, clock:, prefs:), contractJson('snap_TS2A.json'), seedJson()

final api = ScriptedSyncApi({'teacher.pull': (c) => contractJson('teacher_pull_TS2A.json')['d'], 'batch': ScriptedSyncApi.batchAllOk});
final s = await setUpSync(api: api);              // Sync.resetForTest() + init + configure; autoFlush = false
s.overrideAuth(FakeTeacherAuth.signedIn());       // hoặc đăng nhập thật qua handler 'auth.login' (ScriptedSyncApi.loginOk)
await s.writer.flush();                           // test tự gọi flush (không có timer)
```
- Trong `testWidgets`: bọc `setUpApp()` + `setUpSync(prefs: await SharedPreferences.getInstance())` trong `tester.runAsync`.
  `EmptyHint` có animation lặp → dùng `pump(Duration)`, không `pumpAndSettle`.
- Máy chủ mô phỏng thật (Node): `node backend/apps_script/dev/server.mjs` — PIN mẫu ở `backend/apps_script/dev/README.md`;
  ví dụ e2e: `test/e2e/apps_script_e2e_test.dart`.
