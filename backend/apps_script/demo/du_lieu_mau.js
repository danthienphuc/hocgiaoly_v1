/**
 * du_lieu_mau.js — GIÁO XỨ MẪU: nạp dữ liệu mẫu (giống máy chủ mô phỏng dev/server.mjs) vào một Sheet MỚI.
 * Dùng cho người duyệt Google Play và buổi tập huấn giáo lý viên. KHÔNG BAO GIỜ dán vào giáo xứ thật.
 *
 * Dữ liệu nằm ở biến DU_LIEU_MAU_ (tools/build_demo.mjs sinh từ dev/seed.json, bỏ "_note" và "secrets").
 * PIN mẫu được băm bằng PEPPER của CHÍNH Sheet này (bí mật "-dev-only" của máy chủ mô phỏng không bao giờ được dùng).
 * Quy ước như src/: cấp cao nhất chỉ có `function` và `var` gán literal; hàm nội bộ kết thúc bằng `_`.
 */

/** Các tab phải còn TRỐNG thì mới được nạp (đúng như vừa chạy caiDatLanDau xong). */
var DEMO_EMPTY_TABS_ = ['Khoi', 'Lop', 'HocSinh', 'LichNamHoc', 'LichLe', 'BangTin', 'YNguyen', 'GiaoAn', 'SinhHoat', 'TaiNguyen',
  'DiemDanh', 'Diem', 'GioHoa'];

/**
 * Chạy TAY trong trình soạn thảo, SAU caiDatLanDau(): nạp giáo xứ mẫu (3 lớp, 3 GLV, 25 em, lịch, điểm danh, điểm…),
 * ngày được dời vào năm học hiện tại; dựng snapshot; in tài khoản/PIN mẫu và mã lớp ra Nhật ký thực thi.
 * Từ chối (không ghi gì) nếu chưa cài đặt hoặc Sheet đã có dữ liệu — để không bao giờ trộn dữ liệu giả vào giáo xứ thật.
 */
function napDuLieuMau() {
  beginRequest_();
  var seed = demoSeed_();
  var n;
  try {
    n = withLock_(function () {
      beginRequest_();
      var why = demoGuard_();
      if (why) throw new Error('CHƯA NẠP GÌ. ' + why);
      return demoWrite_(seed);
    });
  } catch (e) {
    Logger.log('⛔ ' + ((e && e.message) || e));
    throw e;
  }
  log_('canh_bao', 'napDuLieuMau', 'editor', 'Nạp dữ liệu MẪU: ' + n.lop + ' lớp, ' + n.glv + ' GLV, ' + n.hocSinh + ' em, ' +
    n.diemDanh + ' dòng điểm danh, ' + n.diem + ' dòng điểm, ' + n.gioHoa + ' dòng giỏ hoa');
  beginRequest_();
  var build = runBuild_(true);
  var lines = demoSummary_(seed, n, build);
  lines.forEach(function (l) { Logger.log(l); });
  return { counts: n, build: build, message: lines.join('\n') };
}

// ───────────────────────── Kiểm tra trước khi nạp ─────────────────────────

/** Lý do từ chối ('' = được nạp). Chỉ ĐỌC, không ghi gì. */
function demoGuard_() {
  var fresh = 'Dữ liệu mẫu chỉ nạp được vào một Google Sheet MỚI dành riêng cho giáo xứ mẫu, ngay sau khi chạy caiDatLanDau() — ' +
    'không bao giờ nạp vào giáo xứ thật.';
  if (!isSetup_()) return 'Sheet này chưa cài đặt (chưa có SECRET/PEPPER). Hãy chạy caiDatLanDau() trước, rồi chạy lại napDuLieuMau().';
  var ss = ss_();
  var missing = DEMO_EMPTY_TABS_.concat(['CauHinh', 'GLV']).filter(function (name) { return !ss.getSheetByName(name); });
  if (missing.length) return 'Thiếu tab ' + missing.join(', ') + '. Hãy chạy lại caiDatLanDau() trước.';
  var busy = [];
  DEMO_EMPTY_TABS_.forEach(function (name) {
    var k = readTab_(name).rows.length;
    if (k) busy.push(name + ': ' + k + ' dòng');
  });
  var others = readTab_('GLV').rows.filter(function (r) { return upper_(r.ma_glv) !== 'ADMIN1'; }).length;
  if (others) busy.push('GLV: ' + others + ' tài khoản ngoài ADMIN1');
  var ten = s_(cfg_().ten_xu);
  if (ten && ten !== demoDefaultName_() && !/\(mẫu\)/i.test(ten)) busy.push('CauHinh.ten_xu đã đặt là "' + clip_(ten, 60) + '"');
  if (busy.length) return 'Sheet này ĐÃ CÓ dữ liệu (' + busy.slice(0, 4).join('; ') + (busy.length > 4 ? '; …' : '') + '). ' + fresh;
  return '';
}

function demoDefaultName_() {
  for (var i = 0; i < CFG_DEFAULTS.length; i++) if (CFG_DEFAULTS[i][0] === 'ten_xu') return CFG_DEFAULTS[i][1];
  return '';
}

// ───────────────────────── Dời ngày vào năm học hiện tại ─────────────────────────

/** Số tuần từ ngày neo của dữ liệu mẫu đến hôm nay (giờ Việt Nam) — như weeksSinceAnchor() ở dev/seed.mjs. */
function demoWeeks_(anchor) {
  return Math.floor((ymdDays_(today_()) - ymdDays_(anchor)) / 7);
}

/** Bản SAO của v, mọi "yyyy-mm-dd" và tuần "yyyy-Www" dời đi `weeks` tuần (giữ nguyên thứ trong tuần) — như shiftSeed(). */
function demoShift_(v, weeks) {
  if (typeof v === 'string') {
    if (/^\d{4}-\d{2}-\d{2}$/.test(v)) return daysYmd_(ymdDays_(v) + weeks * 7);
    if (/^\d{4}-W\d{2}$/.test(v)) return isoWeek_(daysYmd_(isoWeekMonday_(v) + weeks * 7));
    return v;
  }
  if (Array.isArray(v)) return v.map(function (x) { return demoShift_(x, weeks); });
  if (v && typeof v === 'object') {
    var o = {};
    for (var k in v) if (v.hasOwnProperty(k)) o[k] = demoShift_(v[k], weeks);
    return o;
  }
  return v;
}

/** Dữ liệu mẫu đã dời ngày; nam_hoc tính lại theo ngay_bat_dau; tên xứ luôn có chữ "(mẫu)". */
function demoSeed_() {
  var s = demoShift_(DU_LIEU_MAU_, demoWeeks_(DU_LIEU_MAU_.anchor));
  var y = Number(s.cauHinh.ngay_bat_dau.substring(0, 4));
  s.cauHinh.nam_hoc = y + '-' + (y + 1);
  var ten = s_(s.cauHinh.ten_xu) || 'Giáo xứ';
  s.cauHinh.ten_xu = /\(mẫu\)/i.test(ten) ? ten : ten + ' (mẫu)';
  return s;
}

// ───────────────────────── Ghi (trong ScriptLock) ─────────────────────────

function demoCid_(n) {
  return 'seed' + ('000000000000' + n).slice(-12);
}

function demoTs_(ngay) {
  return Date.parse(ngay + 'T10:00:00+07:00');
}

/** Ghi mọi tab như seedGas() của máy chủ mô phỏng. Trả về số dòng đã ghi. */
function demoWrite_(seed) {
  var cfgTab = readTab_('CauHinh');
  Object.keys(seed.cauHinh).forEach(function (k) {
    var r = findRow_(cfgTab, ['khoa'], [k]);
    if (r) updateRow_('CauHinh', r._r, { gia_tri: seed.cauHinh[k] });
    else appendRows_('CauHinh', [{ khoa: k, gia_tri: seed.cauHinh[k] }]);
  });
  appendRows_('Khoi', seed.khoi);
  appendRows_('Lop', seed.lop);
  // GLV: PIN mẫu băm bằng PEPPER của Sheet này. ADMIN1 do caiDatLanDau tạo được ghi đè (PIN ngẫu nhiên cũ hết hiệu lực).
  var pepper = getProp_('PEPPER');
  var glvTab = readTab_('GLV');
  var addGlv = [];
  seed.glv.forEach(function (g) {
    var row = {};
    for (var k in g) if (g.hasOwnProperty(k) && k !== 'pin') row[k] = g[k];
    var salt = randomCode_(16);
    row.pin_salt = salt;
    row.pin_hash = hashPin_(salt, g.pin, pepper);
    row.khoa = false;
    row.trang_thai = 'hoat_dong';
    var ex = findRow_(glvTab, ['ma_glv'], [g.ma_glv]);
    if (ex) {
      row.epoch = (Number(ex.epoch) || 0) + 1;
      updateRow_('GLV', ex._r, row);
    } else {
      row.epoch = 0;
      addGlv.push(row);
    }
  });
  appendRows_('GLV', addGlv);
  appendRows_('HocSinh', seed.hocSinh.map(function (h) {
    var row = { trang_thai: 'hoc', ngay_vao: seed.cauHinh.ngay_bat_dau };
    for (var k in h) if (h.hasOwnProperty(k)) row[k] = h[k];
    return row;
  }));
  ['lichNamHoc:LichNamHoc', 'lichLe:LichLe', 'bangTin:BangTin', 'yNguyen:YNguyen', 'taiNguyen:TaiNguyen', 'giaoAn:GiaoAn',
    'sinhHoat:SinhHoat'].forEach(function (x) {
    var p = x.split(':');
    appendRows_(p[1], seed[p[0]]);
  });
  // Nhật ký chỉ-thêm (điểm danh, điểm, giỏ hoa): mỗi "buổi" một seq/cid như khi app gửi lô.
  var seq = seqNow_();
  var lastSeq = {};
  var dd = [];
  seed.diemDanh.forEach(function (s) {
    seq++;
    var ts = demoTs_(s.ngay);
    Object.keys(s.tt).forEach(function (hs) {
      dd.push({ seq: seq, ts: ts, cid: demoCid_(seq), ma_lop: s.lop, ngay: s.ngay, buoi: s.buoi, ma_hs: hs, tt: s.tt[hs], cach: 'tay',
        ma_glv: s.glv, ts_may: ts });
    });
    lastSeq[s.lop] = seq;
  });
  appendRows_('DiemDanh', dd);
  var di = [];
  seed.diem.forEach(function (s) {
    seq++;
    var ts = demoTs_(s.ngay);
    Object.keys(s.diem).forEach(function (hs) {
      di.push({ seq: seq, ts: ts, cid: demoCid_(seq), ma_lop: s.lop, ma_hs: hs, loai: s.loai, dot: s.dot, diem: s.diem[hs], ghi_chu: '',
        ma_glv: s.glv, ts_may: ts });
    });
    lastSeq[s.lop] = seq;
  });
  appendRows_('Diem', di);
  var gh = [];
  seed.gioHoa.forEach(function (s) {
    seq++;
    var ts = demoTs_(seed.anchor);
    Object.keys(s.counts).forEach(function (k) {
      gh.push({ seq: seq, ts: ts, cid: demoCid_(seq), ma_lop: s.lop, tuan: s.tuan, loai_hoa: k, so: s.counts[k], nguoi: s.nguoi });
    });
    lastSeq[s.lop] = seq;
  });
  appendRows_('GioHoa', gh);
  setProp_('SEQ', seq);
  Object.keys(lastSeq).forEach(function (lop) { bumpClassVer_(lop, lastSeq[lop]); });
  markDirty_('*');
  return {
    khoi: seed.khoi.length, lop: seed.lop.length, glv: seed.glv.length, hocSinh: seed.hocSinh.length, diemDanh: dd.length, diem: di.length,
    gioHoa: gh.length, seq: seq
  };
}

// ───────────────────────── Tóm tắt (Nhật ký thực thi) ─────────────────────────

function demoPad_(s, n) {
  s = String(s);
  while (s.length < n) s += ' ';
  return s;
}

function demoSummary_(seed, n, build) {
  var c = seed.cauHinh;
  var lines = [
    '✅ Đã nạp GIÁO XỨ MẪU vào Sheet "' + ss_().getName() + '" — CHỈ dùng cho người duyệt Google Play / tập huấn GLV, không phải giáo xứ thật.',
    'Giáo xứ: ' + c.ten_xu + ' · năm học ' + c.nam_hoc + ' (' + c.ngay_bat_dau + ' → ' + c.ngay_ket_thuc + ')',
    'Đã nạp: ' + n.khoi + ' khối, ' + n.lop + ' lớp, ' + n.glv + ' GLV, ' + n.hocSinh + ' em, ' + n.diemDanh + ' dòng điểm danh, ' +
      n.diem + ' dòng điểm, ' + n.gioHoa + ' dòng giỏ hoa.',
    'Tài khoản giáo lý viên (mã · PIN) — PIN ngẫu nhiên của ADMIN1 do caiDatLanDau in ra đã được thay bằng PIN mẫu:'
  ];
  seed.glv.forEach(function (g) {
    lines.push('   ' + demoPad_(g.ma_glv, 7) + ' ' + g.pin + '  ' + (s_(g.vai_tro).toLowerCase() === 'admin' ? 'admin — mọi lớp' : 'lớp ' + g.lop));
  });
  lines.push('Mã lớp cho phụ huynh / học sinh:');
  readTab_('Lop').rows.forEach(function (r) {
    lines.push('   ' + upper_(r.ma_lop) + '-' + (normDoc_(r.ma_doc) || '?') + '  (' + s_(r.ten_lop) + ')');
  });
  var h = seed.hocSinh[0];
  lines.push('Ví dụ mã cá nhân: ' + h.ma_ca_nhan + ' (' + h.ten_thanh + ' ' + h.ho_ten + ', lớp ' + h.ma_lop + ')');
  lines.push('Snapshot: ' + build);
  lines.push('Bước tiếp: Triển khai → Tùy chọn triển khai mới → Ứng dụng web (Thực thi: Tôi · Ai có quyền: Bất kỳ ai), rồi chạy taoTrigger().');
  return lines;
}
