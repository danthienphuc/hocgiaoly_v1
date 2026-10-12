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
