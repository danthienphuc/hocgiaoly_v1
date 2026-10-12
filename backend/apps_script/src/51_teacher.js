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
