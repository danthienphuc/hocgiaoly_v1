import 'package:flutter/foundation.dart';

import 'sync.dart';

/// Quản trị xứ đoàn: gọi thẳng máy chủ (cần mạng), dữ liệu tổng [org] CHỈ giữ trong bộ nhớ (không lưu xuống máy).
class AdminRepo extends ChangeNotifier implements AdminData {
  AdminRepo(this._host);
  final SyncHost _host;
  OrgData? _org;

  @override
  OrgData? get org => _org;

  Future<Map<String, dynamic>> _call(String action, [Map<String, dynamic> p = const {}]) async {
    final server = _host.deviceServer;
    if (server == null) throw SyncError.notConfigured;
    if (!_host.auth.isAdmin) throw const SyncError(ErrCode.forbidden, 'Chức năng này chỉ dành cho admin xứ đoàn.');
    final r = await _host.post(server, action, p, withToken: true);
    return r.map;
  }

  @override
  Future<OrgData> pull() async {
    final d = await _call(Act.adminPull);
    _org = OrgData.fromJson(d, pulledAt: _host.now());
    notifyListeners();
    return _org!;
  }

  @override
  Future<Map<String, dynamic>> upsert(String tab, List<Map<String, dynamic>> rows) => _call(Act.adminUpsert, {'tab': tab, 'rows': rows});

  @override
  Future<int> delete(String tab, List<Object> keys) async {
    final d = await _call(Act.adminDelete, {'tab': tab, 'keys': keys});
    return (d['deleted'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<Map<String, dynamic>> importStudents(String lop, List<Map<String, dynamic>> rows) =>
      _call(Act.adminImportStudents, {'lop': lop, 'rows': rows});

  @override
  Future<List<Map<String, dynamic>>> genCodes(List<String> maHs) async {
    final d = await _call(Act.adminGenCodes, {'ma_hs': maHs});
    return (d['codes'] is List ? d['codes'] as List : const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Future<String> rotateClassKey(String lop) async => '${(await _call(Act.adminRotateClassKey, {'lop': lop}))['code']}';

  @override
  Future<String> resetPin(String maGlv) async => '${(await _call(Act.adminResetPin, {'ma_glv': maGlv}))['pin']}';

  @override
  Future<String> rebuild() async => '${(await _call(Act.adminRebuild))['result']}';

  @override
  Future<Map<String, dynamic>> health() => _call(Act.adminHealth);

  @override
  Future<List<String>> makeViews() async {
    final d = await _call(Act.adminMakeViews);
    return (d['views'] is List ? d['views'] as List : const []).map((e) => '$e').toList();
  }

  @override
  void clear() {
    _org = null;
    notifyListeners();
  }
}
