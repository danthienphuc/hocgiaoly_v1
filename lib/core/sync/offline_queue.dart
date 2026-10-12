import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'sync.dart';

/// Dữ liệu riêng tư bị chặn.
class PrivacyViolation extends StateError {
  PrivacyViolation(String where) : super('PrivacyGuard: không bao giờ đồng bộ dữ liệu riêng tư ($where).');
}

/// Lá chắn riêng tư: nhật ký, xét mình, ý nguyện riêng, người đã khuất, PIN nhật ký, tiến độ học…
/// KHÔNG BAO GIỜ rời khỏi máy (idea/13 §7). Chỉ action trong danh sách trắng [Act.queueable] được vào hàng đợi.
abstract final class PrivacyGuard {
  /// Khoá cấm (so không phân biệt hoa thường) ở bất kỳ độ sâu nào của payload.
  static const forbiddenKeys = {
    'journal',
    'intentions',
    'examen',
    'deceased',
    'journalpin',
    'note',
    'notes',
    'diary',
    'letter',
    'letters',
    'gratitude',
    'progress',
    'privateunlocked',
  };

  /// Ném [PrivacyViolation] nếu action lạ hoặc payload có khoá cấm.
  static void check(String action, Object? payload) {
    if (!Act.queueable.contains(action)) throw PrivacyViolation('thao tác "$action" không nằm trong danh sách được phép');
    _walk(payload, 'p');
  }

  static void _walk(Object? v, String path) {
    if (v is Map) {
      for (final e in v.entries) {
        final k = e.key.toString();
        if (forbiddenKeys.contains(k.toLowerCase())) throw PrivacyViolation('$path.$k');
        _walk(e.value, '$path.$k');
      }
    } else if (v is List) {
      for (var i = 0; i < v.length; i++) {
        _walk(v[i], '$path[$i]');
      }
    }
  }
}

enum _Due { scheduled, resume, all }

/// Hàng đợi ghi ngoại tuyến (khoá `sync_queue_v1`).
///
/// - Gộp op cùng `mergeKey` khi op cũ CHƯA gửi lần nào (an toàn với chống trùng cid ở máy chủ).
/// - Gửi FIFO theo lô ≤ 100 op (`batch`); op ẩn danh (giỏ hoa…) gửi từng cái tới máy chủ của lớp.
/// - Lỗi tạm thời → lùi lại có nhiễu (5 giây × 2ⁿ, tối đa 30 phút, hoặc theo `retry` của máy chủ).
/// - Lỗi nghiệp vụ (VALIDATION, FORBIDDEN…) → op chuyển "lỗi", chờ người dùng thử lại / xoá.
/// - AUTH_* → dừng, chờ đăng nhập lại (op vẫn giữ).
class OfflineQueue extends ChangeNotifier implements SyncWriter {
  OfflineQueue(this._host);
  final SyncHost _host;
  final List<PendingOp> _ops = [];

  /// Op đã được máy chủ nhận (cid → (op, thời điểm nhận ms)); chỉ trong bộ nhớ, giữ tối đa 6 giờ / 500 op.
  final Map<String, (PendingOp, int)> _acked = {};
  final Set<String> _inFlight = {};
  DateTime? _lastSync;
  SyncError? _lastError;
  bool _offline = false;
  Future<FlushResult>? _running;
  Timer? _timer;
  final Random _rnd = Random();

  static const baseDelay = Duration(seconds: 5);
  static const maxDelay = Duration(minutes: 30);

  @override
  List<PendingOp> get ops => List.unmodifiable(_ops);

  @override
  List<PendingOp> ackedAfter(int after) =>
      [for (final e in _acked.values) if (e.$2 >= after) e.$1];

  void _ack(PendingOp op) {
    final now = _now;
    _acked[op.cid] = (op, now);
    _acked.removeWhere((_, v) => now - v.$2 > const Duration(hours: 6).inMilliseconds);
    while (_acked.length > 500) {
      _acked.remove(_acked.keys.first);
    }
  }
  @override
  int get pendingCount => _ops.where((o) => !o.failed).length;
  @override
  int get failedCount => _ops.where((o) => o.failed).length;
  @override
  DateTime? get lastSyncAt => _lastSync;
  @override
  SyncError? get lastError => _lastError;
  @override
  bool get offline => _offline;
  @override
  bool get flushing => _running != null;

  Future<void> load() async {
    final raw = _host.prefs?.getString(SyncKeys.queue);
    _ops.clear();
    _acked.clear();
    if (raw == null) return;
    try {
      final j = jsonDecode(raw);
      final list = j is Map ? j['ops'] : j;
      for (final e in (list is List ? list : const [])) {
        if (e is Map) _ops.add(PendingOp.fromJson(Map<String, dynamic>.from(e)));
      }
      if (j is Map && j['last'] is num) _lastSync = DateTime.fromMillisecondsSinceEpoch((j['last'] as num).toInt());
    } catch (e) {
      debugPrint('Không đọc được hàng đợi đồng bộ: $e');
    }
  }

  Future<void> _save() async {
    await _host.prefs?.setString(
        SyncKeys.queue, jsonEncode({'v': 1, 'ops': _ops.map((o) => o.toJson()).toList(), 'last': _lastSync?.millisecondsSinceEpoch}));
  }

  int get _now => _host.now().millisecondsSinceEpoch;

  @override
  Future<PendingOp> enqueue(String action, Map<String, dynamic> p, {String? mergeKey, String? server}) async {
    PrivacyGuard.check(action, p);
    final anon = Act.anonymous.contains(action);
    final srv = server ?? _host.deviceServer;
    if (srv == null) throw SyncError.notConfigured;
    String? owner;
    if (!anon) {
      final me = _host.auth.me;
      if (me == null || _host.auth.state == TeacherAuthState.signedOut) throw SyncError.needLogin;
      owner = me.ma;
    }
    final copy = Map<String, dynamic>.from(jsonDecode(jsonEncode(p)) as Map);
    final now = _now;
    if (mergeKey != null) {
      final i = _ops.lastIndexWhere((o) =>
          o.mergeKey == mergeKey && o.a == action && o.server == srv && o.owner == owner && o.attempts == 0 && !o.failed && !_inFlight.contains(o.cid));
      if (i >= 0) {
        _ops[i] = _ops[i].copyWith(p: _merge(action, _ops[i].p, copy), ts: now);
        await _changed();
        _scheduleSoon();
        return _ops[i];
      }
    }
    final op = PendingOp(cid: newCid(), a: action, p: copy, ts: now, server: srv, mergeKey: mergeKey, owner: owner, anon: anon);
    _ops.add(op);
    await _changed();
    _scheduleSoon();
    return op;
  }

  /// Gộp payload: điểm danh/điểm theo từng dòng (mới đè cũ), giỏ hoa cộng dồn, còn lại thay thế.
  static Map<String, dynamic> _merge(String action, Map<String, dynamic> old, Map<String, dynamic> neu) {
    List<Map<String, dynamic>> items(Map<String, dynamic> p) =>
        (p['items'] is List ? p['items'] as List : const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    Map<String, dynamic> byKey(String Function(Map<String, dynamic>) key) {
      final m = <String, Map<String, dynamic>>{};
      for (final it in [...items(old), ...items(neu)]) {
        m[key(it)] = it;
      }
      return {...neu, 'items': m.values.toList()};
    }

    switch (action) {
      case Act.attPut:
        return byKey((it) => '${it['hs']}');
      case Act.scorePut:
        return byKey((it) => '${it['hs']}|${it['loai']}|${it['dot']}');
      case Act.basketAdd:
        final counts = <String, int>{};
        for (final src in [old['counts'], neu['counts']]) {
          if (src is Map) {
            src.forEach((k, v) => counts['$k'] = ((counts['$k'] ?? 0) + (v is num ? v.toInt() : 0)).clamp(0, 50));
          }
        }
        return {...neu, 'counts': counts};
      default:
        return neu;
    }
  }

  @override
  Future<FlushResult> flush({bool force = false}) => _start(force ? _Due.all : _Due.scheduled);

  /// Khi app mở lại: op đang chờ vì MẤT MẠNG được gửi ngay; op bị máy chủ yêu cầu chờ (RATE_LIMITED, QUOTA…) vẫn chờ.
  Future<FlushResult> flushOnResume() => _start(_Due.resume);

  Future<FlushResult> _start(_Due mode) {
    final running = _running;
    if (running != null) return running;
    final f = _flush(mode);
    _running = f;
    notifyListeners();
    return f.whenComplete(() {
      _running = null;
      notifyListeners();
    });
  }

  Future<FlushResult> _flush(_Due mode) async {
    _timer?.cancel();
    await Future<void>.value();
    var sent = 0, failed = 0;
    SyncError? err;
    final now = _now;
    bool due(PendingOp o) =>
        mode == _Due.all || o.nextAt <= now || (mode == _Due.resume && (o.error == null || o.error!.isNetwork));

    // 1) Op ẩn danh: gửi từng op tới máy chủ của lớp.
    for (final op in _ops.where((o) => o.anon && !o.failed && due(o)).toList()) {
      _inFlight.add(op.cid);
      try {
        await _host.post(op.server, op.a, {...op.p, 'cid': op.cid});
        _ops.removeWhere((o) => o.cid == op.cid);
        sent++;
      } on SyncError catch (e) {
        err = e;
        if (e.retryable) {
          _backoff(op, e);
          if (e.isNetwork) break;
        } else {
          _fail(op, e);
          failed++;
        }
      } finally {
        _inFlight.remove(op.cid);
      }
    }

    // 2) Op của GLV: lô ≤ 100, đúng người đang đăng nhập, đúng máy chủ đã cấu hình.
    final auth = _host.auth;
    final me = auth.me;
    if (err?.isNetwork != true && auth.token != null && !auth.needsRelogin && me != null) {
      while (true) {
        final batch = _ops
            .where((o) => !o.anon && !o.failed && o.owner == me.ma && o.server == _host.deviceServer && due(o) && !_inFlight.contains(o.cid))
            .take(kBatchMax)
            .toList();
        if (batch.isEmpty) break;
        _inFlight.addAll(batch.map((o) => o.cid));
        var stop = false;
        try {
          final r = await _host.post(batch.first.server, Act.batch, {'ops': batch.map((o) => o.toWire()).toList()}, withToken: true);
          final list = r.map['results'];
          final results = <String, OpResult>{
            for (final x in (list is List ? list : const []).whereType<Map>()) '${x['cid']}': OpResult.fromJson(Map<String, dynamic>.from(x)),
          };
          for (final op in batch) {
            final res = results[op.cid];
            if (res == null) {
              _backoff(op, null);
            } else if (res.ok) {
              _ops.removeWhere((o) => o.cid == op.cid);
              _ack(op);
              sent++;
            } else if (res.err?.retryable ?? false) {
              _backoff(op, res.err);
            } else {
              _fail(op, res.err ?? const SyncError(ErrCode.server, 'Máy chủ từ chối thay đổi này.'));
              failed++;
            }
          }
        } on SyncError catch (e) {
          err = e;
          stop = true;
          if (e.isAuth || e.code == ErrCode.versionUnsupported || e.code == ErrCode.setupRequired) {
            // Giữ nguyên op, chờ đăng nhập lại / cập nhật app.
          } else if (e.retryable) {
            for (final op in batch) {
              _backoff(op, e);
            }
          } else {
            for (final op in batch) {
              _fail(op, e);
            }
            failed += batch.length;
          }
        } finally {
          _inFlight.removeAll(batch.map((o) => o.cid));
        }
        if (stop) break;
      }
    }

    if (err == null) {
      _lastSync = _host.now();
      _lastError = null;
      _offline = false;
    } else {
      _lastError = err;
      _offline = err.isNetwork;
      if (sent > 0) _lastSync = _host.now();
    }
    await _save();
    _scheduleNext();
    return FlushResult(sent: sent, failed: failed, remaining: pendingCount, error: err);
  }

  void _backoff(PendingOp op, SyncError? e) {
    final i = _ops.indexWhere((o) => o.cid == op.cid);
    if (i < 0) return;
    final attempts = _ops[i].attempts + 1;
    Duration delay;
    if (e?.retryAfter != null && e!.retryAfter! > 0) {
      delay = Duration(seconds: e.retryAfter!);
    } else {
      final exp = baseDelay * pow(2, min(attempts - 1, 12)).toInt();
      delay = exp > maxDelay ? maxDelay : exp;
    }
    final jitter = 0.75 + _rnd.nextDouble() * 0.5;
    final ms = (delay.inMilliseconds * jitter).round();
    _ops[i] = _ops[i].copyWith(attempts: attempts, nextAt: _now + ms, error: e, clearError: e == null);
  }

  void _fail(PendingOp op, SyncError e) {
    final i = _ops.indexWhere((o) => o.cid == op.cid);
    if (i < 0) return;
    _ops[i] = _ops[i].copyWith(attempts: _ops[i].attempts + 1, status: PendingStatus.failed, error: e);
  }

  void _scheduleSoon() {
    if (!_host.autoFlush) return;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1500), () => unawaited(flush().catchError((_) => const FlushResult())));
  }

  void _scheduleNext() {
    _timer?.cancel();
    if (!_host.autoFlush) return;
    final waiting = _ops.where((o) => !o.failed).map((o) => o.nextAt).toList();
    if (waiting.isEmpty) return;
    final next = waiting.reduce(min);
    final wait = Duration(milliseconds: max(1000, next - _now));
    _timer = Timer(wait, () => unawaited(flush().catchError((_) => const FlushResult())));
  }

  void cancelTimers() => _timer?.cancel();

  Future<void> _changed() async {
    notifyListeners();
    await _save();
  }

  @override
  Future<void> retry(String cid) async {
    final i = _ops.indexWhere((o) => o.cid == cid);
    if (i < 0) return;
    _ops[i] = _ops[i].copyWith(status: PendingStatus.pending, nextAt: 0, clearError: true);
    await _changed();
    await flush(force: true);
  }

  @override
  Future<void> retryAll() async {
    for (var i = 0; i < _ops.length; i++) {
      _ops[i] = _ops[i].copyWith(status: PendingStatus.pending, nextAt: 0, clearError: true);
    }
    await _changed();
    await flush(force: true);
  }

  @override
  Future<void> remove(String cid) async {
    _ops.removeWhere((o) => o.cid == cid && !_inFlight.contains(cid));
    await _changed();
  }

  @override
  Future<void> removeWhere(bool Function(PendingOp op) test) async {
    _ops.removeWhere((o) => !_inFlight.contains(o.cid) && test(o));
    await _changed();
  }
}
