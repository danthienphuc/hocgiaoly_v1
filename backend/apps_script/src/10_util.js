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
