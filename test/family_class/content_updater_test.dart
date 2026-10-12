import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/content.dart';
import 'package:hocgiaoly_v1/core/ota/content_updater.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const base = 'https://cdn.jsdelivr.net/gh/giaoxu/noidung@v2/ota/';

String sha(String s) => sha256.convert(utf8.encode(s)).toString();

Map<String, dynamic> lessons({bool dropQa = false, String extraTitle = ''}) => {
      'levels': [
        {
          'id': 'cap2',
          'title': 'Cấp II',
          'short': 'Cấp II',
          'ageGroup': 'chungNhan',
          'lessons': [
            {
              'id': 'cap2_b01',
              'num': 1,
              'title': 'Thiên Chúa$extraTitle',
              'qa': [
                {'id': 'cap2_b01_q1', 'q': 'Thiên Chúa là ai?', 'a': 'Là Đấng tạo dựng trời đất.'},
                if (!dropQa) {'id': 'cap2_b01_q2', 'q': 'Có mấy Thiên Chúa?', 'a': 'Chỉ có một Thiên Chúa.'},
              ],
            },
          ],
        },
      ],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, String> server;
  late List<String> fetched;
  late MemoryOtaStorage storage;
  late Map<String, String> bundled;

  ContentUpdater make() => ContentUpdater(
        client: () => MockClient((req) async {
          final name = req.url.pathSegments.last;
          fetched.add(name);
          final body = server[name];
          return body == null ? http.Response('Not found', 404) : http.Response.bytes(utf8.encode(body), 200);
        }),
        storage: storage,
        bundled: (f) async => bundled[f],
        clock: () => DateTime(2026, 10, 13, 9),
      );

  void publish(Map<String, String> files, {String version = '2026.10.13', String minApp = '2.0.0'}) {
    server = {
      ...files,
      'manifest.json': jsonEncode({
        'format': 1,
        'version': version,
        'minApp': minApp,
        'files': [
          for (final e in files.entries) {'name': e.key, 'sha256': sha(e.value), 'bytes': utf8.encode(e.value).length},
        ],
      }),
    };
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fetched = [];
    storage = MemoryOtaStorage();
    bundled = {
      'lessons.json': jsonEncode(lessons()),
      'prayers.json': jsonEncode({
        'prayers': [
          {'id': 'kinh_lay_cha', 'title': 'Kinh Lạy Cha', 'text': 'Lạy Cha…'},
        ],
      }),
    };
  });

  test('chỉ tải file đổi (so sha256), cài vào bộ nhớ riêng, dùng từ lần mở app sau', () async {
    final u = make();
    await u.init(prefs: await SharedPreferences.getInstance());
    await u.updateSettings(enabled: true, url: base.substring(0, base.length - 1));
    expect(u.settings.url, base, reason: 'tự thêm "/"');

    final newLessons = jsonEncode(lessons(extraTitle: ' (sửa chính tả)'));
    publish({'lessons.json': newLessons, 'prayers.json': bundled['prayers.json']!});
    final r = await u.check(manual: true);
    expect(r.status, OtaStatus.updated, reason: r.message);
    expect(r.updated, ['lessons.json']);
    expect(fetched, ['manifest.json', 'lessons.json'], reason: 'prayers.json giống bản trong app → không tải');
    expect(await u.readOverride('lessons.json'), newLessons);
    expect(await u.readOverride('prayers.json'), isNull);
    expect(u.installedVersion, '2026.10.13');

    // Lần sau: không có gì mới.
    fetched.clear();
    final r2 = await u.check(manual: true);
    expect(r2.status, OtaStatus.upToDate);
    expect(fetched, ['manifest.json']);
  });

  test('TỪ CHỐI gói làm mất id bài / hỏi–đáp cũ (không cài gì)', () async {
    final u = make();
    await u.init(prefs: await SharedPreferences.getInstance());
    await u.updateSettings(enabled: true, url: base);
    publish({
      'prayers.json': jsonEncode({
        'prayers': [
          {'id': 'kinh_lay_cha', 'title': 'Kinh Lạy Cha', 'text': 'Lạy Cha chúng con…'},
          {'id': 'kinh_kinh_mung', 'title': 'Kinh Kính Mừng', 'text': 'Kính mừng Maria…'},
        ],
      }),
      'lessons.json': jsonEncode(lessons(dropQa: true)),
    });
    final r = await u.check(manual: true);
    expect(r.status, OtaStatus.rejected);
    expect(r.message, contains('cap2_b01_q2'));
    expect(storage.files, isEmpty, reason: 'một file sai → không cài file nào');
    expect(u.installedVersion, isNull);
  });

  test('từ chối: sai sha256, JSON hỏng, cần app mới hơn; file lạ trong manifest bị bỏ qua', () async {
    final u = make();
    await u.init(prefs: await SharedPreferences.getInstance());
    await u.updateSettings(enabled: true, url: base);

    publish({'lessons.json': jsonEncode(lessons(extraTitle: '!'))});
    server['lessons.json'] = '${server['lessons.json']} ';
    expect((await u.check(manual: true)).message, contains('sha256'));

    publish({'lessons.json': '{"levels": [ hỏng'});
    expect((await u.check(manual: true)).status, OtaStatus.rejected);

    publish({'lessons.json': jsonEncode(lessons(extraTitle: '!'))}, minApp: '9.0.0');
    expect((await u.check(manual: true)).message, contains('9.0.0'));

    publish({'../../evil.json': '{}', 'lessons.json': bundled['lessons.json']!});
    final r = await u.check(manual: true);
    expect(r.status, OtaStatus.upToDate);
    expect(fetched, isNot(contains('evil.json')));
    expect(storage.files, isEmpty);
  });

  test('tự kiểm tra: chỉ khi bật, không "Chỉ khi tôi bấm", tối đa 1 lần/ngày; chưa có địa chỉ thì báo', () async {
    final u = make();
    await u.init(prefs: await SharedPreferences.getInstance());
    expect(await u.maybeAutoCheck(), isNull, reason: 'mặc định tắt');
    expect((await u.check(manual: true)).message, contains('Chưa có địa chỉ'));

    await u.updateSettings(enabled: true, url: base, manualOnly: true);
    publish({'lessons.json': bundled['lessons.json']!});
    expect(await u.maybeAutoCheck(), isNull, reason: 'chỉ khi tôi bấm');
    expect(fetched, isEmpty);

    await u.updateSettings(manualOnly: false);
    expect((await u.maybeAutoCheck())!.status, OtaStatus.upToDate);
    expect(await u.maybeAutoCheck(), isNull, reason: 'đã kiểm tra hôm nay');
    expect(fetched, ['manifest.json']);
  });

  test('áp dụng lúc mở app qua Content.load(override:); bản OTA hỏng → quay về bản trong app; gỡ được', () async {
    await Content.i.load();
    final real = Content.i.lesson('cap2_b06')!.title;
    final u = make();
    await u.init(prefs: await SharedPreferences.getInstance());
    expect(await u.applyAtStartup(), isFalse, reason: 'chưa cài gì');

    // Cài tay một bản prayers.json đã "kiểm tra" và một lessons.json hỏng.
    await storage.write(
        'prayers.json',
        jsonEncode({
          'prayers': [
            {'id': 'kinh_lay_cha', 'title': 'Kinh Lạy Cha (OTA)', 'text': 'Lạy Cha…'},
          ],
        }));
    await storage.write('lessons.json', '{hỏng');
    await storage.write(
        'installed.json',
        jsonEncode({
          'version': 'x',
          'files': {'prayers.json': 'a', 'lessons.json': 'b'}
        }));
    final u2 = make();
    await u2.init(prefs: await SharedPreferences.getInstance());
    expect(await u2.applyAtStartup(), isTrue);
    expect(Content.i.prayer('kinh_lay_cha')!.title, 'Kinh Lạy Cha (OTA)');
    expect(Content.i.lesson('cap2_b06')!.title, real, reason: 'lessons.json OTA hỏng → bản trong app');

    await u2.uninstall();
    expect(storage.files, isEmpty);
    await Content.i.load(override: (_) async => null);
    expect(Content.i.prayer('kinh_lay_cha')!.title, isNot(contains('OTA')));
  });

  test('validate / idsOf (hàm thuần)', () {
    final old = jsonEncode(lessons());
    expect(ContentUpdater.validate('lessons.json', jsonEncode(lessons(extraTitle: ' mới')), old), isNull);
    expect(ContentUpdater.validate('lessons.json', jsonEncode(lessons(dropQa: true)), old), contains('mất 1 mục'));
    expect(ContentUpdater.validate('lessons.json', '[]', old), isNotNull);
    expect(
        ContentUpdater.validate(
            'saints.json',
            jsonEncode({'saints': []}),
            jsonEncode({
              'saints': [
                {'id': 's1', 'name': 'A', 'feast': '01-01'}
              ]
            })),
        contains('s1'));
    expect(ContentUpdater.validate('media.json', jsonEncode({'items': []}), null), isNull);
    expect(compareVersions('2.0.0', '2.1'), -1);
    expect(compareVersions('2.10.0', '2.9.9'), 1);
  });
}
