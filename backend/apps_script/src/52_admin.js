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
