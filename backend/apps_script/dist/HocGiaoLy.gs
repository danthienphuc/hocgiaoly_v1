// Học Giáo Lý — máy chủ Apps Script (bản gộp, sinh tự động từ src/ bởi tools/bundle.mjs — đừng sửa tay).
// Dán TOÀN BỘ file này vào một tệp mã (vd. Code.gs) trong trình soạn thảo Apps Script.

// ════════ 00_config.js ════════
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

// ════════ 10_util.js ════════
/** 10_util.js — tiện ích chung (thời gian, lỗi, chuỗi, ngày, tuần ISO). */

/** Bộ nhớ đệm trong MỘT lượt chạy (GAS tạo ngữ cảnh mới mỗi lượt; Node test gọi beginRequest_() để làm mới). */
var _MEMO = null;

function beginRequest_() {
  _MEMO = { tabs: {}, meta: {}, cfg: null, props: null };
}

function memo_() {
  if (!_MEMO) beginRequest_();
  return _MEMO;
}

function nowMs_() {
  return Date.now();
}

function nowDate_() {
  return new Date(nowMs_());
}

function fmt_(d, pattern) {
  return Utilities.formatDate(d, HGL.TZ, pattern);
}

function today_() {
  return fmt_(nowDate_(), 'yyyy-MM-dd');
}

function hourNow_() {
  return Number(fmt_(nowDate_(), 'H'));
}

/** Tạo lỗi có mã (trả về client trong body: {ok:false, err:{code,msg,retry}}). */
function err_(code, msg, retry) {
  var e = new Error(msg);
  e.hgl = { code: code, msg: msg };
  if (retry) e.hgl.retry = retry;
  return e;
}

function isErr_(e) {
  return !!(e && e.hgl && e.hgl.code);
}

function isDate_(v) {
  return Object.prototype.toString.call(v) === '[object Date]';
}

/** Chuỗi đã cắt khoảng trắng; null/undefined → ''. */
function s_(v) {
  if (v === null || v === undefined) return '';
  if (isDate_(v)) return fmt_(v, 'yyyy-MM-dd');
  return String(v).trim();
}

function truthy_(v) {
  if (v === true) return true;
  if (v === false || v === null || v === undefined) return false;
  return /^(true|1|x|có|co|yes|y)$/i.test(String(v).trim());
}

function clip_(v, n) {
  var s = s_(v);
  return s.length > n ? s.substring(0, n) : s;
}

function num_(v, d) {
  if (v === '' || v === null || v === undefined) return d;
  var n = Number(String(v).replace(',', '.'));
  return isNaN(n) ? d : n;
}

function parseJson_(s, d) {
  try {
    return JSON.parse(s);
  } catch (e) {
    return d;
  }
}

function has_(arr, v) {
  return arr.indexOf(v) >= 0;
}

function isActive_(row) {
  return !has_(INACTIVE, s_(row.trang_thai).toLowerCase());
}

function studentActive_(row) {
  var t = s_(row.trang_thai).toLowerCase();
  return t === '' || t === 'hoc';
}

function upper_(v) {
  return s_(v).toUpperCase();
}

function isLop_(v) {
  return /^[A-Z0-9]{2,8}$/.test(v);
}

// ───────────────────────── Ngày & tuần ─────────────────────────

function isYmd_(s) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return false;
  var p = s.split('-');
  var d = new Date(Date.UTC(+p[0], +p[1] - 1, +p[2]));
  return d.getUTCFullYear() === +p[0] && d.getUTCMonth() === +p[1] - 1 && d.getUTCDate() === +p[2];
}

/** Số ngày kể từ 1970-01-01 (UTC) của chuỗi yyyy-mm-dd. */
function ymdDays_(s) {
  var p = s.split('-');
  return Math.floor(Date.UTC(+p[0], +p[1] - 1, +p[2]) / 86400000);
}

function daysYmd_(n) {
  var d = new Date(n * 86400000);
  var y = d.getUTCFullYear(), m = d.getUTCMonth() + 1, dd = d.getUTCDate();
  return y + '-' + (m < 10 ? '0' : '') + m + '-' + (dd < 10 ? '0' : '') + dd;
}

function addDays_(ymd, n) {
  return daysYmd_(ymdDays_(ymd) + n);
}

/** Tuần ISO-8601 của một ngày: "2026-W42". */
function isoWeek_(ymd) {
  var days = ymdDays_(ymd);
  var dow = (new Date(days * 86400000).getUTCDay() + 6) % 7; // 0 = thứ Hai
  var thursday = days - dow + 3;
  var y = new Date(thursday * 86400000).getUTCFullYear();
  var jan1 = ymdDays_(y + '-01-01');
  var w = Math.floor((thursday - jan1) / 7) + 1;
  return y + '-W' + (w < 10 ? '0' : '') + w;
}

/** Thứ Hai của tuần ISO (số ngày kể từ 1970), null nếu sai dạng. */
function isoWeekMonday_(w) {
  var m = /^(\d{4})-W(\d{2})$/.exec(s_(w));
  if (!m) return null;
  var y = +m[1], n = +m[2];
  if (n < 1 || n > 53) return null;
  var jan4 = ymdDays_(y + '-01-04');
  var dow = (new Date(jan4 * 86400000).getUTCDay() + 6) % 7;
  return jan4 - dow + (n - 1) * 7;
}

/** So sánh phiên bản "2.1.0" > "2.0.9". */
function cmpVer_(a, b) {
  var x = s_(a).split('.'), y = s_(b).split('.');
  for (var i = 0; i < Math.max(x.length, y.length); i++) {
    var p = parseInt(x[i] || '0', 10) || 0, q = parseInt(y[i] || '0', 10) || 0;
    if (p !== q) return p < q ? -1 : 1;
  }
  return 0;
}

/** Thời điểm "mới nhất thắng": dùng giờ máy, trừ khi lệch giờ server > 48 giờ. */
function effTs_(row) {
  var ts = Number(row.ts) || 0;
  var tm = Number(row.ts_may) || 0;
  if (!tm || Math.abs(tm - ts) > HGL.CLOCK_SKEW_MS) return ts;
  return tm;
}

function newer_(a, b) {
  var ea = effTs_(a), eb = effTs_(b);
  if (ea !== eb) return ea > eb;
  return (Number(a.seq) || 0) > (Number(b.seq) || 0);
}

function sortBy_(arr, keyFn) {
  return arr.slice().sort(function (a, b) {
    var x = keyFn(a), y = keyFn(b);
    return x < y ? -1 : x > y ? 1 : 0;
  });
}

/** Chọn bản ghi mới nhất cho mỗi khoá logic. */
function latestBy_(rows, keyFn) {
  var out = {};
  for (var i = 0; i < rows.length; i++) {
    var r = rows[i];
    var k = keyFn(r);
    if (!out[k] || newer_(r, out[k])) out[k] = r;
  }
  return out;
}

// ════════ 20_crypto.js ════════
/**
 * 20_crypto.js — băm, HMAC, base64url, sinh mã ngẫu nhiên, PIN, token, niêm phong dữ liệu từng em.
 *
 * Mọi mảng byte bên trong là KHÔNG DẤU (0..255). Apps Script dùng byte CÓ DẤU (-128..127) nên chỉ đổi
 * ở ranh giới khi gọi Utilities (s8_ / u8_).
 *
 * Niêm phong (idea/13 §3) — phải khớp Dart (lib/core/sync/seal.dart) và vector Node (contract/seal_vectors.json):
 *   norm(code): viết hoa, bỏ '-'/khoảng trắng, O→0, I/L→1; ^[0-9A-HJKMNP-TV-Z]{12}$
 *   K(p)  = HMAC_SHA256(key=utf8(norm), msg="hgl1|"+p+"|"+ma_lop)
 *   id16  = hex(K("id"))[0..16]
 *   ks_i  = HMAC(K("enc"), nonce‖u32be(i)); ct = utf8(pt) XOR ks
 *   tag   = HMAC(K("mac"), nonce‖ct)[0..16]
 *   out   = "1."+b64url(nonce)+"."+b64url(ct)+"."+b64url(tag)   (b64url không có '=')
 */

var _RND_CTR = 0;

function u8_(arr) {
  var out = new Array(arr.length);
  for (var i = 0; i < arr.length; i++) out[i] = arr[i] & 255;
  return out;
}

function s8_(arr) {
  var out = new Array(arr.length);
  for (var i = 0; i < arr.length; i++) {
    var b = arr[i] & 255;
    out[i] = b > 127 ? b - 256 : b;
  }
  return out;
}

function utf8_(s) {
  return u8_(Utilities.newBlob(String(s)).getBytes());
}

function fromUtf8_(u) {
  return Utilities.newBlob(s8_(u)).getDataAsString('UTF-8');
}

function hmac_(keyU8, msgU8) {
  return u8_(Utilities.computeHmacSha256Signature(s8_(msgU8), s8_(keyU8)));
}

function sha256_(u) {
  return u8_(Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, s8_(u)));
}

function hex_(u) {
  var s = '';
  for (var i = 0; i < u.length; i++) s += (u[i] < 16 ? '0' : '') + u[i].toString(16);
  return s;
}

function sha256Hex_(text) {
  return hex_(sha256_(utf8_(text)));
}

function b64u_(u) {
  if (!u.length) return '';
  return Utilities.base64EncodeWebSafe(s8_(u)).replace(/=+$/, '');
}

function unb64u_(s) {
  s = String(s || '');
  if (!/^[A-Za-z0-9_-]*$/.test(s)) throw err_('BAD_REQUEST', 'Dữ liệu base64 không hợp lệ.');
  if (!s.length) return [];
  while (s.length % 4) s += '=';
  return u8_(Utilities.base64DecodeWebSafe(s));
}

/** So sánh chuỗi thời gian hằng (tránh dò từng ký tự). */
function safeEq_(a, b) {
  a = String(a);
  b = String(b);
  if (a.length !== b.length) return false;
  var r = 0;
  for (var i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
}

/** Byte ngẫu nhiên: Utilities.getUuid() dùng SecureRandom của Java; băm lại cho đều. */
function randomBytes_(n) {
  var out = [];
  while (out.length < n) {
    _RND_CTR++;
    out = out.concat(sha256_(utf8_(Utilities.getUuid() + '|' + Utilities.getUuid() + '|' + _RND_CTR + '|' + nowMs_())));
  }
  return out.slice(0, n);
}

/** Mã Crockford ngẫu nhiên n ký tự (5 bit/ký tự; 256 chia hết cho 32 nên không lệch). */
function randomCode_(n) {
  var b = randomBytes_(n), s = '';
  for (var i = 0; i < n; i++) s += CROCKFORD.charAt(b[i] & 31);
  return s;
}

function randomDigits_(n) {
  var s = '';
  while (s.length < n) {
    var b = randomBytes_(16);
    for (var i = 0; i < b.length && s.length < n; i++) if (b[i] < 250) s += String(b[i] % 10);
  }
  return s;
}

function newSecret_() {
  return b64u_(randomBytes_(32));
}

function newId_(prefix) {
  return prefix + randomCode_(8).toLowerCase();
}

// ───────────────────────── PIN ─────────────────────────

/** pin_hash = sha256^500(pin_salt|pin|PEPPER), hex. */
function hashPin_(salt, pin, pepper) {
  var x = sha256_(utf8_(salt + '|' + pin + '|' + pepper));
  for (var i = 1; i < HGL.PIN_ITER; i++) x = sha256_(x);
  return hex_(x);
}

function isWeakPin_(pin) {
  if (!/^\d{6}$/.test(pin)) return true;
  if (/^(\d)\1{5}$/.test(pin)) return true;
  var bad = ['123456', '654321', '012345', '543210', '123123', '112233', '121212', '696969', '000111'];
  return has_(bad, pin);
}

// ───────────────────────── Token ─────────────────────────

/** Token không trạng thái: b64url(JSON{m,r,e,x}) + "." + b64url(HMAC(SECRET, phần đầu))[0..32]. */
function signToken_(payload, secret) {
  var pb = b64u_(utf8_(JSON.stringify(payload)));
  var sig = b64u_(hmac_(utf8_(secret), utf8_(pb))).substring(0, 32);
  return pb + '.' + sig;
}

/** Trả về payload hoặc null nếu chữ ký sai / hỏng. */
function openToken_(tok, secret) {
  var parts = String(tok || '').split('.');
  if (parts.length !== 2 || !parts[0] || !parts[1]) return null;
  var sig = b64u_(hmac_(utf8_(secret), utf8_(parts[0]))).substring(0, 32);
  if (!safeEq_(sig, parts[1])) return null;
  try {
    return JSON.parse(fromUtf8_(unb64u_(parts[0])));
  } catch (e) {
    return null;
  }
}

// ───────────────────────── Niêm phong ─────────────────────────

function normCode_(code) {
  var s = String(code === null || code === undefined ? '' : code).toUpperCase()
    .replace(/[-\s]/g, '').replace(/O/g, '0').replace(/[IL]/g, '1');
  return /^[0-9A-HJKMNP-TV-Z]{12}$/.test(s) ? s : null;
}

/** Chuẩn hoá mã đọc của lớp (6 ký tự Crockford). */
function normDoc_(code) {
  var s = String(code === null || code === undefined ? '' : code).toUpperCase()
    .replace(/[-\s]/g, '').replace(/O/g, '0').replace(/[IL]/g, '1');
  return /^[0-9A-HJKMNP-TV-Z]{6}$/.test(s) ? s : null;
}

function sealKey_(norm, p, lop) {
  return hmac_(utf8_(norm), utf8_('hgl1|' + p + '|' + lop));
}

function id16_(norm, lop) {
  return hex_(sealKey_(norm, 'id', lop)).substring(0, 16);
}

function u32be_(i) {
  return [(i >>> 24) & 255, (i >>> 16) & 255, (i >>> 8) & 255, i & 255];
}

function sealXor_(kEnc, nonce, data) {
  var out = new Array(data.length);
  for (var i = 0; i * 32 < data.length; i++) {
    var ks = hmac_(kEnc, nonce.concat(u32be_(i)));
    for (var j = 0; j < 32 && i * 32 + j < data.length; j++) out[i * 32 + j] = data[i * 32 + j] ^ ks[j];
  }
  return out;
}

/** Niêm phong chuỗi pt bằng mã cá nhân đã chuẩn hoá. nonce (12 byte) chỉ truyền khi kiểm thử. */
function seal_(norm, lop, pt, nonce) {
  nonce = nonce || randomBytes_(12);
  var ct = sealXor_(sealKey_(norm, 'enc', lop), nonce, utf8_(pt));
  var tag = hmac_(sealKey_(norm, 'mac', lop), nonce.concat(ct)).slice(0, 16);
  return '1.' + b64u_(nonce) + '.' + b64u_(ct) + '.' + b64u_(tag);
}

/** Mở niêm phong (dùng trong kiểm thử / chẩn đoán). null nếu sai mã hoặc dữ liệu bị sửa. */
function unseal_(norm, lop, sealed) {
  var p = String(sealed || '').split('.');
  if (p.length !== 4 || p[0] !== '1') return null;
  try {
    var nonce = unb64u_(p[1]), ct = unb64u_(p[2]), tag = unb64u_(p[3]);
    if (nonce.length !== 12 || tag.length !== 16) return null;
    var want = hmac_(sealKey_(norm, 'mac', lop), nonce.concat(ct)).slice(0, 16);
    if (!safeEq_(hex_(want), hex_(tag))) return null;
    return fromUtf8_(sealXor_(sealKey_(norm, 'enc', lop), nonce, ct));
  } catch (e) {
    return null;
  }
}

/** Mã QR cửa nhà thờ theo tháng: HGL1|M|<yyyymm>|<6 ký tự>. */
function doorCode_(yyyymm, secret) {
  return b64u_(hmac_(utf8_(secret), utf8_('door|' + yyyymm))).substring(0, 6);
}

// ════════ 30_store.js ════════
/**
 * 30_store.js — đọc/ghi Sheet theo TÊN cột (hàng 1), Script Properties, CacheService, cấu hình.
 * Ghi luôn dạng văn bản ("'" + chuỗi) để Sheets không tự đổi kiểu và để chặn chèn công thức (=, +, -, @).
 */

function ss_() {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  if (!ss) throw err_('SETUP_REQUIRED', 'Script phải được gắn với Google Sheet (Tiện ích mở rộng → Apps Script).');
  return ss;
}

function requiredCols_(name) {
  var opt = OPTIONAL_COLS[name] || [];
  return (TABS[name] || []).filter(function (c) { return !has_(opt, c); });
}

/** Chỉ đọc hàng tiêu đề: {sheet, headers, idx}. */
function tabMeta_(name) {
  var m = memo_();
  if (m.meta[name]) return m.meta[name];
  var sh = ss_().getSheetByName(name);
  if (!sh) throw err_('SETUP_REQUIRED', 'Thiếu tab "' + name + '". Hãy chạy caiDatLanDau() trong trình soạn thảo Apps Script.');
  var lc = sh.getLastColumn();
  var headers = lc >= 1 ? sh.getRange(1, 1, 1, lc).getValues()[0].map(function (h) { return s_(h).toLowerCase(); }) : [];
  var idx = {};
  for (var i = 0; i < headers.length; i++) if (headers[i] && idx[headers[i]] === undefined) idx[headers[i]] = i;
  var req = requiredCols_(name);
  for (var j = 0; j < req.length; j++) {
    if (idx[req[j]] === undefined) {
      throw err_('SETUP_REQUIRED', 'Tab "' + name + '" thiếu cột "' + req[j] + '" ở hàng 1. Chạy kiemTraCauHinh() để xem chi tiết.');
    }
  }
  var t = { name: name, sheet: sh, headers: headers, idx: idx };
  m.meta[name] = t;
  return t;
}

/** Chuẩn hoá giá trị ô khi đọc (Date → "yyyy-mm-dd" hoặc "HH:mm"; chuỗi cắt khoảng trắng). */
function readCell_(v, col) {
  if (isDate_(v)) {
    if (col === 'gio' || v.getFullYear() < 1901) return fmt_(v, 'HH:mm');
    return fmt_(v, 'yyyy-MM-dd');
  }
  if (typeof v === 'string') return col === 'json' ? v : v.trim();
  return v;
}

/** Giá trị ghi xuống ô: chuỗi luôn có "'" đứng trước để giữ nguyên văn bản. */
function writeCell_(v) {
  if (v === null || v === undefined) return '';
  if (typeof v === 'number' || typeof v === 'boolean') return v;
  if (isDate_(v)) return fmt_(v, 'yyyy-MM-dd');
  var s = String(v);
  return s === '' ? '' : "'" + s;
}

/** Đọc cả tab: {sheet, headers, idx, rows:[{_r: số hàng, cột: giá trị}]}. Bỏ hàng trống. */
function readTab_(name) {
  var m = memo_();
  if (m.tabs[name]) return m.tabs[name];
  var t = tabMeta_(name);
  var sh = t.sheet;
  var lr = sh.getLastRow(), lc = t.headers.length;
  var values = lr >= 2 && lc >= 1 ? sh.getRange(2, 1, lr - 1, lc).getValues() : [];
  var rows = [];
  for (var r = 0; r < values.length; r++) {
    var line = values[r], o = { _r: r + 2 }, empty = true;
    for (var c = 0; c < lc; c++) {
      var h = t.headers[c];
      if (!h || o.hasOwnProperty(h)) continue;
      var v = readCell_(line[c], h);
      if (v !== '' && v !== null && v !== undefined) empty = false;
      o[h] = v === null || v === undefined ? '' : v;
    }
    if (!empty) rows.push(o);
  }
  var res = { name: name, sheet: sh, headers: t.headers, idx: t.idx, rows: rows };
  m.tabs[name] = res;
  return res;
}

function invalidate_(name) {
  var m = memo_();
  delete m.tabs[name];
  if (name === 'CauHinh') m.cfg = null;
}

function rowValues_(headers, obj, base) {
  var out = [];
  for (var i = 0; i < headers.length; i++) {
    var h = headers[i];
    if (h && obj.hasOwnProperty(h)) out.push(writeCell_(obj[h]));
    else out.push(base ? base[i] : '');
  }
  return out;
}

/** Thêm nhiều hàng (một lệnh setValues). */
function appendRows_(name, objs) {
  if (!objs || !objs.length) return;
  var t = tabMeta_(name);
  var vals = objs.map(function (o) { return rowValues_(t.headers, o, null); });
  var start = t.sheet.getLastRow() + 1;
  t.sheet.getRange(start, 1, vals.length, t.headers.length).setValues(vals);
  invalidate_(name);
}

/** Ghi đè một số cột của hàng r (giữ nguyên các cột khác, kể cả cột admin tự thêm). */
function updateRow_(name, r, obj) {
  var t = tabMeta_(name);
  var range = t.sheet.getRange(r, 1, 1, t.headers.length);
  var base = range.getValues()[0].map(function (v, i) {
    // Giữ nguyên giá trị cũ, nhưng chuỗi cũ cũng phải ghi lại dạng văn bản.
    return typeof v === 'string' && v !== '' ? "'" + v : isDate_(v) ? readCell_(v, t.headers[i]) : v;
  });
  range.setValues([rowValues_(t.headers, obj, base)]);
  invalidate_(name);
}

/** Tìm hàng theo khoá logic. */
function findRow_(tab, keyCols, keyVals) {
  for (var i = 0; i < tab.rows.length; i++) {
    var r = tab.rows[i], ok = true;
    for (var k = 0; k < keyCols.length; k++) {
      if (s_(r[keyCols[k]]).toUpperCase() !== s_(keyVals[k]).toUpperCase()) { ok = false; break; }
    }
    if (ok) return r;
  }
  return null;
}

/** Ghi lại toàn bộ nội dung (trừ tiêu đề) của một tab — chỉ dùng cho tab hệ thống. */
function rewriteTab_(name, objs) {
  var t = tabMeta_(name);
  var sh = t.sheet;
  var lr = sh.getLastRow();
  if (lr >= 2) sh.getRange(2, 1, lr - 1, Math.max(t.headers.length, sh.getLastColumn())).clearContent();
  appendRowsAt_(t, 2, objs);
  invalidate_(name);
}

function appendRowsAt_(t, start, objs) {
  if (!objs.length) return;
  var vals = objs.map(function (o) { return rowValues_(t.headers, o, null); });
  t.sheet.getRange(start, 1, vals.length, t.headers.length).setValues(vals);
}

/** Xoá hết dữ liệu (giữ hàng tiêu đề). Dùng clearContent vì Sheets không cho xoá mọi hàng không cố định. */
function clearTab_(name) {
  var t = tabMeta_(name);
  var lr = t.sheet.getLastRow();
  if (lr >= 2) t.sheet.getRange(2, 1, lr - 1, Math.max(1, t.sheet.getLastColumn())).clearContent();
  invalidate_(name);
}

// ───────────────────────── Script Properties ─────────────────────────

function props_() {
  return PropertiesService.getScriptProperties();
}

function getProp_(k, d) {
  var v = props_().getProperty(k);
  return v === null || v === undefined ? (d === undefined ? null : d) : v;
}

function setProp_(k, v) {
  props_().setProperty(k, String(v));
}

function isSetup_() {
  return !!getProp_('SECRET') && !!getProp_('PEPPER');
}

function secret_() {
  var s = getProp_('SECRET');
  if (!s) throw err_('SETUP_REQUIRED', 'Máy chủ chưa cài đặt. Admin cần chạy caiDatLanDau() trong trình soạn thảo Apps Script.');
  return s;
}

function seqNow_() {
  return Number(getProp_('SEQ', '0')) || 0;
}

/** Đánh dấu lớp cần dựng lại snapshot ('*' = tất cả). */
function markDirty_(lops) {
  var cur = getProp_('DIRTY', '');
  var set = {};
  cur.split(',').forEach(function (x) { if (x) set[x] = 1; });
  (Array.isArray(lops) ? lops : [lops]).forEach(function (x) { if (x) set[x] = 1; });
  setProp_('DIRTY', Object.keys(set).sort().join(','));
}

function bumpClassVer_(lop, seq) {
  setProp_('CV_' + lop, seq);
}

function bumpCfgVer_() {
  setProp_('CFGV', (Number(getProp_('CFGV', '1')) || 1) + 1);
}

function classVer_(lop) {
  return (getProp_('CV_' + lop, '0')) + '.' + getProp_('CFGV', '1');
}

// ───────────────────────── Cache ─────────────────────────

function cache_() {
  return CacheService.getScriptCache();
}

/** Đếm số lần trong cửa sổ thời gian (xấp xỉ, đủ cho chống lạm dụng). */
function bump_(key, ttl) {
  var c = cache_();
  var n = (Number(c.get(key)) || 0) + 1;
  c.put(key, String(n), ttl);
  return n;
}

function rate_(key, max, windowS, msg) {
  var n = bump_('rl:' + key, windowS);
  if (n > max) throw err_('RATE_LIMITED', msg || 'Gửi quá nhiều yêu cầu, thử lại sau ít phút.', windowS);
}

// ───────────────────────── Cấu hình ─────────────────────────

function cfg_() {
  var m = memo_();
  if (m.cfg) return m.cfg;
  var out = {};
  for (var i = 0; i < CFG_DEFAULTS.length; i++) out[CFG_DEFAULTS[i][0]] = CFG_DEFAULTS[i][1];
  var t = readTab_('CauHinh');
  for (var j = 0; j < t.rows.length; j++) {
    var k = s_(t.rows[j].khoa);
    if (k) out[k] = s_(t.rows[j].gia_tri);
  }
  m.cfg = out;
  return out;
}

function cfgNum_(k, d) {
  return num_(cfg_()[k], d);
}

function cfgBool_(k) {
  return truthy_(cfg_()[k]);
}

/** Hệ số điểm "mieng:1,15p:1,1t:2,hk:3" → {mieng:1,...}. */
function weights_() {
  var out = {};
  s_(cfg_().he_so_diem).split(',').forEach(function (p) {
    var kv = p.split(':');
    if (kv.length === 2 && kv[0].trim()) out[kv[0].trim()] = num_(kv[1], 1);
  });
  return out;
}

// ───────────────────────── Nhật ký ─────────────────────────

/** Ghi NhatKy (KHÔNG BAO GIỜ ghi PIN, mã cá nhân, tên trẻ). */
function log_(muc, action, actor, detail) {
  try {
    var sh = ss_().getSheetByName('NhatKy');
    if (!sh) return;
    sh.appendRow([nowMs_(), muc, action, writeCell_(clip_(actor, 40)), writeCell_(clip_(detail, 500))]);
    invalidate_('NhatKy');
  } catch (e) {
    // Không để lỗi ghi nhật ký làm hỏng yêu cầu.
  }
}

function trimLog_() {
  var sh = ss_().getSheetByName('NhatKy');
  if (!sh) return;
  var extra = sh.getLastRow() - 1 - HGL.LOG_MAX;
  if (extra > 0) sh.deleteRows(2, extra);
  invalidate_('NhatKy');
}

/** Ghi một ô (không đọc lại cả hàng). */
function setCell_(name, r, col, v) {
  var t = tabMeta_(name);
  if (t.idx[col] === undefined) return;
  t.sheet.getRange(r, t.idx[col] + 1).setValue(writeCell_(v));
  invalidate_(name);
}

/** Chạy fn trong ScriptLock ngắn; bận quá LOCK_MS → LOCK_TIMEOUT (client tự gửi lại). */
function withLock_(fn) {
  var lock = LockService.getScriptLock();
  if (!lock.tryLock(HGL.LOCK_MS)) throw err_('LOCK_TIMEOUT', 'Máy chủ đang bận, sẽ tự gửi lại sau giây lát.', 5);
  try {
    return fn();
  } finally {
    lock.releaseLock();
  }
}

// ════════ 40_auth.js ════════
/**
 * 40_auth.js — đăng nhập GLV (mã + PIN 6 số), token không trạng thái, quyền theo lớp.
 * Vai trò: admin (mọi lớp) · glv (chỉ các lớp trong cột `lop`) · phụ huynh không đăng nhập.
 */

function glvRow_(ma) {
  return findRow_(readTab_('GLV'), ['ma_glv'], [upper_(ma)]);
}

function isAdminRow_(row) {
  return s_(row.vai_tro).toLowerCase() === 'admin';
}

function activeClasses_() {
  return readTab_('Lop').rows.filter(function (r) { return isActive_(r) && isLop_(upper_(r.ma_lop)); });
}

function classRow_(lop) {
  return findRow_(readTab_('Lop'), ['ma_lop'], [lop]);
}

/** Các lớp GLV được phép (admin: mọi lớp đang hoạt động). */
function glvClasses_(row) {
  if (isAdminRow_(row)) return activeClasses_().map(function (c) { return upper_(c.ma_lop); });
  return s_(row.lop).toUpperCase().split(/[,;\s]+/).filter(function (x) { return isLop_(x); });
}

function glvName_(row) {
  return (s_(row.ten_thanh) + ' ' + s_(row.ho_ten)).trim();
}

function meOut_(row) {
  return { ma: upper_(row.ma_glv), ten: glvName_(row), vaiTro: isAdminRow_(row) ? 'admin' : 'glv', lop: glvClasses_(row) };
}

function issueToken_(row) {
  var x = Math.floor(nowMs_() / 1000) + HGL.TOKEN_DAYS * 86400;
  var payload = { m: upper_(row.ma_glv), r: isAdminRow_(row) ? 'admin' : 'glv', e: Number(row.epoch) || 0, x: x };
  return { token: signToken_(payload, secret_()), exp: x * 1000 };
}

/** Kiểm token trong body (t). Trả về ngữ cảnh người gọi {m, admin, lops, row, nt?}. */
function auth_(req) {
  var tok = s_(req.t);
  if (!tok) throw err_('AUTH_REQUIRED', 'Cần đăng nhập giáo lý viên.');
  var p = openToken_(tok, secret_());
  if (!p || !p.m) throw err_('AUTH_REVOKED', 'Phiên đăng nhập không còn hiệu lực. Vui lòng đăng nhập lại.');
  if (Number(p.x) * 1000 < nowMs_()) throw err_('AUTH_EXPIRED', 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.');
  var row = glvRow_(p.m);
  if (!row || !isActive_(row) || truthy_(row.khoa)) {
    throw err_('AUTH_REVOKED', 'Tài khoản đã bị khoá hoặc ngừng hoạt động. Liên hệ admin xứ đoàn.');
  }
  if ((Number(row.epoch) || 0) !== (Number(p.e) || 0)) {
    throw err_('AUTH_REVOKED', 'Phiên đăng nhập đã bị thu hồi. Vui lòng đăng nhập lại.');
  }
  var me = { m: upper_(row.ma_glv), admin: isAdminRow_(row), lops: glvClasses_(row), row: row };
  if (Number(p.x) * 1000 - nowMs_() < HGL.TOKEN_REFRESH_DAYS * 86400000) me.nt = issueToken_(row).token;
  return me;
}

function requireAdmin_(me) {
  if (!me.admin) throw err_('FORBIDDEN', 'Chức năng này chỉ dành cho admin xứ đoàn.');
}

/** Lớp phải tồn tại và thuộc quyền người gọi. */
function requireClass_(me, lop) {
  lop = upper_(lop);
  if (!isLop_(lop)) throw err_('VALIDATION', 'Mã lớp không hợp lệ.');
  if (!me.admin && !has_(me.lops, lop)) throw err_('FORBIDDEN', 'Bạn không phụ trách lớp ' + lop + '.');
  var row = classRow_(lop);
  if (!row || !isActive_(row)) throw err_('NOT_FOUND', 'Không tìm thấy lớp ' + lop + '.');
  return row;
}

/** Đếm sai PIN theo ngày (lưu bền trong Script Properties — cache chỉ giữ tối đa 6 giờ). */
function bumpDailyFail_(ma) {
  var k = 'PFD_' + ma, d = today_();
  var cur = s_(getProp_(k, '')).split(':');
  var n = cur[0] === d ? (Number(cur[1]) || 0) + 1 : 1;
  setProp_(k, d + ':' + n);
  return n;
}

function login_(p) {
  var ma = upper_(p.ma), pin = s_(p.pin);
  if (!/^[A-Z0-9_-]{2,20}$/.test(ma)) throw err_('VALIDATION', 'Mã giáo lý viên không hợp lệ.');
  if (!/^\d{6}$/.test(pin)) throw err_('VALIDATION', 'Mã PIN gồm đúng 6 chữ số.');
  rate_('login:' + ma, HGL.LOGIN_PER_MIN, 60, 'Đăng nhập quá nhiều lần, thử lại sau 1 phút.');
  var c = cache_();
  if ((Number(c.get('pf:' + ma)) || 0) >= HGL.PIN_FAIL_MAX) {
    throw err_('RATE_LIMITED', 'Nhập sai PIN quá nhiều lần. Vui lòng thử lại sau 15 phút.', HGL.PIN_FAIL_WINDOW_S);
  }
  var row = glvRow_(ma);
  if (row && truthy_(row.khoa)) {
    throw err_('FORBIDDEN', 'Tài khoản đang bị khoá vì nhập sai PIN nhiều lần. Nhờ admin xứ đoàn đặt lại PIN.');
  }
  var pepper = getProp_('PEPPER', '');
  var ok = false;
  if (row && isActive_(row) && s_(row.pin_hash)) {
    ok = safeEq_(hashPin_(s_(row.pin_salt), pin, pepper), s_(row.pin_hash).toLowerCase());
  } else {
    hashPin_('x', pin, pepper); // giữ thời gian phản hồi như nhau
  }
  if (!ok) {
    var f = bump_('pf:' + ma, HGL.PIN_FAIL_WINDOW_S);
    if (row) {
      var day = bumpDailyFail_(ma);
      if (day >= HGL.PIN_FAIL_DAY_MAX) {
        withLock_(function () { setCell_('GLV', row._r, 'khoa', true); });
        log_('canh_bao', 'auth.lock', ma, 'Sai PIN ' + day + ' lần trong ngày — đã khoá tài khoản');
        throw err_('FORBIDDEN', 'Tài khoản đã bị khoá vì nhập sai PIN quá nhiều lần. Nhờ admin xứ đoàn đặt lại PIN.');
      }
    }
    var left = Math.max(0, HGL.PIN_FAIL_MAX - f);
    if (left === 0) throw err_('RATE_LIMITED', 'Nhập sai PIN quá nhiều lần. Vui lòng thử lại sau 15 phút.', HGL.PIN_FAIL_WINDOW_S);
    throw err_('AUTH_REQUIRED', 'Mã giáo lý viên hoặc PIN chưa đúng. Còn ' + left + ' lần thử.');
  }
  c.remove('pf:' + ma);
  setCell_('GLV', row._r, 'dang_nhap_cuoi', fmt_(nowDate_(), 'yyyy-MM-dd HH:mm'));
  log_('info', 'auth.login', ma, clip_(p.device, 60));
  var t = issueToken_(row);
  var cfg = cfg_();
  return { token: t.token, exp: t.exp, me: meOut_(row), tenXu: cfg.ten_xu, namHoc: cfg.nam_hoc };
}

function changePin_(me, p) {
  var oldPin = s_(p.old), np = s_(p['new']);
  if (!/^\d{6}$/.test(np)) throw err_('VALIDATION', 'PIN mới gồm đúng 6 chữ số.');
  if (isWeakPin_(np)) throw err_('VALIDATION', 'PIN mới quá dễ đoán (vd. 123456, 111111). Hãy chọn PIN khác.');
  if (oldPin === np) throw err_('VALIDATION', 'PIN mới phải khác PIN cũ.');
  var pepper = getProp_('PEPPER', '');
  if (!safeEq_(hashPin_(s_(me.row.pin_salt), oldPin, pepper), s_(me.row.pin_hash).toLowerCase())) {
    bump_('pf:' + me.m, HGL.PIN_FAIL_WINDOW_S);
    throw err_('VALIDATION', 'PIN hiện tại chưa đúng.');
  }
  var row = withLock_(function () {
    invalidate_('GLV');
    var r = glvRow_(me.m);
    var salt = randomCode_(16);
    updateRow_('GLV', r._r, { pin_salt: salt, pin_hash: hashPin_(salt, np, pepper), epoch: (Number(r.epoch) || 0) + 1 });
    invalidate_('GLV');
    return glvRow_(me.m);
  });
  log_('info', 'auth.changePin', me.m, 'Đổi PIN — các máy khác phải đăng nhập lại');
  me.nt = null;
  return issueToken_(row);
}

// ════════ 50_public.js ════════
/**
 * 50_public.js — action công khai (không đăng nhập): ping, pub, snap (GET) · basket.add, mass.checkin (POST ẩn danh).
 * Học sinh/phụ huynh chỉ ĐỌC snapshot đã dựng sẵn (CacheService) → gần như không tốn quota.
 */

function ping_() {
  var cfg = cfg_();
  return { ten_xu: cfg.ten_xu, nam_hoc: cfg.nam_hoc, schema: HGL.SCHEMA, api: HGL.API, app_toi_thieu: cfg.app_toi_thieu };
}

/** "TS2A-K7M2QX" → {lop:'TS2A', doc:'K7M2QX'}. */
function parseClassCode_(c) {
  var s = s_(c).toUpperCase().replace(/\s+/g, '');
  var i = s.lastIndexOf('-');
  var lop = i > 0 ? s.substring(0, i) : '';
  var doc = i > 0 ? normDoc_(s.substring(i + 1)) : null;
  if (!isLop_(lop) || !doc) throw err_('VALIDATION', 'Mã lớp không đúng dạng (ví dụ: TS2A-K7M2QX).');
  return { lop: lop, doc: doc };
}

function docKey_(lop, doc) {
  return sha256Hex_('doc|' + lop + '|' + doc).substring(0, 16);
}

function badClassCode_(lop) {
  rate_('badc:' + lop, HGL.BAD_CLASS_CODE_PER_HOUR, 3600, 'Nhập sai mã lớp quá nhiều lần, thử lại sau 1 giờ.');
  return err_('NOT_FOUND', 'Mã lớp không đúng, đã được đổi, hoặc dữ liệu lớp chưa sẵn sàng. Xin phiếu liên kết mới từ giáo lý viên.');
}

/** Lớp đang hoạt động và mã đọc khớp (dùng cho action ghi ẩn danh). */
function checkClassCode_(c) {
  var cc = parseClassCode_(c);
  var row = classRow_(cc.lop);
  if (!row || !isActive_(row) || !safeEq_(normDoc_(row.ma_doc) || '-', cc.doc)) throw badClassCode_(cc.lop);
  return cc;
}

function isCid_(cid) {
  return /^[A-Za-z0-9_-]{8,40}$/.test(cid);
}

function pub_(params) {
  var meta = ensureSnapshots_();
  var m = meta.pub;
  if (params.v && m && params.v === m.ver) return { nm: true };
  return { raw: snapGet_('pub', meta) };
}

function snap_(params) {
  var cc = parseClassCode_(params.c);
  var meta = ensureSnapshots_();
  var m = meta['c:' + cc.lop];
  if (!m || !safeEq_(m.dk, docKey_(cc.lop, cc.doc))) throw badClassCode_(cc.lop);
  if (params.v && params.v === m.ver) return { nm: true };
  return { raw: snapGet_('c:' + cc.lop, meta) };
}

/** Giỏ hoa của lớp (#99): ẩn danh, chỉ số đếm theo loại hoa; cộng dồn, bỏ trùng theo cid. */
function basketAdd_(p) {
  var cc = checkClassCode_(p.c);
  var cid = s_(p.cid);
  if (!isCid_(cid)) throw err_('BAD_REQUEST', 'Thiếu mã thao tác (cid).');
  var mon = isoWeekMonday_(p.tuan);
  var cur = isoWeekMonday_(isoWeek_(today_()));
  if (mon === null || mon < cur - 7 || mon > cur + 7) throw err_('VALIDATION', 'Tuần góp hoa không hợp lệ (chỉ tuần này hoặc tuần trước).');
  var counts = p.counts || {};
  var rows = [];
  for (var k in counts) {
    if (!counts.hasOwnProperty(k)) continue;
    if (!has_(FLOWER_KINDS, k)) throw err_('VALIDATION', 'Loại hoa không hợp lệ: ' + clip_(k, 20));
    var n = Math.floor(num_(counts[k], -1));
    if (n < 0 || n > HGL.BASKET_MAX_PER_KIND) throw err_('VALIDATION', 'Số hoa mỗi loại từ 0 đến ' + HGL.BASKET_MAX_PER_KIND + '.');
    if (n > 0) rows.push({ loai_hoa: k, so: n });
  }
  if (!rows.length) throw err_('VALIDATION', 'Chưa có bông hoa nào để góp.');
  var g = s_(p.g);
  if (!/^[A-Za-z0-9]{6,24}$/.test(g)) g = '';
  var c = cache_();
  var done = c.get('cid:' + cid);
  if (done) return { seq: Number(done), dup: true };
  rate_('basket:' + cc.lop, HGL.BASKET_PER_HOUR, 3600);
  return withLock_(function () {
    var again = c.get('cid:' + cid);
    if (again) return { seq: Number(again), dup: true };
    var seq = seqNow_() + 1, ts = nowMs_();
    appendRows_('GioHoa', rows.map(function (r) {
      return { seq: seq, ts: ts, cid: cid, ma_lop: cc.lop, tuan: s_(p.tuan), loai_hoa: r.loai_hoa, so: r.so, nguoi: g };
    }));
    setProp_('SEQ', seq);
    markDirty_(cc.lop);
    bumpClassVer_(cc.lop, seq);
    c.put('cid:' + cid, String(seq), HGL.CID_TTL_S);
    return { seq: seq };
  });
}

/** proof = hex(HMAC(K("chk"), ngay + "|" + door))[0..32] — chứng minh biết mã cá nhân (id16 là công khai trong snapshot). */
function checkinProof_(norm, lop, ngay, door) {
  return hex_(hmac_(sealKey_(norm, 'chk', lop), utf8_(ngay + '|' + door))).substring(0, 32);
}

/** Điểm danh lễ bằng QR dán ở cửa nhà thờ (tuỳ chọn, CauHinh.qr_cua_nha_tho = TRUE). */
function massCheckin_(p) {
  if (!cfgBool_('qr_cua_nha_tho')) throw err_('FORBIDDEN', 'Giáo xứ chưa bật điểm danh lễ bằng mã QR ở cửa nhà thờ.');
  var cc = checkClassCode_(p.c);
  var ngay = s_(p.ngay);
  if (!isYmd_(ngay) || Math.abs(ymdDays_(ngay) - ymdDays_(today_())) > 1) throw err_('VALIDATION', 'Chỉ điểm danh lễ được trong ngày.');
  var door = s_(p.door);
  var parts = door.split('|');
  if (parts.length === 4 && parts[0] === 'HGL1' && parts[1] === 'M') door = parts[3];
  var month = ngay.substring(0, 4) + ngay.substring(5, 7);
  if (!safeEq_(door, doorCode_(month, secret_()))) throw err_('VALIDATION', 'Mã QR ở cửa nhà thờ không đúng hoặc đã hết hạn tháng này.');
  var id = s_(p.id16).toLowerCase();
  if (!/^[0-9a-f]{16}$/.test(id)) throw err_('VALIDATION', 'Thiếu mã học sinh.');
  var cid = s_(p.cid);
  if (!isCid_(cid)) throw err_('BAD_REQUEST', 'Thiếu mã thao tác (cid).');
  var hs = readTab_('HocSinh').rows;
  var found = null;
  for (var i = 0; i < hs.length && !found; i++) {
    var r = hs[i];
    if (upper_(r.ma_lop) !== cc.lop || !studentActive_(r)) continue;
    var norm = normCode_(r.ma_ca_nhan);
    if (norm && id16_(norm, cc.lop) === id) found = { row: r, norm: norm };
  }
  if (!found || !safeEq_(s_(p.proof).toLowerCase(), checkinProof_(found.norm, cc.lop, ngay, door))) {
    throw err_('NOT_FOUND', 'Không xác nhận được học sinh. Hãy liên kết lại bằng phiếu của lớp.');
  }
  var c = cache_();
  var key = 'mc:' + cc.lop + ':' + ngay + ':' + upper_(found.row.ma_hs);
  var done = c.get(key) || c.get('cid:' + cid);
  if (done) return { seq: Number(done), dup: true };
  rate_('mass:' + cc.lop, HGL.BASKET_PER_HOUR, 3600);
  return withLock_(function () {
    var seq = seqNow_() + 1, ts = nowMs_();
    appendRows_('DiemDanh', [{
      seq: seq, ts: ts, cid: cid, ma_lop: cc.lop, ngay: ngay, buoi: 'le', ma_hs: upper_(found.row.ma_hs), tt: 'C', cach: 'cua',
      ma_glv: '', ts_may: ts
    }]);
    setProp_('SEQ', seq);
    markDirty_(cc.lop);
    bumpClassVer_(cc.lop, seq);
    c.put(key, String(seq), HGL.CID_TTL_S);
    c.put('cid:' + cid, String(seq), HGL.CID_TTL_S);
    return { seq: seq };
  });
}

// ════════ 51_teacher.js ════════
/**
 * 51_teacher.js — action của giáo lý viên: teacher.pull, teacher.shared, teacher.linkSlips, batch (ghi chỉ-thêm).
 * GLV chỉ đọc/ghi các lớp trong cột `lop` của mình (admin: mọi lớp). Op sai → VALIDATION riêng, không hỏng cả lô.
 */

// ───────────────────────── Đọc dữ liệu dùng chung ─────────────────────────

/** Tên để sắp xếp kiểu Việt: tên gọi (từ cuối) trước, rồi cả họ tên. */
function nameKey_(hoTen) {
  var parts = s_(hoTen).split(/\s+/);
  return (parts[parts.length - 1] || '') + ' ' + s_(hoTen);
}

function sortStudents_(rows) {
  return rows.slice().sort(function (a, b) {
    var x = nameKey_(a.ho_ten), y = nameKey_(b.ho_ten);
    var c = x.localeCompare(y, 'vi');
    return c !== 0 ? c : s_(a.ma_hs) < s_(b.ma_hs) ? -1 : 1;
  });
}

function studentsByLop_() {
  var out = {};
  readTab_('HocSinh').rows.forEach(function (r) {
    var lop = upper_(r.ma_lop);
    if (!lop || s_(r.trang_thai).toLowerCase() === 'xoa') return;
    (out[lop] = out[lop] || []).push(r);
  });
  return out;
}

/** Điểm danh mới nhất theo (ma_lop, ngay, buoi, ma_hs); bỏ bản ghi đã xoá (tt rỗng). */
function latestAtt_(lop) {
  var rows = readTab_('DiemDanh').rows;
  if (lop) rows = rows.filter(function (r) { return upper_(r.ma_lop) === lop; });
  var m = latestBy_(rows, function (r) {
    return upper_(r.ma_lop) + '|' + s_(r.ngay) + '|' + s_(r.buoi).toLowerCase() + '|' + upper_(r.ma_hs);
  });
  var out = [];
  for (var k in m) if (m.hasOwnProperty(k) && s_(m[k].tt)) out.push(m[k]);
  return sortBy_(out, function (r) { return s_(r.ngay) + '|' + s_(r.buoi) + '|' + upper_(r.ma_hs); });
}

/** Điểm mới nhất theo (ma_lop, ma_hs, loai, dot); bỏ điểm đã xoá (diem rỗng). */
function latestScores_(lop) {
  var rows = readTab_('Diem').rows;
  if (lop) rows = rows.filter(function (r) { return upper_(r.ma_lop) === lop; });
  var m = latestBy_(rows, function (r) {
    return upper_(r.ma_lop) + '|' + upper_(r.ma_hs) + '|' + s_(r.loai).toLowerCase() + '|' + s_(r.dot);
  });
  var out = [];
  for (var k in m) if (m.hasOwnProperty(k) && s_(m[k].diem) !== '') out.push(m[k]);
  return sortBy_(out, function (r) {
    return upper_(r.ma_hs) + '|' + SCORE_LOAI.indexOf(s_(r.loai).toLowerCase()) + '|' + s_(r.dot);
  });
}

function eventOut_(r) {
  return { ngay: s_(r.ngay), loai: s_(r.loai), tieu_de: s_(r.tieu_de), pham_vi: s_(r.pham_vi) || 'all', bai: s_(r.bai), ghi_chu: s_(r.ghi_chu) };
}

/** Sự kiện lịch năm học theo phạm vi: 'all' và/hoặc khối, lớp. */
function eventsFor_(scopes) {
  return sortBy_(readTab_('LichNamHoc').rows.filter(function (r) {
    if (!isActive_(r) || !isYmd_(s_(r.ngay))) return false;
    var sc = upper_(r.pham_vi) || 'ALL';
    return has_(scopes, sc);
  }), function (r) { return s_(r.ngay) + s_(r.loai); }).map(eventOut_);
}

function intentionsOf_(lop, includeExpired) {
  var today = today_();
  return sortBy_(readTab_('YNguyen').rows.filter(function (r) {
    if (upper_(r.ma_lop) !== lop || !isActive_(r)) return false;
    var hh = s_(r.het_han);
    return includeExpired || !hh || hh >= today;
  }), function (r) { return s_(r.ngay) + s_(r.id); }).reverse().map(function (r) {
    return { id: s_(r.id), ngay: s_(r.ngay), noi_dung: s_(r.noi_dung), het_han: s_(r.het_han) };
  });
}

function teachersOf_(lop) {
  return readTab_('GLV').rows.filter(function (g) {
    return isActive_(g) && !isAdminRow_(g) && has_(glvClasses_(g), lop);
  }).map(glvName_);
}

function classOut_(row, withTeachers) {
  var lop = upper_(row.ma_lop);
  var o = {
    ma: lop, ten: s_(row.ten_lop), ma_khoi: upper_(row.ma_khoi), level_id: s_(row.level_id), lich_hoc: s_(row.lich_hoc),
    phong: s_(row.phong), ngay_bi_tich: s_(row.ngay_bi_tich)
  };
  if (withTeachers) o.glv = teachersOf_(lop).join(', ');
  return o;
}

function teacherCfg_() {
  var c = cfg_();
  return {
    ngay_bat_dau: c.ngay_bat_dau, ngay_ket_thuc: c.ngay_ket_thuc, nguong_chuyen_can: cfgNum_('nguong_chuyen_can', 0.8),
    nguong_diem_tb: cfgNum_('nguong_diem_tb', 5), nguong_le: cfgNum_('nguong_le', 0.7), trong_so_phep: cfgNum_('trong_so_phep', 0.5),
    he_so_diem: s_(c.he_so_diem), canh_bao_vang: cfgNum_('canh_bao_vang', 3), phu_huynh_xem_diem: cfgBool_('phu_huynh_xem_diem'),
    le_buoc: s_(c.le_buoc).split(',').map(function (x) { return x.trim(); }).filter(String)
  };
}

// ───────────────────────── teacher.pull ─────────────────────────

function teacherPull_(me, p) {
  var lop = upper_(p.lop);
  var row = requireClass_(me, lop);
  var ver = classVer_(lop);
  if (p.v && s_(p.v) === ver) return { nm: true };
  var key = 'pull:' + me.m + ':' + lop;
  var c = cache_();
  var last = Number(c.get(key)) || 0;
  var gap = p.fresh ? HGL.PULL_FRESH_MIN_S : HGL.PULL_MIN_S;
  var wait = Math.ceil((last + gap * 1000 - nowMs_()) / 1000);
  if (last && wait > 0) throw err_('RATE_LIMITED', 'Vừa tải dữ liệu lớp xong, thử lại sau ' + wait + ' giây.', wait);
  c.put(key, String(nowMs_()), Math.max(gap, 1));
  var hs = sortStudents_((studentsByLop_()[lop] || []));
  var khoi = upper_(row.ma_khoi);
  return {
    ver: ver,
    lop: classOut_(row, true),
    hs: hs.map(function (r) {
      return {
        ma_hs: upper_(r.ma_hs), ten_thanh: s_(r.ten_thanh), ho_ten: s_(r.ho_ten), nam_sinh: s_(r.nam_sinh), ma_qr: upper_(r.ma_qr),
        ph_ten: s_(r.ph_ten), ph_dt: s_(r.ph_dt), trang_thai: s_(r.trang_thai) || 'hoc'
      };
    }),
    att: latestAtt_(lop).map(function (r) {
      return [s_(r.ngay), s_(r.buoi).toLowerCase(), upper_(r.ma_hs), upper_(r.tt), s_(r.cach) || 'tay', effTs_(r)];
    }),
    diem: latestScores_(lop).map(function (r) {
      return [upper_(r.ma_hs), s_(r.loai).toLowerCase(), s_(r.dot), s_(r.diem), s_(r.ghi_chu), effTs_(r)];
    }),
    yNguyen: intentionsOf_(lop, false),
    lich: eventsFor_(['ALL', khoi, lop]),
    cfg: teacherCfg_(),
    gioHoa: basketFor_(lop, basketRows_())
  };
}

// ───────────────────────── teacher.shared ─────────────────────────

function planOut_(r, me) {
  return {
    id: s_(r.id), level_id: s_(r.level_id), bai: s_(r.bai), tieu_de: s_(r.tieu_de), buoc: parseJson_(s_(r.buoc_json) || 'null', null),
    link: s_(r.link), tac_gia: upper_(r.tac_gia), ngay: s_(r.ngay), chia_se: truthy_(r.chia_se), duyet: truthy_(r.duyet),
    cua_toi: upper_(r.tac_gia) === me.m
  };
}

function activityOut_(r, me) {
  return {
    id: s_(r.id), loai: s_(r.loai), ten: s_(r.ten), lua_tuoi: s_(r.lua_tuoi), chu_de: s_(r.chu_de), mo_ta: s_(r.mo_ta),
    link: s_(r.link), duyet: truthy_(r.duyet), cua_toi: upper_(r.tac_gia) === me.m
  };
}

function mediaOut_(r) {
  return { id: s_(r.id), bai: s_(r.bai), loai: s_(r.loai) || 'youtube', ma: s_(r.ma), tieu_de: s_(r.tieu_de), lua_tuoi: s_(r.lua_tuoi) };
}

function teacherShared_(me, p) {
  var ga = readTab_('GiaoAn').rows.filter(function (r) {
    return isActive_(r) && ((truthy_(r.chia_se) && truthy_(r.duyet)) || upper_(r.tac_gia) === me.m);
  });
  var sh = readTab_('SinhHoat').rows.filter(function (r) {
    return isActive_(r) && (truthy_(r.duyet) || upper_(r.tac_gia) === me.m);
  });
  var tn = readTab_('TaiNguyen').rows.filter(function (r) { return isActive_(r) && truthy_(r.duyet); });
  var body = {
    giaoAn: ga.map(function (r) { return planOut_(r, me); }),
    sinhHoat: sh.map(function (r) { return activityOut_(r, me); }),
    taiNguyen: tn.map(mediaOut_)
  };
  var ver = sha256Hex_(JSON.stringify(body)).substring(0, 12);
  if (p.v && s_(p.v) === ver) return { nm: true };
  return { ver: ver, giaoAn: body.giaoAn, sinhHoat: body.sinhHoat, taiNguyen: body.taiNguyen };
}

// ───────────────────────── teacher.linkSlips ─────────────────────────

/** Bộ mã đã dùng (để mã mới không trùng). */
function usedCodes_(col) {
  var set = {};
  readTab_('HocSinh').rows.forEach(function (r) { var v = upper_(r[col]); if (v) set[v] = 1; });
  return set;
}

function uniqueCode_(n, used) {
  for (var i = 0; i < 50; i++) {
    var c = randomCode_(n);
    if (!used[c]) {
      used[c] = 1;
      return c;
    }
  }
  throw err_('SERVER', 'Không sinh được mã mới, thử lại.');
}

/** Bảo đảm lớp có ma_doc và từng em có ma_qr, ma_ca_nhan (trong khoá). Trả về các em đang học. */
function ensureClassCodes_(lop) {
  invalidate_('Lop');
  invalidate_('HocSinh');
  var lr = classRow_(lop);
  var doc = normDoc_(lr.ma_doc);
  if (!doc) {
    doc = randomCode_(6);
    setCell_('Lop', lr._r, 'ma_doc', doc);
    markDirty_(lop);
  }
  var usedQr = usedCodes_('ma_qr'), usedPc = usedCodes_('ma_ca_nhan');
  var hs = readTab_('HocSinh').rows.filter(function (r) { return upper_(r.ma_lop) === lop && studentActive_(r); });
  var changed = false;
  hs.forEach(function (r) {
    var patch = {};
    if (!normCode_(r.ma_ca_nhan)) patch.ma_ca_nhan = uniqueCode_(12, usedPc);
    if (!/^[0-9A-Z]{5}$/.test(upper_(r.ma_qr))) patch.ma_qr = uniqueCode_(5, usedQr);
    if (patch.ma_ca_nhan || patch.ma_qr) {
      updateRow_('HocSinh', r._r, patch);
      if (patch.ma_ca_nhan) r.ma_ca_nhan = patch.ma_ca_nhan;
      if (patch.ma_qr) r.ma_qr = patch.ma_qr;
      changed = true;
    }
  });
  if (changed) {
    markDirty_(lop);
    bumpCfgVer_();
  }
  return { doc: doc, rows: hs, lopRow: lr };
}

function linkSlips_(me, p) {
  var lop = upper_(p.lop);
  requireClass_(me, lop);
  var res = withLock_(function () { return ensureClassCodes_(lop); });
  log_('info', 'teacher.linkSlips', me.m, lop + ': in ' + res.rows.length + ' phiếu liên kết');
  return {
    lop: lop,
    code: lop + '-' + res.doc,
    tenLop: s_(res.lopRow.ten_lop),
    tenXu: cfg_().ten_xu,
    slips: sortStudents_(res.rows).map(function (r) {
      return { ma_hs: upper_(r.ma_hs), ten: (s_(r.ten_thanh) + ' ' + s_(r.ho_ten)).trim(), ma_ca_nhan: normCode_(r.ma_ca_nhan), ma_qr: upper_(r.ma_qr) };
    })
  };
}

// ───────────────────────── batch ─────────────────────────

function checkDay_(ngay, ctx) {
  if (!isYmd_(ngay)) throw err_('VALIDATION', 'Ngày không hợp lệ: ' + clip_(ngay, 20));
  var d = ymdDays_(ngay);
  if (d < ctx.from || d > ctx.to) throw err_('VALIDATION', 'Ngày ' + ngay + ' nằm ngoài năm học.');
  if (d > ctx.today + 1) throw err_('VALIDATION', 'Không ghi cho ngày trong tương lai (' + ngay + ').');
}

function inClass_(ctx, lop, hs) {
  if (!ctx.members[lop]) {
    var set = {};
    (ctx.byLop()[lop] || []).forEach(function (r) { set[upper_(r.ma_hs)] = 1; });
    ctx.members[lop] = set;
  }
  return !!ctx.members[lop][hs];
}

function items_(p) {
  var items = p.items;
  if (!Array.isArray(items) || !items.length) throw err_('VALIDATION', 'Danh sách trống.');
  if (items.length > HGL.ITEMS_MAX) throw err_('VALIDATION', 'Tối đa ' + HGL.ITEMS_MAX + ' dòng mỗi thao tác.');
  return items;
}

function normScore_(loai, v) {
  var s = s_(v).toUpperCase();
  if (s === '') return '';
  if (loai === 'hanh_kiem') {
    if (!has_(CONDUCT, s)) throw err_('VALIDATION', 'Hạnh kiểm chỉ nhận T, K, TB, Y.');
    return s;
  }
  var n = Number(s.replace(',', '.'));
  if (isNaN(n) || n < 0 || n > 10) throw err_('VALIDATION', 'Điểm phải từ 0 đến 10.');
  return String(Math.round(n * 100) / 100);
}

/** Kiểm một op, trả về kế hoạch ghi (chưa ghi gì). */
function planOp_(me, op, ctx) {
  var p = op.p || {};
  var a = s_(op.a);
  var lop;
  if (a === 'att.put') {
    lop = upper_(p.lop);
    requireClass_(me, lop);
    var ngay = s_(p.ngay);
    checkDay_(ngay, ctx);
    var buoi = s_(p.buoi || 'hoc').toLowerCase();
    if (!has_(ATT_BUOI, buoi)) throw err_('VALIDATION', 'Buổi phải là hoc, le hoặc khac.');
    var seen = {}, rows = [];
    items_(p).forEach(function (it) {
      var hs = upper_(it && it.hs);
      if (!inClass_(ctx, lop, hs)) throw err_('VALIDATION', 'Học sinh ' + clip_(hs, 12) + ' không thuộc lớp ' + lop + '.');
      var tt = upper_(it.tt);
      if (tt !== '' && !has_(ATT_TT, tt)) throw err_('VALIDATION', 'Trạng thái điểm danh chỉ nhận C, V, P, T.');
      var cach = s_(it.cach || 'tay').toLowerCase();
      if (!has_(ATT_CACH, cach)) cach = 'tay';
      seen[hs] = { ma_lop: lop, ngay: ngay, buoi: buoi, ma_hs: hs, tt: tt, cach: cach, ma_glv: me.m };
    });
    for (var k in seen) if (seen.hasOwnProperty(k)) rows.push(seen[k]);
    return { lop: lop, tab: 'DiemDanh', rows: rows };
  }
  if (a === 'score.put') {
    lop = upper_(p.lop);
    requireClass_(me, lop);
    var srows = [];
    items_(p).forEach(function (it) {
      var hs = upper_(it && it.hs);
      if (!inClass_(ctx, lop, hs)) throw err_('VALIDATION', 'Học sinh ' + clip_(hs, 12) + ' không thuộc lớp ' + lop + '.');
      var loai = s_(it.loai).toLowerCase();
      if (!has_(SCORE_LOAI, loai)) throw err_('VALIDATION', 'Loại điểm không hợp lệ: ' + clip_(loai, 12));
      var dot = clip_(it.dot, 20);
      if (!dot) throw err_('VALIDATION', 'Thiếu đợt / ngày của cột điểm.');
      srows.push({ ma_lop: lop, ma_hs: hs, loai: loai, dot: dot, diem: normScore_(loai, it.diem), ghi_chu: clip_(it.ghiChu, 200), ma_glv: me.m });
    });
    return { lop: lop, tab: 'Diem', rows: srows };
  }
  if (a === 'intention.put' || a === 'intention.del') {
    lop = upper_(p.lop);
    requireClass_(me, lop);
    var id = s_(p.id);
    if (a === 'intention.del' || id) {
      if (!/^[A-Za-z0-9_-]{3,40}$/.test(id)) throw err_('VALIDATION', 'Mã ý nguyện không hợp lệ.');
    } else {
      id = newId_('yn');
    }
    var guard = function (ex) { return upper_(ex.ma_lop) === lop; };
    if (a === 'intention.del') return { lop: lop, upsert: { tab: 'YNguyen', id: id, row: { trang_thai: 'xoa' }, guard: guard, mustExist: true } };
    var nd = clip_(p.noiDung, 300);
    if (!nd) throw err_('VALIDATION', 'Ý nguyện chưa có nội dung.');
    var ng = s_(p.ngay) || today_();
    if (!isYmd_(ng)) throw err_('VALIDATION', 'Ngày không hợp lệ.');
    var hh = s_(p.hetHan);
    if (hh && !isYmd_(hh)) throw err_('VALIDATION', 'Ngày hết hạn không hợp lệ.');
    return {
      lop: lop, upsert: {
        tab: 'YNguyen', id: id, guard: guard,
        row: { id: id, ma_lop: lop, ngay: ng, noi_dung: nd, het_han: hh, tac_gia: me.m, trang_thai: 'hien' }
      }
    };
  }
  if (a === 'plan.put') {
    var pid = s_(p.id) || newId_('ga');
    if (!/^[A-Za-z0-9_-]{3,40}$/.test(pid)) throw err_('VALIDATION', 'Mã giáo án không hợp lệ.');
    var title = clip_(p.tieuDe, 200);
    if (!title) throw err_('VALIDATION', 'Giáo án chưa có tiêu đề.');
    var steps = JSON.stringify(p.buoc === undefined ? null : p.buoc);
    if (steps.length > 40000) throw err_('VALIDATION', 'Giáo án quá dài.');
    return {
      lop: '', shared: true, upsert: {
        tab: 'GiaoAn', id: pid, guard: function (ex) { return me.admin || upper_(ex.tac_gia) === me.m; },
        row: {
          id: pid, level_id: clip_(p.levelId, 20), bai: clip_(p.bai, 40), tieu_de: title, buoc_json: steps, link: clip_(p.link, 500),
          tac_gia: me.m, ngay: today_(), chia_se: !!p.chiaSe, duyet: me.admin ? truthy_(p.duyet) : false, trang_thai: 'hien'
        }
      }
    };
  }
  if (a === 'activity.put') {
    var aid = s_(p.id) || newId_('sh');
    if (!/^[A-Za-z0-9_-]{3,40}$/.test(aid)) throw err_('VALIDATION', 'Mã sinh hoạt không hợp lệ.');
    var ten = clip_(p.ten, 200);
    if (!ten) throw err_('VALIDATION', 'Sinh hoạt chưa có tên.');
    var loai2 = s_(p.loai).toLowerCase();
    if (!has_(ACTIVITY_KINDS, loai2)) throw err_('VALIDATION', 'Loại sinh hoạt chỉ nhận tro_choi, bang_reo, cu_dieu, bai_hat.');
    return {
      lop: '', shared: true, upsert: {
        tab: 'SinhHoat', id: aid, guard: function (ex) { return me.admin || upper_(ex.tac_gia) === me.m; },
        row: {
          id: aid, loai: loai2, ten: ten, lua_tuoi: clip_(p.luaTuoi, 40), chu_de: clip_(p.chuDe, 200), mo_ta: clip_(p.moTa, 4000),
          link: clip_(p.link, 500), tac_gia: me.m, duyet: me.admin ? truthy_(p.duyet) : false, trang_thai: 'hien'
        }
      }
    };
  }
  throw err_('BAD_REQUEST', 'Thao tác không hỗ trợ: ' + clip_(a, 30));
}

function batch_(me, p) {
  var ops = p.ops;
  if (!Array.isArray(ops)) throw err_('BAD_REQUEST', 'Thiếu danh sách ops.');
  if (ops.length > HGL.BATCH_MAX) throw err_('BAD_REQUEST', 'Mỗi lô tối đa ' + HGL.BATCH_MAX + ' thay đổi.');
  var cfg = cfg_();
  var byLop = null;
  var ctx = {
    from: isYmd_(s_(cfg.ngay_bat_dau)) ? ymdDays_(s_(cfg.ngay_bat_dau)) - HGL.DATE_SLACK_DAYS : -1e9,
    to: isYmd_(s_(cfg.ngay_ket_thuc)) ? ymdDays_(s_(cfg.ngay_ket_thuc)) + HGL.DATE_SLACK_DAYS : 1e9,
    today: ymdDays_(today_()),
    members: {},
    byLop: function () { return byLop || (byLop = studentsByLop_()); }
  };
  var c = cache_();
  var results = new Array(ops.length);
  var plans = [];
  var seen = {};
  var keys = [];
  ops.forEach(function (op) { if (op && isCid_(s_(op.cid))) keys.push('cid:' + s_(op.cid)); });
  var known = keys.length ? c.getAll(keys) : {};
  ops.forEach(function (op, i) {
    var cid = s_(op && op.cid);
    if (!op || !isCid_(cid)) {
      results[i] = { cid: cid, ok: false, err: { code: 'BAD_REQUEST', msg: 'Thiếu mã thao tác (cid).' } };
      return;
    }
    if (known['cid:' + cid] || seen[cid]) {
      results[i] = { cid: cid, ok: true, dup: true };
      if (known['cid:' + cid]) results[i].seq = Number(known['cid:' + cid]);
      return;
    }
    seen[cid] = 1;
    try {
      var plan = planOp_(me, op, ctx);
      plan.i = i;
      plan.cid = cid;
      var tsm = Number(op.ts);
      plan.tsMay = isFinite(tsm) && tsm > 0 ? tsm : 0;
      plans.push(plan);
    } catch (ex) {
      if (!isErr_(ex)) throw ex;
      results[i] = { cid: cid, ok: false, err: ex.hgl };
    }
  });
  if (plans.length) {
    withLock_(function () {
      // Kiểm lại cid trong khoá (hai máy gửi trùng cùng lúc).
      var again = c.getAll(plans.map(function (pl) { return 'cid:' + pl.cid; }));
      var seq = seqNow_(), ts = nowMs_();
      var appends = {}, dirty = {}, shared = false, cidPut = {};
      plans.forEach(function (pl) {
        if (again['cid:' + pl.cid]) {
          results[pl.i] = { cid: pl.cid, ok: true, dup: true, seq: Number(again['cid:' + pl.cid]) };
          return;
        }
        if (pl.upsert) {
          var u = pl.upsert;
          invalidate_(u.tab);
          var ex = findRow_(readTab_(u.tab), ['id'], [u.id]);
          if (ex && u.guard && !u.guard(ex)) {
            results[pl.i] = { cid: pl.cid, ok: false, err: { code: 'FORBIDDEN', msg: 'Bạn không được sửa mục này.' } };
            return;
          }
          if (!ex && u.mustExist) {
            results[pl.i] = { cid: pl.cid, ok: false, err: { code: 'NOT_FOUND', msg: 'Không tìm thấy mục cần xoá.' } };
            return;
          }
          seq++;
          if (ex) updateRow_(u.tab, ex._r, u.row);
          else appendRows_(u.tab, [u.row]);
        } else {
          seq++;
          var list = appends[pl.tab] = appends[pl.tab] || [];
          pl.rows.forEach(function (r) {
            r.seq = seq;
            r.ts = ts;
            r.cid = pl.cid;
            r.ts_may = pl.tsMay || ts;
            list.push(r);
          });
        }
        if (pl.lop) dirty[pl.lop] = seq;
        if (pl.shared) shared = true;
        cidPut['cid:' + pl.cid] = String(seq);
        results[pl.i] = { cid: pl.cid, ok: true, seq: seq };
      });
      for (var tab in appends) if (appends.hasOwnProperty(tab)) appendRows_(tab, appends[tab]);
      setProp_('SEQ', seq);
      var lops = Object.keys(dirty);
      if (lops.length) markDirty_(lops);
      lops.forEach(function (l) { bumpClassVer_(l, dirty[l]); });
      if (shared) setProp_('SHV', seq);
      if (Object.keys(cidPut).length) c.putAll(cidPut, HGL.CID_TTL_S);
    });
  }
  return { results: results };
}

// ════════ 52_admin.js ════════
/**
 * 52_admin.js — action của admin xứ đoàn: admin.pull, admin.upsert, admin.delete (xoá mềm), admin.importStudents,
 * admin.genCodes, admin.rotateClassKey, admin.resetPin, admin.rebuild, admin.health, admin.makeViews.
 * Xoá dữ liệu cuối năm KHÔNG mở qua web — chỉ chạy ketThucNamHoc() trong trình soạn thảo.
 */

function rowOut_(r, hide) {
  var o = {};
  for (var k in r) {
    if (!r.hasOwnProperty(k) || k === '_r' || !k) continue;
    if (hide && has_(hide, k)) continue;
    o[k] = r[k];
  }
  return o;
}

/** Tóm tắt từng em cho xét điều kiện: a (chuỗi điểm danh theo buổi của lớp), m (ngày dự lễ), s (điểm), hk. */
function studentSummaries_() {
  var att = latestAtt_(null), sc = latestScores_(null);
  var sessions = {}, byStudent = {};
  att.forEach(function (r) {
    var lop = upper_(r.ma_lop), hs = upper_(r.ma_hs), b = s_(r.buoi).toLowerCase();
    var st = byStudent[hs] = byStudent[hs] || { att: {}, m: [], s: [], hk: '', hkTs: 0, lop: lop };
    if (b === 'hoc') {
      (sessions[lop] = sessions[lop] || {})[s_(r.ngay)] = 1;
      st.att[lop + '|' + s_(r.ngay)] = upper_(r.tt);
    } else if (b === 'le' && (upper_(r.tt) === 'C' || upper_(r.tt) === 'T')) {
      st.m.push(s_(r.ngay));
    }
  });
  sc.forEach(function (r) {
    var hs = upper_(r.ma_hs);
    var st = byStudent[hs] = byStudent[hs] || { att: {}, m: [], s: [], hk: '', hkTs: 0, lop: upper_(r.ma_lop) };
    var loai = s_(r.loai).toLowerCase();
    if (loai === 'hanh_kiem') {
      if (effTs_(r) >= st.hkTs) {
        st.hk = s_(r.diem);
        st.hkTs = effTs_(r);
      }
    } else {
      st.s.push([loai, s_(r.dot), Number(r.diem)]);
    }
  });
  var buoi = {};
  for (var lop in sessions) if (sessions.hasOwnProperty(lop)) buoi[lop] = Object.keys(sessions[lop]).sort();
  return { buoi: buoi, byStudent: byStudent };
}

function attString_(dates, lop, attMap) {
  var s = '';
  for (var i = 0; i < dates.length; i++) s += attMap[lop + '|' + dates[i]] || '-';
  return s;
}

function adminPull_(me) {
  requireAdmin_(me);
  var cfg = cfg_();
  var sum = studentSummaries_();
  var hs = readTab_('HocSinh').rows.filter(function (r) { return s_(r.trang_thai).toLowerCase() !== 'xoa'; });
  var tk = {};
  hs.forEach(function (r) {
    var id = upper_(r.ma_hs), lop = upper_(r.ma_lop);
    var st = sum.byStudent[id] || { att: {}, m: [], s: [], hk: '' };
    tk[id] = { a: attString_(sum.buoi[lop] || [], lop, st.att), m: st.m.sort(), s: st.s, hk: st.hk };
  });
  function rows(tab, hide) {
    return readTab_(tab).rows.filter(function (r) { return s_(r.trang_thai).toLowerCase() !== 'xoa'; })
      .map(function (r) { return rowOut_(r, hide); });
  }
  return {
    cauHinh: cfg,
    khoi: rows('Khoi'),
    lop: rows('Lop'),
    glv: rows('GLV', GLV_SECRET_COLS),
    hocSinh: hs.map(function (r) { return rowOut_(r); }),
    lichNamHoc: rows('LichNamHoc'),
    lichLe: rows('LichLe'),
    bangTin: rows('BangTin'),
    yNguyen: rows('YNguyen'),
    giaoAn: rows('GiaoAn'),
    sinhHoat: rows('SinhHoat'),
    taiNguyen: rows('TaiNguyen'),
    buoi: sum.buoi,
    tk: tk
  };
}

// ───────────────────────── upsert / delete ─────────────────────────

function keyVals_(tab, obj) {
  return KEYS[tab].map(function (k) {
    var v = s_(obj[k]);
    return k.indexOf('ma_') === 0 ? v.toUpperCase() : v;
  });
}

function cleanRow_(tab, row) {
  var out = {};
  for (var k in row) {
    if (!row.hasOwnProperty(k)) continue;
    var key = s_(k).toLowerCase();
    if (!/^[a-z0-9_]{1,40}$/.test(key) || key === '_r') continue;
    var v = row[k];
    if (typeof v === 'boolean' || typeof v === 'number') out[key] = v;
    else out[key] = clip_(v, key === 'noi_dung' || key === 'buoc_json' || key === 'mo_ta' ? 40000 : 2000);
  }
  if (tab === 'GLV') {
    delete out.pin_hash;
    delete out.pin_salt;
    delete out.epoch;
  }
  if (tab === 'HocSinh') delete out.ma_ca_nhan;
  if (tab === 'CauHinh' && out.khoa === 'xac_nhan_xoa') throw err_('FORBIDDEN', 'Xác nhận xoá dữ liệu cuối năm chỉ sửa trực tiếp trong Sheet.');
  ['ma_lop', 'ma_khoi', 'ma_glv', 'ma_hs', 'ma_qr', 'ma_doc', 'lop'].forEach(function (k) {
    if (out[k] !== undefined && typeof out[k] === 'string') out[k] = out[k].toUpperCase();
  });
  ['ngay', 'het_han', 'ngay_bi_tich', 'ngay_vao', 'ngay_sinh', 'ngay_rua_toi'].forEach(function (k) {
    if (out[k] && !isYmd_(s_(out[k]))) throw err_('VALIDATION', 'Cột ' + k + ' phải có dạng yyyy-mm-dd.');
  });
  if (out.ma_lop !== undefined && tab === 'Lop' && !isLop_(out.ma_lop)) throw err_('VALIDATION', 'Mã lớp gồm 2–8 chữ in hoa / số (vd. TS2A).');
  if (tab === 'Lop' && out.ma_doc !== undefined && out.ma_doc !== '') {
    var d = normDoc_(out.ma_doc);
    if (!d) throw err_('VALIDATION', 'Mã đọc của lớp gồm 6 ký tự (chữ/số, không có I, L, O, U).');
    out.ma_doc = d;
  }
  return out;
}

function adminUpsert_(me, p) {
  requireAdmin_(me);
  var tab = s_(p.tab);
  if (!has_(ADMIN_TABS, tab)) throw err_('BAD_REQUEST', 'Không sửa được tab ' + clip_(tab, 30) + ' qua app.');
  var rows = p.rows;
  if (!Array.isArray(rows) || !rows.length) throw err_('VALIDATION', 'Danh sách trống.');
  if (rows.length > 500) throw err_('VALIDATION', 'Tối đa 500 dòng mỗi lần.');
  var clean = rows.map(function (r) { return cleanRow_(tab, r || {}); });
  var created = [];
  withLock_(function () {
    invalidate_(tab);
    var t = readTab_(tab);
    var usedQr = tab === 'HocSinh' ? usedCodes_('ma_qr') : null;
    var usedPc = tab === 'HocSinh' ? usedCodes_('ma_ca_nhan') : null;
    var usedHs = tab === 'HocSinh' ? usedCodes_('ma_hs') : null;
    var appends = [];
    clean.forEach(function (r) {
      if (KEYS[tab].length === 1 && KEYS[tab][0] === 'id' && !r.id) r.id = newId_(tab.substring(0, 2).toLowerCase());
      if (tab === 'HocSinh' && !r.ma_hs) r.ma_hs = 'HS' + uniqueCode_(5, usedHs);
      var kv = keyVals_(tab, r);
      kv.forEach(function (v, i) { if (!v) throw err_('VALIDATION', 'Thiếu cột khoá "' + KEYS[tab][i] + '".'); });
      var ex = findRow_(t, KEYS[tab], kv);
      if (ex) {
        if (tab === 'GLV' && r.vai_tro !== undefined && s_(r.vai_tro).toLowerCase() !== s_(ex.vai_tro).toLowerCase()) {
          r.epoch = (Number(ex.epoch) || 0) + 1;
        }
        updateRow_(tab, ex._r, r);
        return;
      }
      var info = {};
      if (tab === 'GLV') {
        var pin = randomDigits_(6);
        r.pin_salt = randomCode_(16);
        r.pin_hash = hashPin_(r.pin_salt, pin, getProp_('PEPPER', ''));
        r.epoch = 0;
        r.vai_tro = s_(r.vai_tro).toLowerCase() === 'admin' ? 'admin' : 'glv';
        if (!r.trang_thai) r.trang_thai = 'hoat_dong';
        info = { ma_glv: r.ma_glv, pin: pin };
      } else if (tab === 'HocSinh') {
        if (!r.ma_lop || !classRow_(r.ma_lop)) throw err_('VALIDATION', 'Học sinh phải thuộc một lớp có trong tab Lop.');
        r.ma_ca_nhan = uniqueCode_(12, usedPc);
        if (!r.ma_qr) r.ma_qr = uniqueCode_(5, usedQr);
        if (!r.trang_thai) r.trang_thai = 'hoc';
        if (!r.ngay_vao) r.ngay_vao = today_();
        info = { ma_hs: r.ma_hs, ma_qr: r.ma_qr, ma_ca_nhan: r.ma_ca_nhan };
      } else if (tab === 'Lop') {
        if (!r.ma_doc) r.ma_doc = randomCode_(6);
        if (!r.trang_thai) r.trang_thai = 'mo';
        info = { ma_lop: r.ma_lop, code: r.ma_lop + '-' + r.ma_doc };
      } else {
        info = { key: kv.join('|') };
      }
      appends.push(r);
      created.push(info);
    });
    appendRows_(tab, appends);
    markDirty_('*');
    bumpCfgVer_();
  });
  log_('info', 'admin.upsert', me.m, tab + ': ' + clean.length + ' dòng');
  return { saved: clean.length, created: created };
}

function adminDelete_(me, p) {
  requireAdmin_(me);
  var tab = s_(p.tab);
  if (!has_(ADMIN_TABS, tab) || tab === 'CauHinh') throw err_('BAD_REQUEST', 'Không xoá được dữ liệu tab ' + clip_(tab, 30) + ' qua app.');
  var keys = p.keys;
  if (!Array.isArray(keys) || !keys.length) throw err_('VALIDATION', 'Danh sách trống.');
  var n = 0;
  withLock_(function () {
    invalidate_(tab);
    var t = readTab_(tab);
    keys.forEach(function (k) {
      var kv = Array.isArray(k) ? k.map(s_) : typeof k === 'object' && k ? keyVals_(tab, k) : [s_(k)];
      var ex = findRow_(t, KEYS[tab], kv);
      if (!ex) return;
      var patch = { trang_thai: 'xoa' };
      if (tab === 'GLV') patch.epoch = (Number(ex.epoch) || 0) + 1;
      if (t.idx.trang_thai === undefined) throw err_('SETUP_REQUIRED', 'Tab ' + tab + ' cần cột trang_thai để xoá mềm.');
      updateRow_(tab, ex._r, patch);
      n++;
    });
    markDirty_('*');
    bumpCfgVer_();
  });
  log_('info', 'admin.delete', me.m, tab + ': ' + n + ' dòng (xoá mềm)');
  return { deleted: n };
}

// ───────────────────────── học sinh & mã ─────────────────────────

function adminImportStudents_(me, p) {
  requireAdmin_(me);
  var lop = upper_(p.lop);
  var lr = classRow_(lop);
  if (!lr || !isActive_(lr)) throw err_('NOT_FOUND', 'Không tìm thấy lớp ' + lop + '.');
  var rows = p.rows;
  if (!Array.isArray(rows) || !rows.length) throw err_('VALIDATION', 'Danh sách học sinh trống.');
  if (rows.length > 300) throw err_('VALIDATION', 'Tối đa 300 em mỗi lần nhập.');
  var created = [], skipped = [];
  withLock_(function () {
    invalidate_('HocSinh');
    var existing = {};
    readTab_('HocSinh').rows.forEach(function (r) {
      if (upper_(r.ma_lop) === lop) existing[s_(r.ho_ten).toLowerCase() + '|' + s_(r.nam_sinh)] = 1;
    });
    var usedQr = usedCodes_('ma_qr'), usedPc = usedCodes_('ma_ca_nhan'), usedHs = usedCodes_('ma_hs');
    var appends = [];
    rows.forEach(function (r, i) {
      r = r || {};
      var hoTen = clip_(r.hoTen, 80);
      var namSinh = s_(r.namSinh);
      if (!hoTen) { skipped.push({ dong: i + 1, ly_do: 'Thiếu họ tên' }); return; }
      if (namSinh && !/^(19|20)\d\d$/.test(namSinh)) { skipped.push({ dong: i + 1, ly_do: 'Năm sinh không hợp lệ' }); return; }
      var phDt = s_(r.phDt).replace(/[^\d+]/g, '');
      if (phDt.length > 15) { skipped.push({ dong: i + 1, ly_do: 'Số điện thoại không hợp lệ' }); return; }
      var key = hoTen.toLowerCase() + '|' + namSinh;
      if (existing[key]) { skipped.push({ dong: i + 1, ly_do: 'Đã có trong lớp' }); return; }
      existing[key] = 1;
      var row = {
        ma_hs: 'HS' + uniqueCode_(5, usedHs), ma_lop: lop, ten_thanh: clip_(r.tenThanh, 40), ho_ten: hoTen, nam_sinh: namSinh,
        ma_qr: uniqueCode_(5, usedQr), ma_ca_nhan: uniqueCode_(12, usedPc), ph_ten: clip_(r.phTen, 80), ph_dt: phDt,
        trang_thai: 'hoc', ngay_vao: today_()
      };
      appends.push(row);
      created.push({ ma_hs: row.ma_hs, ho_ten: row.ho_ten, ma_qr: row.ma_qr, ma_ca_nhan: row.ma_ca_nhan });
    });
    appendRows_('HocSinh', appends);
    markDirty_(lop);
    bumpCfgVer_();
  });
  log_('info', 'admin.importStudents', me.m, lop + ': thêm ' + created.length + ', bỏ qua ' + skipped.length);
  return { lop: lop, created: created, skipped: skipped };
}

function adminGenCodes_(me, p) {
  requireAdmin_(me);
  var ids = (p.ma_hs || []).map(upper_).filter(String);
  if (!ids.length) throw err_('VALIDATION', 'Chưa chọn học sinh.');
  var out = [];
  withLock_(function () {
    invalidate_('HocSinh');
    var t = readTab_('HocSinh');
    var usedPc = usedCodes_('ma_ca_nhan');
    var lops = {};
    ids.forEach(function (id) {
      var r = findRow_(t, ['ma_hs'], [id]);
      if (!r) return;
      var code = uniqueCode_(12, usedPc);
      updateRow_('HocSinh', r._r, { ma_ca_nhan: code });
      lops[upper_(r.ma_lop)] = 1;
      out.push({ ma_hs: id, ma_lop: upper_(r.ma_lop), ma_ca_nhan: code });
    });
    markDirty_(Object.keys(lops));
    bumpCfgVer_();
  });
  log_('info', 'admin.genCodes', me.m, 'Đổi mã cá nhân ' + out.length + ' em');
  return { codes: out };
}

function adminRotateClassKey_(me, p) {
  requireAdmin_(me);
  var lop = upper_(p.lop);
  var doc = randomCode_(6);
  withLock_(function () {
    invalidate_('Lop');
    var r = classRow_(lop);
    if (!r) throw err_('NOT_FOUND', 'Không tìm thấy lớp ' + lop + '.');
    setCell_('Lop', r._r, 'ma_doc', doc);
    markDirty_(lop);
    bumpCfgVer_();
  });
  log_('info', 'admin.rotateClassKey', me.m, lop + ': đổi mã đọc của lớp');
  return { lop: lop, code: lop + '-' + doc };
}

function adminResetPin_(me, p) {
  requireAdmin_(me);
  var ma = upper_(p.ma_glv);
  var pin = randomDigits_(6);
  withLock_(function () {
    invalidate_('GLV');
    var r = glvRow_(ma);
    if (!r) throw err_('NOT_FOUND', 'Không tìm thấy giáo lý viên ' + ma + '.');
    var salt = randomCode_(16);
    updateRow_('GLV', r._r, { pin_salt: salt, pin_hash: hashPin_(salt, pin, getProp_('PEPPER', '')), epoch: (Number(r.epoch) || 0) + 1, khoa: false });
  });
  cache_().remove('pf:' + ma);
  props_().deleteProperty('PFD_' + ma);
  log_('info', 'admin.resetPin', me.m, 'Đặt lại PIN cho ' + ma);
  return { ma_glv: ma, pin: pin };
}

// ───────────────────────── vận hành ─────────────────────────

function adminRebuild_(me) {
  requireAdmin_(me);
  var r = runBuild_(true);
  return { result: r, lastBuild: Number(getProp_('LAST_BUILD', '0')) };
}

function adminHealth_(me) {
  requireAdmin_(me);
  var tabs = {};
  Object.keys(TABS).forEach(function (n) {
    var sh = ss_().getSheetByName(n);
    tabs[n] = sh ? Math.max(0, sh.getLastRow() - 1) : -1;
  });
  var triggers = ScriptApp.getProjectTriggers().filter(function (t) { return t.getHandlerFunction() === 'capNhatSnapshot'; }).length;
  return {
    tabs: tabs,
    seq: seqNow_(),
    lastBuild: Number(getProp_('LAST_BUILD', '0')),
    dirty: getProp_('DIRTY', ''),
    triggers: triggers,
    postsToday: Number(cache_().get('q:' + today_())) || 0,
    buildMs: Number(getProp_('LAST_BUILD_MS', '0')),
    errors24h: errors24h_(),
    warnings: checkConfig_()
  };
}

/** Số dòng lỗi trong NhatKy 24 giờ qua. */
function errors24h_() {
  var since = nowMs_() - 86400000;
  return readTab_('NhatKy').rows.filter(function (r) {
    return r.muc === 'loi' && Number(r.ts) >= since;
  }).length;
}

function colLetter_(n) {
  var s = '';
  while (n > 0) {
    var m = (n - 1) % 26;
    s = String.fromCharCode(65 + m) + s;
    n = Math.floor((n - 1) / 26);
  }
  return s;
}

/** Tab xem nhanh theo lớp (QUERY) — chỉ để admin xem trong Sheet. */
function adminMakeViews_(me) {
  requireAdmin_(me);
  var dd = tabMeta_('DiemDanh'), di = tabMeta_('Diem');
  var colDd = colLetter_(dd.idx.ma_lop + 1), colDi = colLetter_(di.idx.ma_lop + 1);
  var lastDd = colLetter_(dd.headers.length), lastDi = colLetter_(di.headers.length);
  var made = [];
  activeClasses_().forEach(function (c) {
    var lop = upper_(c.ma_lop), name = 'Xem_' + lop;
    var sh = ss_().getSheetByName(name) || ss_().insertSheet(name);
    sh.getRange(1, 1).setValue('Điểm danh lớp ' + lop);
    sh.getRange(2, 1).setFormula('=QUERY(DiemDanh!A:' + lastDd + ', "select * where ' + colDd + " = '" + lop + "'\", 1)");
    sh.getRange(1, dd.headers.length + 2).setValue('Điểm lớp ' + lop);
    sh.getRange(2, dd.headers.length + 2).setFormula('=QUERY(Diem!A:' + lastDi + ', "select * where ' + colDi + " = '" + lop + "'\", 1)");
    made.push(name);
  });
  return { views: made };
}

// ════════ 60_build.js ════════
/**
 * 60_build.js — dựng snapshot cho phụ huynh/học sinh (trigger 15 phút `capNhatSnapshot`).
 *
 * - PublicSnapshot (`pub`): giờ lễ, lịch chung, bảng tin còn hạn, tài nguyên đã duyệt, thông tin công khai.
 * - ClassSnapshot (`c:<lop>`): lịch/ý nguyện/bảng tin của lớp, giỏ hoa (ẩn danh, chỉ hiện khi ≥5 người góp/4 tuần),
 *   buổi học, và `hs{id16: blob niêm phong}` — KHÔNG có tên em ở dạng đọc được.
 * Lưu: CacheService (6 giờ) + bản bền trong tab ẩn `_Snapshot` (mỗi phần ≤ HGL.SNAP_CELL ký tự).
 */

/** Trigger 15 phút (bỏ qua 22:00–5:00). Chạy tay trong trình soạn thảo thì luôn dựng. */
function capNhatSnapshot(e) {
  beginRequest_();
  var force = !e || e === true;
  var r = runBuild_(force);
  Logger.log('capNhatSnapshot: ' + r);
  return r;
}

function runBuild_(force) {
  if (!isSetup_()) return 'setup';
  if (!force) {
    var h = hourNow_();
    if (h >= HGL.NIGHT_FROM || h < HGL.NIGHT_TO) return 'night';
  }
  var lock = LockService.getDocumentLock();
  if (lock && !lock.tryLock(force ? 20000 : 1000)) return 'busy';
  try {
    var dirty = withLock_(function () {
      var d = getProp_('DIRTY', '');
      if (d) setProp_('DIRTY', '');
      return d;
    });
    var fp = configFingerprint_();
    var fpChanged = fp !== getProp_('FP', '');
    var stale = nowMs_() - Number(getProp_('LAST_BUILD', '0')) > HGL.FULL_REBUILD_H * 3600000;
    if (!force && !dirty && !fpChanged && !stale) return 'skip';
    var t0 = nowMs_();
    try {
      buildAll_();
    } catch (ex) {
      markDirty_(dirty ? dirty.split(',') : '*');
      log_('loi', 'build', 'trigger', clip_(ex && ex.message, 300));
      throw ex;
    }
    if (fpChanged) {
      setProp_('FP', fp);
      bumpCfgVer_();
    }
    setProp_('LAST_BUILD', nowMs_());
    setProp_('LAST_BUILD_MS', nowMs_() - t0);
    trimLog_();
    return 'built';
  } finally {
    if (lock) lock.releaseLock();
  }
}

/** Dấu vân tay các tab cấu hình (+ ngày hôm nay để bảng tin hết hạn tự rơi ra). */
function configFingerprint_() {
  var parts = [today_()];
  CONFIG_TABS.forEach(function (name) {
    var rows = readTab_(name).rows.map(function (r) {
      var o = {};
      for (var k in r) {
        if (!r.hasOwnProperty(k) || k === '_r') continue;
        if (name === 'GLV' && has_(FP_SKIP_COLS, k)) continue;
        o[k] = r[k];
      }
      return o;
    });
    parts.push(name + ':' + JSON.stringify(rows));
  });
  return sha256Hex_(parts.join('\n')).substring(0, 24);
}

// ───────────────────────── Giỏ hoa (#99) ─────────────────────────

/** Các dòng GioHoa đã bỏ trùng theo (cid, loai_hoa). */
function basketRows_() {
  var seen = {}, out = [];
  readTab_('GioHoa').rows.forEach(function (r) {
    var cid = s_(r.cid);
    var k = cid + '|' + s_(r.loai_hoa);
    if (cid && seen[k]) return;
    seen[k] = 1;
    out.push(r);
  });
  return out;
}

/** Ẩn danh: chỉ hiện tổng khi có ≥ BASKET_MIN_PEOPLE người góp trong 4 tuần gần nhất; không so sánh. */
function basketFor_(lop, rows) {
  var cur = isoWeekMonday_(isoWeek_(today_()));
  var from = cur - (HGL.BASKET_WEEKS - 1) * 7;
  var tong = 0, theo = {}, people = {};
  rows.forEach(function (r) {
    if (upper_(r.ma_lop) !== lop) return;
    var n = Math.max(0, Math.floor(num_(r.so, 0)));
    var k = s_(r.loai_hoa);
    tong += n;
    theo[k] = (theo[k] || 0) + n;
    var mon = isoWeekMonday_(r.tuan);
    if (mon !== null && mon >= from && mon <= cur) people[s_(r.nguoi) || 'cid:' + s_(r.cid)] = 1;
  });
  var nguoi = Object.keys(people).length;
  var hien = nguoi >= HGL.BASKET_MIN_PEOPLE;
  var ordered = {};
  if (hien) FLOWER_KINDS.forEach(function (k) { if (theo[k]) ordered[k] = theo[k]; });
  return { tong: hien ? tong : 0, theoLoai: ordered, nguoiGop4Tuan: nguoi, hien: hien };
}

// ───────────────────────── Nội dung snapshot ─────────────────────────

var DAY_ORDER = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];

function massTimes_() {
  return readTab_('LichLe').rows.filter(isActive_).map(function (r) {
    return { thu: upper_(r.thu), gio: s_(r.gio), ten: s_(r.ten), doi_tuong: s_(r.doi_tuong), dia_diem: s_(r.dia_diem) };
  }).sort(function (a, b) {
    var x = DAY_ORDER.indexOf(a.thu), y = DAY_ORDER.indexOf(b.thu);
    var ka = (x < 0 ? '9' + a.thu : x) + '|' + a.gio, kb = (y < 0 ? '9' + b.thu : y) + '|' + b.gio;
    return ka < kb ? -1 : ka > kb ? 1 : 0;
  });
}

function bulletinsFor_(scopes) {
  var today = today_();
  var rows = readTab_('BangTin').rows.filter(function (r) {
    if (!isActive_(r)) return false;
    var sc = upper_(r.pham_vi) || 'ALL';
    if (!has_(scopes, sc)) return false;
    var ng = s_(r.ngay), hh = s_(r.het_han);
    return (!ng || ng <= today) && (!hh || hh >= today);
  });
  rows.sort(function (a, b) {
    var ga = truthy_(a.ghim) ? 1 : 0, gb = truthy_(b.ghim) ? 1 : 0;
    if (ga !== gb) return gb - ga;
    var x = s_(a.ngay) + s_(a.id), y = s_(b.ngay) + s_(b.id);
    return x < y ? 1 : x > y ? -1 : 0;
  });
  return rows.slice(0, HGL.BULLETIN_MAX).map(function (r) {
    return {
      id: s_(r.id), ngay: s_(r.ngay), het_han: s_(r.het_han), tieu_de: s_(r.tieu_de), noi_dung: s_(r.noi_dung), link: s_(r.link),
      anh: s_(r.anh), ghim: truthy_(r.ghim)
    };
  });
}

function buildPublic_() {
  var cfg = cfg_();
  return {
    ten_xu: s_(cfg.ten_xu),
    nam_hoc: s_(cfg.nam_hoc),
    ngay_bat_dau: s_(cfg.ngay_bat_dau),
    ngay_ket_thuc: s_(cfg.ngay_ket_thuc),
    lichLe: massTimes_(),
    lich: eventsFor_(['ALL']),
    bangTin: bulletinsFor_(['ALL']),
    taiNguyen: readTab_('TaiNguyen').rows.filter(function (r) { return isActive_(r) && truthy_(r.duyet); }).map(mediaOut_),
    congKhai: {
      cha_xu: s_(cfg.cha_xu),
      truong_ban: s_(cfg.truong_ban),
      lien_he: s_(cfg.lien_he),
      pwa_url: s_(cfg.pwa_url),
      le_buoc: s_(cfg.le_buoc).split(',').map(function (x) { return x.trim(); }).filter(String),
      bible_url_template: s_(cfg.bible_url_template),
      nguon_noi_dung: s_(cfg.nguon_noi_dung),
      qr_cua_nha_tho: cfgBool_('qr_cua_nha_tho'),
      app_toi_thieu: s_(cfg.app_toi_thieu),
      khoi: sortBy_(readTab_('Khoi').rows.filter(isActive_), function (r) { return num_(r.thu_tu, 99) + 1000; }).map(function (r) {
        return { ma_khoi: upper_(r.ma_khoi), ten_khoi: s_(r.ten_khoi), chuong_trinh: s_(r.chuong_trinh), level_id: s_(r.level_id), bi_tich: s_(r.bi_tich) };
      })
    }
  };
}

/** Nội dung lớp TRƯỚC niêm phong (dùng để tính ver; hs = [[id16, blob JSON]]). */
function classPlain_(row, ctx) {
  var lop = upper_(row.ma_lop), khoi = upper_(row.ma_khoi);
  var dates = ctx.sum.buoi[lop] || [];
  var keys = {};
  var hs = [];
  sortStudents_((ctx.byLop[lop] || []).filter(studentActive_)).forEach(function (r) {
    var norm = normCode_(r.ma_ca_nhan);
    if (!norm) return;
    var st = ctx.sum.byStudent[upper_(r.ma_hs)] || { att: {}, m: [], s: [], hk: '' };
    var blob = { n: (s_(r.ten_thanh) + ' ' + s_(r.ho_ten)).trim(), a: attString_(dates, lop, st.att), m: st.m.slice().sort() };
    if (ctx.showScores) {
      blob.s = st.s;
      blob.hk = st.hk;
    }
    var id = id16_(norm, lop);
    keys[id] = norm;
    hs.push([id, JSON.stringify(blob)]);
  });
  hs.sort(function (a, b) { return a[0] < b[0] ? -1 : 1; });
  return {
    plain: {
      lop: classOut_(row, truthy_(row.hien_ten_glv)),
      lich: eventsFor_([khoi, lop]),
      yNguyen: intentionsOf_(lop, false),
      bangTin: bulletinsFor_([khoi, lop]),
      gioHoa: basketFor_(lop, ctx.basket),
      buoi: dates,
      xemDiem: ctx.showScores,
      hs: hs
    },
    keys: keys
  };
}

function sealClass_(ver, cp, lop) {
  var p = cp.plain;
  var hs = {};
  p.hs.forEach(function (x) { hs[x[0]] = seal_(cp.keys[x[0]], lop, x[1]); });
  return { ver: ver, lop: p.lop, lich: p.lich, yNguyen: p.yNguyen, bangTin: p.bangTin, gioHoa: p.gioHoa, buoi: p.buoi, xemDiem: p.xemDiem, hs: hs };
}

function buildAll_() {
  var oldMeta = null;
  try {
    oldMeta = snapMeta_();
  } catch (e) {
    oldMeta = null;
  }
  var ctx = { sum: studentSummaries_(), byLop: studentsByLop_(), basket: basketRows_(), showScores: cfgBool_('phu_huynh_xem_diem') };
  var entries = {};
  var pub = buildPublic_();
  var pubVer = sha256Hex_(JSON.stringify(pub)).substring(0, 12);
  var pubOut = { ver: pubVer };
  for (var k in pub) if (pub.hasOwnProperty(k)) pubOut[k] = pub[k];
  entries.pub = { ver: pubVer, json: JSON.stringify(pubOut) };
  activeClasses_().forEach(function (row) {
    var lop = upper_(row.ma_lop);
    var doc = normDoc_(row.ma_doc);
    if (!doc) {
      doc = randomCode_(6);
      withLock_(function () { setCell_('Lop', row._r, 'ma_doc', doc); });
    }
    var cp = classPlain_(row, ctx);
    var ver = sha256Hex_(JSON.stringify(cp.plain)).substring(0, 12);
    var key = 'c:' + lop;
    var json = null;
    var old = oldMeta && oldMeta[key];
    if (old && old.ver === ver) {
      try {
        json = snapGet_(key, oldMeta);
      } catch (e) {
        json = null;
      }
    }
    if (!json) json = JSON.stringify(sealClass_(ver, cp, lop));
    entries[key] = { ver: ver, json: json, dk: docKey_(lop, doc) };
  });
  storeSnapshots_(entries);
  return Object.keys(entries).length;
}

// ───────────────────────── Lưu & đọc snapshot ─────────────────────────

function chunks_(s, n) {
  var out = [];
  for (var i = 0; i < s.length; i += n) out.push(s.substring(i, i + n));
  if (!out.length) out.push('');
  return out;
}

function putCache_(vals) {
  var c = cache_(), keys = Object.keys(vals), batch = {};
  for (var i = 0; i < keys.length; i++) {
    batch[keys[i]] = vals[keys[i]];
    if (Object.keys(batch).length >= 40 || i === keys.length - 1) {
      try {
        c.putAll(batch, HGL.CACHE_TTL_S);
      } catch (e) {
        // Cache đầy/lỗi tạm: vẫn còn bản bền trong _Snapshot.
      }
      batch = {};
    }
  }
}

function storeSnapshots_(entries) {
  var meta = {}, rows = [], vals = {};
  Object.keys(entries).sort().forEach(function (key) {
    var e = entries[key];
    var parts = chunks_(e.json, HGL.SNAP_CELL);
    meta[key] = { ver: e.ver, n: parts.length };
    if (e.dk) meta[key].dk = e.dk;
    parts.forEach(function (p, i) {
      rows.push({ khoa: key, ver: e.ver, phan: i, json: p });
      vals['s:' + key + ':' + i] = p;
    });
  });
  var metaJson = JSON.stringify(meta);
  rows.unshift({ khoa: 'meta', ver: '', phan: 0, json: metaJson });
  rewriteTab_('_Snapshot', rows);
  vals.meta = metaJson;
  putCache_(vals);
  var m = memo_();
  m.snapMeta = meta;
  m.snapParts = null;
}

/** Nạp lại toàn bộ snapshot từ tab _Snapshot (khi cache hết hạn) và đưa lại vào cache. */
function reloadSnapshots_() {
  invalidate_('_Snapshot');
  var t = readTab_('_Snapshot');
  var meta = null, parts = {}, vals = {};
  t.rows.forEach(function (r) {
    var key = s_(r.khoa);
    var json = r.json === null || r.json === undefined ? '' : String(r.json);
    if (key === 'meta') {
      meta = parseJson_(json, null);
      return;
    }
    (parts[key] = parts[key] || [])[Number(r.phan) || 0] = json;
  });
  if (meta) {
    Object.keys(parts).forEach(function (key) {
      parts[key].forEach(function (p, i) { vals['s:' + key + ':' + i] = p; });
    });
    vals.meta = JSON.stringify(meta);
    putCache_(vals);
  }
  var m = memo_();
  m.snapMeta = meta;
  m.snapParts = parts;
  return meta;
}

function snapMeta_() {
  var m = memo_();
  if (m.snapMeta) return m.snapMeta;
  var raw = cache_().get('meta');
  var meta = raw ? parseJson_(raw, null) : null;
  if (!meta) meta = reloadSnapshots_();
  m.snapMeta = meta;
  return meta;
}

function snapGet_(key, meta) {
  var e = meta && meta[key];
  if (!e) throw err_('NOT_FOUND', 'Chưa có dữ liệu.');
  var keys = [];
  for (var i = 0; i < e.n; i++) keys.push('s:' + key + ':' + i);
  var got = cache_().getAll(keys);
  var out = [];
  for (var j = 0; j < keys.length; j++) {
    if (got[keys[j]] === undefined || got[keys[j]] === null) {
      out = null;
      break;
    }
    out.push(got[keys[j]]);
  }
  if (out) return out.join('');
  var m = memo_();
  if (!m.snapParts) reloadSnapshots_();
  var parts = m.snapParts && m.snapParts[key];
  if (!parts || parts.length !== e.n) throw err_('SERVER', 'Dữ liệu đang được dựng lại, thử lại sau ít phút.', 60);
  return parts.join('');
}

/** Bảo đảm đã có snapshot (lần đầu chưa có thì dựng ngay). */
function ensureSnapshots_() {
  var meta = snapMeta_();
  if (!meta || !meta.pub) {
    runBuild_(true);
    memo_().snapMeta = null;
    meta = snapMeta_();
  }
  if (!meta || !meta.pub) throw err_('SERVER', 'Dữ liệu chưa sẵn sàng, thử lại sau ít phút.', 60);
  return meta;
}

// ════════ 70_main.js ════════
/**
 * 70_main.js — điểm vào Web App.
 *   GET  ?a=ping|pub|snap&c=<MALOP-MADOC>&v=<ver>                    (đọc công khai)
 *   POST text/plain {"api":1,"app":"2.1.0","a":"<action>","t":"<token?>","p":{…}}
 *   Phản hồi: {"ok":true,"d":{…},"sv":<seq>,"nt":"<token mới>"} · {"ok":true,"nm":true} · {"ok":false,"err":{code,msg,retry}}
 * Apps Script không đặt được mã HTTP → lỗi luôn nằm trong body.
 */

var AUTHED_ACTIONS = ['auth.changePin', 'teacher.pull', 'teacher.shared', 'teacher.linkSlips', 'batch', 'admin.pull', 'admin.upsert',
  'admin.delete', 'admin.importStudents', 'admin.genCodes', 'admin.rotateClassKey', 'admin.resetPin', 'admin.rebuild',
  'admin.health', 'admin.makeViews'];

function doGet(e) {
  return respond_(handleGet_(e));
}

function doPost(e) {
  return respond_(handlePost_(e));
}

function respond_(out) {
  var text = typeof out === 'string' ? out : JSON.stringify(out);
  return ContentService.createTextOutput(text).setMimeType(ContentService.MimeType.JSON);
}

function okOut_(res, me) {
  var nt = me && me.nt ? me.nt : null;
  if (res && res.nm === true) {
    var o1 = { ok: true, nm: true };
    if (nt) o1.nt = nt;
    return o1;
  }
  var sv = seqNow_();
  if (res && typeof res.raw === 'string') {
    return '{"ok":true,"d":' + res.raw + ',"sv":' + sv + (nt ? ',"nt":' + JSON.stringify(nt) : '') + '}';
  }
  var o = { ok: true, d: res === undefined || res === null ? {} : res, sv: sv };
  if (nt) o.nt = nt;
  return o;
}

function errOut_(ex, where) {
  if (isErr_(ex)) return { ok: false, err: ex.hgl };
  var msg = String((ex && ex.message) || ex);
  if (/too many times|quota|limit exceeded|bandwidth/i.test(msg)) {
    return { ok: false, err: { code: 'QUOTA', msg: 'Máy chủ giáo xứ đã dùng hết lượt miễn phí hôm nay, sẽ tự gửi lại sau.', retry: 3600 } };
  }
  if (/lock/i.test(msg) && /timeout|timed out/i.test(msg)) {
    return { ok: false, err: { code: 'LOCK_TIMEOUT', msg: 'Máy chủ đang bận, sẽ tự gửi lại sau giây lát.', retry: 5 } };
  }
  log_('loi', clip_(where, 40), '', clip_((ex && ex.stack) || msg, 400));
  return { ok: false, err: { code: 'SERVER', msg: 'Máy chủ gặp lỗi, sẽ tự thử lại sau.', retry: 30 } };
}

function handleGet_(e) {
  beginRequest_();
  var q = (e && e.parameter) || {};
  var a = s_(q.a) || 'ping';
  try {
    if (!isSetup_()) throw err_('SETUP_REQUIRED', 'Máy chủ giáo xứ chưa cài đặt xong (admin cần chạy caiDatLanDau).');
    if (a === 'ping') return okOut_(ping_());
    if (a === 'pub') return okOut_(pub_(q));
    if (a === 'snap') return okOut_(snap_(q));
    throw err_('BAD_REQUEST', 'Không hỗ trợ yêu cầu: ' + clip_(a, 30));
  } catch (ex) {
    return errOut_(ex, 'GET ' + a);
  }
}

function handlePost_(e) {
  beginRequest_();
  var me = null, a = '';
  try {
    var body = e && e.postData && e.postData.contents;
    if (!body) throw err_('BAD_REQUEST', 'Thiếu nội dung yêu cầu.');
    if (body.length > 2000000) throw err_('BAD_REQUEST', 'Yêu cầu quá lớn.');
    var req = parseJson_(body, null);
    if (!req || typeof req !== 'object' || Array.isArray(req)) throw err_('BAD_REQUEST', 'Yêu cầu không phải JSON hợp lệ.');
    if (Number(req.api) !== HGL.API) throw err_('VERSION_UNSUPPORTED', 'Ứng dụng cần cập nhật để kết nối với máy chủ giáo xứ.');
    if (!isSetup_()) throw err_('SETUP_REQUIRED', 'Máy chủ giáo xứ chưa cài đặt xong (admin cần chạy caiDatLanDau).');
    var min = s_(cfg_().app_toi_thieu);
    if (min && cmpVer_(s_(req.app) || '0', min) < 0) {
      throw err_('VERSION_UNSUPPORTED', 'Phiên bản app quá cũ. Hãy cập nhật lên ' + min + ' trở lên.');
    }
    if (bump_('q:' + today_(), 21600) > HGL.DAILY_POST_MAX) {
      throw err_('QUOTA', 'Máy chủ giáo xứ đã nhận quá nhiều yêu cầu hôm nay, sẽ tự gửi lại sau.', 3600);
    }
    a = s_(req.a);
    var p = req.p && typeof req.p === 'object' && !Array.isArray(req.p) ? req.p : {};
    var res;
    if (a === 'basket.add') res = basketAdd_(p);
    else if (a === 'mass.checkin') res = massCheckin_(p);
    else if (a === 'auth.login') res = login_(p);
    else if (has_(AUTHED_ACTIONS, a)) {
      me = auth_(req);
      rate_('a:' + me.m, HGL.RATE_PER_MIN, 60);
      res = routeAuthed_(me, a, p);
    } else throw err_('BAD_REQUEST', 'Thao tác không hỗ trợ: ' + clip_(a, 40));
    return okOut_(res, me);
  } catch (ex) {
    return errOut_(ex, a || 'POST');
  }
}

function routeAuthed_(me, a, p) {
  switch (a) {
    case 'auth.changePin': return changePin_(me, p);
    case 'teacher.pull': return teacherPull_(me, p);
    case 'teacher.shared': return teacherShared_(me, p);
    case 'teacher.linkSlips': return linkSlips_(me, p);
    case 'batch': return batch_(me, p);
    case 'admin.pull': return adminPull_(me);
    case 'admin.upsert': return adminUpsert_(me, p);
    case 'admin.delete': return adminDelete_(me, p);
    case 'admin.importStudents': return adminImportStudents_(me, p);
    case 'admin.genCodes': return adminGenCodes_(me, p);
    case 'admin.rotateClassKey': return adminRotateClassKey_(me, p);
    case 'admin.resetPin': return adminResetPin_(me, p);
    case 'admin.rebuild': return adminRebuild_(me);
    case 'admin.health': return adminHealth_(me);
    case 'admin.makeViews': return adminMakeViews_(me);
  }
  throw err_('BAD_REQUEST', 'Thao tác không hỗ trợ: ' + clip_(a, 40));
}

// ════════ 80_setup.js ════════
/**
 * 80_setup.js — các hàm admin chạy TAY trong trình soạn thảo Apps Script (menu "Chạy"):
 *   caiDatLanDau()   tạo tab, bí mật, cấu hình mặc định, tài khoản ADMIN1 (PIN in ra Nhật ký thực thi)
 *   taoTrigger()     trigger capNhatSnapshot mỗi 15 phút
 *   capNhatSnapshot() dựng lại dữ liệu cho phụ huynh ngay (ở 60_build.js)
 *   xoayVongBiMat()  thu hồi MỌI phiên đăng nhập GLV
 *   ketThucNamHoc()  xoá dữ liệu năm học (đòi CauHinh.xac_nhan_xoa = "XOA <nam_hoc>")
 *   kiemTraCauHinh() liệt kê lỗi cấu hình
 */

function defaultYear_() {
  var d = today_();
  var y = Number(d.substring(0, 4)), m = Number(d.substring(5, 7));
  var start = m >= 7 ? y : y - 1;
  return { nam_hoc: start + '-' + (start + 1), ngay_bat_dau: start + '-09-01', ngay_ket_thuc: (start + 1) + '-06-30' };
}

/** Tạo tab còn thiếu, thêm cột còn thiếu (cuối hàng 1), định dạng văn bản cho cột mã/ngày/điện thoại. */
function ensureTabs_() {
  var ss = ss_();
  var created = [];
  Object.keys(TABS).forEach(function (name) {
    var sh = ss.getSheetByName(name);
    if (!sh) {
      sh = ss.insertSheet(name);
      created.push(name);
    }
    var lc = sh.getLastColumn();
    var headers = lc ? sh.getRange(1, 1, 1, lc).getValues()[0].map(function (h) { return s_(h).toLowerCase(); }) : [];
    var missing = TABS[name].filter(function (c) { return headers.indexOf(c) < 0; });
    if (missing.length) {
      sh.getRange(1, headers.length + 1, 1, missing.length).setValues([missing]);
      headers = headers.concat(missing);
    }
    sh.setFrozenRows(1);
    sh.getRange(1, 1, 1, headers.length).setFontWeight('bold');
    headers.forEach(function (h, i) {
      if (has_(TEXT_COLS, h)) sh.getRange(1, i + 1, sh.getMaxRows(), 1).setNumberFormat('@');
    });
    if (name.charAt(0) === '_') {
      sh.hideSheet();
      var pr = sh.protect();
      pr.setDescription('Dữ liệu hệ thống của app Học Giáo Lý — không sửa tay.');
      pr.setWarningOnly(true);
    }
  });
  beginRequest_();
  return created;
}

function caiDatLanDau() {
  beginRequest_();
  var created = ensureTabs_();
  var p = props_();
  if (!getProp_('SECRET')) setProp_('SECRET', newSecret_());
  if (!getProp_('PEPPER')) setProp_('PEPPER', newSecret_());
  if (getProp_('SEQ') === null) setProp_('SEQ', '0');
  if (getProp_('CFGV') === null) setProp_('CFGV', '1');
  // Cấu hình mặc định (chỉ thêm khoá còn thiếu).
  var y = defaultYear_();
  var cur = readTab_('CauHinh');
  var add = [];
  CFG_DEFAULTS.forEach(function (d) {
    if (findRow_(cur, ['khoa'], [d[0]])) return;
    add.push({ khoa: d[0], gia_tri: y[d[0]] !== undefined ? y[d[0]] : d[1], ghi_chu: d[2] });
  });
  appendRows_('CauHinh', add);
  // Tài khoản admin đầu tiên.
  var glv = readTab_('GLV');
  var hasAdmin = glv.rows.some(function (r) { return isAdminRow_(r) && isActive_(r); });
  var pin = null;
  if (!hasAdmin) {
    pin = randomDigits_(6);
    while (isWeakPin_(pin)) pin = randomDigits_(6);
    var salt = randomCode_(16);
    var exists = findRow_(glv, ['ma_glv'], ['ADMIN1']);
    var row = {
      ma_glv: 'ADMIN1', ho_ten: 'Quản trị xứ đoàn', vai_tro: 'admin', lop: '', pin_salt: salt,
      pin_hash: hashPin_(salt, pin, getProp_('PEPPER')), epoch: exists ? (Number(exists.epoch) || 0) + 1 : 0, khoa: false, trang_thai: 'hoat_dong'
    };
    if (exists) updateRow_('GLV', exists._r, row);
    else appendRows_('GLV', [row]);
  }
  log_('info', 'caiDatLanDau', 'editor', 'Tạo ' + created.length + ' tab');
  var build = runBuild_(true);
  var lines = [
    '✅ Đã cài đặt máy chủ Học Giáo Lý cho Sheet "' + ss_().getName() + '".',
    'Tab mới: ' + (created.length ? created.join(', ') : '(không có — đã có sẵn)'),
    pin ? '🔑 Tài khoản admin: mã ADMIN1 · PIN ' + pin + ' — GHI LẠI NGAY, PIN này không hiện lại lần nữa.' : 'Đã có tài khoản admin (không đổi PIN).',
    'Snapshot: ' + build,
    'Bước tiếp: Triển khai → Tùy chọn triển khai mới → Ứng dụng web (Thực thi: Tôi · Ai có quyền: Bất kỳ ai), rồi chạy taoTrigger().'
  ];
  lines.forEach(function (l) { Logger.log(l); });
  return { created: created, adminPin: pin, build: build, message: lines.join('\n'), props: !!p };
}

function taoTrigger() {
  ScriptApp.getProjectTriggers().forEach(function (t) {
    if (t.getHandlerFunction() === 'capNhatSnapshot') ScriptApp.deleteTrigger(t);
  });
  ScriptApp.newTrigger('capNhatSnapshot').timeBased().everyMinutes(15).create();
  Logger.log('✅ Đã tạo trigger capNhatSnapshot chạy mỗi 15 phút (tự bỏ qua 22:00–5:00).');
  return 1;
}

function xoayVongBiMat() {
  beginRequest_();
  withLock_(function () { setProp_('SECRET', newSecret_()); });
  log_('canh_bao', 'xoayVongBiMat', 'editor', 'Đổi SECRET — mọi GLV phải đăng nhập lại');
  Logger.log('🔁 Đã đổi bí mật. Mọi giáo lý viên phải đăng nhập lại (PIN không đổi).');
  return true;
}

/** Giữ lại các hàng thoả điều kiện (ghi lại cả tab, giữ mọi cột kể cả cột admin tự thêm). */
function keepRows_(name, pred) {
  var t = readTab_(name);
  var kept = t.rows.filter(pred);
  var removed = t.rows.length - kept.length;
  if (removed > 0) rewriteTab_(name, kept);
  return removed;
}

function ketThucNamHoc() {
  beginRequest_();
  var cfg = cfg_();
  var want = 'XOA ' + s_(cfg.nam_hoc);
  if (s_(cfg.xac_nhan_xoa).toUpperCase() !== want.toUpperCase()) {
    var msg = 'CHƯA XOÁ GÌ. Để kết thúc năm học ' + cfg.nam_hoc + ': (1) xuất sổ bộ (CSV/PDF) trong app quản trị; ' +
      '(2) Tệp → Tạo bản sao để lưu trữ Sheet; (3) ở tab CauHinh, dòng xac_nhan_xoa, gõ "' + want + '" vào cột gia_tri; ' +
      '(4) chạy lại ketThucNamHoc().';
    Logger.log(msg);
    throw new Error(msg);
  }
  var summary = withLock_(function () {
    var counts = {};
    ['DiemDanh', 'Diem', 'GioHoa', 'YNguyen'].forEach(function (t) {
      counts[t] = readTab_(t).rows.length;
      clearTab_(t);
    });
    counts.HocSinhDaNghi = keepRows_('HocSinh', studentActive_);
    var lops = readTab_('Lop').rows;
    lops.forEach(function (r) { setCell_('Lop', r._r, 'ma_doc', randomCode_(6)); });
    counts.LopDoiMa = lops.length;
    clearTab_('_Snapshot');
    var row = findRow_(readTab_('CauHinh'), ['khoa'], ['xac_nhan_xoa']);
    if (row) setCell_('CauHinh', row._r, 'gia_tri', '');
    markDirty_('*');
    bumpCfgVer_();
    return counts;
  });
  cache_().remove('meta');
  memo_().snapMeta = null;
  log_('canh_bao', 'ketThucNamHoc', 'editor', JSON.stringify(summary));
  runBuild_(true);
  Logger.log('🧹 Đã kết thúc năm học ' + cfg.nam_hoc + ': ' + JSON.stringify(summary) +
    '. Nhớ cập nhật nam_hoc, ngay_bat_dau, ngay_ket_thuc và in phiếu liên kết mới cho các lớp.');
  return summary;
}

/**
 * In mã QR cửa nhà thờ (điểm danh lễ, tuỳ chọn #20b) của tháng này và tháng sau.
 * Chạy trong trình soạn thảo → xem Nhật ký thực thi → dán dòng "HGL1|M|…" vào app quản trị để in áp phích.
 */
function inMaQrCuaNhaTho() {
  var d = new Date(nowMs_());
  var out = [0, 1].map(function (k) {
    var x = new Date(d.getFullYear(), d.getMonth() + k, 1);
    var m = String(x.getFullYear()) + ('0' + (x.getMonth() + 1)).slice(-2);
    return 'HGL1|M|' + m + '|' + doorCode_(m, secret_());
  });
  out.forEach(function (l) { Logger.log('🚪 ' + l); });
  return out;
}

function kiemTraCauHinh() {
  beginRequest_();
  var w = checkConfig_();
  w.forEach(function (x) { Logger.log((x.muc === 'loi' ? '❌ LỖI: ' : '⚠️ Lưu ý: ') + x.msg); });
  if (!w.length) Logger.log('✅ Cấu hình ổn.');
  return w;
}

function checkConfig_() {
  var out = [];
  function add(muc, msg) { out.push({ muc: muc, msg: msg }); }
  if (!isSetup_()) add('loi', 'Chưa có bí mật SECRET/PEPPER — hãy chạy caiDatLanDau().');
  Object.keys(TABS).forEach(function (name) {
    try {
      tabMeta_(name);
    } catch (e) {
      add('loi', isErr_(e) ? e.hgl.msg : String(e));
    }
  });
  if (out.some(function (x) { return x.muc === 'loi'; })) return out;
  var cfg = cfg_();
  ['ngay_bat_dau', 'ngay_ket_thuc'].forEach(function (k) {
    if (!isYmd_(s_(cfg[k]))) add('loi', 'CauHinh.' + k + ' phải có dạng yyyy-mm-dd (hiện là "' + s_(cfg[k]) + '").');
  });
  if (isYmd_(s_(cfg.ngay_bat_dau)) && isYmd_(s_(cfg.ngay_ket_thuc)) && s_(cfg.ngay_bat_dau) >= s_(cfg.ngay_ket_thuc)) {
    add('loi', 'Ngày bắt đầu năm học phải trước ngày kết thúc.');
  }
  ['nguong_chuyen_can', 'nguong_le', 'trong_so_phep'].forEach(function (k) {
    var v = num_(cfg[k], NaN);
    if (!(v >= 0 && v <= 1)) add('loi', 'CauHinh.' + k + ' phải là số từ 0 đến 1 (vd. 0.8).');
  });
  var tb = num_(cfg.nguong_diem_tb, NaN);
  if (!(tb >= 0 && tb <= 10)) add('loi', 'CauHinh.nguong_diem_tb phải từ 0 đến 10.');
  if (!(num_(cfg.canh_bao_vang, 0) >= 1)) add('canh_bao', 'CauHinh.canh_bao_vang nên ≥ 1.');
  if (!Object.keys(weights_()).length) add('loi', 'CauHinh.he_so_diem sai dạng (vd. mieng:1,15p:1,1t:2,hk:3).');
  if (!/^\d+\.\d+\.\d+$/.test(s_(cfg.app_toi_thieu))) add('canh_bao', 'CauHinh.app_toi_thieu nên có dạng 2.0.0.');
  var khoi = {};
  readTab_('Khoi').rows.forEach(function (r) { khoi[upper_(r.ma_khoi)] = 1; });
  var lops = {};
  readTab_('Lop').rows.forEach(function (r) {
    var m = upper_(r.ma_lop);
    if (!isLop_(m)) add('loi', 'Lớp "' + m + '" (hàng ' + r._r + ') có mã không hợp lệ — 2–8 chữ in hoa / số.');
    if (lops[m]) add('loi', 'Trùng mã lớp ' + m + '.');
    lops[m] = 1;
    if (!normDoc_(r.ma_doc)) add('canh_bao', 'Lớp ' + m + ' chưa có ma_doc hợp lệ (sẽ tự sinh khi dựng dữ liệu).');
    if (s_(r.ma_khoi) && !khoi[upper_(r.ma_khoi)]) add('canh_bao', 'Lớp ' + m + ' thuộc khối "' + s_(r.ma_khoi) + '" chưa có trong tab Khoi.');
  });
  var admins = 0, glvs = {};
  readTab_('GLV').rows.forEach(function (r) {
    var m = upper_(r.ma_glv);
    if (glvs[m]) add('loi', 'Trùng mã giáo lý viên ' + m + '.');
    glvs[m] = 1;
    if (isAdminRow_(r) && isActive_(r)) admins++;
    if (!s_(r.pin_hash)) add('canh_bao', 'GLV ' + m + ' chưa có PIN — dùng "Đặt lại PIN" trong app quản trị.');
    s_(r.lop).toUpperCase().split(/[,;\s]+/).filter(String).forEach(function (l) {
      if (!lops[l]) add('canh_bao', 'GLV ' + m + ' được gán lớp "' + l + '" không có trong tab Lop.');
    });
  });
  if (!admins) add('loi', 'Chưa có tài khoản admin nào đang hoạt động.');
  var hs = {}, qr = {};
  readTab_('HocSinh').rows.forEach(function (r) {
    var m = upper_(r.ma_hs);
    if (!m) add('loi', 'Học sinh ở hàng ' + r._r + ' thiếu ma_hs.');
    if (hs[m]) add('loi', 'Trùng mã học sinh ' + m + '.');
    hs[m] = 1;
    if (s_(r.ma_lop) && !lops[upper_(r.ma_lop)]) add('canh_bao', 'Học sinh ' + m + ' thuộc lớp "' + s_(r.ma_lop) + '" không có trong tab Lop.');
    var q = upper_(r.ma_qr);
    if (q && qr[q]) add('canh_bao', 'Trùng mã QR ' + q + ' (học sinh ' + m + ').');
    if (q) qr[q] = 1;
    if (s_(r.ma_ca_nhan) && !normCode_(r.ma_ca_nhan)) add('canh_bao', 'Mã cá nhân của ' + m + ' sai dạng (sẽ sinh lại khi in phiếu).');
  });
  var trig = ScriptApp.getProjectTriggers().filter(function (t) { return t.getHandlerFunction() === 'capNhatSnapshot'; }).length;
  if (!trig) add('canh_bao', 'Chưa có trigger capNhatSnapshot — hãy chạy taoTrigger().');
  if (trig > 1) add('canh_bao', 'Có ' + trig + ' trigger capNhatSnapshot trùng nhau — chạy lại taoTrigger() để dọn.');
  return out;
}
