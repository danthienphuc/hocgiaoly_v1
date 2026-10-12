import 'package:flutter/foundation.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';

/// Phiên GLV giả cho test giao diện / module: không gọi mạng, PIN cục bộ cố định.
///
/// ```dart
/// final auth = FakeTeacherAuth.signedIn(lop: ['TS2A']);
/// Sync.i.overrideAuth(auth);
/// ```
class FakeTeacherAuth extends ChangeNotifier implements TeacherAuth {
  FakeTeacherAuth({this.me, this.token, this.state = TeacherAuthState.signedOut, this.pin = '246810'});

  factory FakeTeacherAuth.signedIn({String ma = 'GLV01', String ten = 'Maria Ngọc', List<String> lop = const ['TS2A'], bool admin = false}) =>
      FakeTeacherAuth(
        me: TeacherMe(ma: ma, ten: ten, vaiTro: admin ? 'admin' : 'glv', lop: lop),
        token: 'fake-token-$ma',
        state: TeacherAuthState.unlocked,
      );

  @override
  TeacherMe? me;
  @override
  String? token;
  @override
  TeacherAuthState state;
  String pin;
  @override
  bool needsRelogin = false;
  @override
  DateTime? tokenExpiry;
  final List<String> log = [];

  /// Người dùng trả về khi login (null → ném AUTH_REQUIRED).
  TeacherMe? loginAs;

  @override
  bool get isAdmin => me?.isAdmin ?? false;
  @override
  Duration get autoLockAfter => const Duration(minutes: 10);

  @override
  Future<TeacherMe> login(String maGlv, String p) async {
    log.add('login $maGlv');
    final who = loginAs ?? me;
    if (who == null || p != pin) throw const SyncError(ErrCode.authRequired, 'Mã giáo lý viên hoặc PIN chưa đúng.');
    me = who;
    token = 'fake-token-${who.ma}';
    state = TeacherAuthState.unlocked;
    needsRelogin = false;
    notifyListeners();
    return who;
  }

  @override
  bool unlock(String p) {
    log.add('unlock');
    if (state == TeacherAuthState.signedOut || p != pin) return false;
    state = TeacherAuthState.unlocked;
    notifyListeners();
    return true;
  }

  @override
  void lock() {
    log.add('lock');
    if (state == TeacherAuthState.unlocked) state = TeacherAuthState.locked;
    notifyListeners();
  }

  @override
  Future<void> logout() async {
    log.add('logout');
    me = null;
    token = null;
    state = TeacherAuthState.signedOut;
    notifyListeners();
  }

  @override
  Future<void> changePin(String oldPin, String newPin) async {
    log.add('changePin');
    if (oldPin != pin) throw const SyncError(ErrCode.validation, 'PIN hiện tại chưa đúng.');
    pin = newPin;
  }

  @override
  void updateToken(String t) {
    log.add('updateToken');
    token = t;
  }

  @override
  void reportAuthError(SyncError e) {
    log.add('authError ${e.code}');
    needsRelogin = true;
    notifyListeners();
  }

  @override
  void notePaused() => log.add('paused');
  @override
  void noteResumed() => log.add('resumed');
}
