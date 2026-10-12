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
