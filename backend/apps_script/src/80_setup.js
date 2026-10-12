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
