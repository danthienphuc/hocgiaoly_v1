// #99 Giỏ hoa của lớp — góp số hoa ẨN DANH mỗi tuần (idea/07 §6).
//
// Đây là chỗ DUY NHẤT trong module gia đình đọc dữ liệu tiến độ của trẻ, và chỉ để ĐẾM hoa theo loại
// (FlowerKind.name) của tuần trước — không kèm tên, mã học sinh, mã máy, ghi chú hay ngày cụ thể.
// Chỉ chạy khi phụ huynh đã bật `profile.classFlowers`. Gửi qua hàng đợi (mất mạng thì gửi sau).
import 'dart:convert';

import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/profile.dart';
import '../../core/sync/sync.dart';
import 'family_common.dart';

class BasketReporter {
  BasketReporter._();
  static final BasketReporter i = BasketReporter._();

  /// Tuần đã góp gần nhất theo (hồ sơ, lớp): `{"profileId|MALOP-MADOC": "2026-W41"}`.
  static const reportedKey = 'family_basket_reported_v1';

  /// Ngày phụ huynh bật góp hoa: `{"profileId": "2026-10-13"}` — chỉ đếm hoa từ ngày đó.
  static const sinceKey = 'family_basket_since_v1';

  bool _running = false;

  Map<String, String> _read(String key) {
    try {
      final raw = Sync.i.prefs?.getString(key);
      if (raw == null) return {};
      return Map<String, dynamic>.from(jsonDecode(raw) as Map).map((k, v) => MapEntry(k, '$v'));
    } catch (_) {
      return {};
    }
  }

  Future<void> _write(String key, Map<String, String> m) async => Sync.i.prefs?.setString(key, jsonEncode(m));

  /// Phụ huynh bật/tắt góp hoa ẩn danh cho một con.
  Future<void> setConsent(ChildProfile p, bool on) async {
    p.classFlowers = on && isLinked(p);
    AppState.i.updateProfile(p);
    final since = _read(sinceKey);
    if (p.classFlowers) {
      since[p.id] = ymd(AppState.i.today);
    } else {
      since.remove(p.id);
    }
    await _write(sinceKey, since);
  }

  /// Quên trạng thái của một hồ sơ (huỷ liên kết).
  Future<void> forget(ChildProfile p) async {
    final r = _read(reportedKey)..removeWhere((k, _) => k.startsWith('${p.id}|'));
    await _write(reportedKey, r);
    final s = _read(sinceKey)..remove(p.id);
    await _write(sinceKey, s);
  }

  /// Đếm hoa theo loại trong [from]..[to] (kể cả hai đầu), chỉ từ ngày [since] trở đi.
  static Map<String, int> countFlowers(List<FlowerEvent> flowers, DateTime from, DateTime to, {String? since}) {
    final a = ymd(from), b = ymd(to);
    final start = since != null && since.compareTo(a) > 0 ? since : a;
    final out = <String, int>{};
    for (final f in flowers) {
      if (f.date.compareTo(start) < 0 || f.date.compareTo(b) > 0) continue;
      out[f.kind.name] = (out[f.kind.name] ?? 0) + 1;
    }
    return out;
  }

  /// Mỗi tuần một lần (gọi khi mở app): góp số hoa của TUẦN TRƯỚC cho mỗi con đã được phụ huynh bật.
  /// Trả về số gói đã đưa vào hàng đợi.
  Future<int> run({DateTime? now}) async {
    if (_running || !Sync.i.ready) return 0;
    _running = true;
    try {
      final today = dateOnly(now ?? AppState.i.clock());
      final thisMonday = today.subtract(Duration(days: today.weekday - 1));
      final lastMonday = thisMonday.subtract(const Duration(days: 7));
      final lastSunday = thisMonday.subtract(const Duration(days: 1));
      final week = isoWeek(lastMonday);
      final reported = _read(reportedKey);
      final since = _read(sinceKey);
      var sent = 0;
      for (final p in List.of(AppState.i.profiles)) {
        if (!p.classFlowers || !isLinked(p)) continue;
        final key = '${p.id}|${p.classCode}';
        if (reported[key] == week) continue;
        final counts = countFlowers(AppState.i.progressOf(p.id).flowers, lastMonday, lastSunday, since: since[p.id]);
        if (counts.isNotEmpty) {
          final op = await Sync.i.links.contributeFlowers(p, counts, day: lastMonday);
          if (op != null) sent++;
        }
        reported[key] = week;
        await _write(reportedKey, reported);
      }
      return sent;
    } on SyncError {
      return 0;
    } finally {
      _running = false;
    }
  }
}
