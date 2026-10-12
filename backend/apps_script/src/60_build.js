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
