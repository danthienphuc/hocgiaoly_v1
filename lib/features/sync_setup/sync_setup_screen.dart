import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/sync/sync.dart';
import '../../ui/qr_scan.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// Kết nối máy này với máy chủ giáo xứ (Web App Apps Script): dán URL hoặc quét QR cài máy → kiểm tra (ping)
/// → hiện tên giáo xứ, năm học → lưu. Dùng cho máy giáo lý viên / admin.
///
/// Trả về `true` qua Navigator.pop khi đã lưu.
class SyncSetupScreen extends StatefulWidget {
  /// Mã QR cài máy đã quét trước đó (HGL1|G|…) — điền sẵn URL và mã GLV.
  final LinkPayload? initial;

  /// Nguồn quét giả trong test.
  final ScanSource? scanSource;
  const SyncSetupScreen({super.key, this.initial, this.scanSource});

  @override
  State<SyncSetupScreen> createState() => _SyncSetupScreenState();
}

class _SyncSetupScreenState extends State<SyncSetupScreen> {
  late final TextEditingController _url;
  bool _busy = false;
  String? _error;
  PingInfo? _found;
  String? _foundUrl;
  String? _maGlv;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _maGlv = init?.maGlv ?? Sync.i.config?.maGlvHint;
    _url = TextEditingController(text: init?.server ?? Sync.i.config?.server ?? (Sync.devApi.isEmpty ? '' : Sync.devApi));
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    final t = d?.text?.trim();
    if (t == null || t.isEmpty) return;
    final payload = LinkPayload.parse(t);
    setState(() {
      if (payload?.kind == LinkKind.teacherSetup) {
        _url.text = payload!.server!;
        _maGlv = payload.maGlv;
      } else {
        _url.text = t;
      }
      _found = null;
      _error = null;
    });
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => QrScanPage(
        title: 'Quét mã cài máy',
        hint: 'Đưa mã QR "Cài máy giáo lý viên" do admin gửi vào khung',
        source: widget.scanSource,
        accept: (c) => LinkPayload.parse(c) != null,
      ),
    ));
    if (!mounted || code == null) return;
    final p = LinkPayload.parse(code);
    if (p == null) return;
    if (p.kind == LinkKind.link) {
      setState(() => _error = 'Đây là phiếu liên kết của học sinh — hãy dùng trong Khu phụ huynh → "Lớp của con".');
      return;
    }
    if (p.kind != LinkKind.teacherSetup) {
      setState(() => _error = 'Mã này không dùng để kết nối máy chủ. Hãy quét mã "Cài máy giáo lý viên".');
      return;
    }
    setState(() {
      _url.text = p.server!;
      _maGlv = p.maGlv;
      _error = null;
      _found = null;
    });
    await _check();
  }

  Future<void> _check() async {
    final String server;
    try {
      server = Sync.normalizeServer(_url.text);
    } on FormatException catch (e) {
      setState(() {
        _error = e.message;
        _found = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _found = null;
    });
    try {
      final info = await Sync.i.ping(server);
      if (!mounted) return;
      setState(() {
        _found = info;
        _foundUrl = server;
      });
    } on SyncError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final info = _found, url = _foundUrl;
    if (info == null || url == null) return;
    await Sync.i.configure(url, info, maGlvHint: _maGlv);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã kết nối ${info.tenXu}.')));
    if (Navigator.of(context).canPop()) Navigator.of(context).pop(true);
  }

  Future<void> _disconnect() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ngắt kết nối máy chủ?'),
        content: const Text('Giáo lý viên trên máy này sẽ bị đăng xuất, dữ liệu lớp và các thay đổi chưa gửi sẽ bị xoá khỏi máy.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Thôi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ngắt kết nối')),
        ],
      ),
    );
    if (ok != true) return;
    await Sync.i.disconnect();
    if (mounted) setState(() => _found = null);
  }

  bool get _needsUpdate {
    final min = _found?.appToiThieu ?? '';
    if (min.isEmpty) return false;
    List<int> v(String s) => s.split('.').map((x) => int.tryParse(x) ?? 0).toList();
    final a = v(kAppVersion), b = v(min);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x < y;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final cfg = Sync.i.config;
    final text = Theme.of(context).textTheme;
    return AppPage(
      title: 'Kết nối máy chủ giáo xứ',
      children: [
        if (cfg != null) ...[
          _Card(
            emoji: '⛪',
            title: cfg.tenXu.isEmpty ? 'Đã kết nối' : cfg.tenXu,
            lines: [if (cfg.namHoc.isNotEmpty) 'Năm học ${cfg.namHoc}', _short(cfg.server)],
            color: AppColors.leaf,
            trailing: TextButton(onPressed: _disconnect, child: const Text('Ngắt kết nối')),
          ),
          const SizedBox(height: 16),
          Text('Đổi sang máy chủ khác', style: text.titleMedium),
          const SizedBox(height: 6),
        ],
        Text(
          'Dán URL Web App do admin xứ đoàn gửi (bắt đầu bằng https://script.google.com/macros/s/… và kết thúc bằng /exec), '
          'hoặc quét mã QR "Cài máy giáo lý viên".',
          style: text.bodyMedium,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _url,
          minLines: 1,
          maxLines: 3,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: 'URL Web App',
            hintText: 'https://script.google.com/macros/s/…/exec',
            suffixIcon: IconButton(tooltip: 'Dán', onPressed: _paste, icon: const Icon(Icons.content_paste_rounded)),
          ),
          onChanged: (_) {
            if (_found != null || _error != null) {
              setState(() {
                _found = null;
                _error = null;
              });
            }
          },
        ),
        if (_maGlv != null) ...[
          const SizedBox(height: 8),
          Text('Mã giáo lý viên: $_maGlv', style: text.bodyMedium),
        ],
        const SizedBox(height: 14),
        BigButton(_busy ? 'Đang kiểm tra…' : 'Kiểm tra kết nối', emoji: '🔌', onPressed: _busy ? null : _check),
        const SizedBox(height: 10),
        BigButton('Quét mã QR cài máy', emoji: '📷', outlined: true, onPressed: _busy ? null : _scan),
        if (_error != null) ...[
          const SizedBox(height: 16),
          _Card(emoji: '⚠️', title: 'Chưa kết nối được', lines: [_error!], color: AppColors.rose),
        ],
        if (_found != null) ...[
          const SizedBox(height: 16),
          _Card(
            emoji: '✅',
            title: _found!.tenXu.isEmpty ? 'Đã tìm thấy máy chủ' : _found!.tenXu,
            lines: [
              if (_found!.namHoc.isNotEmpty) 'Năm học ${_found!.namHoc}',
              if (_needsUpdate) 'App cần cập nhật lên phiên bản ${_found!.appToiThieu} để gửi dữ liệu.',
            ],
            color: AppColors.leaf,
          ),
          const SizedBox(height: 12),
          BigButton('Lưu và dùng máy chủ này', emoji: '💾', onPressed: _save),
        ],
      ],
    );
  }

  static String _short(String url) {
    final u = Uri.tryParse(url);
    if (u == null) return url;
    final p = u.path;
    return p.length > 28 ? '${u.host}…${p.substring(p.length - 14)}' : '${u.host}$p';
  }
}

class _Card extends StatelessWidget {
  final String emoji;
  final String title;
  final List<String> lines;
  final Color color;
  final Widget? trailing;
  const _Card({required this.emoji, required this.title, required this.lines, required this.color, this.trailing});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(AppSpace.radiusSm),
          border: Border.all(color: color.withValues(alpha: .35)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              for (final l in lines) ...[const SizedBox(height: 2), Text(l, style: Theme.of(context).textTheme.bodyMedium)],
              if (trailing != null) Align(alignment: Alignment.centerRight, child: trailing!),
            ]),
          ),
        ]),
      );
}
