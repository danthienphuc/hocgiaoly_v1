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
