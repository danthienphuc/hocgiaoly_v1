// DTO của lõi đồng bộ — đọc đúng JSON máy chủ trả (xem backend/apps_script/contract/*.json).
// Mọi lớp đều bất biến; `toJson()` để lưu đệm trên máy và để kiểm thử.
import 'dart:convert';

import 'api_contract.dart';
import 'codes.dart';

export 'codes.dart' show ClassCode, LinkKind, LinkPayload;

// ───────────────────────── Tiện ích đọc JSON ─────────────────────────

String _s(Object? v) => v == null ? '' : v.toString();
int _i(Object? v, [int d = 0]) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? d;
double _d(Object? v, [double d = 0]) => v is num ? v.toDouble() : double.tryParse(_s(v).replaceAll(',', '.')) ?? d;
bool _b(Object? v) => v == true || (v is String && RegExp(r'^(true|1|x|có|yes)$', caseSensitive: false).hasMatch(v.trim()));
Map<String, dynamic> _m(Object? v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<T> _l<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    (v is List ? v : const []).whereType<Map>().map((e) => f(Map<String, dynamic>.from(e))).toList();
List<String> _ls(Object? v) => (v is List ? v : const []).map((e) => e.toString()).toList();

DateTime? _date(String s) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s);
  return m == null ? null : DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
}

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

// ───────────────────────── Cấu hình máy ─────────────────────────

/// Máy chủ giáo xứ đã kết nối trên máy này (dùng cho GLV/admin).
class SyncConfig {
  final String server;
  final String tenXu;
  final String namHoc;

  /// Mã GLV gợi ý (từ QR cài máy) để điền sẵn màn đăng nhập.
  final String? maGlvHint;
  final DateTime savedAt;
  const SyncConfig({required this.server, required this.tenXu, required this.namHoc, this.maGlvHint, required this.savedAt});

  Map<String, dynamic> toJson() =>
      {'server': server, 'tenXu': tenXu, 'namHoc': namHoc, 'maGlvHint': maGlvHint, 'savedAt': savedAt.millisecondsSinceEpoch};
  factory SyncConfig.fromJson(Map<String, dynamic> j) => SyncConfig(
        server: _s(j['server']),
        tenXu: _s(j['tenXu']),
        namHoc: _s(j['namHoc']),
        maGlvHint: j['maGlvHint'] as String?,
        savedAt: DateTime.fromMillisecondsSinceEpoch(_i(j['savedAt'])),
      );
}

/// Kết quả `?a=ping`.
class PingInfo {
  final String tenXu;
  final String namHoc;
  final int schema;
  final String appToiThieu;
  const PingInfo({required this.tenXu, required this.namHoc, required this.schema, required this.appToiThieu});
  factory PingInfo.fromJson(Map<String, dynamic> j) => PingInfo(
        tenXu: _s(j['ten_xu']),
        namHoc: _s(j['nam_hoc']),
        schema: _i(j['schema'], 1),
        appToiThieu: _s(j['app_toi_thieu']),
      );
}

// ───────────────────────── Snapshot công khai ─────────────────────────

class MassTime {
  /// "CN", "T2"…"T7" hoặc ngày "yyyy-mm-dd" (lễ một lần).
  final String thu;
  final String gio;
  final String ten;
  final String doiTuong;
  final String diaDiem;
  const MassTime({required this.thu, required this.gio, this.ten = '', this.doiTuong = '', this.diaDiem = ''});
  factory MassTime.fromJson(Map<String, dynamic> j) => MassTime(
      thu: _s(j['thu']), gio: _s(j['gio']), ten: _s(j['ten']), doiTuong: _s(j['doi_tuong']), diaDiem: _s(j['dia_diem']));
  Map<String, dynamic> toJson() => {'thu': thu, 'gio': gio, 'ten': ten, 'doi_tuong': doiTuong, 'dia_diem': diaDiem};

  static const _days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  /// DateTime.monday…sunday; null nếu là ngày cụ thể.
  int? get weekday {
    final i = _days.indexOf(thu.toUpperCase());
    return i < 0 ? null : i + 1;
  }

  /// Ngày cụ thể (lễ một lần), null nếu lặp hằng tuần.
  DateTime? get date => _date(thu);

  String get dayLabel => switch (thu.toUpperCase()) {
        'CN' => 'Chúa Nhật',
        'T2' => 'Thứ Hai',
        'T3' => 'Thứ Ba',
        'T4' => 'Thứ Tư',
        'T5' => 'Thứ Năm',
        'T6' => 'Thứ Sáu',
        'T7' => 'Thứ Bảy',
        _ => thu,
      };

  /// (giờ, phút) — null nếu sai dạng.
  (int, int)? get time {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(gio);
    return m == null ? null : (int.parse(m[1]!), int.parse(m[2]!));
  }
}

class CalEvent {
  final String ngay;

  /// hoc | nghi | thi | le_trong | trai | bi_tich | han_nop | khac
  final String loai;
  final String tieuDe;

  /// 'all', mã khối hoặc mã lớp.
  final String phamVi;

  /// lessonId (vd. cap2_b06) hoặc văn bản.
  final String bai;
  final String ghiChu;
  const CalEvent({required this.ngay, required this.loai, required this.tieuDe, this.phamVi = 'all', this.bai = '', this.ghiChu = ''});
  factory CalEvent.fromJson(Map<String, dynamic> j) => CalEvent(
      ngay: _s(j['ngay']),
      loai: _s(j['loai']),
      tieuDe: _s(j['tieu_de']),
      phamVi: _s(j['pham_vi']).isEmpty ? 'all' : _s(j['pham_vi']),
      bai: _s(j['bai']),
      ghiChu: _s(j['ghi_chu']));
  Map<String, dynamic> toJson() =>
      {'ngay': ngay, 'loai': loai, 'tieu_de': tieuDe, 'pham_vi': phamVi, 'bai': bai, 'ghi_chu': ghiChu};

  DateTime? get date => _date(ngay);

  String get kindLabel => switch (loai) {
        'hoc' => 'Học giáo lý',
        'nghi' => 'Nghỉ học',
        'thi' => 'Kiểm tra',
        'le_trong' => 'Lễ trọng',
        'trai' => 'Trại / sinh hoạt',
        'bi_tich' => 'Lãnh bí tích',
        'han_nop' => 'Hạn nộp',
        _ => 'Sự kiện',
      };
}

class BulletinItem {
  final String id;
  final String ngay;
  final String hetHan;
  final String tieuDe;
  final String noiDung;
  final String link;
  final String anh;
  final bool ghim;
  const BulletinItem({required this.id, required this.tieuDe, this.ngay = '', this.hetHan = '', this.noiDung = '', this.link = '', this.anh = '', this.ghim = false});
  factory BulletinItem.fromJson(Map<String, dynamic> j) => BulletinItem(
      id: _s(j['id']),
      ngay: _s(j['ngay']),
      hetHan: _s(j['het_han']),
      tieuDe: _s(j['tieu_de']),
      noiDung: _s(j['noi_dung']),
      link: _s(j['link']),
      anh: _s(j['anh']),
      ghim: _b(j['ghim']));
  Map<String, dynamic> toJson() =>
      {'id': id, 'ngay': ngay, 'het_han': hetHan, 'tieu_de': tieuDe, 'noi_dung': noiDung, 'link': link, 'anh': anh, 'ghim': ghim};
}

/// Tài nguyên đã duyệt (video YouTube… — mở bằng ứng dụng ngoài, qua cổng phụ huynh).
class MediaItem {
  final String id;
  final String bai;
  final String loai;
  final String ma;
  final String tieuDe;
  final String luaTuoi;
  const MediaItem({required this.id, required this.ma, this.bai = '', this.loai = 'youtube', this.tieuDe = '', this.luaTuoi = ''});
  factory MediaItem.fromJson(Map<String, dynamic> j) => MediaItem(
      id: _s(j['id']),
      bai: _s(j['bai']),
      loai: _s(j['loai']).isEmpty ? 'youtube' : _s(j['loai']),
      ma: _s(j['ma']),
      tieuDe: _s(j['tieu_de']),
      luaTuoi: _s(j['lua_tuoi']));
  Map<String, dynamic> toJson() => {'id': id, 'bai': bai, 'loai': loai, 'ma': ma, 'tieu_de': tieuDe, 'lua_tuoi': luaTuoi};

  Uri? get url => loai == 'youtube' && RegExp(r'^[A-Za-z0-9_-]{6,20}$').hasMatch(ma) ? Uri.parse('https://www.youtube.com/watch?v=$ma') : null;
}

class KhoiInfo {
  final String maKhoi;
  final String tenKhoi;
  final String chuongTrinh;
  final String levelId;
  final String biTich;
  const KhoiInfo({required this.maKhoi, required this.tenKhoi, this.chuongTrinh = '', this.levelId = '', this.biTich = ''});
  factory KhoiInfo.fromJson(Map<String, dynamic> j) => KhoiInfo(
      maKhoi: _s(j['ma_khoi']), tenKhoi: _s(j['ten_khoi']), chuongTrinh: _s(j['chuong_trinh']), levelId: _s(j['level_id']), biTich: _s(j['bi_tich']));
  Map<String, dynamic> toJson() =>
      {'ma_khoi': maKhoi, 'ten_khoi': tenKhoi, 'chuong_trinh': chuongTrinh, 'level_id': levelId, 'bi_tich': biTich};
}

/// Thông tin công khai của xứ (`congKhai`).
class PublicInfo {
  final String chaXu;
  final String truongBan;
  final String lienHe;
  final String pwaUrl;

  /// Lễ buộc "MM-DD".
  final List<String> leBuoc;
  final String bibleUrlTemplate;
  final String nguonNoiDung;
  final bool qrCuaNhaTho;
  final String appToiThieu;
  final List<KhoiInfo> khoi;
  const PublicInfo({
    this.chaXu = '',
    this.truongBan = '',
    this.lienHe = '',
    this.pwaUrl = '',
    this.leBuoc = const [],
    this.bibleUrlTemplate = '',
    this.nguonNoiDung = '',
    this.qrCuaNhaTho = false,
    this.appToiThieu = '',
    this.khoi = const [],
  });
  factory PublicInfo.fromJson(Map<String, dynamic> j) => PublicInfo(
      chaXu: _s(j['cha_xu']),
      truongBan: _s(j['truong_ban']),
      lienHe: _s(j['lien_he']),
      pwaUrl: _s(j['pwa_url']),
      leBuoc: _ls(j['le_buoc']),
      bibleUrlTemplate: _s(j['bible_url_template']),
      nguonNoiDung: _s(j['nguon_noi_dung']),
      qrCuaNhaTho: _b(j['qr_cua_nha_tho']),
      appToiThieu: _s(j['app_toi_thieu']),
      khoi: _l(j['khoi'], KhoiInfo.fromJson));
  Map<String, dynamic> toJson() => {
        'cha_xu': chaXu,
        'truong_ban': truongBan,
        'lien_he': lienHe,
        'pwa_url': pwaUrl,
        'le_buoc': leBuoc,
        'bible_url_template': bibleUrlTemplate,
        'nguon_noi_dung': nguonNoiDung,
        'qr_cua_nha_tho': qrCuaNhaTho,
        'app_toi_thieu': appToiThieu,
        'khoi': khoi.map((k) => k.toJson()).toList(),
      };
}

/// Dữ liệu công khai của giáo xứ (`?a=pub`) — ai cũng đọc được.
class PublicSnapshot {
  final String ver;
  final String tenXu;
  final String namHoc;
  final String ngayBatDau;
  final String ngayKetThuc;
  final List<MassTime> lichLe;
  final List<CalEvent> lich;
  final List<BulletinItem> bangTin;
  final List<MediaItem> taiNguyen;
  final PublicInfo congKhai;
  const PublicSnapshot({
    required this.ver,
    required this.tenXu,
    required this.namHoc,
    this.ngayBatDau = '',
    this.ngayKetThuc = '',
    this.lichLe = const [],
    this.lich = const [],
    this.bangTin = const [],
    this.taiNguyen = const [],
    this.congKhai = const PublicInfo(),
  });
  factory PublicSnapshot.fromJson(Map<String, dynamic> j) => PublicSnapshot(
        ver: _s(j['ver']),
        tenXu: _s(j['ten_xu']),
        namHoc: _s(j['nam_hoc']),
        ngayBatDau: _s(j['ngay_bat_dau']),
        ngayKetThuc: _s(j['ngay_ket_thuc']),
        lichLe: _l(j['lichLe'], MassTime.fromJson),
        lich: _l(j['lich'], CalEvent.fromJson),
        bangTin: _l(j['bangTin'], BulletinItem.fromJson),
        taiNguyen: _l(j['taiNguyen'], MediaItem.fromJson),
        congKhai: PublicInfo.fromJson(_m(j['congKhai'])),
      );
  Map<String, dynamic> toJson() => {
        'ver': ver,
        'ten_xu': tenXu,
        'nam_hoc': namHoc,
        'ngay_bat_dau': ngayBatDau,
        'ngay_ket_thuc': ngayKetThuc,
        'lichLe': lichLe.map((e) => e.toJson()).toList(),
        'lich': lich.map((e) => e.toJson()).toList(),
        'bangTin': bangTin.map((e) => e.toJson()).toList(),
        'taiNguyen': taiNguyen.map((e) => e.toJson()).toList(),
        'congKhai': congKhai.toJson(),
      };
}

// ───────────────────────── Snapshot lớp ─────────────────────────

class ClassInfo {
  final String ma;
  final String ten;
  final String maKhoi;
  final String levelId;
  final String lichHoc;
  final String phong;
  final String ngayBiTich;

  /// Tên GLV (chỉ khi lớp bật hien_ten_glv); null nếu ẩn.
  final String? glv;
  const ClassInfo({required this.ma, required this.ten, this.maKhoi = '', this.levelId = '', this.lichHoc = '', this.phong = '', this.ngayBiTich = '', this.glv});
  factory ClassInfo.fromJson(Map<String, dynamic> j) => ClassInfo(
      ma: _s(j['ma']),
      ten: _s(j['ten']),
      maKhoi: _s(j['ma_khoi']),
      levelId: _s(j['level_id']),
      lichHoc: _s(j['lich_hoc']),
      phong: _s(j['phong']),
      ngayBiTich: _s(j['ngay_bi_tich']),
      glv: j['glv'] as String?);
  Map<String, dynamic> toJson() => {
        'ma': ma,
        'ten': ten,
        'ma_khoi': maKhoi,
        'level_id': levelId,
        'lich_hoc': lichHoc,
        'phong': phong,
        'ngay_bi_tich': ngayBiTich,
        if (glv != null) 'glv': glv,
      };
}

/// Ý cầu nguyện chung của lớp (GLV đăng; #46). Không phải ý nguyện riêng của trẻ.
class ClassIntention {
  final String id;
  final String ngay;
  final String noiDung;
  final String hetHan;
  const ClassIntention({required this.id, required this.noiDung, this.ngay = '', this.hetHan = ''});
  factory ClassIntention.fromJson(Map<String, dynamic> j) =>
      ClassIntention(id: _s(j['id']), ngay: _s(j['ngay']), noiDung: _s(j['noi_dung']), hetHan: _s(j['het_han']));
  Map<String, dynamic> toJson() => {'id': id, 'ngay': ngay, 'noi_dung': noiDung, 'het_han': hetHan};
}

/// Giỏ hoa của lớp (#99): ẩn danh, chỉ hiện khi ≥ 5 người góp trong 4 tuần; không bao giờ so sánh.
class BasketSummary {
  final int tong;

  /// Theo FlowerKind.name (prayer, mass…).
  final Map<String, int> theoLoai;
  final int nguoiGop4Tuan;
  final bool hien;
  const BasketSummary({this.tong = 0, this.theoLoai = const {}, this.nguoiGop4Tuan = 0, this.hien = false});
  factory BasketSummary.fromJson(Map<String, dynamic> j) => BasketSummary(
      tong: _i(j['tong']),
      theoLoai: _m(j['theoLoai']).map((k, v) => MapEntry(k, _i(v))),
      nguoiGop4Tuan: _i(j['nguoiGop4Tuan']),
      hien: _b(j['hien']));
  Map<String, dynamic> toJson() => {'tong': tong, 'theoLoai': theoLoai, 'nguoiGop4Tuan': nguoiGop4Tuan, 'hien': hien};

  /// Còn thiếu bao nhiêu gia đình góp để giỏ hiện ra.
  int get missingPeople => hien ? 0 : (5 - nguoiGop4Tuan).clamp(0, 5);
}

/// Dữ liệu lớp cho phụ huynh (`?a=snap&c=MALOP-MADOC`). `hs` chỉ có blob niêm phong — không có tên em.
class ClassSnapshot {
  final String ver;
  final ClassInfo lop;
  final List<CalEvent> lich;
  final List<ClassIntention> yNguyen;
  final List<BulletinItem> bangTin;
  final BasketSummary gioHoa;

  /// Ngày các buổi học (yyyy-mm-dd), cùng thứ tự với chuỗi điểm danh `MyRecord.a`.
  final List<String> buoi;

  /// Giáo xứ cho phụ huynh xem điểm.
  final bool xemDiem;

  /// id16 → blob niêm phong.
  final Map<String, String> hs;
  const ClassSnapshot({
    required this.ver,
    required this.lop,
    this.lich = const [],
    this.yNguyen = const [],
    this.bangTin = const [],
    this.gioHoa = const BasketSummary(),
    this.buoi = const [],
    this.xemDiem = true,
    this.hs = const {},
  });
  factory ClassSnapshot.fromJson(Map<String, dynamic> j) => ClassSnapshot(
        ver: _s(j['ver']),
        lop: ClassInfo.fromJson(_m(j['lop'])),
        lich: _l(j['lich'], CalEvent.fromJson),
        yNguyen: _l(j['yNguyen'], ClassIntention.fromJson),
        bangTin: _l(j['bangTin'], BulletinItem.fromJson),
        gioHoa: BasketSummary.fromJson(_m(j['gioHoa'])),
        buoi: _ls(j['buoi']),
        xemDiem: j['xemDiem'] == null ? true : _b(j['xemDiem']),
        hs: _m(j['hs']).map((k, v) => MapEntry(k, _s(v))),
      );
  Map<String, dynamic> toJson() => {
        'ver': ver,
        'lop': lop.toJson(),
        'lich': lich.map((e) => e.toJson()).toList(),
        'yNguyen': yNguyen.map((e) => e.toJson()).toList(),
        'bangTin': bangTin.map((e) => e.toJson()).toList(),
        'gioHoa': gioHoa.toJson(),
        'buoi': buoi,
        'xemDiem': xemDiem,
        'hs': hs,
      };
}

/// Một cột điểm trong blob của em: [loai, dot, diem].
class ScoreEntry {
  final String loai;
  final String dot;
  final num diem;
  const ScoreEntry(this.loai, this.dot, this.diem);
  List<Object> toJson() => [loai, dot, diem];
}

/// Dữ liệu của MỘT em sau khi mở niêm phong bằng mã cá nhân (chỉ phụ huynh của em đó đọc được).
class MyRecord {
  /// Tên thánh + họ tên.
  final String name;

  /// Chuỗi điểm danh theo `ClassSnapshot.buoi`: C có mặt · V vắng · P phép · T trễ · '-' chưa ghi.
  final String a;

  /// Ngày dự lễ (yyyy-mm-dd).
  final List<String> m;

  /// Điểm (rỗng nếu xứ không cho phụ huynh xem).
  final List<ScoreEntry> s;

  /// Hạnh kiểm gần nhất (T/K/TB/Y) hoặc null.
  final String? hk;
  const MyRecord({required this.name, this.a = '', this.m = const [], this.s = const [], this.hk});
  factory MyRecord.fromJson(Map<String, dynamic> j) => MyRecord(
        name: _s(j['n']),
        a: _s(j['a']),
        m: _ls(j['m']),
        s: (j['s'] is List ? j['s'] as List : const [])
            .whereType<List>()
            .where((e) => e.length >= 3)
            .map((e) => ScoreEntry(_s(e[0]), _s(e[1]), e[2] is num ? e[2] as num : _d(e[2])))
            .toList(),
        hk: _s(j['hk']).isEmpty ? null : _s(j['hk']),
      );
  factory MyRecord.decode(String json) => MyRecord.fromJson(_m(jsonDecode(json)));
  Map<String, dynamic> toJson() => {'n': name, 'a': a, 'm': m, 's': s.map((e) => e.toJson()).toList(), if (hk != null) 'hk': hk};
}

// ───────────────────────── Dữ liệu GLV ─────────────────────────

class TeacherMe {
  final String ma;
  final String ten;

  /// 'admin' | 'glv'
  final String vaiTro;
  final List<String> lop;
  const TeacherMe({required this.ma, required this.ten, required this.vaiTro, this.lop = const []});
  bool get isAdmin => vaiTro == 'admin';
  factory TeacherMe.fromJson(Map<String, dynamic> j) =>
      TeacherMe(ma: _s(j['ma']), ten: _s(j['ten']), vaiTro: _s(j['vaiTro']), lop: _ls(j['lop']));
  Map<String, dynamic> toJson() => {'ma': ma, 'ten': ten, 'vaiTro': vaiTro, 'lop': lop};
}

class LoginResult {
  final String token;
  final DateTime exp;
  final TeacherMe me;
  final String tenXu;
  final String namHoc;
  const LoginResult({required this.token, required this.exp, required this.me, this.tenXu = '', this.namHoc = ''});
  factory LoginResult.fromJson(Map<String, dynamic> j) => LoginResult(
      token: _s(j['token']),
      exp: DateTime.fromMillisecondsSinceEpoch(_i(j['exp'])),
      me: TeacherMe.fromJson(_m(j['me'])),
      tenXu: _s(j['tenXu']),
      namHoc: _s(j['namHoc']));
}

/// Học sinh trong danh sách lớp của GLV (không có mã cá nhân).
class StudentLite {
  final String ma;
  final String tenThanh;
  final String hoTen;
  final String namSinh;
  final String maQr;
  final String phTen;
  final String phDt;

  /// hoc | chuyen | nghi
  final String trangThai;
  const StudentLite({required this.ma, required this.hoTen, this.tenThanh = '', this.namSinh = '', this.maQr = '', this.phTen = '', this.phDt = '', this.trangThai = 'hoc'});
  factory StudentLite.fromJson(Map<String, dynamic> j) => StudentLite(
      ma: _s(j['ma_hs']),
      tenThanh: _s(j['ten_thanh']),
      hoTen: _s(j['ho_ten']),
      namSinh: _s(j['nam_sinh']),
      maQr: _s(j['ma_qr']),
      phTen: _s(j['ph_ten']),
      phDt: _s(j['ph_dt']),
      trangThai: _s(j['trang_thai']).isEmpty ? 'hoc' : _s(j['trang_thai']));
  Map<String, dynamic> toJson() => {
        'ma_hs': ma,
        'ten_thanh': tenThanh,
        'ho_ten': hoTen,
        'nam_sinh': namSinh,
        'ma_qr': maQr,
        'ph_ten': phTen,
        'ph_dt': phDt,
        'trang_thai': trangThai,
      };
  String get displayName => tenThanh.isEmpty ? hoTen : '$tenThanh $hoTen';

  /// Tên gọi (từ cuối của họ tên).
  String get givenName => hoTen.trim().split(RegExp(r'\s+')).last;
  bool get isActive => trangThai == 'hoc';

  /// Nội dung thẻ điểm danh QR.
  String qrPayload(String lop) => LinkPayload.studentCard(lop, maQr).encode();
}

/// Một bản ghi điểm danh mới nhất: (ngày, buổi, em) → trạng thái.
class AttRecord {
  final String ngay;

  /// hoc | le | khac
  final String buoi;
  final String hs;

  /// C | V | P | T
  final String tt;

  /// tay | qr | cua
  final String cach;
  final int ts;
  const AttRecord({required this.ngay, required this.buoi, required this.hs, required this.tt, this.cach = 'tay', this.ts = 0});
  factory AttRecord.fromList(List l) =>
      AttRecord(ngay: _s(l[0]), buoi: _s(l[1]), hs: _s(l[2]), tt: _s(l[3]), cach: l.length > 4 ? _s(l[4]) : 'tay', ts: l.length > 5 ? _i(l[5]) : 0);
  List<Object> toList() => [ngay, buoi, hs, tt, cach, ts];
  String get key => '$ngay|$buoi|$hs';
}

/// Một ô điểm mới nhất: (em, loại, đợt) → điểm.
class ScoreRow {
  final String hs;

  /// mieng | 15p | 1t | hk | hanh_kiem
  final String loai;
  final String dot;

  /// "8.5" hoặc T/K/TB/Y (hạnh kiểm).
  final String diem;
  final String ghiChu;
  final int ts;
  const ScoreRow({required this.hs, required this.loai, required this.dot, required this.diem, this.ghiChu = '', this.ts = 0});
  factory ScoreRow.fromList(List l) =>
      ScoreRow(hs: _s(l[0]), loai: _s(l[1]), dot: _s(l[2]), diem: _s(l[3]), ghiChu: l.length > 4 ? _s(l[4]) : '', ts: l.length > 5 ? _i(l[5]) : 0);
  List<Object> toList() => [hs, loai, dot, diem, ghiChu, ts];
  String get key => '$hs|$loai|$dot';

  /// Điểm số (null với hạnh kiểm / ô trống).
  num? get value => loai == 'hanh_kiem' ? null : num.tryParse(diem.replaceAll(',', '.'));
}

/// Ngưỡng & hệ số của xứ (CauHinh) gửi kèm dữ liệu lớp.
class ClassConfig {
  final String ngayBatDau;
  final String ngayKetThuc;
  final double nguongChuyenCan;
  final double nguongDiemTb;
  final double nguongLe;
  final double trongSoPhep;
  final String heSoDiem;
  final int canhBaoVang;
  final bool phuHuynhXemDiem;
  final List<String> leBuoc;
  const ClassConfig({
    this.ngayBatDau = '',
    this.ngayKetThuc = '',
    this.nguongChuyenCan = 0.8,
    this.nguongDiemTb = 5,
    this.nguongLe = 0.7,
    this.trongSoPhep = 0.5,
    this.heSoDiem = 'mieng:1,15p:1,1t:2,hk:3',
    this.canhBaoVang = 3,
    this.phuHuynhXemDiem = true,
    this.leBuoc = const [],
  });
  factory ClassConfig.fromJson(Map<String, dynamic> j) => ClassConfig(
        ngayBatDau: _s(j['ngay_bat_dau']),
        ngayKetThuc: _s(j['ngay_ket_thuc']),
        nguongChuyenCan: _d(j['nguong_chuyen_can'], 0.8),
        nguongDiemTb: _d(j['nguong_diem_tb'], 5),
        nguongLe: _d(j['nguong_le'], 0.7),
        trongSoPhep: _d(j['trong_so_phep'], 0.5),
        heSoDiem: _s(j['he_so_diem']).isEmpty ? 'mieng:1,15p:1,1t:2,hk:3' : _s(j['he_so_diem']),
        canhBaoVang: _i(j['canh_bao_vang'], 3),
        phuHuynhXemDiem: j['phu_huynh_xem_diem'] == null ? true : _b(j['phu_huynh_xem_diem']),
        leBuoc: j['le_buoc'] is String ? _s(j['le_buoc']).split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList() : _ls(j['le_buoc']),
      );
  Map<String, dynamic> toJson() => {
        'ngay_bat_dau': ngayBatDau,
        'ngay_ket_thuc': ngayKetThuc,
        'nguong_chuyen_can': nguongChuyenCan,
        'nguong_diem_tb': nguongDiemTb,
        'nguong_le': nguongLe,
        'trong_so_phep': trongSoPhep,
        'he_so_diem': heSoDiem,
        'canh_bao_vang': canhBaoVang,
        'phu_huynh_xem_diem': phuHuynhXemDiem,
        'le_buoc': leBuoc,
      };
}

/// Một buổi đã điểm danh (ngày + loại buổi).
class SessionRef {
  final String ngay;
  final String buoi;
  const SessionRef(this.ngay, this.buoi);
  DateTime? get date => _date(ngay);
  @override
  bool operator ==(Object other) => other is SessionRef && other.ngay == ngay && other.buoi == buoi;
  @override
  int get hashCode => Object.hash(ngay, buoi);
  @override
  String toString() => '$ngay/$buoi';
}

/// Dữ liệu một lớp cho GLV (`teacher.pull`) — lưu đệm trên máy để làm việc ngoại tuyến.
class TeacherClassData {
  final String ver;
  final ClassInfo lop;
  final List<StudentLite> hs;
  final List<AttRecord> att;
  final List<ScoreRow> diem;
  final List<ClassIntention> yNguyen;
  final List<CalEvent> lich;
  final ClassConfig cfg;
  final BasketSummary gioHoa;
  final DateTime pulledAt;

  /// Số thay đổi đang chờ gửi đã được phủ lên dữ liệu này (0 = đúng như máy chủ).
  final int pendingOverlay;
  const TeacherClassData({
    required this.ver,
    required this.lop,
    this.hs = const [],
    this.att = const [],
    this.diem = const [],
    this.yNguyen = const [],
    this.lich = const [],
    this.cfg = const ClassConfig(),
    this.gioHoa = const BasketSummary(),
    required this.pulledAt,
    this.pendingOverlay = 0,
  });
  factory TeacherClassData.fromJson(Map<String, dynamic> j, {DateTime? pulledAt}) => TeacherClassData(
        ver: _s(j['ver']),
        lop: ClassInfo.fromJson(_m(j['lop'])),
        hs: _l(j['hs'], StudentLite.fromJson),
        att: (j['att'] is List ? j['att'] as List : const []).whereType<List>().map(AttRecord.fromList).toList(),
        diem: (j['diem'] is List ? j['diem'] as List : const []).whereType<List>().map(ScoreRow.fromList).toList(),
        yNguyen: _l(j['yNguyen'], ClassIntention.fromJson),
        lich: _l(j['lich'], CalEvent.fromJson),
        cfg: ClassConfig.fromJson(_m(j['cfg'])),
        gioHoa: BasketSummary.fromJson(_m(j['gioHoa'])),
        pulledAt: pulledAt ?? DateTime.fromMillisecondsSinceEpoch(_i(j['pulledAt'])),
      );
  Map<String, dynamic> toJson() => {
        'ver': ver,
        'lop': lop.toJson(),
        'hs': hs.map((e) => e.toJson()).toList(),
        'att': att.map((e) => e.toList()).toList(),
        'diem': diem.map((e) => e.toList()).toList(),
        'yNguyen': yNguyen.map((e) => e.toJson()).toList(),
        'lich': lich.map((e) => e.toJson()).toList(),
        'cfg': cfg.toJson(),
        'gioHoa': gioHoa.toJson(),
        'pulledAt': pulledAt.millisecondsSinceEpoch,
      };

  TeacherClassData copyWith({List<AttRecord>? att, List<ScoreRow>? diem, List<ClassIntention>? yNguyen, int? pendingOverlay}) =>
      TeacherClassData(
        ver: ver,
        lop: lop,
        hs: hs,
        att: att ?? this.att,
        diem: diem ?? this.diem,
        yNguyen: yNguyen ?? this.yNguyen,
        lich: lich,
        cfg: cfg,
        gioHoa: gioHoa,
        pulledAt: pulledAt,
        pendingOverlay: pendingOverlay ?? this.pendingOverlay,
      );

  List<StudentLite> get activeStudents => hs.where((s) => s.isActive).toList();

  StudentLite? student(String ma) {
    for (final s in hs) {
      if (s.ma == ma) return s;
    }
    return null;
  }

  /// Tìm em theo mã QR trên thẻ điểm danh.
  StudentLite? byQr(String maQr) {
    final q = maQr.toUpperCase();
    for (final s in hs) {
      if (s.maQr == q) return s;
    }
    return null;
  }

  /// Các buổi đã điểm danh (sắp theo ngày), lọc theo loại buổi nếu cần.
  List<SessionRef> sessions({String? buoi}) {
    final set = <SessionRef>{};
    for (final r in att) {
      if (buoi == null || r.buoi == buoi) set.add(SessionRef(r.ngay, r.buoi));
    }
    return set.toList()..sort((a, b) => a.ngay == b.ngay ? a.buoi.compareTo(b.buoi) : a.ngay.compareTo(b.ngay));
  }

  /// Điểm danh của một buổi: ma_hs → tt.
  Map<String, String> attendanceOf(String ngay, String buoi) => {
        for (final r in att)
          if (r.ngay == ngay && r.buoi == buoi) r.hs: r.tt,
      };

  /// Chuỗi điểm danh của một em theo các buổi học (giống `MyRecord.a`).
  String attendanceString(String hs, {String buoi = 'hoc'}) {
    final map = <String, String>{
      for (final r in att)
        if (r.hs == hs && r.buoi == buoi) r.ngay: r.tt,
    };
    return sessions(buoi: buoi).map((s) => map[s.ngay] ?? '-').join();
  }

  List<ScoreRow> scoresOf(String hs) => diem.where((d) => d.hs == hs).toList();

  /// Ngày dự lễ của một em.
  List<String> massDates(String hs) =>
      att.where((r) => r.hs == hs && r.buoi == 'le' && (r.tt == 'C' || r.tt == 'T')).map((r) => r.ngay).toList()..sort();
}

/// Dòng điểm danh gửi lên (`att.put`).
class AttItem {
  final String hs;

  /// C | V | P | T | '' (xoá)
  final String tt;

  /// tay | qr | cua
  final String cach;
  const AttItem(this.hs, this.tt, {this.cach = 'tay'});
  Map<String, dynamic> toJson() => {'hs': hs, 'tt': tt, 'cach': cach};
}

/// Ô điểm gửi lên (`score.put`). diem rỗng = xoá.
class ScoreItem {
  final String hs;
  final String loai;
  final String dot;
  final String diem;
  final String ghiChu;
  const ScoreItem({required this.hs, required this.loai, required this.dot, required this.diem, this.ghiChu = ''});
  Map<String, dynamic> toJson() => {'hs': hs, 'loai': loai, 'dot': dot, 'diem': diem, 'ghiChu': ghiChu};
}

/// Phiếu liên kết của một em (`teacher.linkSlips`) — CHỈ giữ trong bộ nhớ để in, không lưu xuống máy.
class LinkSlip {
  final String maHs;
  final String ten;
  final String maCaNhan;
  final String maQr;
  const LinkSlip({required this.maHs, required this.ten, required this.maCaNhan, required this.maQr});
  factory LinkSlip.fromJson(Map<String, dynamic> j) =>
      LinkSlip(maHs: _s(j['ma_hs']), ten: _s(j['ten']), maCaNhan: _s(j['ma_ca_nhan']), maQr: _s(j['ma_qr']));
}

class LinkSlips {
  final String lop;

  /// MALOP-MADOC
  final String code;
  final String tenLop;
  final String tenXu;
  final List<LinkSlip> slips;
  const LinkSlips({required this.lop, required this.code, this.tenLop = '', this.tenXu = '', this.slips = const []});
  factory LinkSlips.fromJson(Map<String, dynamic> j) => LinkSlips(
      lop: _s(j['lop']), code: _s(j['code']), tenLop: _s(j['tenLop']), tenXu: _s(j['tenXu']), slips: _l(j['slips'], LinkSlip.fromJson));

  /// Nội dung QR phiếu liên kết của một em.
  String payloadFor(LinkSlip s, String server) =>
      LinkPayload.link(server: server, classCode: ClassCode.parse(code)!, personalCode: s.maCaNhan).encode();
}

class SharedPlan {
  final String id;
  final String levelId;
  final String bai;
  final String tieuDe;
  final Object? buoc;
  final String link;
  final String tacGia;
  final String ngay;
  final bool chiaSe;
  final bool duyet;
  final bool cuaToi;
  const SharedPlan({required this.id, required this.tieuDe, this.levelId = '', this.bai = '', this.buoc, this.link = '', this.tacGia = '', this.ngay = '', this.chiaSe = false, this.duyet = false, this.cuaToi = false});
  factory SharedPlan.fromJson(Map<String, dynamic> j) => SharedPlan(
      id: _s(j['id']),
      levelId: _s(j['level_id']),
      bai: _s(j['bai']),
      tieuDe: _s(j['tieu_de']),
      buoc: j['buoc'],
      link: _s(j['link']),
      tacGia: _s(j['tac_gia']),
      ngay: _s(j['ngay']),
      chiaSe: _b(j['chia_se']),
      duyet: _b(j['duyet']),
      cuaToi: _b(j['cua_toi']));
}

class SharedActivity {
  final String id;

  /// tro_choi | bang_reo | cu_dieu | bai_hat
  final String loai;
  final String ten;
  final String luaTuoi;
  final String chuDe;
  final String moTa;
  final String link;
  final bool duyet;
  final bool cuaToi;
  const SharedActivity({required this.id, required this.ten, this.loai = '', this.luaTuoi = '', this.chuDe = '', this.moTa = '', this.link = '', this.duyet = false, this.cuaToi = false});
  factory SharedActivity.fromJson(Map<String, dynamic> j) => SharedActivity(
      id: _s(j['id']),
      loai: _s(j['loai']),
      ten: _s(j['ten']),
      luaTuoi: _s(j['lua_tuoi']),
      chuDe: _s(j['chu_de']),
      moTa: _s(j['mo_ta']),
      link: _s(j['link']),
      duyet: _b(j['duyet']),
      cuaToi: _b(j['cua_toi']));
}

/// Kho chung cho GLV (`teacher.shared`): giáo án đã duyệt + của tôi, sinh hoạt, tài nguyên.
class SharedLibrary {
  final String ver;
  final List<SharedPlan> giaoAn;
  final List<SharedActivity> sinhHoat;
  final List<MediaItem> taiNguyen;
  const SharedLibrary({required this.ver, this.giaoAn = const [], this.sinhHoat = const [], this.taiNguyen = const []});
  factory SharedLibrary.fromJson(Map<String, dynamic> j) => SharedLibrary(
      ver: _s(j['ver']),
      giaoAn: _l(j['giaoAn'], SharedPlan.fromJson),
      sinhHoat: _l(j['sinhHoat'], SharedActivity.fromJson),
      taiNguyen: _l(j['taiNguyen'], MediaItem.fromJson));
}

// ───────────────────────── Dữ liệu admin ─────────────────────────

/// Tóm tắt từng em cho xét điều kiện (admin.pull → tk).
class StudentSummary {
  final String a;
  final List<String> m;
  final List<ScoreEntry> s;
  final String? hk;
  const StudentSummary({this.a = '', this.m = const [], this.s = const [], this.hk});
  factory StudentSummary.fromJson(Map<String, dynamic> j) {
    final r = MyRecord.fromJson({...j, 'n': ''});
    return StudentSummary(a: r.a, m: r.m, s: r.s, hk: r.hk);
  }
}

/// Toàn bộ dữ liệu xứ đoàn cho admin (`admin.pull`) — CHỈ giữ trong bộ nhớ.
/// Dòng giữ nguyên tên cột Sheet (snake_case) để màn quản trị sửa rồi gửi lại qua `admin.upsert`.
class OrgData {
  final Map<String, String> cauHinh;
  final List<Map<String, dynamic>> khoi;
  final List<Map<String, dynamic>> lop;
  final List<Map<String, dynamic>> glv;
  final List<Map<String, dynamic>> hocSinh;
  final List<Map<String, dynamic>> lichNamHoc;
  final List<Map<String, dynamic>> lichLe;
  final List<Map<String, dynamic>> bangTin;
  final List<Map<String, dynamic>> yNguyen;
  final List<Map<String, dynamic>> giaoAn;
  final List<Map<String, dynamic>> sinhHoat;
  final List<Map<String, dynamic>> taiNguyen;

  /// ma_lop → ngày các buổi học.
  final Map<String, List<String>> buoi;

  /// ma_hs → tóm tắt.
  final Map<String, StudentSummary> tk;
  final DateTime pulledAt;
  const OrgData({
    this.cauHinh = const {},
    this.khoi = const [],
    this.lop = const [],
    this.glv = const [],
    this.hocSinh = const [],
    this.lichNamHoc = const [],
    this.lichLe = const [],
    this.bangTin = const [],
    this.yNguyen = const [],
    this.giaoAn = const [],
    this.sinhHoat = const [],
    this.taiNguyen = const [],
    this.buoi = const {},
    this.tk = const {},
    required this.pulledAt,
  });
  factory OrgData.fromJson(Map<String, dynamic> j, {DateTime? pulledAt}) {
    List<Map<String, dynamic>> rows(String k) => (j[k] is List ? j[k] as List : const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    return OrgData(
      cauHinh: _m(j['cauHinh']).map((k, v) => MapEntry(k, _s(v))),
      khoi: rows('khoi'),
      lop: rows('lop'),
      glv: rows('glv'),
      hocSinh: rows('hocSinh'),
      lichNamHoc: rows('lichNamHoc'),
      lichLe: rows('lichLe'),
      bangTin: rows('bangTin'),
      yNguyen: rows('yNguyen'),
      giaoAn: rows('giaoAn'),
      sinhHoat: rows('sinhHoat'),
      taiNguyen: rows('taiNguyen'),
      buoi: _m(j['buoi']).map((k, v) => MapEntry(k, _ls(v))),
      tk: _m(j['tk']).map((k, v) => MapEntry(k, StudentSummary.fromJson(_m(v)))),
      pulledAt: pulledAt ?? DateTime.now(),
    );
  }

  ClassConfig get config => ClassConfig.fromJson(cauHinh);
  List<ClassInfo> get classes => lop.map((r) => ClassInfo.fromJson({...r, 'ma': r['ma_lop'], 'ten': r['ten_lop']})).toList();
  List<StudentLite> studentsOf(String maLop) => hocSinh.where((r) => _s(r['ma_lop']) == maLop).map(StudentLite.fromJson).toList();
}

/// Kết quả từng op trong lô `batch`.
class OpResult {
  final String cid;
  final bool ok;
  final int? seq;
  final bool dup;
  final SyncError? err;
  const OpResult({required this.cid, required this.ok, this.seq, this.dup = false, this.err});
  factory OpResult.fromJson(Map<String, dynamic> j) => OpResult(
      cid: _s(j['cid']),
      ok: j['ok'] == true,
      seq: (j['seq'] as num?)?.toInt(),
      dup: j['dup'] == true,
      err: j['err'] is Map ? SyncError.fromJson(_m(j['err'])) : null);
}

// ───────────────────────── Hàng đợi & trạng thái ─────────────────────────

enum PendingStatus { pending, failed }

/// Một thay đổi chờ gửi (lưu ở `sync_queue_v1`).
class PendingOp {
  final String cid;
  final String a;
  final Map<String, dynamic> p;

  /// Thời điểm tạo trên máy (ms) — máy chủ dùng cho "mới nhất thắng".
  final int ts;
  final String? mergeKey;

  /// URL máy chủ đích.
  final String server;

  /// Mã GLV tạo op (null với op ẩn danh). Chỉ gửi khi đúng người đang đăng nhập.
  final String? owner;
  final bool anon;
  final int attempts;

  /// Không gửi tự động trước thời điểm này (lùi lại).
  final int nextAt;
  final PendingStatus status;
  final SyncError? error;
  const PendingOp({
    required this.cid,
    required this.a,
    required this.p,
    required this.ts,
    required this.server,
    this.mergeKey,
    this.owner,
    this.anon = false,
    this.attempts = 0,
    this.nextAt = 0,
    this.status = PendingStatus.pending,
    this.error,
  });

  bool get failed => status == PendingStatus.failed;

  PendingOp copyWith({String? cid, Map<String, dynamic>? p, int? ts, int? attempts, int? nextAt, PendingStatus? status, SyncError? error, bool clearError = false}) =>
      PendingOp(
        cid: cid ?? this.cid,
        a: a,
        p: p ?? this.p,
        ts: ts ?? this.ts,
        server: server,
        mergeKey: mergeKey,
        owner: owner,
        anon: anon,
        attempts: attempts ?? this.attempts,
        nextAt: nextAt ?? this.nextAt,
        status: status ?? this.status,
        error: clearError ? null : (error ?? this.error),
      );

  /// Dạng gửi trong `batch`: {cid, a, ts, p}.
  Map<String, dynamic> toWire() => {'cid': cid, 'a': a, 'ts': ts, 'p': p};

  Map<String, dynamic> toJson() => {
        'cid': cid,
        'a': a,
        'p': p,
        'ts': ts,
        'mergeKey': mergeKey,
        'server': server,
        'owner': owner,
        'anon': anon,
        'attempts': attempts,
        'nextAt': nextAt,
        'status': status.name,
        if (error != null) 'error': error!.toJson(),
      };
  factory PendingOp.fromJson(Map<String, dynamic> j) => PendingOp(
        cid: _s(j['cid']),
        a: _s(j['a']),
        p: _m(j['p']),
        ts: _i(j['ts']),
        mergeKey: j['mergeKey'] as String?,
        server: _s(j['server']),
        owner: j['owner'] as String?,
        anon: j['anon'] == true,
        attempts: _i(j['attempts']),
        nextAt: _i(j['nextAt']),
        status: j['status'] == 'failed' ? PendingStatus.failed : PendingStatus.pending,
        error: j['error'] is Map ? SyncError.fromJson(_m(j['error'])) : null,
      );

  /// Mô tả ngắn cho màn hàng đợi.
  String describe() {
    final lop = _s(p['lop']);
    String day(String s) {
      final d = _date(s);
      return d == null ? s : '${d.day}/${d.month}';
    }

    final items = p['items'] is List ? (p['items'] as List).length : 0;
    return switch (a) {
      Act.attPut => '${_s(p['buoi']) == 'le' ? 'Điểm danh lễ' : 'Điểm danh'} $lop · ${day(_s(p['ngay']))} · $items em',
      Act.scorePut => 'Nhập điểm $lop · $items ô',
      Act.intentionPut => 'Ý nguyện lớp $lop',
      Act.intentionDel => 'Xoá ý nguyện lớp $lop',
      Act.planPut => 'Giáo án: ${_s(p['tieuDe'])}',
      Act.activityPut => 'Sinh hoạt: ${_s(p['ten'])}',
      Act.basketAdd => 'Góp hoa cho giỏ hoa lớp (${_s(p['tuan'])})',
      Act.massCheckin => 'Điểm danh lễ ở cửa nhà thờ · ${day(_s(p['ngay']))}',
      _ => a,
    };
  }
}

class FlushResult {
  final int sent;
  final int failed;
  final int remaining;
  final SyncError? error;
  const FlushResult({this.sent = 0, this.failed = 0, this.remaining = 0, this.error});
}

/// Trạng thái hiển thị trên SyncBadge.
enum SyncState {
  /// Máy chưa kết nối máy chủ giáo xứ (badge ẩn).
  unconfigured,

  /// Đã gửi hết.
  synced,

  /// Đang gửi.
  syncing,

  /// Có thay đổi chờ gửi.
  pending,

  /// Mất mạng, sẽ tự gửi.
  offline,

  /// Có thay đổi bị máy chủ từ chối (cần xem).
  error,

  /// Phiên đăng nhập hết hạn / bị thu hồi.
  needLogin,
}

class SyncStatus {
  final SyncState state;
  final int pending;
  final int failed;
  final DateTime? lastSync;
  final SyncError? lastError;
  const SyncStatus(this.state, {this.pending = 0, this.failed = 0, this.lastSync, this.lastError});

  static const unconfigured = SyncStatus(SyncState.unconfigured);

  String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  /// Nhãn tiếng Việt: "✓ Đã đồng bộ 08:42", "⏳ 3 thay đổi chờ gửi", "📴 Ngoại tuyến — sẽ tự gửi",
  /// "⚠️ 1 lỗi — chạm để xem", "🔑 Cần đăng nhập lại".
  String get label => switch (state) {
        SyncState.unconfigured => 'Chưa kết nối máy chủ giáo xứ',
        SyncState.synced => lastSync == null ? '✓ Đã đồng bộ' : '✓ Đã đồng bộ ${_hm(lastSync!)}',
        SyncState.syncing => '⏳ Đang gửi $pending thay đổi…',
        SyncState.pending => '⏳ $pending thay đổi chờ gửi',
        SyncState.offline => '📴 Ngoại tuyến — sẽ tự gửi',
        SyncState.error => '⚠️ $failed lỗi — chạm để xem',
        SyncState.needLogin => '🔑 Cần đăng nhập lại',
      };

  @override
  bool operator ==(Object other) =>
      other is SyncStatus && other.state == state && other.pending == pending && other.failed == failed && other.lastSync == lastSync;

  @override
  int get hashCode => Object.hash(state, pending, failed, lastSync);
}

/// "Lớp của con" (#37): snapshot lớp + dữ liệu riêng của con đã mở niêm phong.
class MyClassView {
  final String server;
  final ClassCode classCode;
  final ClassSnapshot snap;

  /// null nếu mã cá nhân không còn mở được (đổi mã, em chuyển lớp) — cần xin phiếu mới.
  final MyRecord? record;
  final PublicSnapshot? pub;
  final DateTime? fetchedAt;
  const MyClassView({required this.server, required this.classCode, required this.snap, this.record, this.pub, this.fetchedAt});

  ClassInfo get classInfo => snap.lop;

  /// Dữ liệu cũ hơn 1 ngày.
  bool isStale(DateTime now) => fetchedAt == null || now.difference(fetchedAt!) > const Duration(days: 1);

  /// Lịch chung của xứ + lịch riêng của khối/lớp, sắp theo ngày.
  List<CalEvent> get calendar => [...?pub?.lich, ...snap.lich]..sort((a, b) => a.ngay.compareTo(b.ngay));

  /// Bảng tin chung + của khối/lớp (ghim trước, mới trước).
  List<BulletinItem> get bulletins => [...snap.bangTin, ...?pub?.bangTin]..sort((a, b) {
      if (a.ghim != b.ghim) return a.ghim ? -1 : 1;
      return b.ngay.compareTo(a.ngay);
    });

  List<MassTime> get massTimes => pub?.lichLe ?? const [];

  /// Sự kiện sắp tới (từ hôm nay).
  List<CalEvent> upcoming(DateTime today, {int limit = 5}) {
    final t = _ymd(today);
    return calendar.where((e) => e.ngay.compareTo(t) >= 0).take(limit).toList();
  }
}
