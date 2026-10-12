// Bộ giả lập dịch vụ Google Apps Script cho Node (không cần Google thật).
// SpreadsheetApp (mảng 2D, mô phỏng Sheets tự đổi kiểu dữ liệu), LockService, CacheService (đồng hồ giả),
// PropertiesService, ContentService, ScriptApp, Utilities (dựa trên node:crypto), Logger, Session.
import { createHash, createHmac, randomUUID } from 'node:crypto';

const TZ = 'Asia/Ho_Chi_Minh';

// ───────────────────────── Đồng hồ ─────────────────────────

export function createClock(start) {
  let t = start ?? null;
  return {
    now: () => (t === null ? Date.now() : t),
    set(ms) { t = ms; },
    advance(ms) { if (t === null) t = Date.now(); t += ms; },
    get fixed() { return t !== null; },
  };
}

// ───────────────────────── Byte & chuỗi ─────────────────────────

function toBuf(v, what = 'giá trị') {
  if (typeof v === 'string') return Buffer.from(v, 'utf8');
  if (Array.isArray(v)) {
    for (const b of v) {
      if (!Number.isInteger(b) || b < -128 || b > 127) throw new TypeError(`Byte[] không hợp lệ (${what}): ${b}`);
    }
    return Buffer.from(v.map((b) => b & 255));
  }
  throw new TypeError(`Kiểu không hỗ trợ cho ${what}: ${typeof v}`);
}

const signed = (buf) => Array.from(buf, (b) => (b > 127 ? b - 256 : b));

function formatDate(date, tz, pattern) {
  if (Object.prototype.toString.call(date) !== '[object Date]') throw new TypeError('formatDate cần Date');
  const parts = Object.fromEntries(
    new Intl.DateTimeFormat('en-GB', {
      timeZone: tz || TZ, year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit',
      second: '2-digit', hourCycle: 'h23',
    }).formatToParts(date).map((p) => [p.type, p.value]),
  );
  return pattern.replace(/yyyy|MM|dd|HH|H|mm|ss/g, (tok) => {
    switch (tok) {
      case 'yyyy': return parts.year;
      case 'MM': return parts.month;
      case 'dd': return parts.day;
      case 'HH': return parts.hour;
      case 'H': return String(Number(parts.hour));
      case 'mm': return parts.minute;
      case 'ss': return parts.second;
      default: return tok;
    }
  });
}

// ───────────────────────── Spreadsheet ─────────────────────────

/** Mô phỏng cách Sheets tự đổi kiểu khi ghi bằng setValues (trừ khi ô định dạng '@' hoặc chuỗi bắt đầu bằng "'"). */
function convertForCell(v, textFormat) {
  if (v === null || v === undefined) return '';
  if (typeof v === 'number' || typeof v === 'boolean') return v;
  if (Object.prototype.toString.call(v) === '[object Date]') return new Date(v.getTime());
  if (typeof v !== 'string') return String(v);
  if (v.startsWith("'")) return v.slice(1);
  if (textFormat) return v;
  if (v.startsWith('=')) return { formula: v };
  if (/^[+-]?\d+(\.\d+)?$/.test(v)) return Number(v);
  if (/^\d{4}-\d{2}-\d{2}$/.test(v)) return new Date(Date.parse(`${v}T00:00:00+07:00`));
  if (/^(true|false)$/i.test(v)) return v.toLowerCase() === 'true';
  return v;
}

class FakeRange {
  constructor(sheet, row, col, nr, nc) {
    for (const [n, v] of [['row', row], ['column', col], ['numRows', nr], ['numColumns', nc]]) {
      if (!Number.isInteger(v) || v < 1) throw new Error(`Range ${n} không hợp lệ: ${v}`);
    }
    Object.assign(this, { sheet, row, col, nr, nc });
  }
  getRow() { return this.row; }
  getColumn() { return this.col; }
  getNumRows() { return this.nr; }
  getNumColumns() { return this.nc; }
  getValues() {
    const out = [];
    for (let r = 0; r < this.nr; r++) {
      const line = [];
      for (let c = 0; c < this.nc; c++) {
        const v = this.sheet._get(this.row + r, this.col + c);
        line.push(v && typeof v === 'object' && 'formula' in v ? '#FORMULA' : v instanceof Date ? new Date(v.getTime()) : v);
      }
      out.push(line);
    }
    return out;
  }
  getValue() { return this.getValues()[0][0]; }
  setValues(values) {
    if (!Array.isArray(values) || values.length !== this.nr) {
      throw new Error(`Số hàng không khớp: dữ liệu ${values?.length}, vùng ${this.nr}`);
    }
    values.forEach((line, r) => {
      if (!Array.isArray(line) || line.length !== this.nc) throw new Error(`Số cột không khớp: dữ liệu ${line?.length}, vùng ${this.nc}`);
      line.forEach((v, c) => {
        const rr = this.row + r, cc = this.col + c;
        this.sheet._set(rr, cc, convertForCell(v, this.sheet._fmt(rr, cc) === '@'));
      });
    });
    this.sheet.ss.writes++;
    return this;
  }
  setValue(v) { return this.setValues([[v]]); }
  setFormula(f) {
    this.sheet._set(this.row, this.col, { formula: f });
    return this;
  }
  getFormula() {
    const v = this.sheet._get(this.row, this.col);
    return v && typeof v === 'object' && 'formula' in v ? v.formula : '';
  }
  setNumberFormat(fmt) {
    const s = this.sheet;
    if (this.row <= 2 && this.row + this.nr - 1 >= s.getMaxRows()) {
      for (let c = 0; c < this.nc; c++) s.colFormats[this.col + c] = fmt;
    } else {
      for (let r = 0; r < this.nr; r++) for (let c = 0; c < this.nc; c++) s.cellFormats.set(`${this.row + r},${this.col + c}`, fmt);
    }
    return this;
  }
  setNumberFormats(fmts) {
    fmts.forEach((line, r) => line.forEach((f, c) => this.sheet.cellFormats.set(`${this.row + r},${this.col + c}`, f)));
    return this;
  }
  clearContent() {
    for (let r = 0; r < this.nr; r++) for (let c = 0; c < this.nc; c++) this.sheet._set(this.row + r, this.col + c, '');
    return this;
  }
  setFontWeight() { return this; }
  setBackground() { return this; }
}

class FakeSheet {
  constructor(ss, name) {
    this.ss = ss;
    this.name = name;
    this.data = [];
    this.colFormats = {};
    this.cellFormats = new Map();
    this.frozen = 0;
    this.hidden = false;
    this.protections = [];
    this.maxRows = 1000;
  }
  _get(r, c) {
    const line = this.data[r - 1];
    const v = line ? line[c - 1] : undefined;
    return v === undefined || v === null ? '' : v;
  }
  _set(r, c, v) {
    while (this.data.length < r) this.data.push([]);
    const line = this.data[r - 1];
    while (line.length < c) line.push('');
    line[c - 1] = v;
    if (r > this.maxRows) this.maxRows = r;
  }
  _fmt(r, c) { return this.cellFormats.get(`${r},${c}`) ?? this.colFormats[c]; }
  getName() { return this.name; }
  setName(n) { this.name = n; return this; }
  getLastRow() {
    for (let r = this.data.length; r >= 1; r--) {
      if ((this.data[r - 1] || []).some((v) => v !== '' && v !== null && v !== undefined)) return r;
    }
    return 0;
  }
  getLastColumn() {
    let m = 0;
    for (const line of this.data) {
      for (let c = line.length; c >= 1; c--) {
        const v = line[c - 1];
        if (v !== '' && v !== null && v !== undefined) { m = Math.max(m, c); break; }
      }
    }
    return m;
  }
  getMaxRows() { return Math.max(this.maxRows, this.data.length); }
  getMaxColumns() { return 26; }
  getRange(row, col, nr = 1, nc = 1) { return new FakeRange(this, row, col, nr, nc); }
  getDataRange() { return new FakeRange(this, 1, 1, Math.max(1, this.getLastRow()), Math.max(1, this.getLastColumn())); }
  appendRow(arr) {
    const r = this.getLastRow() + 1;
    arr.forEach((v, i) => this._set(r, i + 1, convertForCell(v, this._fmt(r, i + 1) === '@')));
    this.ss.writes++;
    return this;
  }
  deleteRows(start, n) {
    if (this.getMaxRows() - n < this.frozen + 1) throw new Error('Không thể xoá tất cả các hàng không cố định.');
    this.data.splice(start - 1, n);
    this.maxRows = Math.max(1, this.maxRows - n);
    return this;
  }
  deleteRow(r) { return this.deleteRows(r, 1); }
  setFrozenRows(n) { this.frozen = n; return this; }
  getFrozenRows() { return this.frozen; }
  hideSheet() { this.hidden = true; return this; }
  isSheetHidden() { return this.hidden; }
  protect() {
    const p = { description: '', warningOnly: false };
    const api = {
      setDescription(d) { p.description = d; return api; },
      setWarningOnly(w) { p.warningOnly = w; return api; },
      removeEditors() { return api; },
    };
    this.protections.push(p);
    return api;
  }
  clear() { this.data = []; return this; }
  /** Tiện cho test: các hàng dữ liệu dạng object theo tiêu đề. */
  rowsAsObjects() {
    const h = (this.data[0] || []).map((x) => String(x).toLowerCase());
    return this.data.slice(1).filter((l) => l.some((v) => v !== '')).map((l) => Object.fromEntries(h.map((k, i) => [k, l[i] ?? ''])));
  }
}

class FakeSpreadsheet {
  constructor(name = 'Học Giáo Lý (giả lập)') {
    this.name = name;
    this.sheets = [];
    this.writes = 0;
  }
  getName() { return this.name; }
  getId() { return 'fake-spreadsheet-id'; }
  getSpreadsheetTimeZone() { return TZ; }
  getSheets() { return this.sheets.slice(); }
  getSheetByName(n) { return this.sheets.find((s) => s.name === n) || null; }
  insertSheet(n) {
    if (this.getSheetByName(n)) throw new Error(`Đã có trang tính tên "${n}"`);
    const s = new FakeSheet(this, n);
    this.sheets.push(s);
    return s;
  }
  deleteSheet(s) { this.sheets = this.sheets.filter((x) => x !== s); }
}

// ───────────────────────── Lock / Cache / Properties ─────────────────────────

class FakeLock {
  constructor(fakes, name) { this.fakes = fakes; this.name = name; this.held = false; }
  tryLock() {
    if (this.fakes.busy[this.name] || this.held) return false;
    this.held = true;
    this.fakes.lockLog.push(`${this.name}:lock`);
    return true;
  }
  waitLock(ms) { if (!this.tryLock(ms)) throw new Error('Lock timeout: another process was holding the lock for too long.'); }
  releaseLock() { if (this.held) this.fakes.lockLog.push(`${this.name}:release`); this.held = false; }
  hasLock() { return this.held; }
}

class FakeCache {
  constructor(clock) { this.clock = clock; this.map = new Map(); }
  _alive(k) {
    const e = this.map.get(k);
    if (!e) return null;
    if (e.exp <= this.clock.now()) { this.map.delete(k); return null; }
    return e;
  }
  get(k) { const e = this._alive(k); return e ? e.v : null; }
  put(k, v, ttl = 600) {
    if (typeof k !== 'string' || k.length > 250) throw new Error(`Khoá cache không hợp lệ: ${k}`);
    if (typeof v !== 'string') throw new TypeError('CacheService chỉ lưu chuỗi');
    if (Buffer.byteLength(v, 'utf8') > 100 * 1024) throw new Error(`Giá trị cache quá 100KB (${k})`);
    if (ttl > 21600) throw new Error('TTL cache tối đa 21600 giây');
    this.map.set(k, { v, exp: this.clock.now() + ttl * 1000 });
  }
  getAll(keys) {
    const out = {};
    for (const k of keys) { const e = this._alive(k); if (e) out[k] = e.v; }
    return out;
  }
  putAll(obj, ttl = 600) { for (const [k, v] of Object.entries(obj)) this.put(k, v, ttl); }
  remove(k) { this.map.delete(k); }
  removeAll(keys) { keys.forEach((k) => this.map.delete(k)); }
  clear() { this.map.clear(); }
}

class FakeProps {
  constructor() { this.map = new Map(); }
  getProperty(k) { return this.map.has(k) ? this.map.get(k) : null; }
  setProperty(k, v) { this.map.set(k, String(v)); return this; }
  deleteProperty(k) { this.map.delete(k); return this; }
  getProperties() { return Object.fromEntries(this.map); }
  setProperties(obj, deleteOthers) {
    if (deleteOthers) this.map.clear();
    for (const [k, v] of Object.entries(obj)) this.map.set(k, String(v));
    return this;
  }
  getKeys() { return [...this.map.keys()]; }
  deleteAllProperties() { this.map.clear(); return this; }
}

// ───────────────────────── Tạo bộ giả lập ─────────────────────────

/**
 * @param {{now?: number, seed?: string, quiet?: boolean}} opts
 *   now: thời điểm cố định (ms) — bỏ trống = đồng hồ thật; seed: làm getUuid() tất định (cho fixture hợp đồng).
 */
export function createFakes(opts = {}) {
  const clock = createClock(opts.now);
  const ss = new FakeSpreadsheet();
  const cache = new FakeCache(clock);
  const props = new FakeProps();
  const logs = [];
  const triggers = [];
  let uuidCounter = 0;
  const fakes = { clock, ss, cache, props, logs, triggers, busy: {}, lockLog: [], spreadsheetMissing: false };
  const locks = { script: new FakeLock(fakes, 'script'), document: new FakeLock(fakes, 'document'), user: new FakeLock(fakes, 'user') };
  fakes.locks = locks;

  const Utilities = {
    DigestAlgorithm: { SHA_256: 'SHA_256', SHA_1: 'SHA_1', MD5: 'MD5' },
    Charset: { UTF_8: 'UTF-8' },
    computeHmacSha256Signature(value, key) {
      return signed(createHmac('sha256', toBuf(key, 'key')).update(toBuf(value, 'value')).digest());
    },
    computeDigest(alg, value) {
      if (alg !== 'SHA_256') throw new Error(`Chỉ hỗ trợ SHA_256 trong bộ giả lập (nhận ${alg})`);
      return signed(createHash('sha256').update(toBuf(value)).digest());
    },
    base64EncodeWebSafe(data) { return toBuf(data).toString('base64').replace(/\+/g, '-').replace(/\//g, '_'); },
    base64DecodeWebSafe(s) {
      if (s.length % 4 !== 0) throw new Error('base64 thiếu ký tự đệm (=)');
      return signed(Buffer.from(s.replace(/-/g, '+').replace(/_/g, '/'), 'base64'));
    },
    base64Encode(data) { return toBuf(data).toString('base64'); },
    base64Decode(s) { return signed(Buffer.from(s, 'base64')); },
    newBlob(data) {
      let buf = toBuf(data ?? '');
      const blob = {
        getBytes: () => signed(buf),
        getDataAsString: (cs = 'UTF-8') => {
          if (!/^utf-?8$/i.test(cs)) throw new Error('Chỉ hỗ trợ UTF-8');
          return buf.toString('utf8');
        },
        setDataFromString: (s) => { buf = Buffer.from(s, 'utf8'); return blob; },
      };
      return blob;
    },
    formatDate,
    getUuid() {
      if (opts.seed === undefined) return randomUUID();
      const h = createHash('sha256').update(`${opts.seed}|${uuidCounter++}`).digest('hex');
      return `${h.slice(0, 8)}-${h.slice(8, 12)}-4${h.slice(13, 16)}-a${h.slice(17, 20)}-${h.slice(20, 32)}`;
    },
    sleep(ms) { clock.advance(ms); },
  };

  const globals = {
    SpreadsheetApp: { getActiveSpreadsheet: () => (fakes.spreadsheetMissing ? null : ss) },
    LockService: { getScriptLock: () => locks.script, getDocumentLock: () => locks.document, getUserLock: () => locks.user },
    CacheService: { getScriptCache: () => cache },
    PropertiesService: { getScriptProperties: () => props },
    ContentService: {
      MimeType: { JSON: 'application/json', TEXT: 'text/plain' },
      createTextOutput(s) {
        let mime = 'text/plain';
        const out = {
          getContent: () => s,
          setMimeType: (m) => { mime = m; return out; },
          getMimeType: () => mime,
        };
        return out;
      },
    },
    ScriptApp: {
      getProjectTriggers: () => triggers.slice(),
      deleteTrigger: (t) => { const i = triggers.indexOf(t); if (i >= 0) triggers.splice(i, 1); },
      newTrigger(fn) {
        const spec = { fn };
        const b = {
          timeBased() { return b; },
          everyMinutes(n) { spec.minutes = n; return b; },
          create() {
            const t = { getHandlerFunction: () => fn, getUniqueId: () => `t${triggers.length + 1}`, minutes: spec.minutes };
            triggers.push(t);
            return t;
          },
        };
        return b;
      },
    },
    Utilities,
    Logger: { log: (...a) => { logs.push(a.map(String).join(' ')); if (!opts.quiet && opts.echo) console.log(...a); } },
    Session: { getScriptTimeZone: () => TZ },
    console: {
      log: (...a) => logs.push(a.map(String).join(' ')),
      warn: (...a) => logs.push(a.map(String).join(' ')),
      error: (...a) => logs.push(a.map(String).join(' ')),
      info: (...a) => logs.push(a.map(String).join(' ')),
    },
  };
  fakes.globals = globals;
  return fakes;
}

// ───────────────────────── Lưu / nạp trạng thái (máy chủ mô phỏng) ─────────────────────────

export function serializeFakes(fakes) {
  const enc = (v) => (v instanceof Date ? { $date: v.getTime() } : v);
  return {
    sheets: fakes.ss.sheets.map((s) => ({
      name: s.name, data: s.data.map((l) => l.map(enc)), colFormats: s.colFormats, frozen: s.frozen, hidden: s.hidden,
    })),
    props: fakes.props.getProperties(),
    triggers: fakes.triggers.map((t) => ({ fn: t.getHandlerFunction(), minutes: t.minutes })),
  };
}

export function restoreFakes(fakes, state) {
  const dec = (v) => (v && typeof v === 'object' && '$date' in v ? new Date(v.$date) : v);
  fakes.ss.sheets = state.sheets.map((s) => {
    const sh = new FakeSheet(fakes.ss, s.name);
    sh.data = s.data.map((l) => l.map(dec));
    sh.colFormats = s.colFormats || {};
    sh.frozen = s.frozen || 0;
    sh.hidden = !!s.hidden;
    return sh;
  });
  fakes.props.setProperties(state.props || {}, true);
  fakes.triggers.length = 0;
  for (const t of state.triggers || []) {
    fakes.globals.ScriptApp.newTrigger(t.fn).timeBased().everyMinutes(t.minutes || 15).create();
  }
}
