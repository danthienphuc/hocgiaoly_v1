import 'dart:async';
import 'dart:convert';

import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Một lượt gọi đã ghi lại.
class ScriptedCall {
  final String method;
  final String action;
  final Map<String, dynamic> p;
  final Map<String, String> query;
  final String? token;
  const ScriptedCall(this.method, this.action, {this.p = const {}, this.query = const {}, this.token});
  @override
  String toString() => '$method $action ${method == 'GET' ? query : p}';
}

/// Bộ xử lý: trả Map (trường `d`), [ApiResponse] (đầy đủ, vd. nm / nt), hoặc ném [SyncError].
typedef ScriptedHandler = FutureOr<Object?> Function(ScriptedCall call);

/// SyncApi giả theo bảng action → xử lý. Dùng cho test của module GLV / admin / gia đình:
///
/// ```dart
/// final api = ScriptedSyncApi({
///   'ping': (_) => {'ten_xu': 'Giáo xứ A', 'nam_hoc': '2026-2027', 'schema': 1, 'app_toi_thieu': '2.0.0'},
///   'auth.login': (c) => ScriptedSyncApi.loginOk(ma: 'GLV01', lop: ['TS2A']),
///   'batch': ScriptedSyncApi.batchAllOk,
/// });
/// Sync.i.apiFactory = (_) => api;
/// ```
class ScriptedSyncApi implements SyncApi {
  ScriptedSyncApi([Map<String, ScriptedHandler>? handlers, this.server = 'https://script.google.com/macros/s/TEST_DEPLOYMENT_ID_0123456789/exec'])
      : handlers = {...?handlers};

  @override
  final String server;
  final Map<String, ScriptedHandler> handlers;
  final List<ScriptedCall> calls = [];

  /// true → mọi lượt gọi ném NETWORK (mô phỏng mất mạng).
  bool offline = false;

  /// Độ trễ giả cho mỗi lượt gọi.
  Duration delay = Duration.zero;

  List<ScriptedCall> callsOf(String action) => calls.where((c) => c.action == action).toList();

  Future<ApiResponse> _run(ScriptedCall c) async {
    calls.add(c);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (offline) throw SyncError.network();
    final h = handlers[c.action];
    if (h == null) throw SyncError(ErrCode.badRequest, 'Thao tác không hỗ trợ: ${c.action}');
    final out = await h(c);
    if (out is ApiResponse) return out;
    return ApiResponse(data: out ?? <String, dynamic>{}, sv: calls.length);
  }

  @override
  Future<ApiResponse> get(String action, {Map<String, String> query = const {}}) =>
      _run(ScriptedCall('GET', action, query: query));

  @override
  Future<ApiResponse> post(String action, {Map<String, dynamic> p = const {}, String? token}) =>
      _run(ScriptedCall('POST', action, p: jsonDecode(jsonEncode(p)) as Map<String, dynamic>, token: token));

  // ───────────── Mẫu phản hồi hay dùng ─────────────

  static Map<String, dynamic> pingOk({String tenXu = 'Giáo xứ Thử', String namHoc = '2026-2027'}) =>
      {'ten_xu': tenXu, 'nam_hoc': namHoc, 'schema': 1, 'api': 1, 'app_toi_thieu': '2.0.0'};

  static Map<String, dynamic> loginOk({String ma = 'GLV01', String ten = 'Maria Ngọc', String vaiTro = 'glv', List<String> lop = const ['TS2A'], String token = 'tok-1'}) => {
        'token': token,
        'exp': DateTime.now().add(const Duration(days: 60)).millisecondsSinceEpoch,
        'me': {'ma': ma, 'ten': ten, 'vaiTro': vaiTro, 'lop': lop},
        'tenXu': 'Giáo xứ Thử',
        'namHoc': '2026-2027',
      };

  /// `batch`: mọi op đều ok.
  static Object? batchAllOk(ScriptedCall c) {
    var seq = 100;
    final ops = (c.p['ops'] as List).cast<Map>();
    return {
      'results': [for (final o in ops) {'cid': o['cid'], 'ok': true, 'seq': ++seq}],
    };
  }
}

/// http.Client giả mô phỏng Apps Script: GET trả JSON; POST trả 302 sang `/echo?k=…` (Android phải tự GET theo).
/// [respond] nhận (action, body hoặc query) và trả object JSON phản hồi đầy đủ ({"ok":…}).
MockClient gasLikeClient(Map<String, dynamic> Function(String action, Map<String, dynamic> input) respond, {List<http.Request>? log}) {
  final echoes = <String, String>{};
  var n = 0;
  return MockClient((req) async {
    log?.add(req);
    if (req.method == 'GET' && req.url.path.endsWith('/echo')) {
      final body = echoes.remove(req.url.queryParameters['k']);
      if (body == null) return http.Response('Not found', 404);
      return http.Response.bytes(utf8.encode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    }
    if (req.method == 'GET') {
      final q = Map<String, dynamic>.from(req.url.queryParameters);
      return http.Response.bytes(utf8.encode(jsonEncode(respond('${q['a']}', q))), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    }
    final body = jsonDecode(req.body) as Map<String, dynamic>;
    final k = 'k${++n}';
    echoes[k] = jsonEncode(respond('${body['a']}', body));
    return http.Response('<HTML>Moved Temporarily</HTML>', 302,
        headers: {'location': 'https://script.googleusercontent.com/macros/echo?k=$k', 'content-type': 'text/html'});
  });
}
