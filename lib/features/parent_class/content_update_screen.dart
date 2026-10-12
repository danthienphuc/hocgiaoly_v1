// #49 Cập nhật nội dung (khu phụ huynh): bật/tắt, địa chỉ (jsDelivr), "Tự động" hoặc "Chỉ khi tôi bấm", kiểm tra ngay,
// gỡ bản cập nhật. Nội dung mới chỉ được dùng từ lần mở app sau (lib/core/ota/content_updater.dart).
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/ota/content_updater.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../settings/settings_widgets.dart';
import 'family_common.dart';

String otaSummary(ContentUpdater u) {
  final s = u.settings;
  final v = u.installedVersion;
  final using = v == null ? 'Đang dùng nội dung trong app' : 'Đang có bản cập nhật $v';
  if (!s.enabled) return '$using · tắt';
  return '$using · ${s.manualOnly ? 'chỉ khi bấm' : 'tự động'}';
}

class ContentUpdateScreen extends StatefulWidget {
  final ContentUpdater? updater;
  const ContentUpdateScreen({super.key, this.updater});
  @override
  State<ContentUpdateScreen> createState() => _ContentUpdateScreenState();
}

class _ContentUpdateScreenState extends State<ContentUpdateScreen> {
  ContentUpdater get _u => widget.updater ?? ContentUpdater.i;
  final _url = TextEditingController();

  @override
  void initState() {
    super.initState();
    _u.init().then((_) {
      if (mounted) setState(() => _url.text = _u.settings.url);
    });
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_url.text.trim() != _u.settings.url) await _u.updateSettings(url: _url.text);
    await _u.check(manual: true);
  }

  Future<void> _uninstall() async {
    final ok = await confirmDialog(context,
        title: 'Gỡ bản cập nhật nội dung?',
        message: 'Lần mở app sau sẽ dùng lại nội dung có sẵn trong app. Tiến độ học của các con không bị ảnh hưởng.',
        confirm: 'Gỡ');
    if (!ok) return;
    await _u.uninstall();
    if (mounted) showSnack(context, 'Đã gỡ. Nội dung gốc được dùng từ lần mở app sau.');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: _u,
      builder: (context, _) {
        final s = _u.settings;
        final r = _u.lastResult;
        final installed = _u.installedVersion;
        return AppPage(
          title: 'Cập nhật nội dung',
          children: [
            const InfoNote(
              emoji: '📦',
              text:
                  'Bài học, kinh, câu nhắc… có thể được sửa lỗi và bổ sung mà không cần cập nhật app. App chỉ tải nội dung công khai, '
                  'kiểm tra kỹ (mã kiểm sha256, mọi bài cũ còn nguyên) rồi dùng từ lần mở app sau. Không gửi dữ liệu nào của gia đình.',
            ),
            const SizedBox(height: 12),
            SettingsCard(children: [
              SettingsSwitch(
                key: const ValueKey('ota-enabled'),
                emoji: '🔄',
                title: 'Cập nhật nội dung qua mạng',
                subtitle: installed == null ? 'Đang dùng nội dung có sẵn trong app' : 'Đang có bản cập nhật $installed',
                value: s.enabled,
                onChanged: (v) => _u.updateSettings(enabled: v),
              ),
            ]),
            AnimatedSize(
              duration: familyMotionOff(context) ? Duration.zero : const Duration(milliseconds: 220),
              alignment: Alignment.topCenter,
              child: !s.enabled
                  ? const SizedBox(width: double.infinity)
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const SectionTitle('Địa chỉ cập nhật', emoji: '🌐'),
                      TextField(
                        key: const ValueKey('ota-url'),
                        controller: _url,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        decoration: const InputDecoration(hintText: ContentUpdater.urlHint),
                        onSubmitted: (v) => _u.updateSettings(url: v),
                      ),
                      const SizedBox(height: 6),
                      Text('Thư mục chứa manifest.json do ban giáo lý phát hành (tool/make_ota_manifest.py).',
                          style: softText(context)),
                      const SectionTitle('Khi nào kiểm tra', emoji: '⏱️'),
                      SettingsCard(children: [
                        SelectTile(
                          key: const ValueKey('ota-auto'),
                          emoji: '🌤️',
                          title: 'Tự động',
                          subtitle: 'Khi mở app, tối đa 1 lần mỗi ngày',
                          selected: !s.manualOnly,
                          onTap: () => _u.updateSettings(manualOnly: false),
                        ),
                        SelectTile(
                          key: const ValueKey('ota-manual'),
                          emoji: '👆',
                          title: 'Chỉ khi tôi bấm',
                          subtitle: 'Tiết kiệm dữ liệu di động',
                          selected: s.manualOnly,
                          onTap: () => _u.updateSettings(manualOnly: true),
                        ),
                      ]),
                      const SizedBox(height: 16),
                      BigButton(
                        _u.checking ? 'Đang kiểm tra…' : 'Kiểm tra ngay',
                        key: const ValueKey('ota-check'),
                        emoji: '🔎',
                        onPressed: _u.checking ? null : _check,
                      ),
                      if (_u.checking)
                        const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
                      if (r != null) ...[
                        const SizedBox(height: 12),
                        InfoNote(
                          key: const ValueKey('ota-result'),
                          emoji: switch (r.status) {
                            OtaStatus.updated => '✅',
                            OtaStatus.upToDate => '👍',
                            OtaStatus.rejected => '🛡️',
                            _ => '⚠️',
                          },
                          color: r.ok ? AppColors.leaf : AppColors.rose,
                          text: r.message,
                        ).animate().fadeIn(duration: familyMotionOff(context) ? 1.ms : 250.ms),
                      ],
                    ]),
            ),
            if (installed != null) ...[
              const SizedBox(height: 16),
              Text('Bản cập nhật $installed: ${_u.installedFiles.keys.join(', ')}', style: t.bodyMedium),
              const SizedBox(height: 8),
              BigButton('Gỡ bản cập nhật',
                  key: const ValueKey('ota-uninstall'), emoji: '↩️', outlined: true, onPressed: _uninstall),
            ],
          ],
        );
      },
    );
  }
}
