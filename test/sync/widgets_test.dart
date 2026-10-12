import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/sync_setup/queue_screen.dart';
import 'package:hocgiaoly_v1/features/sync_setup/sync_setup_screen.dart';
import 'package:hocgiaoly_v1/ui/qr_scan.dart';
import 'package:hocgiaoly_v1/ui/qr_view.dart';
import 'package:hocgiaoly_v1/ui/sync_badge.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../support/fake_scan_source.dart';
import '../support/fake_teacher_auth.dart';
import '../support/scripted_sync_api.dart';
import '../support/sync_env.dart';

const sizes = {'390×844': phoneSize, '360×740': smallPhoneSize};

Future<void> settle(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Cuộn tới rồi chạm (màn nhỏ 360×740 có thể cần kéo thêm).
Future<void> tapVisible(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 120, scrollable: find.byType(Scrollable).first);
  await tester.pump();
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  final r = tester.getRect(f);
  if (r.bottom > size.height - 8) {
    await tester.drag(find.byType(Scrollable).first, Offset(0, -(r.bottom - size.height + 80)));
    await tester.pump();
  }
  await tester.tap(f);
}

void main() {
  late ScriptedSyncApi api;

  Future<Sync> prepare(WidgetTester tester, {bool configured = true}) async {
    late Sync s;
    await tester.runAsync(() async {
      await setUpApp();
      api = ScriptedSyncApi({
        'ping': (_) => ScriptedSyncApi.pingOk(tenXu: 'Giáo xứ Thánh Giuse'),
        'batch': ScriptedSyncApi.batchAllOk,
      });
      s = await setUpSync(api: api, configured: configured, prefs: await SharedPreferences.getInstance(), clock: () => DateTime(2026, 10, 13, 8, 42));
    });
    return s;
  }

  for (final e in sizes.entries) {
    group('ở ${e.key}', () {
      testWidgets('SyncBadge: đủ 5 trạng thái, không tràn, chạm gọi onTap', (tester) async {
        await prepare(tester);
        var taps = 0;
        final statuses = [
          SyncStatus(SyncState.synced, lastSync: DateTime(2026, 10, 13, 8, 42)),
          const SyncStatus(SyncState.pending, pending: 3),
          const SyncStatus(SyncState.offline, pending: 2),
          const SyncStatus(SyncState.error, failed: 1),
          const SyncStatus(SyncState.needLogin, pending: 1),
          SyncStatus.unconfigured,
        ];
        await pumpPhone(
          tester,
          Scaffold(
            body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final s in statuses) SyncBadge(status: s, onTap: () => taps++),
            ]),
          ),
          size: e.value,
        );
        for (final label in ['✓ Đã đồng bộ 08:42', '⏳ 3 thay đổi chờ gửi', '📴 Ngoại tuyến — sẽ tự gửi', '⚠️ 1 lỗi — chạm để xem', '🔑 Cần đăng nhập lại']) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        expect(find.text('Chưa kết nối máy chủ giáo xứ'), findsNothing, reason: 'chưa cấu hình thì ẩn');
        await tester.tap(find.text('⚠️ 1 lỗi — chạm để xem'));
        expect(taps, 1);
        expect(tester.takeException(), isNull);
      });

      testWidgets('SyncBadge tự lắng nghe Sync.i và mở màn hàng đợi', (tester) async {
        final s = await prepare(tester);
        s.overrideAuth(FakeTeacherAuth.signedIn());
        await pumpPhone(tester, const Scaffold(body: Center(child: SyncBadge())), size: e.value);
        expect(find.text('✓ Đã đồng bộ'), findsOneWidget);
        await tester.runAsync(() => s.teacher.putAttendance('TS2A', '2026-10-11', 'hoc', [const AttItem('HS0001', 'C')]));
        await settle(tester);
        expect(find.text('⏳ 1 thay đổi chờ gửi'), findsOneWidget);
        await tester.tap(find.byType(SyncBadge));
        await settle(tester);
        expect(find.text('Thay đổi chờ gửi'), findsWidgets);
        expect(find.textContaining('Điểm danh TS2A · 11/10 · 1 em'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('QueueScreen: trống → "Không có thay đổi"; có lỗi → thử lại, xoá (xác nhận), gửi ngay', (tester) async {
        final s = await prepare(tester);
        s.overrideAuth(FakeTeacherAuth.signedIn());
        await pumpPhone(tester, const QueueScreen(), size: e.value);
        expect(find.text('Không có thay đổi nào chờ gửi.'), findsOneWidget);

        api.handlers['batch'] = (c) => {
              'results': [
                for (final o in (c.p['ops'] as List).cast<Map>())
                  {'cid': o['cid'], 'ok': false, 'err': {'code': 'VALIDATION', 'msg': 'Ngày 2027-12-01 nằm ngoài năm học.'}}
              ]
            };
        await tester.runAsync(() async {
          await s.teacher.putAttendance('TS2A', '2027-12-01', 'hoc', [const AttItem('HS0001', 'C')]);
          await s.teacher.putScores('TS2A', [const ScoreItem(hs: 'HS0001', loai: 'mieng', dot: 'd', diem: '8')]);
          await s.writer.flush();
        });
        await settle(tester);
        expect(find.text('⚠️ 2 lỗi — chạm để xem'), findsOneWidget);
        expect(find.textContaining('nằm ngoài năm học'), findsNWidgets(2));
        expect(find.text('Thử lại'), findsNWidgets(2));
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Xoá thay đổi này').first);
        await settle(tester);
        expect(find.text('Xoá thay đổi này?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Xoá'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await settle(tester);
        expect(s.writer.ops, hasLength(1));

        api.handlers['batch'] = ScriptedSyncApi.batchAllOk;
        await tapVisible(tester, find.text('Thử lại'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await settle(tester);
        expect(s.writer.ops, isEmpty);
        expect(find.text('Không có thay đổi nào chờ gửi.'), findsOneWidget);
        expect(find.text('✓ Đã đồng bộ 08:42'), findsOneWidget);
      });

      testWidgets('SyncSetupScreen: URL sai → báo lỗi; URL đúng → ping → hiện tên xứ, năm học → lưu', (tester) async {
        final s = await prepare(tester, configured: false);
        await pumpPhone(tester, const SyncSetupScreen(), size: e.value);
        expect(find.text('Kết nối máy chủ giáo xứ'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'https://script.google.com/macros/s/AKfycbx_DEPLOYMENT_ID_ABCDEFGHIJ/dev');
        await tester.tap(find.text('Kiểm tra kết nối'));
        await settle(tester);
        expect(find.textContaining('URL thử (/dev)'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'https://script.google.com/macros/s/AKfycbx_DEPLOYMENT_ID_ABCDEFGHIJ/exec');
        await tester.tap(find.text('Kiểm tra kết nối'));
        await settle(tester);
        expect(find.text('Giáo xứ Thánh Giuse'), findsOneWidget);
        expect(find.text('Năm học 2026-2027'), findsOneWidget);
        await tapVisible(tester, find.text('Lưu và dùng máy chủ này'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await settle(tester);
        expect(s.configured, isTrue);
        expect(s.config!.tenXu, 'Giáo xứ Thánh Giuse');
        expect(tester.takeException(), isNull);
      });

      testWidgets('SyncSetupScreen: máy chủ báo lỗi → hiện thông báo tiếng Việt', (tester) async {
        await prepare(tester, configured: false);
        api.handlers['ping'] = (_) => throw const SyncError(ErrCode.setupRequired, 'Máy chủ giáo xứ chưa cài đặt xong (admin cần chạy caiDatLanDau).');
        await pumpPhone(tester, const SyncSetupScreen(), size: e.value);
        await tester.enterText(find.byType(TextField), 'https://script.google.com/macros/s/AKfycbx_DEPLOYMENT_ID_ABCDEFGHIJ/exec');
        await tester.tap(find.text('Kiểm tra kết nối'));
        await settle(tester);
        expect(find.text('Chưa kết nối được'), findsOneWidget);
        expect(find.textContaining('caiDatLanDau'), findsOneWidget);
      });

      testWidgets('SyncSetupScreen: quét QR cài máy → điền URL + mã GLV, tự kiểm tra; ngắt kết nối', (tester) async {
        final s = await prepare(tester, configured: false);
        final scan = FakeScanSource();
        await pumpPhone(tester, SyncSetupScreen(scanSource: scan), size: e.value);
        await tester.tap(find.text('Quét mã QR cài máy'));
        await settle(tester);
        expect(find.byKey(const ValueKey('fake-scan-preview')), findsOneWidget);
        scan.emit(LinkPayload.teacherSetup(testServer, 'GLV01').encode());
        await settle(tester);
        expect(find.text('Mã giáo lý viên: GLV01'), findsOneWidget);
        expect(find.text('Giáo xứ Thánh Giuse'), findsOneWidget);
        await tapVisible(tester, find.text('Lưu và dùng máy chủ này'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await settle(tester);
        expect(s.config!.maGlvHint, 'GLV01');
        await tester.pumpWidget(const SizedBox());
        await pumpPhone(tester, const SyncSetupScreen(), size: e.value);
        expect(find.text('Ngắt kết nối'), findsOneWidget);
        await tester.tap(find.text('Ngắt kết nối'));
        await settle(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Ngắt kết nối'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await settle(tester);
        expect(s.configured, isFalse);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('QrView vẽ mã + nhãn; dữ liệu quá dài → báo lỗi thay vì vỡ', (tester) async {
    await prepare(tester);
    final semantics = tester.ensureSemantics();
    await pumpPhone(
      tester,
      Scaffold(
        body: Column(children: [
          QrView(data: LinkPayload.studentCard('TS2A', 'SCHJ0').encode(), size: 160, label: 'Maria Nguyễn Thị An'),
          QrView(data: 'x' * 5000, size: 120, semanticLabel: 'Mã QR lỗi'),
        ]),
      ),
    );
    expect(find.text('Maria Nguyễn Thị An'), findsOneWidget);
    expect(find.bySemanticsLabel('Mã QR'), findsOneWidget);
    expect(find.bySemanticsLabel('Mã QR lỗi'), findsOneWidget);
    expect(find.text('Mã quá dài để tạo QR'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('QrScanView: quét liên tục, bỏ trùng trong 2 giây, lọc mã lạ, lỗi quyền máy ảnh', (tester) async {
    await prepare(tester);
    final scan = FakeScanSource();
    final got = <String>[];
    var manual = 0;
    await pumpPhone(
      tester,
      Scaffold(
        body: SizedBox(
          height: 500,
          child: QrScanView(
            source: scan,
            continuous: true,
            hint: 'Đưa thẻ điểm danh vào khung',
            accept: (c) => LinkPayload.parse(c)?.kind == LinkKind.studentCard,
            onCode: got.add,
            onManualEntry: () => manual++,
          ),
        ),
      ),
    );
    expect(find.text('Đưa thẻ điểm danh vào khung'), findsOneWidget);
    scan.emit('HGL1|S|TS2A|SCHJ0');
    scan.emit('HGL1|S|TS2A|SCHJ0');
    scan.emit('HGL1|S|TS2A|HB8TP');
    await tester.pump();
    expect(got, ['HGL1|S|TS2A|SCHJ0', 'HGL1|S|TS2A|HB8TP']);
    expect(find.text('✓ Đã quét'), findsOneWidget);
    scan.emit('https://example.com');
    await tester.pump();
    expect(find.text('Mã này không phải mã của app Học Giáo Lý'), findsOneWidget);
    await tester.tap(find.byTooltip('Bật/tắt đèn'));
    expect(scan.torch, isTrue);
    scan.fail(ScanFailure.permissionDenied);
    await tester.pump();
    expect(find.text('Cần quyền dùng máy ảnh'), findsOneWidget);
    await tester.tap(find.text('Nhập mã bằng tay'));
    expect(manual, 1);
    await tester.tap(find.text('Thử lại'));
    await tester.pump();
    expect(find.byKey(const ValueKey('fake-scan-preview')), findsOneWidget);
    scan.fail(ScanFailure.noCamera);
    await tester.pump();
    expect(find.text('Không tìm thấy máy ảnh'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QrScanPage: quét một lần rồi trả mã về', (tester) async {
    await prepare(tester);
    final scan = FakeScanSource();
    String? result;
    await pumpPhone(
      tester,
      Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () async => result = await Navigator.of(ctx).push<String>(MaterialPageRoute(builder: (_) => QrScanPage(source: scan))),
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await settle(tester);
    scan.emit('HGL1|S|TS2A|SCHJ0');
    scan.emit('HGL1|S|TS2A|HB8TP');
    await settle(tester);
    expect(result, 'HGL1|S|TS2A|SCHJ0');
  });
}
