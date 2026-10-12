/**
 * Học Giáo Lý — backend Apps Script (Google Sheet + Web App), thiết kế: idea/13-dong-bo-glv-quan-tri.md.
 *
 * 00_config.js — hằng số & cấu trúc tab.
 * QUY ƯỚC: ở cấp cao nhất CHỈ khai báo `function` và `var` gán giá trị literal (để chạy được cả trong
 * Google Apps Script lẫn Node `vm` khi kiểm thử). Hàm kết thúc bằng `_` là hàm nội bộ (không hiện trong menu Chạy).
 */

var HGL = {
  SCHEMA: 1,
  API: 1,
  TZ: 'Asia/Ho_Chi_Minh',
  // Token GLV: hạn 60 ngày, còn < 15 ngày thì gửi token mới (nt).
  TOKEN_DAYS: 60,
  TOKEN_REFRESH_DAYS: 15,
  // PIN: sha256 lặp 500 lần; sai 5 lần / 15 phút khoá tạm; 20 lần / ngày khoá hẳn (khoa=TRUE).
  PIN_ITER: 500,
  PIN_FAIL_MAX: 5,
  PIN_FAIL_WINDOW_S: 900,
  PIN_FAIL_DAY_MAX: 20,
  // Ghi: khoá ngắn, lô ≤ 100 op, nhớ cid 6 giờ.
  LOCK_MS: 10000,
  BATCH_MAX: 100,
  ITEMS_MAX: 120,
  CID_TTL_S: 21600,
  // Quota (giữ dưới 1/3 giới hạn ~90 phút/ngày của Gmail thường).
  PULL_MIN_S: 300,
  PULL_FRESH_MIN_S: 30,
  RATE_PER_MIN: 90,
  LOGIN_PER_MIN: 20,
  BASKET_PER_HOUR: 400,
  BASKET_MAX_PER_KIND: 50,
  BAD_CLASS_CODE_PER_HOUR: 60,
  DAILY_POST_MAX: 20000,
  // Snapshot.
  // Mỗi phần snapshot ≤ 30.000 ký tự: vừa 1 ô Sheet (≤ 50.000) và 1 khoá CacheService (≤ 100KB kể cả chữ có dấu).
  SNAP_CELL: 30000,
  CACHE_TTL_S: 21600,
  NIGHT_FROM: 22,
  NIGHT_TO: 5,
  FULL_REBUILD_H: 6,
  LOG_MAX: 2000,
  DATE_SLACK_DAYS: 7,
  CLOCK_SKEW_MS: 172800000,
  BASKET_MIN_PEOPLE: 5,
  BASKET_WEEKS: 4,
  BULLETIN_MAX: 30
};

/** Cột tối thiểu của từng tab (hàng 1 = khoá máy đọc; admin được chèn thêm cột / đổi thứ tự). */
var TABS = {
  CauHinh: ['khoa', 'gia_tri', 'ghi_chu'],
  Khoi: ['ma_khoi', 'ten_khoi', 'chuong_trinh', 'level_id', 'bi_tich', 'thu_tu', 'trang_thai'],
  Lop: ['ma_lop', 'ten_lop', 'ma_khoi', 'level_id', 'lich_hoc', 'phong', 'ngay_bi_tich', 'ma_doc', 'hien_ten_glv', 'trang_thai'],
  GLV: ['ma_glv', 'ten_thanh', 'ho_ten', 'vai_tro', 'lop', 'dien_thoai', 'pin_hash', 'pin_salt', 'epoch', 'khoa', 'dang_nhap_cuoi', 'trang_thai'],
  HocSinh: ['ma_hs', 'ma_lop', 'ten_thanh', 'ho_ten', 'nam_sinh', 'ma_qr', 'ma_ca_nhan', 'ph_ten', 'ph_dt', 'trang_thai', 'ngay_vao',
    'ngay_sinh', 'ten_cha', 'ten_me', 'ngay_rua_toi', 'noi_rua_toi'],
  LichNamHoc: ['ngay', 'loai', 'tieu_de', 'pham_vi', 'bai', 'ghi_chu', 'trang_thai'],
  LichLe: ['thu', 'gio', 'ten', 'doi_tuong', 'dia_diem', 'trang_thai'],
  BangTin: ['id', 'ngay', 'het_han', 'pham_vi', 'tieu_de', 'noi_dung', 'link', 'anh', 'ghim', 'tac_gia', 'trang_thai'],
  YNguyen: ['id', 'ma_lop', 'ngay', 'noi_dung', 'het_han', 'tac_gia', 'trang_thai'],
  GiaoAn: ['id', 'level_id', 'bai', 'tieu_de', 'buoc_json', 'link', 'tac_gia', 'ngay', 'chia_se', 'duyet', 'trang_thai'],
  SinhHoat: ['id', 'loai', 'ten', 'lua_tuoi', 'chu_de', 'mo_ta', 'link', 'tac_gia', 'duyet', 'trang_thai'],
  TaiNguyen: ['id', 'bai', 'loai', 'ma', 'tieu_de', 'lua_tuoi', 'duyet', 'trang_thai'],
  DiemDanh: ['seq', 'ts', 'cid', 'ma_lop', 'ngay', 'buoi', 'ma_hs', 'tt', 'cach', 'ma_glv', 'ts_may'],
  Diem: ['seq', 'ts', 'cid', 'ma_lop', 'ma_hs', 'loai', 'dot', 'diem', 'ghi_chu', 'ma_glv', 'ts_may'],
  GioHoa: ['seq', 'ts', 'cid', 'ma_lop', 'tuan', 'loai_hoa', 'so', 'nguoi'],
  NhatKy: ['ts', 'muc', 'action', 'actor', 'chi_tiet'],
  _Snapshot: ['khoa', 'ver', 'phan', 'json'],
  _HeThong: ['khoa', 'gia_tri']
};

/** Cột không bắt buộc (thiếu vẫn chạy). */
var OPTIONAL_COLS = {
  HocSinh: ['ngay_sinh', 'ten_cha', 'ten_me', 'ngay_rua_toi', 'noi_rua_toi', 'ngay_vao'],
  LichNamHoc: ['trang_thai', 'bai', 'ghi_chu'],
  GiaoAn: ['trang_thai'],
  SinhHoat: ['trang_thai'],
  TaiNguyen: ['trang_thai'],
  GioHoa: ['nguoi'],
  GLV: ['dien_thoai', 'dang_nhap_cuoi'],
  Lop: ['phong', 'hien_ten_glv']
};

/** Khoá chính (logic) của các tab cấu hình — dùng cho admin.upsert / admin.delete. */
var KEYS = {
  CauHinh: ['khoa'],
  Khoi: ['ma_khoi'],
  Lop: ['ma_lop'],
  GLV: ['ma_glv'],
  HocSinh: ['ma_hs'],
  LichNamHoc: ['ngay', 'loai', 'pham_vi'],
  LichLe: ['thu', 'gio'],
  BangTin: ['id'],
  YNguyen: ['id'],
  GiaoAn: ['id'],
  SinhHoat: ['id'],
  TaiNguyen: ['id']
};

/** Tab admin được sửa qua web. */
var ADMIN_TABS = ['CauHinh', 'Khoi', 'Lop', 'GLV', 'HocSinh', 'LichNamHoc', 'LichLe', 'BangTin', 'YNguyen', 'GiaoAn', 'SinhHoat', 'TaiNguyen'];

/** Tab cấu hình dùng để tính "dấu vân tay" (đổi là dựng lại snapshot). GiaoAn/SinhHoat đọc trực tiếp nên không cần. */
var CONFIG_TABS = ['CauHinh', 'Khoi', 'Lop', 'GLV', 'HocSinh', 'LichNamHoc', 'LichLe', 'BangTin', 'YNguyen', 'TaiNguyen'];
/** Cột của tab GLV không ảnh hưởng snapshot (bỏ khỏi dấu vân tay). */
var FP_SKIP_COLS = ['dang_nhap_cuoi', 'pin_hash', 'pin_salt', 'epoch', 'khoa'];

/** Cột định dạng văn bản thuần (@) để Sheets không tự đổi "2026-10-12" thành ngày, "0912…" thành số. */
var TEXT_COLS = ['khoa', 'gia_tri', 'ma_khoi', 'ma_lop', 'ma_glv', 'ma_hs', 'ma_qr', 'ma_ca_nhan', 'ma_doc', 'lop', 'dien_thoai',
  'ph_dt', 'ngay', 'ngay_bat_dau', 'ngay_ket_thuc', 'ngay_bi_tich', 'ngay_vao', 'ngay_sinh', 'ngay_rua_toi', 'het_han', 'thu',
  'gio', 'tuan', 'dot', 'diem', 'cid', 'pin_hash', 'pin_salt', 'lich_hoc', 'level_id', 'bai', 'id', 'ver', 'json', 'nguoi', 'tt',
  'buoi', 'cach', 'loai', 'loai_hoa'];

/** Cấu hình mặc định: [khoa, gia_tri, ghi_chu]. */
var CFG_DEFAULTS = [
  ['ten_xu', 'Giáo xứ (chưa đặt tên)', 'Tên giáo xứ / xứ đoàn hiển thị trong app'],
  ['nam_hoc', '2026-2027', 'Năm học hiện tại'],
  ['ngay_bat_dau', '2026-09-01', 'Ngày khai giảng (yyyy-mm-dd)'],
  ['ngay_ket_thuc', '2027-06-30', 'Ngày bế giảng (yyyy-mm-dd)'],
  ['cha_xu', '', 'Tên cha xứ (hiện trên chứng nhận)'],
  ['truong_ban', '', 'Trưởng ban giáo lý'],
  ['nguong_chuyen_can', '0.8', 'Tỉ lệ chuyên cần tối thiểu để "Đủ" (0–1)'],
  ['nguong_diem_tb', '5', 'Điểm trung bình tối thiểu'],
  ['nguong_le', '0.7', 'Tỉ lệ tham dự Thánh Lễ tối thiểu (0–1)'],
  ['trong_so_phep', '0.5', 'Vắng có phép được tính bằng bao nhiêu buổi có mặt (0–1)'],
  ['he_so_diem', 'mieng:1,15p:1,1t:2,hk:3', 'Hệ số các loại điểm'],
  ['canh_bao_vang', '3', 'Vắng liên tiếp bao nhiêu buổi thì nhắc GLV quan tâm'],
  ['phu_huynh_xem_diem', 'TRUE', 'Phụ huynh có xem được điểm của con không (TRUE/FALSE)'],
  ['qr_cua_nha_tho', 'FALSE', 'Bật điểm danh lễ bằng QR dán ở cửa nhà thờ'],
  ['le_buoc', '12-25,08-15,11-01', 'Các lễ buộc (MM-DD, cách nhau dấu phẩy)'],
  ['pwa_url', '', 'Địa chỉ bản web (PWA) cho iPhone, vd. https://xu-doan.github.io/hocgiaoly'],
  ['nguon_noi_dung', '', 'Nguồn cập nhật nội dung (jsDelivr)'],
  ['bible_url_template', '', 'Mẫu liên kết Kinh Thánh, vd. https://.../{ref}'],
  ['app_toi_thieu', '2.0.0', 'Phiên bản app tối thiểu được phép gửi dữ liệu'],
  ['lien_he', '', 'Liên hệ ban giáo lý (điện thoại / Zalo)'],
  ['xac_nhan_xoa', '', 'Cuối năm: gõ "XOA <nam_hoc>" (vd. XOA 2026-2027) rồi chạy ketThucNamHoc()']
];

var RETRYABLE = ['RATE_LIMITED', 'LOCK_TIMEOUT', 'QUOTA', 'SERVER', 'NETWORK'];
var FLOWER_KINDS = ['prayer', 'mass', 'sacrifice', 'deed', 'rosary', 'memorize', 'lesson'];
var ATT_TT = ['C', 'V', 'P', 'T'];
var ATT_BUOI = ['hoc', 'le', 'khac'];
var ATT_CACH = ['tay', 'qr', 'cua'];
var SCORE_LOAI = ['mieng', '15p', '1t', 'hk', 'hanh_kiem'];
var CONDUCT = ['T', 'K', 'TB', 'Y'];
var EVENT_KINDS = ['hoc', 'nghi', 'thi', 'le_trong', 'trai', 'bi_tich', 'han_nop', 'khac'];
var ACTIVITY_KINDS = ['tro_choi', 'bang_reo', 'cu_dieu', 'bai_hat'];
/** Trạng thái coi như "không còn hoạt động". */
var INACTIVE = ['xoa', 'an', 'dong', 'nghi', 'chuyen', 'khoa', 'ngung'];
/** Cột bí mật của GLV không bao giờ trả ra ngoài. */
var GLV_SECRET_COLS = ['pin_hash', 'pin_salt'];
var CROCKFORD = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
