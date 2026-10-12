import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_contract.dart';
import 'sync.dart' show SyncApi;

/// Gọi Web App Apps Script qua HTTPS.
///
/// - POST gửi `Content-Type: text/plain` (yêu cầu "đơn giản" → không vướng CORS trên web), token nằm trong body.
/// - Apps Script trả 302 sang script.googleusercontent.com; `dart:io` không tự theo redirect với POST nên tự GET
///   theo `Location` (web thì trình duyệt tự theo).
/// - Quá [timeout] hoặc lỗi kết nối → `SyncError(NETWORK)`. Lỗi nghiệp vụ nằm trong body (`ok:false`).
class HttpSyncApi implements SyncApi {
  @override
  final String server;
  final http.Client _client;
  final Duration timeout;
  final String appVersion;

  HttpSyncApi(this.server, {http.Client? client, this.timeout = kHttpTimeout, this.appVersion = kAppVersion})
      : _client = client ?? http.Client();

  static const _maxRedirects = 5;

  @override
  Future<ApiResponse> get(String action, {Map<String, String> query = const {}}) async {
    final base = Uri.parse(server);
    final uri = base.replace(queryParameters: {...base.queryParameters, 'a': action, ...query});
    final res = await _follow(await _send(() => _client.get(uri)), null);
    return _parse(res);
  }

  @override
  Future<ApiResponse> post(String action, {Map<String, dynamic> p = const {}, String? token}) async {
    final body = jsonEncode({'api': kApiVersion, 'app': appVersion, 'a': action, if (token != null) 't': token, 'p': p});
    final res = await _send(() => _client.post(Uri.parse(server), headers: _headers, body: body));
    return _parse(await _follow(res, body));
  }

  static const _headers = {'Content-Type': 'text/plain;charset=utf-8'};

  Future<http.Response> _send(Future<http.Response> Function() run) async {
    try {
      return await run().timeout(timeout);
    } on TimeoutException {
      throw SyncError.network('Máy chủ giáo xứ không phản hồi (quá ${timeout.inSeconds} giây). App sẽ tự gửi lại.');
    } on SyncError {
      rethrow;
    } catch (_) {
      // ClientException / SocketException / HandshakeException… (không import dart:io để chạy được trên web).
      throw SyncError.network();
    }
  }

  /// Theo redirect thủ công: 301/302/303 → GET Location; 307/308 → gửi lại POST.
  Future<http.Response> _follow(http.Response res, String? postBody) async {
    var r = res;
    var hops = 0;
    while (_isRedirect(r.statusCode) && hops < _maxRedirects) {
      final loc = r.headers['location'];
      if (loc == null || loc.isEmpty) break;
      final target = (r.request?.url ?? Uri.parse(server)).resolve(loc);
      hops++;
      if ((r.statusCode == 307 || r.statusCode == 308) && postBody != null) {
        r = await _send(() => _client.post(target, headers: _headers, body: postBody));
      } else {
        r = await _send(() => _client.get(target));
      }
    }
    return r;
  }

  static bool _isRedirect(int s) => s == 301 || s == 302 || s == 303 || s == 307 || s == 308;

  ApiResponse _parse(http.Response res) {
    final s = res.statusCode;
    if (s == 404) throw const SyncError(ErrCode.notFound, 'Không tìm thấy Web App — kiểm tra lại URL (phải kết thúc bằng /exec).');
    if (s == 401 || s == 403) {
      throw const SyncError(ErrCode.forbidden, 'Web App chưa mở quyền truy cập "Bất kỳ ai" (Anyone). Nhờ admin triển khai lại.');
    }
    if (s == 429) throw const SyncError(ErrCode.rateLimited, 'Máy chủ Google đang giới hạn lượt gọi, sẽ thử lại sau.', retryAfter: 60);
    if (s >= 500) throw SyncError(ErrCode.server, 'Máy chủ Google tạm lỗi ($s), sẽ thử lại sau.', retryAfter: 30);
    if (s != 200) throw SyncError(ErrCode.server, 'Máy chủ trả mã lạ ($s).', retryAfter: 30);
    Object? json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes, allowMalformed: true));
    } catch (_) {
      json = null;
    }
    if (json is! Map) {
      throw const SyncError(ErrCode.server,
          'Máy chủ trả dữ liệu không đúng định dạng. Kiểm tra URL Web App (kết thúc bằng /exec) và quyền "Bất kỳ ai".',
          retryAfter: 60);
    }
    final j = Map<String, dynamic>.from(json);
    if (j['ok'] == true) return ApiResponse.fromJson(j);
    throw SyncError.fromJson(j['err'] is Map ? Map<String, dynamic>.from(j['err'] as Map) : null);
  }
}
