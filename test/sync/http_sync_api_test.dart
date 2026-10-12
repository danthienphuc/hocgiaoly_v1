import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/http_sync_api.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/scripted_sync_api.dart';
import '../support/sync_env.dart';

http.Response json(Object o, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(o)), status, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  test('GET: thêm a + tham số, giữ nguyên tham số sẵn có, đọc UTF-8 có dấu', () async {
    late Uri seen;
    final api = HttpSyncApi('$testServer?x=1', client: MockClient((r) async {
      seen = r.url;
      return json({'ok': true, 'd': {'ten_xu': 'Giáo xứ Đức Mẹ'}, 'sv': 7});
    }));
    final r = await api.get('snap', query: {'c': 'TS2A-K7M2QX', 'v': 'abc'});
    expect(seen.queryParameters, {'x': '1', 'a': 'snap', 'c': 'TS2A-K7M2QX', 'v': 'abc'});
    expect(r.map['ten_xu'], 'Giáo xứ Đức Mẹ');
    expect(r.sv, 7);
  });

  test('POST: text/plain, body {api, app, a, t, p}; 302 → tự GET theo Location (như Android)', () async {
    final log = <http.Request>[];
    final api = HttpSyncApi(testServer, client: gasLikeClient((a, body) {
      expect(a, 'auth.login');
      expect(body['api'], 1);
      expect(body['app'], kAppVersion);
      expect(body['t'], 'tok');
      expect(body['p'], {'ma': 'GLV01', 'pin': '246810'});
      return {'ok': true, 'd': {'token': 'x'}, 'nt': 'moi'};
    }, log: log));
    final r = await api.post('auth.login', p: {'ma': 'GLV01', 'pin': '246810'}, token: 'tok');
    expect(r.map['token'], 'x');
    expect(r.newToken, 'moi');
    expect(log.map((e) => e.method), ['POST', 'GET']);
    expect(log.first.headers['content-type'], startsWith('text/plain'));
    expect(log.last.url.host, 'script.googleusercontent.com');
  });

  test('303 → GET; 307 → gửi lại POST; Location tương đối', () async {
    final seen = <String>[];
    final api = HttpSyncApi(testServer, client: MockClient((r) async {
      seen.add('${r.method} ${r.url.path}');
      if (r.url.path.endsWith('/exec')) return http.Response('', 307, headers: {'location': '/macros/s/khac/exec2'});
      if (r.url.path.endsWith('/exec2')) return http.Response('', 303, headers: {'location': 'https://script.googleusercontent.com/echo'});
      return json({'ok': true, 'd': {}});
    }));
    await api.post('ping');
    expect(seen, ['POST /macros/s/TEST_DEPLOYMENT_ID_0123456789/exec', 'POST /macros/s/khac/exec2', 'GET /echo']);
  });

  test('{"ok":true,"nm":true} → notModified', () async {
    final api = HttpSyncApi(testServer, client: MockClient((_) async => json({'ok': true, 'nm': true})));
    expect((await api.get('pub', query: {'v': 'x'})).notModified, isTrue);
  });

  test('lỗi nằm trong body → SyncError đúng mã + retry', () async {
    final api = HttpSyncApi(testServer, client: gasLikeClient((a, b) => {
          'ok': false,
          'err': {'code': 'LOCK_TIMEOUT', 'msg': 'Máy chủ đang bận', 'retry': 5}
        }));
    await expectLater(
        api.post('batch'),
        throwsA(isA<SyncError>()
            .having((e) => e.code, 'code', 'LOCK_TIMEOUT')
            .having((e) => e.retryAfter, 'retry', 5)
            .having((e) => e.retryable, 'retryable', isTrue)));
  });

  test('quá 25 giây → NETWORK', () async {
    final api = HttpSyncApi(testServer, timeout: const Duration(milliseconds: 50), client: MockClient((_) => Completer<http.Response>().future));
    await expectLater(api.get('ping'), throwsA(isA<SyncError>().having((e) => e.code, 'code', 'NETWORK')));
  });

  test('mất kết nối (ClientException) → NETWORK', () async {
    final api = HttpSyncApi(testServer, client: MockClient((_) async => throw http.ClientException('Failed host lookup')));
    await expectLater(api.post('batch'), throwsA(isA<SyncError>().having((e) => e.isNetwork, 'network', isTrue)));
  });

  test('trang HTML (sai URL / chưa mở quyền) → SERVER với hướng dẫn tiếng Việt', () async {
    final api = HttpSyncApi(testServer, client: MockClient((_) async => http.Response.bytes(utf8.encode('<html>Đăng nhập Google</html>'), 200, headers: {'content-type': 'text/html; charset=utf-8'})));
    await expectLater(api.get('ping'), throwsA(isA<SyncError>().having((e) => e.message, 'msg', contains('/exec'))));
  });

  test('mã HTTP: 404, 403, 429, 500', () async {
    Future<String> codeFor(int s) async {
      try {
        await HttpSyncApi(testServer, client: MockClient((_) async => http.Response('x', s))).get('ping');
        return 'ok';
      } on SyncError catch (e) {
        return e.code;
      }
    }

    expect(await codeFor(404), 'NOT_FOUND');
    expect(await codeFor(403), 'FORBIDDEN');
    expect(await codeFor(429), 'RATE_LIMITED');
    expect(await codeFor(500), 'SERVER');
  });
}
