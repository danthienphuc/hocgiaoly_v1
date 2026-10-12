// Nạp dữ liệu mẫu (dev/seed.json) vào mã GAS đang chạy trong bộ giả lập.
import { readFileSync } from 'node:fs';

export const SEED_PATH = new URL('./seed.json', import.meta.url);

export function readSeed(path = SEED_PATH) {
  return JSON.parse(readFileSync(path, 'utf8'));
}

const DAY = 86400000;
const ymdDays = (s) => Math.floor(Date.parse(`${s}T00:00:00Z`) / DAY);
const daysYmd = (n) => new Date(n * DAY).toISOString().slice(0, 10);

function isoWeekOf(days) {
  const dow = (new Date(days * DAY).getUTCDay() + 6) % 7;
  const thu = days - dow + 3;
  const y = new Date(thu * DAY).getUTCFullYear();
  const w = Math.floor((thu - ymdDays(`${y}-01-01`)) / 7) + 1;
  return `${y}-W${String(w).padStart(2, '0')}`;
}

function isoWeekMonday(s) {
  const [y, w] = s.split('-W').map(Number);
  const jan4 = ymdDays(`${y}-01-04`);
  const dow = (new Date(jan4 * DAY).getUTCDay() + 6) % 7;
  return jan4 - dow + (w - 1) * 7;
}

/** Số tuần giữa ngày neo của seed và hôm nay (giờ Việt Nam). */
export function weeksSinceAnchor(seed, nowMs) {
  const today = new Date(nowMs + 7 * 3600000).toISOString().slice(0, 10);
  return Math.floor((ymdDays(today) - ymdDays(seed.anchor)) / 7);
}

/** Dời mọi ngày "yyyy-mm-dd" và tuần "yyyy-Www" của seed đi một số tuần (giữ nguyên thứ trong tuần). */
export function shiftSeed(seed, weeks) {
  if (!weeks) return seed;
  const walk = (v) => {
    if (typeof v === 'string') {
      if (/^\d{4}-\d{2}-\d{2}$/.test(v)) return daysYmd(ymdDays(v) + weeks * 7);
      if (/^\d{4}-W\d{2}$/.test(v)) return isoWeekOf(isoWeekMonday(v) + weeks * 7);
      return v;
    }
    if (Array.isArray(v)) return v.map(walk);
    if (v && typeof v === 'object') return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, walk(x)]));
    return v;
  };
  const out = walk(seed);
  const y = Number(out.cauHinh.ngay_bat_dau.slice(0, 4));
  out.cauHinh.nam_hoc = `${y}-${y + 1}`;
  return out;
}

/** Cài đặt + nạp seed: tab, cấu hình, GLV (PIN biết trước), học sinh, lịch, nhật ký điểm danh/điểm/giỏ hoa; rồi dựng snapshot. */
export function seedGas(gas, seed) {
  const { ctx, fakes } = gas;
  gas.run('caiDatLanDau');
  fakes.props.setProperty('SECRET', seed.secrets.SECRET);
  fakes.props.setProperty('PEPPER', seed.secrets.PEPPER);
  ctx.beginRequest_();
  const cfgTab = ctx.readTab_('CauHinh');
  for (const [k, v] of Object.entries(seed.cauHinh)) {
    const r = ctx.findRow_(cfgTab, ['khoa'], [k]);
    if (r) ctx.updateRow_('CauHinh', r._r, { gia_tri: v });
    else ctx.appendRows_('CauHinh', [{ khoa: k, gia_tri: v }]);
  }
  ctx.appendRows_('Khoi', seed.khoi);
  ctx.appendRows_('Lop', seed.lop);
  ctx.rewriteTab_('GLV', seed.glv.map(({ pin, ...g }) => {
    const salt = `seed${g.ma_glv}`;
    return { ...g, pin_salt: salt, pin_hash: ctx.hashPin_(salt, pin, seed.secrets.PEPPER), epoch: 0, khoa: false, trang_thai: 'hoat_dong' };
  }));
  ctx.appendRows_('HocSinh', seed.hocSinh.map((h) => ({ trang_thai: 'hoc', ngay_vao: seed.cauHinh.ngay_bat_dau, ...h })));
  ctx.appendRows_('LichNamHoc', seed.lichNamHoc);
  ctx.appendRows_('LichLe', seed.lichLe);
  ctx.appendRows_('BangTin', seed.bangTin);
  ctx.appendRows_('YNguyen', seed.yNguyen);
  ctx.appendRows_('TaiNguyen', seed.taiNguyen);
  ctx.appendRows_('GiaoAn', seed.giaoAn);
  ctx.appendRows_('SinhHoat', seed.sinhHoat);
  let seq = 0;
  const cid = (n) => `seed${String(n).padStart(12, '0')}`;
  const tsOf = (ngay) => Date.parse(`${ngay}T10:00:00+07:00`);
  const lastSeq = {};
  const dd = [];
  for (const s of seed.diemDanh) {
    seq++;
    const ts = tsOf(s.ngay);
    for (const [hs, tt] of Object.entries(s.tt)) {
      dd.push({ seq, ts, cid: cid(seq), ma_lop: s.lop, ngay: s.ngay, buoi: s.buoi, ma_hs: hs, tt, cach: 'tay', ma_glv: s.glv, ts_may: ts });
    }
    lastSeq[s.lop] = seq;
  }
  ctx.appendRows_('DiemDanh', dd);
  const di = [];
  for (const s of seed.diem) {
    seq++;
    const ts = tsOf(s.ngay);
    for (const [hs, d] of Object.entries(s.diem)) {
      di.push({ seq, ts, cid: cid(seq), ma_lop: s.lop, ma_hs: hs, loai: s.loai, dot: s.dot, diem: d, ghi_chu: '', ma_glv: s.glv, ts_may: ts });
    }
    lastSeq[s.lop] = seq;
  }
  ctx.appendRows_('Diem', di);
  const gh = [];
  for (const s of seed.gioHoa) {
    seq++;
    const ts = tsOf(seed.anchor);
    for (const [k, n] of Object.entries(s.counts)) {
      gh.push({ seq, ts, cid: cid(seq), ma_lop: s.lop, tuan: s.tuan, loai_hoa: k, so: n, nguoi: s.nguoi });
    }
    lastSeq[s.lop] = seq;
  }
  ctx.appendRows_('GioHoa', gh);
  fakes.props.setProperty('SEQ', String(seq));
  for (const [lop, s] of Object.entries(lastSeq)) fakes.props.setProperty(`CV_${lop}`, String(s));
  ctx.markDirty_('*');
  ctx.beginRequest_();
  ctx.runBuild_(true);
  return { seq };
}
