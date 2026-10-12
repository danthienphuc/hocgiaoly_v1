import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/teacher/attendance.dart';
import 'package:hocgiaoly_v1/features/teacher/qr_attendance.dart';

import '../support/fake_scan_source.dart';
import 'teacher_env.dart';

Finder cell(String hs) => find.byKey(ValueKey('att-$hs'));

Finder count(String tt, int n) => find.descendant(of: find.byKey(ValueKey('count-$tt')), matching: find.text('$n'));

void main() {
  for (final e in sizes.entries) {
    group('ở ${e.key}', () {
      testWidgets('#17 điểm danh: lưới 3 cột, mặc định có mặt, chạm đổi C↔V, giữ chọn Phép, Lưu = đúng 1 op; #18 đã lưu → đã gửi',
          (tester) async {
        final env = await prepareTeacher(tester);
        await pumpScreen(tester, const AttendanceScreen(), size: e.value);
        await settle(tester);
        expect(find.text('Chúa Nhật 18/10/2026'), findsOneWidget);
        expect(find.text('Buổi mới — chưa lưu'), findsOneWidget);
        expect(count('C', 9), findsOneWidget);
        expect(count('V', 0), findsOneWidget);
        // 3 cột ở màn hẹp.
        final w = tester.getSize(cell('HS0001')).width;
        final screenW = e.value.width;
        expect(w, closeTo((screenW - 32 - 16) / 3, 1));
        expect(tester.getRect(cell('HS0003')).top, tester.getRect(cell('HS0001')).top, reason: '3 em đầu cùng một hàng');
        expect(tester.getRect(cell('HS0004')).top, greaterThan(tester.getRect(cell('HS0001')).top));

        await tester.tap(cell('HS0002'));
        await settle(tester, 4);
        expect(count('C', 8), findsOneWidget);
        expect(count('V', 1), findsOneWidget);
        expect(find.text('Có thay đổi chưa lưu'), findsOneWidget);
        await tester.tap(cell('HS0002'));
        await settle(tester, 4);
        expect(count('V', 0), findsOneWidget);
        await tester.tap(cell('HS0002'));
        await tester.longPress(cell('HS0003'));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('pick-P')));
        await settle(tester);
        expect(count('P', 1), findsOneWidget);
        expect(count('C', 7), findsOneWidget);

        await tester.tap(find.text('Lưu điểm danh (9 em)'));
        await realWait(tester);
        await settle(tester);
        final ops = env.sync.writer.ops;
        expect(ops, hasLength(1), reason: 'Lưu = đúng 1 op att.put');
        expect(ops.single.a, Act.attPut);
        expect(ops.single.p['ngay'], '2026-10-18');
        expect(ops.single.p['buoi'], 'hoc');
        final items = {for (final it in (ops.single.p['items'] as List).cast<Map>()) it['hs']: it['tt']};
        expect(items, hasLength(9));
        expect(items['HS0002'], 'V');
        expect(items['HS0003'], 'P');
        expect(items['HS0001'], 'C');
        expect(items.containsKey('HS0010'), isFalse, reason: 'em đã chuyển lớp không điểm danh');
        expect(find.text('Đã lưu trên máy · chờ gửi'), findsOneWidget);

        await tester.runAsync(() => env.sync.writer.flush());
        await settle(tester);
        expect(env.sync.writer.ops, isEmpty);
        expect(find.text('Đã gửi lên máy chủ'), findsOneWidget);
        expect(count('V', 1), findsOneWidget, reason: 'vừa gửi xong vẫn hiện đúng dữ liệu');
        expect(count('P', 1), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('buổi đã vào sổ: hiện theo sổ + báo GLV khác đã điểm danh; đổi sang Thánh Lễ', (tester) async {
        await prepareTeacher(tester);
        await pumpScreen(tester, AttendanceScreen(day: DateTime(2026, 10, 11)), size: e.value);
        await settle(tester);
        expect(find.text('Đã vào sổ'), findsOneWidget);
        expect(find.textContaining('đã được điểm danh trên máy khác'), findsOneWidget);
        expect(count('C', 6), findsOneWidget);
        expect(count('V', 2), findsOneWidget);
        expect(count('P', 1), findsOneWidget);
        await tester.tap(find.text('Thánh Lễ'));
        await settle(tester);
        expect(find.text('Điểm danh Thánh Lễ'), findsOneWidget);
        expect(count('V', 1), findsOneWidget, reason: 'HS0004 vắng lễ 11/10');
        await scrollThrough(tester);
      });
    });
  }

  testWidgets('#18 mất mạng: vẫn lưu được, op nằm chờ, huy hiệu báo ngoại tuyến', (tester) async {
    final env = await prepareTeacher(tester);
    env.api.offline = true;
    await pumpScreen(tester, const AttendanceScreen(buoi: 'le'));
    await settle(tester);
    await tester.tap(cell('HS0005'));
    await tester.tap(find.text('Lưu điểm danh (9 em)'));
    await realWait(tester);
    await settle(tester);
    expect(env.sync.writer.ops.single.p['buoi'], 'le');
    await tester.runAsync(() => env.sync.writer.flush());
    await settle(tester);
    expect(env.sync.writer.ops, hasLength(1));
    expect(find.text('📴 Ngoại tuyến — sẽ tự gửi'), findsOneWidget);
    expect(find.text('Đã lưu trên máy · chờ gửi'), findsOneWidget);
    expect(count('V', 1), findsOneWidget);
  });

  for (final e in sizes.entries) {
    testWidgets('#19 quét QR liên tục ở ${e.key}: hiện tên, bỏ trùng, cảnh báo lớp khác, nhập tay, lưu 1 op', (tester) async {
      final env = await prepareTeacher(tester);
      final scan = FakeScanSource();
      await pumpScreen(tester, QrScanAttendanceScreen(buoi: 'le', scanSource: scan), size: e.value);
      await settle(tester);
      expect(find.text('Đã quét 0/9 em'), findsOneWidget);
      scan.emit('HGL1|S|TS2A|SCHJ0');
      await settle(tester);
      expect(find.text('✓ Maria Nguyễn Thị An'), findsOneWidget);
      expect(find.text('Đã quét 1/9 em'), findsOneWidget);
      scan.emit('HGL1|S|TS2B|AAAAA');
      await settle(tester);
      expect(find.text('Thẻ của lớp TS2B — không phải lớp TS2A'), findsOneWidget);
      scan.emit('HGL1|S|TS2A|HB8TP');
      await settle(tester);
      expect(find.text('Đã quét 2/9 em'), findsOneWidget);
      // Nhập tay mã đã quét → báo trùng, không đếm lại.
      await tester.tap(find.text('Nhập mã bằng tay'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'schj0');
      await tester.tap(find.text('Điểm danh'));
      await settle(tester);
      expect(find.text('Đã quét An rồi'), findsOneWidget);
      expect(find.text('Đã quét 2/9 em'), findsOneWidget);
      await tester.tap(find.text('Lưu 2 em có mặt'));
      await realWait(tester);
      await settle(tester);
      final op = env.sync.writer.ops.single;
      expect(op.p['buoi'], 'le');
      expect((op.p['items'] as List).cast<Map>().map((it) => '${it['hs']}:${it['tt']}:${it['cach']}'), ['HS0001:C:qr', 'HS0002:C:qr']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('#19 quét buổi học: hỏi đánh vắng các em chưa quét', (tester) async {
    final env = await prepareTeacher(tester);
    final scan = FakeScanSource();
    await pumpScreen(tester, QrScanAttendanceScreen(scanSource: scan));
    await settle(tester);
    scan.emit('HGL1|S|TS2A|PPS5K');
    await settle(tester);
    await tester.tap(find.text('Lưu 1 em có mặt'));
    await settle(tester);
    expect(find.text('Còn 8 em chưa quét. Đánh "Vắng" cho các em này?'), findsOneWidget);
    await tester.tap(find.text('Đánh vắng'));
    await realWait(tester);
    await settle(tester);
    final items = (env.sync.writer.ops.single.p['items'] as List).cast<Map>();
    expect(items, hasLength(9));
    expect(items.where((it) => it['tt'] == 'V'), hasLength(8));
  });

  testWidgets('#19 in thẻ QR: xem trước thẻ, không tràn', (tester) async {
    await prepareTeacher(tester);
    for (final s in sizes.values) {
      await pumpScreen(tester, const QrCardsScreen(), size: s);
      await settle(tester);
      expect(find.text('In thẻ (9 em)'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Thẻ QR của')), findsWidgets);
      await scrollThrough(tester);
    }
  });
}
