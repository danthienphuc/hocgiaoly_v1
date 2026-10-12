// Đầu-cuối module GLV với máy chủ MÔ PHỎNG (backend/apps_script/dev/server.mjs — đúng mã Apps Script).
// Không dùng binding của flutter_test (binding chặn HTTP). Tự bỏ qua nếu máy không có Node.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/teacher/stats.dart';
import 'package:hocgiaoly_v1/features/teacher/teacher_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

String? _findNode() {
  for (final c in [
    if (Platform.environment['HGL_NODE'] != null) Platform.environment['HGL_NODE']!,
    'node',
    if (Platform.environment['HOME'] != null) '${Platform.environment['HOME']}/.local/bin/node',
    '/usr/local/bin/node',
    '/usr/bin/node',
  ]) {
    try {
      final r = Process.runSync(c, ['--version']);
      if (r.exitCode == 0 && '${r.stdout}'.startsWith('v')) return c;
    } catch (_) {}
  }
  return null;
}

Future<(Process, String)> _start(String node, String state) async {
  final p = await Process.start(node, ['backend/apps_script/dev/server.mjs', '--port', '0', '--host', '127.0.0.1', '--state', state, '--fast', '--quiet']);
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
  return (p, await ready.future.timeout(const Duration(seconds: 20)));
}

String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

void main() {
  final node = _findNode();

  test('GLV: điểm danh đã lưu → đã gửi → đã vào sổ; ý nguyện lớp; giáo án + sinh hoạt chia sẻ chờ duyệt; thống kê', () async {
    HttpOverrides.global = null;
    final dir = Directory.systemTemp.createTempSync('hgl_glv_e2e_');
    final (server, rawUrl) = await _start(node!, '${dir.path}/state.json');
    try {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final sync = Sync.resetForTest();
      await sync.init(prefs: prefs);
      final url = Sync.normalizeServer(rawUrl);
      await sync.configure(url, await sync.ping(url));
      await sync.auth.login('GLV01', '246810');
      final store = TeacherStore.resetForTest();
      await sync.teacher.pull('TS2A');
      final today = _ymd(DateTime.now());
      expect(store.sessionState('TS2A', today, 'hoc').$1, SessionSync.none);

      final d0 = store.data('TS2A')!;
      final items = [for (final s in d0.activeStudents) AttItem(s.ma, s.ma == 'HS0002' ? 'V' : 'C')];
      final op = await sync.teacher.putAttendance('TS2A', today, 'hoc', items);
      store.noteSaved('TS2A', today, 'hoc', op.ts);
      expect(sync.writer.ops, hasLength(1));
      expect(store.sessionState('TS2A', today, 'hoc').$1, SessionSync.saved);

      final r = await sync.writer.flush();
      expect(r.error, isNull);
      expect(sync.writer.ops, isEmpty);
      expect(store.sessionState('TS2A', today, 'hoc').$1, SessionSync.sent);
      expect(store.data('TS2A')!.attendanceOf(today, 'hoc')['HS0002'], 'V', reason: 'vừa gửi xong vẫn thấy dữ liệu');

      await sync.teacher.pull('TS2A', fresh: true);
      expect(store.sessionState('TS2A', today, 'hoc').$1, SessionSync.recorded);
      final d1 = store.data('TS2A')!;
      expect(d1.attendanceOf(today, 'hoc')['HS0002'], 'V');
      expect(d1.attendanceOf(today, 'hoc'), hasLength(d0.activeStudents.length));
      expect(studentRates(d1).any((x) => x.student.ma == 'HS0002' && x.stats.absent >= 1), isTrue);

      // Ý nguyện lớp, giáo án + sinh hoạt chia sẻ (chờ admin duyệt).
      await sync.teacher.putIntention('TS2A', noiDung: 'Cầu cho các bạn thi tốt', ngay: today);
      await sync.teacher.putPlan({
        'id': 'gae2e0001',
        'levelId': 'cap2',
        'bai': 'cap2_b06',
        'tieuDe': 'Giáo án e2e',
        'buoc': [
          {'ten': 'Lắng nghe Lời Chúa', 'noiDung': 'Mt 17,22'},
        ],
        'chiaSe': true,
      });
      await sync.teacher.putActivity({'id': 'she2e0001', 'loai': 'tro_choi', 'ten': 'Trò chơi e2e', 'luaTuoi': '9-11', 'chuDe': 'Ôn bài', 'moTa': 'x'});
      final r2 = await sync.writer.flush();
      expect(r2.error, isNull);
      expect(r2.sent, 3);
      final lib = await sync.teacher.shared(force: true);
      final plan = lib.giaoAn.firstWhere((p) => p.id == 'gae2e0001');
      expect(plan.cuaToi, isTrue);
      expect(plan.duyet, isFalse, reason: 'GLV chia sẻ → chờ admin duyệt');
      final act = lib.sinhHoat.firstWhere((a) => a.id == 'she2e0001');
      expect(act.cuaToi, isTrue);
      expect(act.duyet, isFalse);
      await sync.teacher.pull('TS2A', fresh: true);
      expect(store.data('TS2A')!.yNguyen.any((y) => y.noiDung == 'Cầu cho các bạn thi tốt'), isTrue);
    } finally {
      server.kill(ProcessSignal.sigterm);
      await server.exitCode.timeout(const Duration(seconds: 10), onTimeout: () {
        server.kill(ProcessSignal.sigkill);
        return -1;
      });
      dir.deleteSync(recursive: true);
    }
  }, skip: node == null ? 'Không có Node — bỏ qua e2e' : false, timeout: const Timeout(Duration(minutes: 2)));
}
