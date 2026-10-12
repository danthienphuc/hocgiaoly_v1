// Kiểm thử đầu-cuối với máy chủ MÔ PHỎNG chạy đúng mã Apps Script (backend/apps_script/dev/server.mjs).
// Không dùng binding của flutter_test (binding chặn HTTP) → HttpOverrides.global = null, chỉ dùng test().
// Tự bỏ qua nếu máy không có Node.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/age_group.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

String? _findNode() {
  final candidates = <String>[
    if (Platform.environment['HGL_NODE'] != null) Platform.environment['HGL_NODE']!,
    'node',
    if (Platform.environment['HOME'] != null) '${Platform.environment['HOME']}/.local/bin/node',
    '/usr/local/bin/node',
    '/usr/bin/node',
  ];
  for (final c in candidates) {
    try {
      final r = Process.runSync(c, ['--version']);
      if (r.exitCode == 0 && '${r.stdout}'.startsWith('v')) return c;
    } catch (_) {}
  }
  return null;
}

class DevServer {
  final Process process;
  final String url;
  final int port;
  DevServer(this.process, this.url, this.port);

  static Future<DevServer> start(String node, String state, {int port = 0}) async {
    final p = await Process.start(node, [
      'backend/apps_script/dev/server.mjs',
      '--port',
      '$port',
      '--host',
      '127.0.0.1',
      '--state',
      state,
      '--fast',
      '--quiet',
    ]);
    final ready = Completer<String>();
    final out = StringBuffer();
    p.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      out.writeln(line);
      final m = RegExp(r'HGL_DEV_LISTENING (\S+)').firstMatch(line);
      if (m != null && !ready.isCompleted) ready.complete(m[1]);
    });
    p.stderr.transform(utf8.decoder).listen(out.write);
    unawaited(p.exitCode.then((c) {
      if (!ready.isCompleted) ready.completeError(StateError('Máy chủ mô phỏng thoát ($c): $out'));
    }));
    final url = await ready.future.timeout(const Duration(seconds: 20));
    return DevServer(p, url, Uri.parse(url).port);
  }

  Future<void> stop() async {
    process.kill(ProcessSignal.sigterm);
    await process.exitCode.timeout(const Duration(seconds: 10), onTimeout: () {
      process.kill(ProcessSignal.sigkill);
      return -1;
    });
  }
}

String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

void main() {
  final node = _findNode();

  test('GLV đăng nhập → điểm danh khi máy chủ tắt → bật lại tự gửi → phụ huynh liên kết mở đúng dữ liệu của con → ghi lớp khác bị FORBIDDEN',
      () async {
    HttpOverrides.global = null;
    final dir = Directory.systemTemp.createTempSync('hgl_e2e_');
    final state = '${dir.path}/state.json';
    var server = await DevServer.start(node!, state);
    try {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      AppState.i.resetForTest();
      await AppState.i.load(prefs: prefs);
      final sync = Sync.resetForTest();
      await sync.init(prefs: prefs);

      // 1) Máy GLV kết nối máy chủ giáo xứ và đăng nhập.
      final url = Sync.normalizeServer(server.url);
      final info = await sync.ping(url);
      expect(info.tenXu, 'Giáo xứ Thánh Giuse (mẫu)');
      await sync.configure(url, info);
      await expectLater(sync.auth.login('GLV01', '000000'), throwsA(isA<SyncError>().having((e) => e.code, 'code', 'AUTH_REQUIRED')));
      final me = await sync.auth.login('GLV01', '246810');
      expect(me.lop, ['TS2A']);
      final cls = await sync.teacher.pull('TS2A');
      expect(cls.activeStudents, hasLength(9));
      expect(cls.hs.any((h) => h.ma == 'HS0001'), isTrue);

      // 2) Máy chủ tắt → điểm danh vẫn lưu trên máy, hiện ngay (lớp phủ), trạng thái ngoại tuyến.
      await server.stop();
      final today = _ymd(DateTime.now());
      await sync.teacher.putAttendance('TS2A', today, 'hoc', [const AttItem('HS0001', 'V'), const AttItem('HS0002', 'C', cach: 'qr')]);
      final r1 = await sync.writer.flush();
      expect(r1.error?.code, 'NETWORK');
      expect(sync.writer.pendingCount, 1);
      expect(sync.status.state, SyncState.offline);
      expect(sync.teacher.classData('TS2A')!.attendanceOf(today, 'hoc')['HS0001'], 'V');

      // 3) Bật lại máy chủ (cùng cổng, cùng dữ liệu) → mở lại app → hàng đợi tự gửi.
      server = await DevServer.start(node, state, port: server.port);
      await sync.onResume();
      expect(sync.writer.ops, isEmpty);
      expect(sync.status.state, SyncState.synced);

      // 4) Dựng snapshot ngay (thay cho trigger 15 phút).
      final build = jsonDecode((await http.get(Uri.parse('${server.url}/?a=dev.build'))).body) as Map;
      expect(build['ok'], isTrue);

      // 5) GLV in phiếu liên kết (mã cá nhân chỉ trong bộ nhớ) → phụ huynh quét phiếu.
      final slips = await sync.teacher.linkSlips('TS2A');
      final an = slips.slips.firstWhere((s) => s.maHs == 'HS0001');
      final qr = slips.payloadFor(an, url);
      for (final k in prefs.getKeys()) {
        expect('${prefs.get(k)}', isNot(contains(an.maCaNhan)), reason: 'không lưu mã cá nhân trên máy GLV ($k)');
      }
      final child = AppState.i.addProfile(name: 'An', group: AgeGroup.chungNhan, saintName: 'Maria');
      final view = await sync.links.link(child, LinkPayload.parse(qr)!);
      expect(view.record, isNotNull);
      expect(view.record!.name, 'Maria Nguyễn Thị An');
      expect(view.snap.buoi.last, today);
      expect(view.record!.a.substring(view.record!.a.length - 1), 'V', reason: 'thấy buổi vắng vừa được gửi từ hàng đợi');
      expect(view.pub?.tenXu, 'Giáo xứ Thánh Giuse (mẫu)');
      // Snapshot lớp không chứa tên em ở dạng đọc được.
      final rawSnap = (await http.get(Uri.parse('${server.url}/?a=snap&c=${slips.code}'))).body;
      expect(rawSnap, isNot(contains('Nguyễn Thị An')));
      // Mã của em khác không mở được dữ liệu của An.
      final other = slips.slips.firstWhere((s) => s.maHs == 'HS0002');
      expect(Seal.open(other.maCaNhan, 'TS2A', view.snap.hs[Seal.id16(an.maCaNhan, 'TS2A')]!), isNull);

      // 6) GLV cố ghi lớp không phụ trách → máy chủ trả FORBIDDEN (kể cả khi vượt kiểm tra phía app).
      await sync.writer.enqueue(Act.attPut, {
        'lop': 'TS2B',
        'ngay': today,
        'buoi': 'hoc',
        'items': [
          {'hs': 'HS0011', 'tt': 'C'}
        ]
      });
      await sync.writer.flush();
      expect(sync.writer.ops.single.failed, isTrue);
      expect(sync.writer.ops.single.error!.code, 'FORBIDDEN');
      expect(sync.status.state, SyncState.error);
      await expectLater(sync.api.post(Act.teacherPull, p: {'lop': 'TS2B'}, token: sync.auth.token),
          throwsA(isA<SyncError>().having((e) => e.code, 'code', 'FORBIDDEN')));
    } finally {
      await server.stop();
      dir.deleteSync(recursive: true);
    }
  }, skip: node == null ? 'Không tìm thấy Node.js — bỏ qua e2e với máy chủ mô phỏng.' : false, timeout: const Timeout(Duration(minutes: 2)));
}
