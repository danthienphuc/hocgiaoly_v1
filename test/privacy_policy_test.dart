import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/features/parent/about.dart';
import 'package:hocgiaoly_v1/features/parent/privacy_policy.dart';

import 'helpers.dart';

/// Bundle đọc sẵn file JSON (không IO thật trong thời gian giả lập của testWidgets).
class _JsonBundle extends CachingAssetBundle {
  _JsonBundle(this.raw);
  final String raw;
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(Uint8List.fromList(utf8.encode(raw)));
}

String _unescape(String s) => s
    .replaceAll('&quot;', '"')
    .replaceAll('&#x27;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');

void main() {
  final raw = File(PrivacyPolicy.asset).readAsStringSync();
  final policy = PrivacyPolicy.fromJson(jsonDecode(raw) as Map<String, dynamic>);

  test('nội dung: mục có id riêng, có mục xoá dữ liệu (dán vào Play Console) và bản tóm tắt tiếng Anh', () {
    final ids = policy.sections.map((s) => s.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, containsAll(['tom-tat', 'giao-xu', 'xoa-du-lieu', 'tre-em', 'lien-he', 'english']));
    for (final s in policy.sections) {
      for (final b in s.blocks) {
        expect(policy.fill(b), isNot(contains('{')), reason: 'còn chỗ trống chưa thay trong mục ${s.id}');
      }
    }
    expect(policy.updatedDmy, matches(RegExp(r'^\d{2}/\d{2}/\d{4}$')));
  });

  test('web/privacy.html khớp JSON — chạy tool/make_privacy_html.py sau khi sửa', () {
    final page = _unescape(File('web/privacy.html').readAsStringSync());
    expect(page, contains('<title>${policy.title} — ${policy.app}</title>'));
    expect(page, contains('id="xoa-du-lieu"'));
    for (final s in policy.sections) {
      expect(page, contains(s.heading));
      for (final b in s.blocks) {
        final text = policy.fill(b);
        expect(page, contains(text.startsWith('• ') ? text.substring(2) : text), reason: 'mục ${s.id}');
      }
    }
  });

  setUpAll(() async => setUpApp());

  for (final (label, size) in [('điện thoại', phoneSize), ('điện thoại nhỏ', smallPhoneSize)]) {
    testWidgets('màn chính sách trong app ($label): đủ mục, không tràn', (tester) async {
      await pumpPhone(tester, PrivacyPolicyScreen(bundle: _JsonBundle(raw)), size: size);
      await tester.pump();
      expect(find.text('Chính sách quyền riêng tư'), findsOneWidget);
      expect(find.text('Tóm tắt'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Lưu giữ và xoá dữ liệu'), 400);
      expect(find.text('Lưu giữ và xoá dữ liệu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('màn Giới thiệu mở được chính sách quyền riêng tư', (tester) async {
    await pumpPhone(tester, const AboutScreen());
    await tester.scrollUntilVisible(find.text('Chính sách quyền riêng tư'), 300);
    await tester.tap(find.text('Chính sách quyền riêng tư'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Tóm tắt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
