// Hợp đồng API giữa app và máy chủ Apps Script của giáo xứ (idea/13-dong-bo-glv-quan-tri.md §2).
//
// GET  <url>?a=ping|pub|snap&c=<MALOP-MADOC>&v=<ver>
// POST <url>  (Content-Type: text/plain)  {"api":1,"app":"2.0.0","a":"<action>","t":"<token?>","p":{…}}
// Phản hồi: {"ok":true,"d":{…},"sv":<seq>,"nt":"<token mới>"} · {"ok":true,"nm":true} · {"ok":false,"err":{code,msg,retry}}
//
// Quy ước khoá JSON: đối tượng phản chiếu một dòng Sheet giữ tên cột snake_case (ten_xu, ma_hs…);
// khoá tổng hợp dùng camelCase (lichLe, bangTin, gioHoa…). Fixture mẫu: backend/apps_script/contract/*.json.

/// Phiên bản giao thức (trường `api`).
const int kApiVersion = 1;

/// Phiên bản app gửi lên máy chủ (trường `app`) — phải ≥ CauHinh.app_toi_thieu.
const String kAppVersion = '2.0.0';

/// Quá thời gian này coi như mất mạng (NETWORK).
const Duration kHttpTimeout = Duration(seconds: 25);

/// Tối đa số op trong một lô `batch`.
const int kBatchMax = 100;

/// Tên action.
abstract final class Act {
  static const ping = 'ping';
  static const pub = 'pub';
  static const snap = 'snap';
  static const basketAdd = 'basket.add';
  static const massCheckin = 'mass.checkin';
  static const login = 'auth.login';
  static const changePin = 'auth.changePin';
  static const teacherPull = 'teacher.pull';
  static const teacherShared = 'teacher.shared';
  static const linkSlips = 'teacher.linkSlips';
  static const batch = 'batch';

  // Op trong `batch` (GLV/admin).
  static const attPut = 'att.put';
  static const scorePut = 'score.put';
  static const intentionPut = 'intention.put';
  static const intentionDel = 'intention.del';
  static const planPut = 'plan.put';
  static const activityPut = 'activity.put';

  // Admin (gọi trực tiếp, không qua hàng đợi).
  static const adminPull = 'admin.pull';
  static const adminUpsert = 'admin.upsert';
  static const adminDelete = 'admin.delete';
  static const adminImportStudents = 'admin.importStudents';
  static const adminGenCodes = 'admin.genCodes';
  static const adminRotateClassKey = 'admin.rotateClassKey';
  static const adminResetPin = 'admin.resetPin';
  static const adminRebuild = 'admin.rebuild';
  static const adminHealth = 'admin.health';
  static const adminMakeViews = 'admin.makeViews';

  /// Op được phép đưa vào hàng đợi (danh sách trắng — mọi thứ khác bị từ chối).
  static const queueable = {attPut, scorePut, intentionPut, intentionDel, planPut, activityPut, basketAdd, massCheckin};

  /// Op ẩn danh (không token, gửi thẳng từng op tới máy chủ của lớp).
  static const anonymous = {basketAdd, massCheckin};
}

/// Mã lỗi (máy chủ trả về; NETWORK do app tự sinh).
abstract final class ErrCode {
  static const badRequest = 'BAD_REQUEST';
  static const validation = 'VALIDATION';
  static const authRequired = 'AUTH_REQUIRED';
  static const authExpired = 'AUTH_EXPIRED';
  static const authRevoked = 'AUTH_REVOKED';
  static const forbidden = 'FORBIDDEN';
  static const notFound = 'NOT_FOUND';
  static const versionUnsupported = 'VERSION_UNSUPPORTED';
  static const setupRequired = 'SETUP_REQUIRED';
  static const rateLimited = 'RATE_LIMITED';
  static const lockTimeout = 'LOCK_TIMEOUT';
  static const quota = 'QUOTA';
  static const server = 'SERVER';
  static const network = 'NETWORK';

  /// Lỗi tạm thời: tự gửi lại sau (lùi dần).
  static const retryable = {rateLimited, lockTimeout, quota, server, network};

  /// Lỗi phiên đăng nhập: dừng gửi, chờ GLV đăng nhập lại.
  static const auth = {authRequired, authExpired, authRevoked};
}

/// Lỗi đồng bộ (thông báo tiếng Việt, hiển thị thẳng cho người dùng được).
class SyncError implements Exception {
  final String code;
  final String message;

  /// Số giây nên chờ trước khi thử lại (máy chủ gợi ý).
  final int? retryAfter;
  const SyncError(this.code, this.message, {this.retryAfter});

  factory SyncError.fromJson(Map<String, dynamic>? j) {
    final code = (j?['code'] ?? ErrCode.server).toString();
    final msg = (j?['msg'] ?? '').toString();
    final retry = j?['retry'];
    return SyncError(code, msg.isEmpty ? 'Máy chủ báo lỗi ($code).' : msg, retryAfter: retry is num ? retry.toInt() : null);
  }

  factory SyncError.network([String? detail]) =>
      SyncError(ErrCode.network, detail ?? 'Không kết nối được máy chủ giáo xứ. Kiểm tra mạng — app sẽ tự gửi lại.');

  static const notConfigured = SyncError(ErrCode.setupRequired, 'Máy này chưa kết nối máy chủ giáo xứ.');
  static const needLogin = SyncError(ErrCode.authRequired, 'Cần đăng nhập giáo lý viên.');

  bool get retryable => ErrCode.retryable.contains(code);
  bool get isAuth => ErrCode.auth.contains(code);
  bool get isNetwork => code == ErrCode.network;

  Map<String, dynamic> toJson() => {'code': code, 'msg': message, if (retryAfter != null) 'retry': retryAfter};

  @override
  String toString() => message;

  @override
  bool operator ==(Object other) => other is SyncError && other.code == code && other.message == message;

  @override
  int get hashCode => Object.hash(code, message);
}

/// Phản hồi thành công đã bóc vỏ.
class ApiResponse {
  /// Trường `d` (Map / List / null).
  final Object? data;

  /// `{"nm":true}` — dữ liệu không đổi so với `v` đã gửi.
  final bool notModified;

  /// Số thứ tự ghi hiện tại của máy chủ.
  final int? sv;

  /// Token mới (`nt`) khi token cũ sắp hết hạn.
  final String? newToken;
  const ApiResponse({this.data, this.notModified = false, this.sv, this.newToken});

  Map<String, dynamic> get map => data is Map ? Map<String, dynamic>.from(data as Map) : <String, dynamic>{};

  factory ApiResponse.fromJson(Map<String, dynamic> j) => ApiResponse(
        data: j['d'],
        notModified: j['nm'] == true,
        sv: (j['sv'] as num?)?.toInt(),
        newToken: j['nt'] as String?,
      );
}

/// Tiền tố mã QR (idea/13 §3).
abstract final class QrKind {
  static const version = 'HGL1';

  /// Thẻ điểm danh: `HGL1|S|<ma_lop>|<ma_qr>`.
  static const studentCard = 'S';

  /// Phiếu liên kết: `HGL1|L|<b64url(url)>|<MALOP-MADOC>|<ma_ca_nhan>` (hoặc `https://<pwa>/#link=<…>`).
  static const link = 'L';

  /// Cài máy GLV: `HGL1|G|<b64url(url)>|<ma_glv>`.
  static const teacherSetup = 'G';

  /// Cửa nhà thờ: `HGL1|M|<yyyymm>|<mã 6 ký tự>`.
  static const churchDoor = 'M';

  /// Đoạn URL bản web chứa phiếu liên kết.
  static const webFragment = 'link=';
}

/// Khoá SharedPreferences của lõi đồng bộ. KHÔNG nằm trong bản sao lưu gia đình (chỉ 'app' và 'progress_*').
abstract final class SyncKeys {
  static const config = 'sync_config_v1';
  static const queue = 'sync_queue_v1';
  static const session = 'teacher_session_v1';
  static const classPrefix = 'teacher_class_';
  static const snapPrefix = 'sync_snap_';
  static const basketIds = 'sync_basket_ids_v1';
}
