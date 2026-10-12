import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/teacher/contact.dart';
import 'package:hocgiaoly_v1/features/teacher/gradebook.dart';
import 'package:hocgiaoly_v1/features/teacher/intentions.dart';
import 'package:hocgiaoly_v1/features/teacher/seating.dart';
import 'package:hocgiaoly_v1/features/teacher/stats.dart';
import 'package:hocgiaoly_v1/features/teacher/teacher_store.dart';

import 'teacher_env.dart';

void main() {
  for (final e in sizes.entries) {
    group('ở ${e.key}', () {
      testWidgets('#21 sổ điểm: bàn phím số + Tiếp, hạnh kiểm chip, Lưu = 1 op score.put', (tester) async {
        final env = await prepareTeacher(tester);
        await pumpScreen(tester, const GradebookScreen(), size: e.value);
        await settle(tester);
        expect(find.text('Miệng · 18/10'), findsOneWidget);
        expect(find.text('Chưa có điểm mới'), findsOneWidget);
        for (final k in ['8', '.', '5']) {
          await tester.tap(find.byKey(ValueKey('key-$k')));
          await tester.pump();
        }
        expect((tester.widget<Text>(find.byKey(const ValueKey('cell-HS0001')))).data, '8.5');
        await tester.tap(find.byKey(const ValueKey('key-1')));
        await tester.pump();
        expect((tester.widget<Text>(find.byKey(const ValueKey('cell-HS0001')))).data, '8.51');
        await tester.tap(find.byKey(const ValueKey('key-1')));
        await tester.pump();
        expect((tester.widget<Text>(find.byKey(const ValueKey('cell-HS0001')))).data, '8.51', reason: 'tối đa 2 chữ số thập phân');
        await tester.tap(find.byKey(const ValueKey('key-⌫')));
        await tester.pump();
        expect((tester.widget<Text>(find.byKey(const ValueKey('cell-HS0001')))).data, '8.5');
        await tester.tap(find.byKey(const ValueKey('key-Tiếp ›')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('key-9')));
        await tester.tap(find.byKey(const ValueKey('key-9')));
        await tester.pump();
        expect((tester.widget<Text>(find.byKey(const ValueKey('cell-HS0002')))).data, '9', reason: '99 > 10 bị từ chối');
        await tester.tap(find.byKey(const ValueKey('key-Tiếp ›')));
        await tester.tap(find.byKey(const ValueKey('key-10')));
        await tester.pump();
        expect((tester.widget<Text>(find.byKey(const ValueKey('cell-HS0003')))).data, '10');
        // Hạnh kiểm.
        await tester.scrollUntilVisible(find.text('Hạnh kiểm · HK1'), 120,
            scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
        await tester.ensureVisible(find.text('Hạnh kiểm · HK1'));
        await tester.pump();
        await tester.tap(find.text('Hạnh kiểm · HK1'));
        await settle(tester);
        expect(find.byKey(const ValueKey('key-1')), findsNothing, reason: 'hạnh kiểm không dùng bàn phím số');
        await tester.tap(find.byKey(const ValueKey('hk-HS0002-K')));
        await tester.pump();
        expect(find.text('Lưu 4 ô điểm'), findsOneWidget);
        await tester.tap(find.text('Lưu 4 ô điểm'));
        await realWait(tester);
        await settle(tester);
        final op = env.sync.writer.ops.single;
        expect(op.a, Act.scorePut);
        final items = {for (final it in (op.p['items'] as List).cast<Map>()) '${it['hs']}|${it['loai']}|${it['dot']}': it['diem']};
        expect(items, {
          'HS0001|mieng|2026-10-18': '8.5',
          'HS0002|mieng|2026-10-18': '9',
          'HS0003|mieng|2026-10-18': '10',
          'HS0002|hanh_kiem|HK1': 'K',
        });
        expect(find.text('Chưa có điểm mới'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('#29 thống kê: em cần quan tâm + thanh tỉ lệ; #28 liên lạc: gọi / SMS / Zalo (chép nội dung trước)', (tester) async {
        await prepareTeacher(tester);
        final launched = <Uri>[];
        ContactLauncher.launch = (u) async {
          launched.add(u);
          return true;
        };
        addTearDown(() => ContactLauncher.launch = (u) async => false);
        final platform = mockPlatform(tester);
        await pumpScreen(tester, const StatsScreen(), size: e.value);
        await settle(tester);
        expect(find.text('Em cần quan tâm'), findsOneWidget);
        expect(find.text('Phaolô Vũ Gia Huy'), findsWidgets);
        expect(find.textContaining('Vắng 3 buổi liên tiếp'), findsOneWidget);
        expect(find.byKey(const ValueKey('rate-HS0006')), findsOneWidget);
        await tester.tap(find.textContaining('Vắng 3 buổi liên tiếp'));
        await settle(tester);
        expect(find.text('Liên lạc phụ huynh'), findsOneWidget);
        final text = tester.widget<TextField>(find.byKey(const ValueKey('contact-text'))).controller!.text;
        expect(text, contains('Têrêsa Đỗ Thị Mai'));
        expect(text, contains('3 buổi'));
        await tester.ensureVisible(find.text('Zalo'));
        await settle(tester, 3);
        await tester.tap(find.text('Gọi'));
        await tester.tap(find.text('SMS'));
        await tester.tap(find.text('Zalo'));
        await settle(tester);
        expect(launched.map((u) => u.scheme), ['tel', 'sms', 'https']);
        expect(launched[0].toString(), 'tel:0912000006');
        expect(Uri.decodeComponent(launched[1].toString().split('body=').last), text);
        expect(launched[2].toString(), 'https://zalo.me/0912000006');
        expect(platform.where((c) => c.method == 'Clipboard.setData').single.arguments['text'], text);
        expect(find.text('Đã chép nội dung — dán vào khung chat Zalo.'), findsOneWidget);
        Navigator.of(tester.element(find.text('Liên lạc phụ huynh'))).pop();
        await settle(tester);
        await tester.tap(find.text('Thánh Lễ'));
        await settle(tester);
        expect(find.text('Em cần quan tâm'), findsNothing);
        await scrollThrough(tester);
      });

      testWidgets('#27 sơ đồ chỗ ngồi: xếp tự động, chạm để đổi chỗ, kéo thả, ghi chú riêng (chỉ trên máy)', (tester) async {
        final env = await prepareTeacher(tester);
        await pumpScreen(tester, const SeatingScreen(), size: e.value);
        await settle(tester);
        expect(find.text('Chưa xếp chỗ (9)'), findsOneWidget);
        await tapVisible(tester, find.text('Xếp tự động'));
        await settle(tester);
        var chart = TeacherStore.i.seating('TS2A');
        expect(chart.seats.length, 9);
        expect(chart.at(0, 0), 'HS0001');
        await tester.scrollUntilVisible(find.byKey(const ValueKey('chip-HS0001')), -200, scrollable: find.byType(Scrollable).first);
        // Chạm tên rồi chạm ô trống.
        await tester.tap(find.byKey(const ValueKey('chip-HS0001')));
        await settle(tester, 3);
        expect(find.text('Ghi chú'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('seat-3-3')));
        await settle(tester, 3);
        chart = TeacherStore.i.seating('TS2A');
        expect(chart.at(3, 3), 'HS0001');
        expect(chart.at(0, 0), isNull);
        // Kéo thả (nhấn giữ) HS0002 vào ô 0,0.
        final from = tester.getCenter(find.byKey(const ValueKey('chip-HS0002')));
        final g = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 700));
        await g.moveTo(tester.getCenter(find.byKey(const ValueKey('seat-0-0'))));
        await tester.pump();
        await g.up();
        await settle(tester, 3);
        chart = TeacherStore.i.seating('TS2A');
        expect(chart.at(0, 0), 'HS0002');
        // Ghi chú riêng.
        await tester.tap(find.byKey(const ValueKey('chip-HS0003')));
        await settle(tester, 3);
        await tester.tap(find.text('Ghi chú'));
        await settle(tester);
        await tester.enterText(find.byKey(const ValueKey('memo-field')), 'Cần ngồi gần bảng');
        await tester.tap(find.text('Lưu ghi chú'));
        await settle(tester);
        expect(TeacherStore.i.studentMemo('TS2A', 'HS0003'), 'Cần ngồi gần bảng');
        expect(env.sync.prefs!.getString(TeacherStore.prefsKey), contains('Cần ngồi gần bảng'));
        expect(env.sync.writer.ops, isEmpty, reason: 'sơ đồ / ghi chú không bao giờ vào hàng đợi');
        await scrollThrough(tester);
      });

      testWidgets('#46 ý cầu nguyện của lớp: danh sách, đăng mới, gỡ', (tester) async {
        final env = await prepareTeacher(tester);
        await pumpScreen(tester, const ClassIntentionsScreen(), size: e.value);
        await settle(tester);
        expect(find.text('Cầu cho các bạn trong lớp đang ốm mau khoẻ.'), findsOneWidget);
        await tester.tap(find.text('Đăng ý cầu nguyện'));
        await settle(tester);
        await tester.enterText(find.byKey(const ValueKey('intention-text')), 'Cầu cho ông bà của các bạn');
        await tester.tap(find.text('1 tuần'));
        await tester.tap(find.text('Đăng'));
        await realWait(tester);
        await settle(tester);
        final put = env.sync.writer.ops.single;
        expect(put.a, Act.intentionPut);
        expect(put.p['noiDung'], 'Cầu cho ông bà của các bạn');
        expect(put.p['hetHan'], '2026-10-25');
        expect(find.text('Cầu cho ông bà của các bạn'), findsOneWidget, reason: 'hiện ngay (ngoại tuyến)');
        await tester.tap(find.byTooltip('Gỡ ý cầu nguyện').first);
        await settle(tester);
        await tester.tap(find.text('Gỡ'));
        await realWait(tester);
        await settle(tester);
        expect(env.sync.writer.ops.where((o) => o.a == Act.intentionDel), hasLength(1));
        expect(tester.takeException(), isNull);
      });
    });
  }
}
