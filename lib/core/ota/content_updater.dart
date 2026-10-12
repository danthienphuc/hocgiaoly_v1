// Cập nhật nội dung qua mạng (OTA, #49) — idea/13 §5.
//
// - Đọc `manifest.json` ở một địa chỉ cấu hình được (mặc định để trống; gợi ý jsDelivr:
//   https://cdn.jsdelivr.net/gh/<owner>/<repo>@<tag>/ota/). Sinh manifest bằng tool/make_ota_manifest.py.
// - So sha256 TỪNG file với bản đang dùng (bản OTA đã cài hoặc bản trong gói app) → chỉ tải file đổi.
// - Kiểm tra trước khi cài: đúng sha256, đọc được (JSON + mô hình nội dung), MỌI id bài / hỏi–đáp / kinh / thánh cũ
//   còn nguyên (tiến độ học của các con gắn với id). Một file hỏng → từ chối cả gói, không cài gì.
// - Lưu vào thư mục hỗ trợ của app (path_provider) hoặc SharedPreferences (web). Áp dụng ở LẦN MỞ APP SAU
//   qua `Content.load(override: …)`; bản OTA đọc lỗi thì Content tự quay về bản trong gói app.
// - Không gửi gì của người dùng đi: chỉ GET manifest và file nội dung công khai.
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Directory, File;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content.dart';
import '../models.dart';
import '../sync/api_contract.dart' show kAppVersion;

// ───────────────────────────── Lưu trữ ─────────────────────────────

/// Nơi cất các file nội dung OTA đã kiểm tra.
abstract class OtaStorage {
  Future<String?> read(String name);
  Future<void> write(String name, String data);
  Future<void> delete(String name);
}

/// Trong bộ nhớ (kiểm thử).
class MemoryOtaStorage implements OtaStorage {
  final Map<String, String> files = {};
  @override
  Future<String?> read(String name) async => files[name];
  @override
  Future<void> write(String name, String data) async => files[name] = data;
  @override
  Future<void> delete(String name) async => files.remove(name);
}

/// Bản web: SharedPreferences (localStorage).
class PrefsOtaStorage implements OtaStorage {
  PrefsOtaStorage(this._prefs);
  final Future<SharedPreferences> Function() _prefs;
  static const prefix = 'ota_file_';
  @override
  Future<String?> read(String name) async => (await _prefs()).getString('$prefix$name');
  @override
  Future<void> write(String name, String data) async => (await _prefs()).setString('$prefix$name', data);
  @override
  Future<void> delete(String name) async => (await _prefs()).remove('$prefix$name');
}

/// Android/iOS/máy tính: thư mục hỗ trợ của app (`<support>/ota/`).
class FileOtaStorage implements OtaStorage {
  Directory? _dir;
  Future<Directory> _root() async {
    final d = _dir ??= Directory('${(await getApplicationSupportDirectory()).path}/ota');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File> _file(String name) async => File('${(await _root()).path}/$name');

  @override
  Future<String?> read(String name) async {
    final f = await _file(name);
    return await f.exists() ? f.readAsString() : null;
  }

  @override
  Future<void> write(String name, String data) async {
    final f = await _file(name);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(data, flush: true);
    await tmp.rename(f.path);
  }

  @override
  Future<void> delete(String name) async {
    final f = await _file(name);
    if (await f.exists()) await f.delete();
  }
}

// ───────────────────────────── Mô hình ─────────────────────────────

class OtaSettings {
  /// Bật cập nhật nội dung.
  final bool enabled;

  /// Thư mục chứa manifest.json (kết thúc bằng '/').
  final String url;

  /// "Chỉ khi tôi bấm": không tự kiểm tra khi mở app.
  final bool manualOnly;

  /// Ngày tự kiểm tra gần nhất (yyyy-mm-dd) — tự kiểm tra tối đa 1 lần/ngày.
  final String? lastCheck;
  const OtaSettings(
      {this.enabled = false, this.url = ContentUpdater.defaultUrl, this.manualOnly = false, this.lastCheck});

  OtaSettings copyWith({bool? enabled, String? url, bool? manualOnly, String? lastCheck}) => OtaSettings(
        enabled: enabled ?? this.enabled,
        url: url ?? this.url,
        manualOnly: manualOnly ?? this.manualOnly,
        lastCheck: lastCheck ?? this.lastCheck,
      );

  Map<String, dynamic> toJson() => {'enabled': enabled, 'url': url, 'manualOnly': manualOnly, 'lastCheck': lastCheck};
  factory OtaSettings.fromJson(Map<String, dynamic> j) => OtaSettings(
        enabled: j['enabled'] == true,
        url: (j['url'] ?? '').toString(),
        manualOnly: j['manualOnly'] == true,
        lastCheck: j['lastCheck'] as String?,
      );
}

/// Một file trong manifest.
class OtaFile {
  final String name;
  final String sha256;
  final int bytes;
  const OtaFile(this.name, this.sha256, [this.bytes = 0]);
}

/// `manifest.json` (tool/make_ota_manifest.py): {"format":1,"version":"…","minApp":"2.0.0","files":[{name,sha256,bytes}]}.
class OtaManifest {
  final String version;
  final String minApp;
  final List<OtaFile> files;
  const OtaManifest({required this.version, this.minApp = '', this.files = const []});

  static final _sha = RegExp(r'^[0-9a-f]{64}$');

  /// Ném [FormatException] (tiếng Việt) nếu sai dạng.
  factory OtaManifest.parse(String raw) {
    final Object? j;
    try {
      j = jsonDecode(raw);
    } catch (_) {
      throw const FormatException('Tệp manifest.json không đọc được.');
    }
    if (j is! Map || j['files'] is! List) throw const FormatException('Tệp manifest.json thiếu danh sách "files".');
    final files = <OtaFile>[];
    for (final e in j['files'] as List) {
      if (e is! Map) continue;
      final name = '${e['name'] ?? ''}';
      final sha = '${e['sha256'] ?? ''}'.toLowerCase();
      if (!_sha.hasMatch(sha)) throw FormatException('Mã kiểm sha256 của "$name" không hợp lệ.');
      files.add(OtaFile(name, sha, e['bytes'] is num ? (e['bytes'] as num).toInt() : 0));
    }
    return OtaManifest(version: '${j['version'] ?? ''}', minApp: '${j['minApp'] ?? ''}', files: files);
  }
}

enum OtaStatus { upToDate, updated, rejected, failed, disabled }

class OtaResult {
  final OtaStatus status;
  final String message;
  final List<String> updated;
  final String? version;
  const OtaResult(this.status, this.message, {this.updated = const [], this.version});
  bool get ok => status == OtaStatus.updated || status == OtaStatus.upToDate;
}

// ───────────────────────────── Bộ cập nhật ─────────────────────────────

class ContentUpdater extends ChangeNotifier {
  ContentUpdater({
    http.Client Function()? client,
    OtaStorage? storage,
    Future<String?> Function(String file)? bundled,
    DateTime Function()? clock,
    SharedPreferences? prefs,
  })  : _client = client ?? http.Client.new,
        _storage = storage,
        _bundled = bundled ?? _readBundled,
        _clock = clock ?? DateTime.now,
        _prefs = prefs;

  static ContentUpdater _i = ContentUpdater();
  static ContentUpdater get i => _i;

  @visibleForTesting
  static set instance(ContentUpdater u) => _i = u;

  /// Để trống: chưa có kho nội dung chính thức. Phụ huynh/GLV điền trong Khu phụ huynh › Cập nhật nội dung.
  static const defaultUrl = '';

  /// Gợi ý địa chỉ (jsDelivr phục vụ thẳng từ GitHub, 0 đồng).
  static const urlHint = 'https://cdn.jsdelivr.net/gh/<owner>/<repo>@<tag>/ota/';

  /// Các file nội dung được phép cập nhật (đúng tên file trong assets/content/).
  static const contentFiles = {
    'lessons.json',
    'prayers.json',
    'saints.json',
    'daily.json',
    'seasons.json',
    'explore.json',
    'family.json',
    'lesson_extras.json',
    'media.json',
  };

  static const _settingsKey = 'ota_settings_v1';
  static const _installedName = 'installed.json';
  static const timeout = Duration(seconds: 25);

  final http.Client Function() _client;
  OtaStorage? _storage;
  final Future<String?> Function(String file) _bundled;
  final DateTime Function() _clock;
  SharedPreferences? _prefs;

  OtaSettings _settings = const OtaSettings();
  Map<String, dynamic> _installed = const {};
  bool _ready = false;
  bool _checking = false;
  bool _applied = false;
  OtaResult? _last;

  /// Tăng khi nội dung OTA vừa được nạp lúc mở app (gốc app dựng lại).
  final ValueNotifier<int> revision = ValueNotifier(0);

  OtaSettings get settings => _settings;
  bool get checking => _checking;
  OtaResult? get lastResult => _last;

  /// Lần mở app này đang dùng nội dung OTA.
  bool get appliedThisSession => _applied;

  /// Phiên bản gói OTA đã cài (null = nội dung trong gói app).
  String? get installedVersion =>
      (_installed['version'] as String?)?.isEmpty ?? true ? null : _installed['version'] as String;
  Map<String, String> get installedFiles =>
      Map<String, dynamic>.from(_installed['files'] as Map? ?? const {}).map((k, v) => MapEntry(k, '$v'));

  static Future<String?> _readBundled(String file) async {
    try {
      return await rootBundle.loadString('assets/content/$file', cache: false);
    } catch (_) {
      return null;
    }
  }

  OtaStorage get _store => _storage ??= kIsWeb ? PrefsOtaStorage(SharedPreferences.getInstance) : FileOtaStorage();

  Future<void> init({SharedPreferences? prefs}) async {
    if (_ready) return;
    _prefs = prefs ?? _prefs ?? await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_settingsKey);
    if (raw != null) {
      try {
        _settings = OtaSettings.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {}
    }
    try {
      final inst = await _store.read(_installedName);
      if (inst != null) _installed = Map<String, dynamic>.from(jsonDecode(inst) as Map);
    } catch (e) {
      debugPrint('Không đọc được nội dung OTA đã cài: $e');
      _installed = const {};
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> updateSettings({bool? enabled, String? url, bool? manualOnly}) async {
    await init();
    var u = url?.trim();
    if (u != null && u.isNotEmpty && !u.endsWith('/')) u = '$u/';
    _settings = _settings.copyWith(enabled: enabled, url: u, manualOnly: manualOnly);
    await _prefs?.setString(_settingsKey, jsonEncode(_settings.toJson()));
    notifyListeners();
  }

  /// Nội dung OTA đã cài cho [file] (null = dùng bản trong gói app). Dùng làm `Content.load(override: …)`.
  Future<String?> readOverride(String file) async {
    if (!contentFiles.contains(file) || !installedFiles.containsKey(file)) return null;
    try {
      return await _store.read(file);
    } catch (_) {
      return null;
    }
  }

  /// Gọi lúc mở app: có nội dung OTA đã cài thì nạp lại Content với bản OTA (áp dụng ở lần mở app sau khi tải).
  Future<bool> applyAtStartup() async {
    await init();
    if (installedFiles.isEmpty) return false;
    await Content.i.load(override: readOverride);
    _applied = true;
    revision.value++;
    notifyListeners();
    return true;
  }

  /// Gỡ mọi nội dung OTA (lần mở app sau dùng lại bản trong gói app).
  Future<void> uninstall() async {
    await init();
    for (final f in installedFiles.keys) {
      await _store.delete(f);
    }
    await _store.delete(_installedName);
    _installed = const {};
    notifyListeners();
  }

  /// Tự kiểm tra khi mở app: chỉ khi đã bật, không ở chế độ "Chỉ khi tôi bấm", có địa chỉ, chưa kiểm tra hôm nay.
  Future<OtaResult?> maybeAutoCheck() async {
    await init();
    final s = _settings;
    if (!s.enabled || s.manualOnly || s.url.isEmpty || s.lastCheck == ymd(_clock()) || _checking) return null;
    return check();
  }

  static String sha256Hex(String data) => sha256.convert(utf8.encode(data)).toString();

  /// Kiểm tra & tải bản mới. [manual] = người dùng bấm "Kiểm tra ngay" (chạy cả khi chọn "Chỉ khi tôi bấm").
  Future<OtaResult> check({bool manual = false}) async {
    await init();
    if (_checking) return const OtaResult(OtaStatus.failed, 'Đang kiểm tra, vui lòng chờ…');
    final s = _settings;
    if (!manual && (!s.enabled || s.manualOnly)) {
      return _done(const OtaResult(OtaStatus.disabled, 'Cập nhật nội dung đang tắt.'));
    }
    if (s.url.isEmpty) return _done(const OtaResult(OtaStatus.failed, 'Chưa có địa chỉ cập nhật nội dung.'));
    final base = Uri.tryParse(s.url);
    if (base == null || base.scheme != 'https' && !(kDebugMode && base.scheme == 'http')) {
      return _done(const OtaResult(OtaStatus.failed, 'Địa chỉ cập nhật phải bắt đầu bằng https://'));
    }
    _checking = true;
    notifyListeners();
    final client = _client();
    try {
      final OtaManifest manifest;
      try {
        manifest = OtaManifest.parse(await _get(client, base.resolve('manifest.json')));
      } on FormatException catch (e) {
        return _done(OtaResult(OtaStatus.rejected, e.message));
      }
      if (manifest.minApp.isNotEmpty && compareVersions(kAppVersion, manifest.minApp) < 0) {
        return _done(OtaResult(OtaStatus.rejected,
            'Gói nội dung này cần app phiên bản ${manifest.minApp} trở lên. Hãy cập nhật app trước.'));
      }
      final installed = installedFiles;
      final changed = <OtaFile>[];
      for (final f in manifest.files) {
        if (!contentFiles.contains(f.name)) continue; // bỏ qua file lạ (không bao giờ ghi ra ngoài danh sách)
        final current = installed[f.name] ?? await _bundledSha(f.name);
        if (current != f.sha256) changed.add(f);
      }
      if (changed.isEmpty) {
        return _done(OtaResult(OtaStatus.upToDate, 'Nội dung đã là bản mới nhất.', version: manifest.version),
            checked: true);
      }
      // Tải + kiểm tra hết rồi mới cài (một file sai → không cài gì).
      final ready = <String, String>{};
      for (final f in changed) {
        final bytes = await _getBytes(client, base.resolve(f.name));
        if (sha256.convert(bytes).toString() != f.sha256) {
          return _done(OtaResult(
              OtaStatus.rejected, 'Tệp ${f.name} tải về không khớp mã kiểm sha256 — đã từ chối gói cập nhật.'));
        }
        final String raw;
        try {
          raw = utf8.decode(bytes);
        } catch (_) {
          return _done(
              OtaResult(OtaStatus.rejected, 'Tệp ${f.name} không phải văn bản UTF-8 — đã từ chối gói cập nhật.'));
        }
        final old = installed.containsKey(f.name) ? await _store.read(f.name) : await _bundled(f.name);
        final err = validate(f.name, raw, old);
        if (err != null) return _done(OtaResult(OtaStatus.rejected, err));
        ready[f.name] = raw;
      }
      for (final e in ready.entries) {
        await _store.write(e.key, e.value);
      }
      final files = {...installed};
      for (final f in changed) {
        files[f.name] = f.sha256;
      }
      _installed = {'version': manifest.version, 'files': files, 'at': _clock().millisecondsSinceEpoch};
      await _store.write(_installedName, jsonEncode(_installed));
      return _done(
        OtaResult(
            OtaStatus.updated, 'Đã tải ${changed.length} tệp nội dung mới. Nội dung mới được dùng từ lần mở app sau.',
            updated: changed.map((f) => f.name).toList(), version: manifest.version),
        checked: true,
      );
    } on _HttpFailure catch (e) {
      return _done(OtaResult(OtaStatus.failed, e.message));
    } on TimeoutException {
      return _done(const OtaResult(OtaStatus.failed, 'Mạng chậm quá — thử lại sau nhé.'));
    } catch (e) {
      return _done(OtaResult(OtaStatus.failed, 'Không kiểm tra được bản cập nhật. Kiểm tra mạng rồi thử lại. ($e)'));
    } finally {
      client.close();
      _checking = false;
      notifyListeners();
    }
  }

  Future<OtaResult> _done(OtaResult r, {bool checked = false}) async {
    _last = r;
    if (checked) {
      _settings = _settings.copyWith(lastCheck: ymd(_clock()));
      await _prefs?.setString(_settingsKey, jsonEncode(_settings.toJson()));
    }
    notifyListeners();
    return r;
  }

  final Map<String, String?> _bundledShaCache = {};
  Future<String?> _bundledSha(String file) async {
    if (_bundledShaCache.containsKey(file)) return _bundledShaCache[file];
    final raw = await _bundled(file);
    return _bundledShaCache[file] = raw == null ? null : sha256Hex(raw);
  }

  Future<String> _get(http.Client c, Uri u) async => utf8.decode(await _getBytes(c, u));

  Future<List<int>> _getBytes(http.Client c, Uri u) async {
    final http.Response r;
    try {
      r = await c.get(u).timeout(timeout);
    } on TimeoutException {
      rethrow;
    } catch (_) {
      throw const _HttpFailure('Không kết nối được máy chủ nội dung. Kiểm tra mạng rồi thử lại.');
    }
    if (r.statusCode == 404) {
      throw _HttpFailure('Không tìm thấy ${u.pathSegments.isEmpty ? u : u.pathSegments.last} ở địa chỉ cập nhật.');
    }
    if (r.statusCode != 200) throw _HttpFailure('Máy chủ nội dung trả lỗi ${r.statusCode}.');
    return r.bodyBytes;
  }

  // ───────────── Kiểm tra nội dung (hàm thuần, dùng trong test) ─────────────

  /// Trả về lỗi tiếng Việt nếu [raw] không dùng được thay cho [old] (bản đang dùng), null nếu hợp lệ.
  static String? validate(String file, String raw, String? old) {
    final Map<String, dynamic> j;
    try {
      final d = jsonDecode(raw);
      if (d is! Map) return 'Tệp $file không đúng định dạng nội dung.';
      j = Map<String, dynamic>.from(d);
    } catch (_) {
      return 'Tệp $file không đọc được (JSON lỗi) — đã từ chối gói cập nhật.';
    }
    try {
      _parse(file, j);
    } catch (e) {
      return 'Tệp $file sai cấu trúc nội dung — đã từ chối gói cập nhật.';
    }
    if (old == null) return null;
    Map<String, dynamic> oldJ;
    try {
      oldJ = Map<String, dynamic>.from(jsonDecode(old) as Map);
    } catch (_) {
      return null; // bản cũ hỏng: không có gì để giữ
    }
    final missing = idsOf(file, oldJ).difference(idsOf(file, j));
    if (missing.isNotEmpty) {
      final sample = (missing.toList()..sort()).take(3).join(', ');
      return 'Gói cập nhật làm mất ${missing.length} mục cũ trong $file (vd. $sample) — đã từ chối để giữ nguyên '
          'tiến độ học của các con.';
    }
    return null;
  }

  static void _parse(String file, Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(String k) =>
        (j[k] as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    switch (file) {
      case 'lessons.json':
        final levels = list('levels');
        if (levels.isEmpty) throw const FormatException('rỗng');
        for (final l in levels) {
          Level.fromJson(l);
        }
      case 'prayers.json':
        final ps = list('prayers');
        if (ps.isEmpty) throw const FormatException('rỗng');
        ps.forEach(Prayer.fromJson);
        list('rosary').forEach(RosarySet.fromJson);
      case 'saints.json':
        list('saints').forEach(Saint.fromJson);
      case 'daily.json':
        DailyContent.fromJson(j);
      case 'seasons.json':
        SeasonsContent.fromJson(j);
      case 'explore.json':
        ExploreContent.fromJson(j);
      case 'family.json':
        FamilyContent.fromJson(j);
      case 'lesson_extras.json':
        if (j['lessons'] != null && j['lessons'] is! Map) throw const FormatException('lessons');
      case 'media.json':
        for (final e in list('items')) {
          if ('${e['bai'] ?? ''}'.isEmpty) throw const FormatException('bai');
        }
    }
  }

  /// Các id phải giữ nguyên giữa hai phiên bản: cấp/bài/hỏi–đáp (lessons), kinh (prayers), thánh (saints).
  static Set<String> idsOf(String file, Map<String, dynamic> j) {
    final out = <String>{};
    Iterable<Map> maps(Object? v) => (v is List ? v : const []).whereType<Map>();
    switch (file) {
      case 'lessons.json':
        for (final l in maps(j['levels'])) {
          out.add('level:${l['id']}');
          for (final les in maps(l['lessons'])) {
            out.add('${les['id']}');
            for (final q in maps(les['qa'])) {
              out.add('${q['id']}');
            }
          }
        }
      case 'prayers.json':
        for (final p in maps(j['prayers'])) {
          out.add('${p['id']}');
        }
      case 'saints.json':
        for (final s in maps(j['saints'])) {
          out.add('${s['id']}');
        }
    }
    return out;
  }
}

/// So sánh "2.0.0" với "2.1" (-1, 0, 1).
int compareVersions(String a, String b) {
  List<int> parts(String s) => s.split(RegExp(r'[.+-]')).map((e) => int.tryParse(e) ?? 0).toList();
  final x = parts(a), y = parts(b);
  for (var i = 0; i < 3; i++) {
    final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
    if (p != q) return p < q ? -1 : 1;
  }
  return 0;
}

class _HttpFailure implements Exception {
  final String message;
  const _HttpFailure(this.message);
}
