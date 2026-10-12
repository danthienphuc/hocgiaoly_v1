import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/hooks.dart';
import 'package:hocgiaoly_v1/core/pdf_kit.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/admin/admin_common.dart';
import 'package:hocgiaoly_v1/features/admin/admin_home.dart';
import 'package:hocgiaoly_v1/features/admin/approvals.dart';
import 'package:hocgiaoly_v1/features/admin/batch_certificates.dart';
import 'package:hocgiaoly_v1/features/admin/bulletins.dart';
import 'package:hocgiaoly_v1/features/admin/church_door.dart';
import 'package:hocgiaoly_v1/features/admin/eligibility.dart';
import 'package:hocgiaoly_v1/features/admin/link_slips_screen.dart';
import 'package:hocgiaoly_v1/features/admin/mass_times.dart';
import 'package:hocgiaoly_v1/features/admin/org_tree.dart';
import 'package:hocgiaoly_v1/features/admin/register.dart';
import 'package:hocgiaoly_v1/features/admin/registry_export.dart';
import 'package:hocgiaoly_v1/features/admin/school_calendar.dart';
import 'package:hocgiaoly_v1/features/admin/student_import.dart';
import 'package:hocgiaoly_v1/features/admin/year_end_guide.dart';
import 'package:hocgiaoly_v1/ui/qr_view.dart';
import 'package:hocgiaoly_v1/ui/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../support/fake_teacher_auth.dart';
import '../support/scripted_sync_api.dart';
import '../support/sync_env.dart';

const sizes = {'390×844': phoneSize, '360×740': smallPhoneSize};

/// Tệp đã "xuất" (thay cho hộp thoại in / chia sẻ thật).
class Exported {
  final String how;
  final String name;
  final Uint8List bytes;
  const Exported(this.how, this.name, this.bytes);
}

Future<void> settle(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Bơm cho tới khi [done] đúng (việc dựng PDF chạy trên microtask).
Future<void> pumpUntil(WidgetTester tester, bool Function() done, {int max = 80}) async {
  for (var i = 0; i < max && !done(); i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder get _list => find.byType(Scrollable).first;

/// Cuộn tới rồi chạm (màn nhỏ 360×740 có thể cần kéo thêm).
/// Phần tử chưa được dựng (ở phía trên khung nhìn) → cuộn về đầu danh sách trước khi dò xuống.
Future<void> _fromTopIfMissing(WidgetTester tester, Finder f) async {
  if (f.evaluate().isNotEmpty) return;
  tester.state<ScrollableState>(_list).position.jumpTo(0);
  await tester.pump();
}

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  await tester.pump(const Duration(milliseconds: 300)); // chờ hoạt cảnh cuộn (vd. ô nhập tự cuộn vào khung) xong
  await _fromTopIfMissing(tester, f);
  await tester.scrollUntilVisible(f, 150, scrollable: _list, maxScrolls: 80);
  await tester.pump(const Duration(milliseconds: 300));
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  final r = tester.getRect(f);
  if (r.bottom > size.height - 110) {
    await tester.drag(_list, Offset(0, -(r.bottom - size.height + 160)));
    await tester.pump();
  }
  await tester.tap(f);
  await tester.pump();
}

/// Cuộn tới một phần tử của danh sách (ListView chỉ dựng phần đang thấy).
Future<void> reveal(WidgetTester tester, Finder f) async {
  await tester.pump(const Duration(milliseconds: 300));
  await _fromTopIfMissing(tester, f);
  await tester.scrollUntilVisible(f, 150, scrollable: _list, maxScrolls: 80);
  await tester.pump(const Duration(milliseconds: 300));
}

/// Mở [page] từ một trang gốc (để Navigator.pop trong màn không làm rỗng ngăn xếp).
Future<void> pumpPushed(WidgetTester tester, Widget page, Size size) async {
  await pumpPhone(
    tester,
    Builder(
      builder: (c) => Scaffold(
        body: Center(child: TextButton(key: const ValueKey('launch'), onPressed: () => pushPage(c, page), child: const Text('Mở'))),
      ),
    ),
    size: size,
  );
  await tester.tap(find.byKey(const ValueKey('launch')));
  await settle(tester);
}

void main() {
  late ScriptedSyncApi api;
  late List<Exported> exported;
  late SharedPreferences prefs;

  Map<String, dynamic> org() => Map<String, dynamic>.from(contractJson('admin_pull.json')['d'] as Map);

  Future<Sync> prepare(WidgetTester tester, {bool admin = true}) async {
    late Sync s;
    await tester.runAsync(() async {
      await setUpApp();
      prefs = await SharedPreferences.getInstance();
      api = ScriptedSyncApi({
        'ping': (_) => ScriptedSyncApi.pingOk(tenXu: 'Giáo xứ Thánh Giuse'),
        'admin.pull': (_) => org(),
        'admin.health': (_) => {
              'tabs': {'HocSinh': 25},
              'seq': 23,
              'lastBuild': DateTime(2026, 10, 13, 8, 30).millisecondsSinceEpoch,
              'dirty': '',
              'triggers': 1,
              'postsToday': 42,
              'warnings': [
                {'muc': 'canh_bao', 'msg': 'Lớp TS2B chưa có ngày bí tích.'}
              ],
            },
        'admin.rebuild': (_) => {'result': 'built', 'lastBuild': DateTime(2026, 10, 13, 8, 42).millisecondsSinceEpoch},
        'admin.makeViews': (_) => {
              'views': ['Xem_TS2A', 'Xem_TS2B', 'Xem_XL1A']
            },
        'admin.upsert': (c) {
          final tab = c.p['tab'];
          final rows = (c.p['rows'] as List).cast<Map>();
          return {
            'saved': rows.length,
            'created': [
              for (final r in rows)
                if (tab == 'GLV' && r['ma_glv'] == 'GLV03')
                  {'ma_glv': 'GLV03', 'pin': '135790'}
                else if (tab == 'Lop' && r['ma_lop'] == 'TS2C')
                  {'ma_lop': 'TS2C', 'code': 'TS2C-ABC123'}
            ],
          };
        },
        'admin.delete': (c) => {'deleted': (c.p['keys'] as List).length},
        'admin.importStudents': (c) => {
              'lop': c.p['lop'],
              'created': [
                for (final (i, r) in (c.p['rows'] as List).cast<Map>().indexed)
                  {'ma_hs': 'HSNEW$i', 'ho_ten': r['hoTen'], 'ma_qr': 'QQQQ$i', 'ma_ca_nhan': 'SECRETCODE0$i'}
              ],
              'skipped': [
                {'dong': 9, 'ly_do': 'Đã có trong lớp'}
              ],
            },
        'admin.genCodes': (c) => {
              'codes': [
                for (final id in (c.p['ma_hs'] as List)) {'ma_hs': id, 'ma_lop': 'TS2A', 'ma_ca_nhan': 'NEWCODE00000'}
              ]
            },
        'teacher.linkSlips': (c) => {
              'lop': c.p['lop'],
              'code': 'TS2A-K7M2QX',
              'tenLop': 'Thêm Sức 2A',
              'tenXu': 'Giáo xứ Thánh Giuse',
              'slips': [
                {'ma_hs': 'HS0001', 'ten': 'Maria Nguyễn Thị An', 'ma_ca_nhan': 'TABP5FP9V37E', 'ma_qr': 'SCHJ0'},
                {'ma_hs': 'HS0002', 'ten': 'Phêrô Trần Minh Bảo', 'ma_ca_nhan': 'EQA9BP5GD8H1', 'ma_qr': 'HB8TP'},
                {'ma_hs': 'HS0003', 'ten': 'Anna Lê Ngọc Châu', 'ma_ca_nhan': '9TGCWCVS1JWN', 'ma_qr': 'PPS5K'},
              ],
            },
      });
      s = await setUpSync(api: api, prefs: prefs, clock: () => DateTime(2026, 10, 13, 8, 42));
      s.overrideAuth(admin ? FakeTeacherAuth.signedIn(ma: 'ADMIN1', ten: 'Giuse Quản', lop: const [], admin: true) : FakeTeacherAuth.signedIn(lop: ['TS2A']));
      await PdfKit.theme(); // nạp phông thật một lần (I/O) để dựng PDF trong thời gian giả lập
    });
    exported = [];
    AdminIO.sharePdf = (b, n) async => exported.add(Exported('sharePdf', n, b));
    AdminIO.printPdf = (b, n) async => exported.add(Exported('printPdf', n, b));
    AdminIO.shareFile = (b, n, m) async => exported.add(Exported('shareFile:$m', n, b));
    addTearDown(AdminIO.reset);
    return s;
  }

  Future<void> loadOrg(WidgetTester tester) => tester.runAsync(() => Sync.i.admin.pull());

  /// Không có giá trị bí mật nào bị ghi xuống máy.
  void expectNothingStored(List<String> secrets) {
    final all = prefs.getKeys().map((k) => '$k=${prefs.get(k)}').join('\n');
    for (final s in secrets) {
      expect(all, isNot(contains(s)), reason: '"$s" không được lưu xuống máy');
    }
  }

  Future<void> finish(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    await pumpPhone(tester, const SizedBox());
    await settle(tester, 3);
  }

  bool isPdf(Uint8List b) => b.length > 1000 && String.fromCharCodes(b.take(4)) == '%PDF';

  for (final e in sizes.entries) {
    group('ở ${e.key}', () {
      testWidgets('trang chủ GLV: admin thấy "Quản trị xứ đoàn" + phiếu liên kết; GLV chỉ thấy phiếu liên kết', (tester) async {
        final s = await prepare(tester);
        registerAdminModule();
        Widget host() => Scaffold(body: Builder(builder: (c) => ListView(padding: const EdgeInsets.all(16), children: Hooks.build(Hooks.teacherHomeTiles, c))));
        await pumpPhone(tester, host(), size: e.value);
        expect(find.byKey(const ValueKey('tile-admin')), findsOneWidget);
        expect(find.byKey(const ValueKey('tile-link-slips')), findsOneWidget);

        s.overrideAuth(FakeTeacherAuth.signedIn(lop: ['TS2A']));
        await pumpPhone(tester, host(), size: e.value);
        expect(find.byKey(const ValueKey('tile-admin')), findsNothing);
        expect(find.byKey(const ValueKey('tile-link-slips')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('tile-link-slips')));
        await settle(tester);
        expect(find.byType(LinkSlipsScreen), findsOneWidget);
        await finish(tester);
      });

      testWidgets('AdminHome: tải OrgData, tổng quan, chờ duyệt, sức khoẻ, dựng lại snapshot, tab xem', (tester) async {
        await prepare(tester);
        await pumpPhone(tester, const AdminHomeScreen(), size: e.value);
        await settle(tester);
        expect(api.callsOf('admin.pull'), hasLength(1));
        expect(api.callsOf('admin.health'), hasLength(1));
        expect(find.text('Giáo xứ Thánh Giuse (mẫu)'), findsOneWidget);
        expect(find.descendant(of: find.byKey(const ValueKey('stat-lop')), matching: find.text('3')), findsOneWidget);
        expect(find.descendant(of: find.byKey(const ValueKey('stat-hs')), matching: find.text('24')), findsOneWidget);
        expect(find.text('Chờ duyệt: 1 mục'), findsOneWidget);

        await reveal(tester, find.byKey(const ValueKey('admin-health')));
        expect(find.text('Lượt ghi hôm nay'), findsOneWidget);
        expect(find.text('42'), findsOneWidget);
        expect(find.textContaining('TS2B chưa có ngày bí tích'), findsOneWidget);

        await tapVisible(tester, find.byKey(const ValueKey('admin-rebuild')));
        await settle(tester);
        expect(api.callsOf('admin.rebuild'), hasLength(1));
        expect(find.textContaining('Đã dựng lại snapshot'), findsOneWidget);

        await tapVisible(tester, find.byKey(const ValueKey('admin-views')));
        await settle(tester);
        expect(api.callsOf('admin.makeViews'), hasLength(1));
        expect(find.textContaining('Xem_TS2A'), findsOneWidget);
        await tester.tap(find.text('Đóng'));
        await settle(tester);

        // Dữ liệu tổng của xứ chỉ trong bộ nhớ.
        expectNothingStored(['TABP5FP9V37E', 'Nguyễn Thị An', 'K7M2QX']);
        await finish(tester);
      });

      testWidgets('AdminHome mất mạng: báo "Cần kết nối mạng", thử lại được', (tester) async {
        await prepare(tester);
        api.offline = true;
        await pumpPhone(tester, const AdminHomeScreen(), size: e.value);
        await settle(tester);
        expect(find.textContaining('Cần kết nối mạng'), findsOneWidget);
        api.offline = false;
        await tester.tap(find.text('Thử lại'));
        await settle(tester);
        expect(find.text('Giáo xứ Thánh Giuse (mẫu)'), findsOneWidget);
        await finish(tester);
      });

      testWidgets('Chờ duyệt: duyệt tài nguyên bằng upsert', (tester) async {
        await prepare(tester);
        await pumpPhone(tester, const AdminHomeScreen(), size: e.value);
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('admin-approvals')));
        await settle(tester);
        await tapVisible(tester, find.byKey(const ValueKey('approve-tn002')));
        await settle(tester);
        final up = api.callsOf('admin.upsert').single;
        expect(up.p['tab'], 'TaiNguyen');
        expect(up.p['rows'], [
          {'id': 'tn002', 'duyet': true}
        ]);
        await finish(tester);
      });

      testWidgets('OrgTree (#31): cây khối → lớp → GLV; tạo GLV mới hiện PIN tạm + QR cài máy, không lưu PIN', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        await pumpPushed(tester, const OrgTreeScreen(), e.value);
        expect(find.text('Khối Thêm Sức'), findsOneWidget);
        expect(find.byKey(const ValueKey('lop-TS2A')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('org-add')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('add-glv')));
        await settle(tester);
        expect(find.text('Thêm giáo lý viên'), findsOneWidget);
        // Tải lại sau khi lưu bị lỗi mạng: PIN tạm (chỉ hiện một lần) vẫn phải hiện.
        api.handlers['admin.pull'] = (_) => throw SyncError.network();
        await tester.enterText(find.byKey(const ValueKey('f-ma_glv')), 'glv03');
        await tester.enterText(find.byKey(const ValueKey('f-ten_thanh')), 'Anna');
        await tester.enterText(find.byKey(const ValueKey('f-ho_ten')), 'Trần Thị Mai');
        await tapVisible(tester, find.byKey(const ValueKey('glv-lop-TS2B')));
        await tester.tap(find.byKey(const ValueKey('form-save')));
        await settle(tester);

        final up = api.callsOf('admin.upsert').single;
        expect(up.p['tab'], 'GLV');
        expect(up.p['rows'], [
          {'ma_glv': 'GLV03', 'ten_thanh': 'Anna', 'ho_ten': 'Trần Thị Mai', 'dien_thoai': '', 'vai_tro': 'glv', 'lop': 'TS2B'}
        ]);
        expect(find.byKey(const ValueKey('temp-pin')), findsOneWidget);
        expect(find.text('135 790'), findsOneWidget);
        expect(find.byType(QrView), findsOneWidget);
        final qr = tester.widget<QrView>(find.byType(QrView));
        final payload = LinkPayload.parse(qr.data)!;
        expect(payload.kind, LinkKind.teacherSetup);
        expect(payload.maGlv, 'GLV03');
        expect(qr.data, isNot(contains('135790')), reason: 'QR không chứa PIN');
        expectNothingStored(['135790']);

        await tapVisible(tester, find.byKey(const ValueKey('setup-done')));
        await settle(tester);
        expect(find.byType(OrgTreeScreen), findsOneWidget);
        await finish(tester);
      });

      testWidgets('OrgTree: đặt lại PIN (hiện một lần) và đổi mã đọc lớp có cảnh báo in lại phiếu', (tester) async {
        await prepare(tester);
        api.handlers['admin.resetPin'] = (c) => {'ma_glv': c.p['ma_glv'], 'pin': '864209'};
        api.handlers['admin.rotateClassKey'] = (c) => {'lop': c.p['lop'], 'code': 'TS2A-ZZZ999'};
        await loadOrg(tester);
        await pumpPushed(tester, const OrgTreeScreen(), e.value);

        await tapVisible(tester, find.byKey(const ValueKey('glv-GLV02')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('glv-reset')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('confirm-ok')));
        await settle(tester);
        expect(api.callsOf('admin.resetPin').single.p, {'ma_glv': 'GLV02'});
        expect(find.text('864 209'), findsOneWidget);
        await tapVisible(tester, find.byKey(const ValueKey('setup-done')));
        await settle(tester);

        await tapVisible(tester, find.byKey(const ValueKey('lop-TS2A')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('class-rotate')));
        await settle(tester);
        expect(find.textContaining('in lại phiếu'), findsWidgets);
        await tester.tap(find.byKey(const ValueKey('confirm-ok')));
        await settle(tester);
        expect(api.callsOf('admin.rotateClassKey').single.p, {'lop': 'TS2A'});
        expect(find.text('TS2A-ZZZ999'), findsOneWidget);
        await tester.tap(find.text('Tôi đã ghi lại'));
        await settle(tester);
        await finish(tester);
      });

      testWidgets('OrgTree: tạo lớp mới hiện mã lớp MALOP-MADOC', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        await pumpPushed(tester, const OrgTreeScreen(), e.value);
        await tester.tap(find.byKey(const ValueKey('org-add')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('add-lop')));
        await settle(tester);
        await tester.enterText(find.byKey(const ValueKey('f-ma_lop')), 'ts2c');
        await tester.enterText(find.byKey(const ValueKey('f-ten_lop')), 'Thêm Sức 2C');
        await tester.tap(find.byKey(const ValueKey('f-ma_khoi')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('pick-TS')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('form-save')));
        await settle(tester);
        final row = (api.callsOf('admin.upsert').single.p['rows'] as List).single as Map;
        expect(row['ma_lop'], 'TS2C');
        expect(row['ma_khoi'], 'TS');
        expect(row['level_id'], 'cap2');
        expect(find.text('TS2C-ABC123'), findsOneWidget);
        await tester.tap(find.text('Tôi đã ghi lại'));
        await settle(tester);
        expect(find.byType(OrgTreeScreen), findsOneWidget);
        await finish(tester);
      });

      testWidgets('StudentImport: dán TSV → xem trước → nhập; cấp lại mã cá nhân', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        await pumpPhone(tester, const StudentImportScreen(lop: 'TS2B'), size: e.value);
        await tester.enterText(
          find.byKey(const ValueKey('import-paste')),
          'Tên thánh\tHọ tên\tNăm sinh\tPhụ huynh\tĐiện thoại\n'
          'Maria\tLê Thị Hoa\t2016\tGiuse Lê Văn Tư\t0912 345 678\n'
          'Phêrô\tTrần Văn Nam\t20x6\t\t\n'
          'Anna\tPhạm Ngọc Lan\t2015\tMaria Phạm\t0987.654.321\n',
        );
        await tester.tap(find.byKey(const ValueKey('import-preview')));
        await settle(tester);
        await reveal(tester, find.text('Xem trước: 3 dòng · 2 hợp lệ'));
        await reveal(tester, find.textContaining('Năm sinh chưa đúng'));
        expect(find.textContaining('Năm sinh chưa đúng'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('import-go')));
        await settle(tester);
        final call = api.callsOf('admin.importStudents').single;
        expect(call.p['lop'], 'TS2B');
        expect(call.p['rows'], [
          {'tenThanh': 'Maria', 'hoTen': 'Lê Thị Hoa', 'namSinh': '2016', 'phTen': 'Giuse Lê Văn Tư', 'phDt': '0912345678'},
          {'tenThanh': 'Anna', 'hoTen': 'Phạm Ngọc Lan', 'namSinh': '2015', 'phTen': 'Maria Phạm', 'phDt': '0987654321'},
        ]);
        await reveal(tester, find.text('Đã thêm 2 em vào lớp TS2B'));
        expect(find.text('Đã thêm 2 em vào lớp TS2B'), findsOneWidget);
        expect(find.textContaining('SECRETCODE'), findsNothing, reason: 'không hiện mã cá nhân');
        expectNothingStored(['SECRETCODE00', 'SECRETCODE01']);

        await tapVisible(tester, find.byKey(const ValueKey('regen-HS0011')));
        await tapVisible(tester, find.byKey(const ValueKey('regen-go')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('confirm-ok')));
        await settle(tester);
        expect(api.callsOf('admin.genCodes').single.p, {
          'ma_hs': ['HS0011']
        });
        expectNothingStored(['NEWCODE00000']);
        await finish(tester);
      });

      testWidgets('Eligibility (#33): "Đủ" / "Cần xem xét", không có chữ "trượt", xuất PDF có xác nhận', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        await pumpPhone(tester, const EligibilityScreen(lop: 'TS2A'), size: e.value);
        expect(find.text('Đủ'), findsWidgets);
        expect(find.text('Cần xem xét'), findsWidgets);
        expect(find.textContaining('trượt'), findsNothing);
        expect(find.textContaining('Trượt'), findsNothing);
        for (final m in ['sundays', 'none']) {
          await tester.tap(find.byKey(ValueKey('mass-mode-$m')));
          await settle(tester, 2);
          expect(find.textContaining('trượt'), findsNothing);
        }
        await tester.tap(find.byKey(const ValueKey('export-share')));
        await settle(tester);
        expect(find.byKey(const ValueKey('confirm-child-data')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('confirm-export')));
        await pumpUntil(tester, () => exported.isNotEmpty);
        expect(exported.single.how, 'sharePdf');
        expect(isPdf(exported.single.bytes), isTrue);
        await finish(tester);
      });

      testWidgets('RegistryExport (#34): CSV có BOM, xác nhận "dữ liệu trẻ em" trước khi chia sẻ', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        await pumpPhone(tester, const RegistryExportScreen(), size: e.value);
        await reveal(tester, find.byKey(const ValueKey('registry-count')));
        expect(find.text('Sẽ xuất 25 em.'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('registry-csv')));
        await settle(tester);
        expect(find.text('Tệp chứa dữ liệu trẻ em'), findsOneWidget);
        await tester.tap(find.text('Huỷ'));
        await settle(tester);
        expect(exported, isEmpty, reason: 'huỷ thì không xuất');

        await tester.tap(find.byKey(const ValueKey('registry-csv')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('confirm-export')));
        await pumpUntil(tester, () => exported.isNotEmpty);
        await settle(tester);
        final f = exported.single;
        expect(f.how, 'shareFile:text/csv');
        expect(f.name, endsWith('.csv'));
        expect(f.bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
        final text = utf8.decode(f.bytes.sublist(3));
        expect(text, contains('Họ tên'));
        expect(text, contains('Nguyễn Thị An'));
        expect(text, isNot(contains('TABP5FP9V37E')));

        await tester.tap(find.byKey(const ValueKey('registry-pdf')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('confirm-export')));
        await pumpUntil(tester, () => exported.length > 1);
        expect(isPdf(exported.last.bytes), isTrue);
        await finish(tester);
      });

      testWidgets('BulletinEditor (#36): kiểm link ảnh, đăng tin bằng upsert BangTin', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        await pumpPushed(tester, const BulletinEditorScreen(), e.value);
        await tester.enterText(find.byKey(const ValueKey('bulletin-title')), 'Họp phụ huynh khối Xưng Tội');
        await tester.enterText(find.byKey(const ValueKey('bulletin-body')), 'Sau Thánh Lễ thiếu nhi Chúa Nhật.');
        await tapVisible(tester, find.byKey(const ValueKey('bulletin-pin')));
        await reveal(tester, find.byKey(const ValueKey('bulletin-image')));
        await tester.enterText(find.byKey(const ValueKey('bulletin-image')), 'ftp://anh.jpg');
        await tester.tap(find.byKey(const ValueKey('bulletin-save')));
        await settle(tester);
        expect(api.callsOf('admin.upsert'), isEmpty);
        expect(find.text('Dán đường dẫn bắt đầu bằng https://'), findsOneWidget);

        await tester.enterText(find.byKey(const ValueKey('bulletin-image')), 'https://facebook.com/giaoxu/photo/1');
        await tester.tap(find.byKey(const ValueKey('bulletin-save')));
        await settle(tester);
        final up = api.callsOf('admin.upsert').single;
        expect(up.p['tab'], 'BangTin');
        final row = (up.p['rows'] as List).single as Map;
        expect(row['tieu_de'], 'Họp phụ huynh khối Xưng Tội');
        expect(row['noi_dung'], 'Sau Thánh Lễ thiếu nhi Chúa Nhật.');
        expect(row['pham_vi'], 'all');
        expect(row['ngay'], '2026-10-13');
        expect(row['het_han'], '2026-10-27');
        expect(row['ghim'], true);
        expect(row['anh'], 'https://facebook.com/giaoxu/photo/1');
        expect(row['tac_gia'], 'ADMIN1');
        expect(row.containsKey('id'), isFalse, reason: 'tin mới để máy chủ sinh id');
        expect(find.byType(BulletinEditorScreen), findsNothing);
        await finish(tester);
      });

      testWidgets('BatchCertificates (#35): PDF nhiều trang sinh được, bắt đầu %PDF', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        await pumpPhone(tester, const BatchCertificatesScreen(lop: 'TS2A'), size: e.value);
        expect(find.text('In 9 tờ'), findsOneWidget);
        await tapVisible(tester, find.byKey(const ValueKey('cert-eligible')));
        await settle(tester, 2);
        expect(find.text('In 3 tờ'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('export-print')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('confirm-export')));
        await pumpUntil(tester, () => exported.isNotEmpty);
        expect(exported.single.how, 'printPdf');
        expect(isPdf(exported.single.bytes), isTrue);
        expect(latin1.decode(exported.single.bytes, allowInvalid: true), contains('/Count 3'));
        await finish(tester);
      });

      testWidgets('Phiếu liên kết (#48, GLV): tải mã, in PDF, mã không lưu xuống máy và bị xoá sau khi in', (tester) async {
        await prepare(tester, admin: false);
        await pumpPhone(tester, const LinkSlipsScreen(), size: e.value);
        await tester.tap(find.text('Tải mã của lớp'));
        await settle(tester);
        expect(api.callsOf('teacher.linkSlips').single.p, {'lop': 'TS2A'});
        expect(find.byKey(const ValueKey('slips-ready')), findsOneWidget);
        expect(find.text('Sẵn sàng in 3 phiếu'), findsOneWidget);
        expect(find.textContaining('TABP'), findsNothing, reason: 'không hiện mã cá nhân trên màn');
        expectNothingStored(['TABP5FP9V37E', 'EQA9BP5GD8H1']);

        await tester.tap(find.byKey(const ValueKey('slips-print')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('confirm-export')));
        await pumpUntil(tester, () => exported.isNotEmpty);
        await settle(tester, 3);
        expect(exported.single.how, 'printPdf');
        expect(isPdf(exported.single.bytes), isTrue);
        expect(find.byKey(const ValueKey('slips-cleared')), findsOneWidget);
        expect(find.byKey(const ValueKey('slips-ready')), findsNothing);
        expectNothingStored(['TABP5FP9V37E', 'EQA9BP5GD8H1', '9TGCWCVS1JWN']);
        await finish(tester);
      });

      testWidgets('Lịch năm học & giờ lễ (#32): hiện theo tháng, thêm giờ lễ nhanh', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        await pumpPhone(tester, const SchoolCalendarScreen(), size: e.value);
        expect(find.text('Tháng 9/2026'), findsOneWidget);
        await reveal(tester, find.byKey(const ValueKey('cal-2026-10-18-hoc-TS')));
        expect(find.textContaining('Bài 6'), findsWidgets);

        await pumpPhone(tester, const MassTimesScreen(), size: e.value);
        expect(find.text('Chúa Nhật'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('mass-add')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('day-T7')));
        await tester.enterText(find.byKey(const ValueKey('mass-gio')), '6:15');
        await tester.enterText(find.byKey(const ValueKey('mass-ten')), 'Lễ sáng thứ Bảy');
        await tester.tap(find.byKey(const ValueKey('mass-save')));
        await settle(tester);
        final row = (api.callsOf('admin.upsert').single.p['rows'] as List).single as Map;
        expect(row, {'thu': 'T7', 'gio': '06:15', 'ten': 'Lễ sáng thứ Bảy', 'doi_tuong': '', 'dia_diem': ''});
        await finish(tester);
      });

      testWidgets('cuộn hết mọi màn quản trị: không tràn chữ / tràn khung', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        final screens = <String, Widget>{
          'home': const AdminHomeScreen(),
          'approvals': const ApprovalsScreen(),
          'org': const OrgTreeScreen(),
          'import': const StudentImportScreen(lop: 'TS2A'),
          'calendar': const SchoolCalendarScreen(),
          'calendar-entry': CalendarEntryScreen(initial: Sync.i.admin.org!.lichNamHoc[1]),
          'mass': const MassTimesScreen(),
          'eligibility': const EligibilityScreen(),
          'registry': const RegistryExportScreen(),
          'certs': const BatchCertificatesScreen(),
          'bulletins': const BulletinsScreen(),
          'bulletin-edit': BulletinEditorScreen(initial: Sync.i.admin.org!.bangTin.first),
          'glv-form': GlvFormScreen(initial: Sync.i.admin.org!.glv[2]),
          'lop-form': LopFormScreen(initial: Sync.i.admin.org!.lop[1]),
          'khoi-form': KhoiFormScreen(initial: Sync.i.admin.org!.khoi[1]),
          'setup': const TeacherSetupScreen(maGlv: 'GLV02', tenGlv: 'Phêrô Lê Minh Hùng', pin: '123456'),
          'slips': const LinkSlipsScreen(),
          'door': const ChurchDoorQrScreen(),
          'year-end': const YearEndGuideScreen(),
        };
        for (final entry in screens.entries) {
          await pumpPhone(tester, entry.value, size: e.value);
          await settle(tester, 4);
          for (var i = 0; i < 40; i++) {
            final pos = tester.state<ScrollableState>(_list).position;
            if (pos.pixels >= pos.maxScrollExtent - 1) break;
            await tester.drag(_list, const Offset(0, -400));
            await tester.pump(const Duration(milliseconds: 200));
          }
          expect(tester.takeException(), isNull, reason: entry.key);
        }
        await finish(tester);
      });

      testWidgets('QR cửa nhà thờ (#20b) & hướng dẫn cuối năm (không có nút xoá)', (tester) async {
        await prepare(tester);
        await loadOrg(tester);
        await pumpPhone(tester, const ChurchDoorQrScreen(), size: e.value);
        expect(find.byType(QrView), findsNothing);
        await reveal(tester, find.byKey(const ValueKey('door-code')));
        await tester.enterText(find.byKey(const ValueKey('door-code')), 'HGL1|M|202610|aB3_-x');
        await settle(tester, 2);
        await reveal(tester, find.byType(QrView));
        expect(tester.widget<QrView>(find.byType(QrView)).data, 'HGL1|M|202610|aB3_-x');

        await pumpPhone(tester, const YearEndGuideScreen(), size: e.value);
        await reveal(tester, find.textContaining('xac_nhan_xoa'));
        expect(find.widgetWithText(FilledButton, 'Xoá'), findsNothing);
        expect(find.textContaining('xac_nhan_xoa'), findsOneWidget);
        await finish(tester);
      });
    });
  }
}
