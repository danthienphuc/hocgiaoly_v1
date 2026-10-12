import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../profile.dart';
import 'admin_repo.dart';
import 'api_contract.dart';
import 'class_links.dart';
import 'http_sync_api.dart';
import 'models.dart';
import 'offline_queue.dart';
import 'snapshot_cache.dart';
import 'teacher_repo.dart';
import 'teacher_session.dart';

export 'api_contract.dart';
export 'codes.dart';
export 'models.dart';
export 'offline_queue.dart' show PrivacyGuard, PrivacyViolation;
export 'records.dart';
export 'seal.dart';

// ═════════════════════════ Giao diện (các module chỉ dùng những giao diện này) ═════════════════════════

/// Gọi một máy chủ Apps Script (một URL Web App).
abstract class SyncApi {
  String get server;

  /// GET `?a=<action>&…` (ping, pub, snap). Ném [SyncError] khi lỗi.
  Future<ApiResponse> get(String action, {Map<String, String> query});

  /// POST `{"api":1,"app":…,"a":action,"t":token,"p":p}`. Ném [SyncError] khi `ok:false` hoặc mất mạng.
  Future<ApiResponse> post(String action, {Map<String, dynamic> p, String? token});
}

/// Hàng đợi ghi ngoại tuyến (`sync_queue_v1`).
abstract class SyncWriter implements Listenable {
  /// Mọi op đang chờ hoặc lỗi (FIFO).
  List<PendingOp> get ops;

  /// Op đã được máy chủ nhận từ thời điểm [after] (ms) trở đi — để lớp phủ vẫn hiện chúng cho tới khi
  /// dữ liệu lớp được tải lại (tránh "mất" điểm danh vừa gửi). Chỉ giữ trong bộ nhớ.
  List<PendingOp> ackedAfter(int after);
  int get pendingCount;
  int get failedCount;
  DateTime? get lastSyncAt;
  SyncError? get lastError;

  /// Lần gửi gần nhất lỗi mạng.
  bool get offline;
  bool get flushing;

  /// Đưa op vào hàng đợi (chỉ action trong [Act.queueable]; PrivacyGuard chặn dữ liệu riêng tư).
  /// [mergeKey]: op cùng khoá chưa gửi lần nào sẽ được gộp. Op ẩn danh cần [server] (máy chủ của lớp).
  Future<PendingOp> enqueue(String action, Map<String, dynamic> p, {String? mergeKey, String? server});

  /// Gửi ngay. [force] bỏ qua thời gian chờ lùi lại.
  Future<FlushResult> flush({bool force = false});
  Future<void> retry(String cid);
  Future<void> retryAll();
  Future<void> remove(String cid);

  /// Xoá các op thoả điều kiện (vd. op của GLV khi đăng xuất). Op đang gửi dở không bị xoá.
  Future<void> removeWhere(bool Function(PendingOp op) test);
}

/// Snapshot chỉ-đọc cho phụ huynh/học sinh (lưu đệm; tự làm mới ≤ 4 lần/ngày).
abstract class SnapshotSource implements Listenable {
  PublicSnapshot? cachedPublic(String server);
  ClassSnapshot? cachedClass(String server, ClassCode code);
  DateTime? fetchedAt(String server, [ClassCode? code]);

  /// Có bản đệm đủ mới thì trả luôn; [force] = người dùng kéo để làm mới (tối đa 1 lần / 10 phút).
  /// Lỗi mạng mà có bản đệm → trả bản đệm; không có → ném [SyncError].
  Future<PublicSnapshot> publicSnapshot(String server, {bool force = false});
  Future<ClassSnapshot> classSnapshot(String server, ClassCode code, {bool force = false});
  Future<void> forget(String server, [ClassCode? code]);
}

enum TeacherAuthState { signedOut, locked, unlocked }

/// Phiên giáo lý viên trên máy: token + PIN cục bộ, tự khoá sau 10 phút ở nền.
abstract class TeacherAuth implements Listenable {
  TeacherAuthState get state;
  TeacherMe? get me;
  bool get isAdmin;
  String? get token;
  DateTime? get tokenExpiry;

  /// Token hết hạn / bị thu hồi → cần đăng nhập lại (hàng đợi tạm dừng, dữ liệu vẫn giữ).
  bool get needsRelogin;
  Duration get autoLockAfter;

  /// Đăng nhập trực tuyến (mã GLV + PIN 6 số). Đổi sang GLV khác thì xoá dữ liệu lớp của người trước.
  Future<TeacherMe> login(String maGlv, String pin);

  /// Mở khoá cục bộ (không cần mạng). Sai → false.
  bool unlock(String pin);
  void lock();

  /// Đăng xuất: xoá token, dữ liệu lớp đã lưu và các thay đổi GLV chưa gửi.
  Future<void> logout();
  Future<void> changePin(String oldPin, String newPin);
  void updateToken(String token);
  void reportAuthError(SyncError e);
  void notePaused();
  void noteResumed();
}

/// Dữ liệu lớp của GLV (đệm trên máy + lớp phủ các thay đổi chưa gửi).
abstract class TeacherData implements Listenable {
  List<String> get myClasses;

  /// Dữ liệu đệm + thay đổi đang chờ (null nếu chưa tải lần nào).
  TeacherClassData? classData(String lop);
  DateTime? lastPulled(String lop);

  /// Tải từ máy chủ ([fresh]: người dùng chủ động làm mới). Vừa tải xong / mất mạng mà có đệm → trả đệm.
  Future<TeacherClassData> pull(String lop, {bool fresh = false});

  /// Tải các lớp đã cũ hơn [maxAge] (dùng khi mở lại app).
  Future<void> refreshStale({Duration maxAge = const Duration(minutes: 30)});
  Future<PendingOp> putAttendance(String lop, String ngay, String buoi, List<AttItem> items);
  Future<PendingOp> putScores(String lop, List<ScoreItem> items);
  Future<PendingOp> putIntention(String lop, {String? id, required String noiDung, String? ngay, String? hetHan});
  Future<PendingOp> deleteIntention(String lop, String id);
  Future<PendingOp> putPlan(Map<String, dynamic> plan);
  Future<PendingOp> putActivity(Map<String, dynamic> activity);

  /// Mã cá nhân để in phiếu liên kết — chỉ trực tuyến, KHÔNG lưu xuống máy.
  Future<LinkSlips> linkSlips(String lop);
  Future<SharedLibrary> shared({bool force = false});
  Future<void> clear();
}

/// Quản trị xứ đoàn (gọi trực tiếp, cần mạng; dữ liệu tổng chỉ trong bộ nhớ).
abstract class AdminData implements Listenable {
  OrgData? get org;
  Future<OrgData> pull();
  Future<Map<String, dynamic>> upsert(String tab, List<Map<String, dynamic>> rows);
  Future<int> delete(String tab, List<Object> keys);
  Future<Map<String, dynamic>> importStudents(String lop, List<Map<String, dynamic>> rows);
  Future<List<Map<String, dynamic>>> genCodes(List<String> maHs);
  Future<String> rotateClassKey(String lop);
  Future<String> resetPin(String maGlv);
  Future<String> rebuild();
  Future<Map<String, dynamic>> health();
  Future<List<String>> makeViews();
  void clear();
}

/// Liên kết hồ sơ con ↔ lớp giáo lý (#37, #48, #99).
abstract class ClassLinks implements Listenable {
  bool isLinked(ChildProfile p);

  /// Kiểm mã (tải snapshot lớp, mở được blob của con) rồi lưu classCode/personalCode/classServer vào hồ sơ.
  Future<MyClassView> link(ChildProfile p, LinkPayload payload);
  Future<void> unlink(ChildProfile p);

  /// Từ bản đệm (không gọi mạng); null nếu chưa liên kết hoặc chưa có dữ liệu.
  MyClassView? view(ChildProfile p);
  Future<MyClassView?> refresh(ChildProfile p, {bool force = false});
  Future<void> refreshAll({bool force = false});

  /// Góp hoa ẩn danh vào giỏ hoa lớp — chỉ khi phụ huynh bật `classFlowers`. null nếu không được phép.
  Future<PendingOp?> contributeFlowers(ChildProfile p, Map<String, int> counts, {DateTime? day});
}

/// Những gì các thành phần cần từ [Sync] (giúp thay thế khi kiểm thử).
abstract class SyncHost {
  SharedPreferences? get prefs;
  DateTime now();
  String? get deviceServer;
  TeacherAuth get auth;
  SyncWriter get writer;
  TeacherData get teacher;
  AdminData get admin;
  SnapshotSource get snapshots;
  bool get autoFlush;
  Future<ApiResponse> get(String server, String action, [Map<String, String> query]);
  Future<ApiResponse> post(String server, String action, Map<String, dynamic> p, {bool withToken});
  void changed({bool root});
}

// ═════════════════════════ Điểm vào: Sync.i ═════════════════════════

/// Lõi đồng bộ của app. Mặc định "chưa cấu hình": app chạy như cũ, không gọi mạng.
///
/// ```dart
/// final s = Sync.i;
/// if (s.configured) await s.auth.login('GLV01', '246810');
/// await s.teacher.putAttendance('TS2A', '2026-10-18', 'hoc', [AttItem('HS0001', 'C')]);
/// ```
/// Xem lib/core/sync/README.md.
class Sync extends ChangeNotifier implements SyncHost {
  Sync._() {
    _queue = OfflineQueue(this);
    _snapshots = SnapshotCache(this);
    _session = TeacherSession(this);
    _auth = _session;
    _teacher = TeacherRepo(this);
    _admin = AdminRepo(this);
    _links = ClassLinksImpl(this);
    for (final c in <Listenable>[_queue, _snapshots, _session, _teacher, _admin, _links]) {
      c.addListener(notifyListeners);
    }
  }

  static Sync _i = Sync._();

  /// Thể hiện duy nhất.
  static Sync get i => _i;

  /// Tạo lại Sync.i sạch (chưa cấu hình, chưa init). Gọi trong setUp của test.
  @visibleForTesting
  static Sync resetForTest() {
    _i._queue.cancelTimers();
    _i._session.disposeTimers();
    _i = Sync._()..autoFlush = false;
    return _i;
  }

  /// URL máy chủ mô phỏng khi chạy `flutter run --dart-define=HGL_DEV_API=http://10.0.2.2:8787`.
  static const devApi = String.fromEnvironment('HGL_DEV_API');

  /// Cho phép URL http:// (máy chủ mô phỏng) — chỉ bản debug hoặc khi có HGL_DEV_API.
  static bool get allowHttp => kDebugMode || devApi.isNotEmpty;

  late final OfflineQueue _queue;
  late final SnapshotCache _snapshots;
  late final TeacherSession _session;
  late TeacherAuth _auth;
  late TeacherData _teacher;
  late final AdminRepo _admin;
  late final ClassLinksImpl _links;

  SharedPreferences? _prefs;
  SyncConfig? _config;
  bool _ready = false;
  final Map<String, SyncApi> _apis = {};

  /// Đổi để dùng API giả trong test: `Sync.i.apiFactory = (url) => ScriptedSyncApi(...)`.
  SyncApi Function(String server) apiFactory = (s) => HttpSyncApi(s);

  /// Đồng hồ (đổi trong test).
  DateTime Function() clock = DateTime.now;

  /// Tự gửi hàng đợi sau khi thêm op / khi lùi lại xong. Test đặt false và gọi flush() thủ công.
  @override
  bool autoFlush = true;

  /// Tăng khi cấu hình / trạng thái đăng nhập đổi — gốc app lắng nghe (Hooks.rootListenables).
  final ValueNotifier<int> revision = ValueNotifier(0);

  bool get ready => _ready;
  SyncConfig? get config => _config;
  bool get configured => _config != null;

  @override
  SharedPreferences? get prefs => _prefs;
  @override
  DateTime now() => clock();
  @override
  String? get deviceServer => _config?.server;

  @override
  SyncWriter get writer => _queue;
  @override
  SnapshotSource get snapshots => _snapshots;
  @override
  TeacherAuth get auth => _auth;
  @override
  TeacherData get teacher => _teacher;
  @override
  AdminData get admin => _admin;
  ClassLinks get links => _links;

  /// Thay phiên đăng nhập (vd. FakeTeacherAuth trong test của module GLV/admin).
  @visibleForTesting
  void overrideAuth(TeacherAuth a) {
    _auth.removeListener(notifyListeners);
    _auth = a..addListener(notifyListeners);
  }

  /// Thay kho dữ liệu GLV (vd. bản giả trong test giao diện).
  @visibleForTesting
  void overrideTeacher(TeacherData t) {
    _teacher.removeListener(notifyListeners);
    _teacher = t..addListener(notifyListeners);
  }

  /// API của máy chủ đã cấu hình. Ném [SyncError.notConfigured] nếu chưa kết nối.
  SyncApi get api {
    final s = deviceServer;
    if (s == null) throw SyncError.notConfigured;
    return apiFor(s);
  }

  SyncApi apiFor(String server) => _apis.putIfAbsent(server, () => apiFactory(server));

  /// Nạp cấu hình, phiên GLV, hàng đợi từ máy. Gọi một lần (registerSyncModule / test).
  Future<void> init({SharedPreferences? prefs}) async {
    if (_ready) return;
    _prefs = prefs ?? await SharedPreferences.getInstance();
    final raw = _prefs!.getString(SyncKeys.config);
    if (raw != null) {
      try {
        _config = SyncConfig.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (e) {
        debugPrint('Không đọc được cấu hình đồng bộ: $e');
      }
    }
    if (_config == null && devApi.isNotEmpty) {
      _config = SyncConfig(server: devApi, tenXu: 'Máy chủ mô phỏng', namHoc: '', savedAt: now());
    }
    await _queue.load();
    await _session.load();
    _ready = true;
    changed(root: true);
    if (autoFlush && _queue.ops.isNotEmpty) unawaited(_queue.flush().catchError((_) => const FlushResult()));
  }

  /// Chuẩn hoá URL Web App. Ném [FormatException] (thông báo tiếng Việt) nếu không dùng được.
  static String normalizeServer(String raw) {
    final s = raw.trim();
    final u = Uri.tryParse(s);
    if (s.isEmpty || u == null || !u.hasScheme || u.host.isEmpty) {
      throw const FormatException('Hãy dán đầy đủ URL Web App, bắt đầu bằng https://script.google.com/…');
    }
    if (u.scheme == 'http' && !allowHttp) throw const FormatException('URL phải bắt đầu bằng https://');
    if (u.scheme != 'https' && u.scheme != 'http') throw const FormatException('URL phải bắt đầu bằng https://');
    final path = u.path.endsWith('/') && u.path.length > 1 ? u.path.substring(0, u.path.length - 1) : u.path;
    if (u.host == 'script.google.com') {
      if (path.endsWith('/dev')) {
        throw const FormatException('Đây là URL thử (/dev). Hãy dùng URL Web App kết thúc bằng /exec.');
      }
      if (!RegExp(r'^(/a/macros/[^/]+|/macros)/s/[A-Za-z0-9_-]{20,}/exec$').hasMatch(path)) {
        throw const FormatException('URL Web App phải có dạng https://script.google.com/macros/s/…/exec');
      }
    }
    return Uri(scheme: u.scheme, userInfo: u.userInfo, host: u.host, port: u.hasPort ? u.port : null, path: path).toString();
  }

  /// Kiểm một máy chủ trước khi lưu (`?a=ping`).
  Future<PingInfo> ping(String server) async {
    final r = await apiFor(server).get(Act.ping);
    return PingInfo.fromJson(r.map);
  }

  /// Lưu máy chủ giáo xứ cho máy này (GLV/admin). Đổi sang máy chủ khác thì đăng xuất phiên cũ.
  Future<void> configure(String server, PingInfo info, {String? maGlvHint}) async {
    if (_config != null && _config!.server != server && _auth.state != TeacherAuthState.signedOut) {
      await _auth.logout();
    }
    _config = SyncConfig(server: server, tenXu: info.tenXu, namHoc: info.namHoc, maGlvHint: maGlvHint, savedAt: now());
    await _prefs?.setString(SyncKeys.config, jsonEncode(_config!.toJson()));
    changed(root: true);
  }

  /// Ngắt kết nối máy chủ: đăng xuất GLV, xoá dữ liệu lớp & thay đổi GLV chưa gửi.
  Future<void> disconnect() async {
    if (_auth.state != TeacherAuthState.signedOut) await _auth.logout();
    _config = null;
    await _prefs?.remove(SyncKeys.config);
    changed(root: true);
  }

  /// Gọi khi app mở lại (Hooks.onResume): gửi hàng đợi, làm mới dữ liệu đã cũ theo chính sách.
  Future<void> onResume() async {
    if (!_ready) return;
    _auth.noteResumed();
    Future<void> safe(Future<void> Function() f) async {
      try {
        await f();
      } catch (e) {
        debugPrint('Đồng bộ khi mở lại app: $e');
      }
    }

    await Future.wait([
      safe(() => _queue.flushOnResume()),
      if (_auth.state == TeacherAuthState.unlocked) safe(() => _teacher.refreshStale()),
      safe(() => _links.refreshAll()),
    ]);
  }

  /// Trạng thái tổng hợp cho SyncBadge.
  SyncStatus get status {
    final q = _queue;
    if (!configured && q.ops.isEmpty) return SyncStatus.unconfigured;
    final last = q.lastSyncAt;
    if (_auth.state != TeacherAuthState.signedOut && _auth.needsRelogin) {
      return SyncStatus(SyncState.needLogin, pending: q.pendingCount, failed: q.failedCount, lastSync: last);
    }
    if (q.failedCount > 0) return SyncStatus(SyncState.error, pending: q.pendingCount, failed: q.failedCount, lastSync: last, lastError: q.lastError);
    if (q.pendingCount > 0) {
      final st = q.flushing ? SyncState.syncing : (q.offline ? SyncState.offline : SyncState.pending);
      return SyncStatus(st, pending: q.pendingCount, lastSync: last, lastError: q.lastError);
    }
    return SyncStatus(SyncState.synced, lastSync: last);
  }

  // ───────────────────────── SyncHost ─────────────────────────

  @override
  Future<ApiResponse> get(String server, String action, [Map<String, String> query = const {}]) =>
      apiFor(server).get(action, query: query);

  @override
  Future<ApiResponse> post(String server, String action, Map<String, dynamic> p, {bool withToken = false}) async {
    String? token;
    if (withToken) {
      token = _auth.token;
      if (token == null) throw SyncError.needLogin;
    }
    try {
      final r = await apiFor(server).post(action, p: p, token: token);
      if (withToken && r.newToken != null) _auth.updateToken(r.newToken!);
      return r;
    } on SyncError catch (e) {
      if (withToken && e.isAuth) _auth.reportAuthError(e);
      rethrow;
    }
  }

  @override
  void changed({bool root = false}) {
    notifyListeners();
    if (root) revision.value++;
  }
}
