import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_state.dart';
import '../../core/notifications.dart';
import '../../ui/widgets.dart';
import '../settings/settings_widgets.dart';
import 'privacy.dart';

/// Sao lưu / khôi phục dạng đơn giản (#52): toàn bộ dữ liệu app (khoá 'app' và 'progress_*')
/// thành một chuỗi JSON. Không gửi đi đâu — phụ huynh tự sao chép và cất giữ.
///
/// Riêng tư:
/// - Không xuất mã PIN phụ huynh (khi khôi phục giữ mã PIN đang dùng trên máy).
/// - Hồ sơ 🔥: không xuất nhật ký, ý nguyện, khoá nhật ký và dữ liệu tự do của tính năng;
///   khi khôi phục trên cùng máy, các phần này được giữ nguyên.
class BackupData {
  final Map<String, dynamic> app;
  final Map<String, Map<String, dynamic>> progress;
  final Set<String> privateOmitted;
  final DateTime? exportedAt;
  const BackupData({required this.app, required this.progress, required this.privateOmitted, this.exportedAt});

  List<Map<String, dynamic>> get profiles =>
      (app['profiles'] as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  List<String> get profileNames => [
        for (final p in profiles) (p['name'] ?? '').toString().trim().isEmpty ? '(chưa đặt tên)' : p['name'].toString(),
      ];
}

class Backup {
  static const format = 'hocgiaoly-backup';
  static const version = 1;

  /// Xuất dữ liệu hiện có trong [prefs] thành chuỗi JSON.
  static String export(SharedPreferences prefs, {DateTime? now}) {
    final raw = prefs.getString('app');
    final app = raw == null ? <String, dynamic>{} : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    app.remove('pin');
    final profiles = (app['profiles'] as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final teenIds = <String>{};
    for (final p in profiles) {
      if (isTeenGroupName(p['ageGroup'])) {
        teenIds.add(p['id'].toString());
        p.remove('journalPin');
      }
    }
    app['profiles'] = profiles;

    final data = <String, dynamic>{'app': app};
    for (final key in prefs.getKeys()) {
      if (!key.startsWith('progress_')) continue;
      final v = prefs.getString(key);
      if (v == null) continue;
      try {
        final m = Map<String, dynamic>.from(jsonDecode(v) as Map);
        final id = key.substring('progress_'.length);
        if (teenIds.contains(id)) m.removeWhere((k, _) => !teenShareableProgressKeys.contains(k));
        data[key] = m;
      } catch (_) {
        // Bỏ qua bản ghi hỏng thay vì làm hỏng cả bản sao lưu.
      }
    }
    return jsonEncode({
      'format': format,
      'version': version,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'privateOmitted': teenIds.toList(),
      'data': data,
    });
  }

  /// Đọc và kiểm tra một bản sao lưu. Ném [FormatException] (thông điệp tiếng Việt) nếu không hợp lệ.
  static BackupData parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) throw const FormatException('Chưa có nội dung sao lưu.');
    Object? j;
    try {
      j = jsonDecode(text);
    } catch (_) {
      throw const FormatException('Đoạn văn bản không phải bản sao lưu của Học Giáo Lý (sai định dạng).');
    }
    if (j is! Map || j['format'] != format) {
      throw const FormatException('Đây không phải bản sao lưu của Học Giáo Lý.');
    }
    final data = j['data'];
    if (data is! Map || data['app'] is! Map) throw const FormatException('Bản sao lưu thiếu dữ liệu.');
    final app = Map<String, dynamic>.from(data['app'] as Map);
    final profiles = app['profiles'];
    if (profiles is! List) throw const FormatException('Bản sao lưu không có hồ sơ nào.');
    final ids = <String>{};
    for (final p in profiles) {
      if (p is! Map || p['id'] is! String || (p['id'] as String).isEmpty) {
        throw const FormatException('Một hồ sơ trong bản sao lưu bị hỏng.');
      }
      ids.add(p['id'] as String);
    }
    final progress = <String, Map<String, dynamic>>{};
    for (final e in data.entries) {
      final k = e.key.toString();
      if (!k.startsWith('progress_') || e.value is! Map) continue;
      final id = k.substring('progress_'.length);
      if (ids.contains(id)) progress[id] = Map<String, dynamic>.from(e.value as Map);
    }
    return BackupData(
      app: app,
      progress: progress,
      privateOmitted: (j['privateOmitted'] as List? ?? const []).map((e) => e.toString()).toSet(),
      exportedAt: DateTime.tryParse(j['exportedAt']?.toString() ?? ''),
    );
  }

  /// Ghi bản sao lưu vào [prefs] (thay thế dữ liệu hiện có) rồi nạp lại trạng thái app.
  ///
  /// Mọi thao tác ghi cập nhật bộ nhớ đệm của SharedPreferences ngay lập tức, nên nạp lại AppState
  /// trước khi chờ ghi xuống đĩa — không để lần lưu tự động đang chờ ghi đè dữ liệu cũ lên.
  static Future<void> restore(SharedPreferences prefs, BackupData b) async {
    // Chờ lần lưu tự động đang chạy (nếu có) xong trước khi thay danh sách hồ sơ.
    await AppState.i.save();
    Map<String, dynamic>? decode(String? s) {
      if (s == null) return null;
      try {
        return Map<String, dynamic>.from(jsonDecode(s) as Map);
      } catch (_) {
        return null;
      }
    }

    final currentApp = decode(prefs.getString('app'));
    final currentProfiles = {
      for (final p in (currentApp?['profiles'] as List? ?? const []))
        if (p is Map) p['id'].toString(): Map<String, dynamic>.from(p),
    };

    final app = Map<String, dynamic>.from(b.app);
    app['pin'] = currentApp?['pin'];
    final profiles = b.profiles;
    for (final p in profiles) {
      final cur = currentProfiles[p['id']];
      if (isTeenGroupName(p['ageGroup']) && p['journalPin'] == null && cur != null) p['journalPin'] = cur['journalPin'];
    }
    app['profiles'] = profiles;

    final writes = <Future<bool>>[];
    for (final k in prefs.getKeys().where((k) => k.startsWith('progress_')).toList()) {
      final id = k.substring('progress_'.length);
      if (!profiles.any((p) => p['id'] == id)) writes.add(prefs.remove(k));
    }
    for (final p in profiles) {
      final id = p['id'] as String;
      final restored = Map<String, dynamic>.from(b.progress[id] ?? const {});
      if (isTeenGroupName(p['ageGroup'])) {
        // Giữ nguyên phần riêng tư của bạn trẻ đang có trên máy (không có trong bản sao lưu).
        final cur = decode(prefs.getString('progress_$id'));
        if (cur != null) {
          for (final k in teenPrivateProgressKeys) {
            if (!restored.containsKey(k) && cur.containsKey(k)) restored[k] = cur[k];
          }
        }
      }
      writes.add(prefs.setString('progress_$id', jsonEncode(restored)));
    }
    writes.add(prefs.setString('app', jsonEncode(app)));

    await AppState.i.load(prefs: prefs);
    await Future.wait(writes);
  }
}

String _fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Sao chép bản sao lưu vào bộ nhớ tạm.
Future<void> copyBackupToClipboard(BuildContext context) async {
  await AppState.i.save();
  final prefs = await SharedPreferences.getInstance();
  final text = Backup.export(prefs);
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  await showAppSheet<void>(
    context,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Đã sao chép bản sao lưu', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 10),
      Text(
        'Hãy dán vào một ghi chú riêng trong máy hoặc nơi gia đình tự cất giữ. '
        'App không gửi dữ liệu đi đâu cả.',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      const SizedBox(height: 12),
      const InfoNote(
        emoji: '🔒',
        text: 'Bản sao lưu không chứa mã PIN phụ huynh, và không chứa nhật ký, ý nguyện của hồ sơ Môn Đệ 🔥.',
      ),
      const SizedBox(height: 8),
      Text('Dung lượng: ${(text.length / 1024).toStringAsFixed(1)} KB', style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 16),
      Builder(builder: (ctx) => BigButton('Xong', onPressed: () => Navigator.pop(ctx))),
    ]),
  );
}

/// Dán một bản sao lưu để khôi phục (có xác nhận).
Future<void> showRestoreSheet(BuildContext context) async {
  final data = await showAppSheet<BackupData>(context, child: const _RestoreForm());
  if (data == null || !context.mounted) return;
  final when = data.exportedAt == null ? '' : ' (tạo lúc ${_fmtDate(data.exportedAt!.toLocal())})';
  final names = data.profileNames;
  final ok = await confirmDialog(
    context,
    title: 'Khôi phục dữ liệu?',
    message: 'Bản sao lưu$when có ${names.length} hồ sơ: ${names.join(', ')}.\n\n'
        'Toàn bộ hồ sơ và tiến độ hiện có trên máy sẽ được thay bằng bản sao lưu này. '
        'Mã PIN phụ huynh đang dùng được giữ nguyên.',
    confirm: 'Khôi phục',
    destructive: true,
  );
  if (!ok || !context.mounted) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    await Backup.restore(prefs, data);
    unawaited(ReminderService.i.reschedule());
    if (context.mounted) showSnack(context, 'Đã khôi phục ${names.length} hồ sơ.');
  } catch (e) {
    if (context.mounted) showSnack(context, 'Không khôi phục được: $e');
  }
}

class _RestoreForm extends StatefulWidget {
  const _RestoreForm();
  @override
  State<_RestoreForm> createState() => _RestoreFormState();
}

class _RestoreFormState extends State<_RestoreForm> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    final t = d?.text ?? '';
    if (!mounted) return;
    if (t.isEmpty) {
      setState(() => _error = 'Bộ nhớ tạm đang trống.');
      return;
    }
    setState(() {
      _ctrl.text = t;
      _error = null;
    });
  }

  void _check() {
    try {
      final data = Backup.parse(_ctrl.text);
      Navigator.pop(context, data);
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Khôi phục từ bản sao lưu', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Text('Dán đoạn văn bản sao lưu đã cất giữ vào ô dưới đây.', style: Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height: 12),
      TextField(
        controller: _ctrl,
        minLines: 3,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
        decoration: InputDecoration(hintText: '{"format":"hocgiaoly-backup", …}', errorText: _error, errorMaxLines: 3),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
      ),
      const SizedBox(height: 12),
      BigButton('Dán từ bộ nhớ tạm', emoji: '📋', outlined: true, onPressed: _paste),
      const SizedBox(height: 10),
      BigButton('Kiểm tra & khôi phục', emoji: '♻️', onPressed: _check),
    ]);
  }
}
