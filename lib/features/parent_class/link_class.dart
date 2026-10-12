// #48 Liên kết hồ sơ con ↔ lớp giáo lý: quét QR trên phiếu liên kết hoặc nhập tay (URL máy chủ, mã lớp, mã cá nhân).
// Mã cá nhân CHỈ lưu trong hồ sơ con trên máy này. Sau khi liên kết: hỏi một lần bật lời nhắc của giáo xứ,
// đề nghị điền ngày lãnh bí tích của lớp (phụ huynh xác nhận). Có huỷ liên kết.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/notifications.dart';
import '../../core/profile.dart';
import '../../core/sync/sync.dart';
import '../../ui/anim/effects.dart';
import '../../ui/qr_scan.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../settings/reminder_settings.dart';
import '../settings/settings_widgets.dart';
import 'basket_reporter.dart';
import 'family_common.dart';
import 'my_class.dart';

/// Ngày lãnh bí tích của lớp (`ngay_bi_tich`) khác ngày trong hồ sơ con → gợi ý điền (yyyy-mm-dd), null nếu không cần.
String? sacramentSuggestion(ChildProfile p, MyClassView v, DateTime today) {
  final raw = v.snap.lop.ngayBiTich.trim();
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw);
  if (m == null) return null;
  final d = DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  if (d.isBefore(dateOnly(today))) return null;
  final s = ymd(d);
  return s == p.sacramentDate ? null : s;
}

/// Điền ngày lãnh bí tích từ lớp vào hồ sơ (sau khi phụ huynh xác nhận). Trả về true nếu đã điền.
Future<bool> confirmSacramentDate(BuildContext context, ChildProfile p, String date) async {
  final d = parseYmd(date);
  final ok = await confirmDialog(
    context,
    title: 'Điền ngày lãnh bí tích?',
    message: 'Lớp của ${p.name.isEmpty ? 'con' : p.name} lãnh bí tích ngày ${dmy(d)}. '
        'Điền vào hồ sơ để app đếm ngược và nhắc cả nhà chuẩn bị (30 · 7 · 1 ngày trước).'
        '${(p.sacramentDate ?? '').isEmpty ? '' : '\n\nNgày đang có trong hồ sơ: ${ymdShort(p.sacramentDate!)}/${p.sacramentDate!.substring(0, 4)}.'}',
    confirm: 'Điền ngày',
    cancel: 'Không',
  );
  if (!ok) return false;
  p.sacramentDate = date;
  AppState.i.updateProfile(p);
  unawaited(ReminderService.i.reschedule());
  if (context.mounted) showSnack(context, 'Đã điền ngày ${dmy(d)} vào hồ sơ.');
  return true;
}

/// Hỏi MỘT LẦN sau khi liên kết: bật các lời nhắc của giáo xứ (giờ lễ, học bài, lễ buộc, mùa phụng vụ).
Future<void> askParishReminders(BuildContext context, ChildProfile p) async {
  final r = p.reminders;
  if (r.massTimes && r.classPrep && r.holyDays && r.seasonal) return;
  final yes = await showAppSheet<bool>(
    context,
    child: Builder(
      builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Bật lời nhắc của giáo xứ?', style: Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Vẫn trong giới hạn ${r.maxPerDay} lời nhắc mỗi ngày, không nhắc trong giờ yên lặng.',
            style: softText(ctx)),
        const SizedBox(height: 12),
        for (final (e, t) in const [
          ('🕰️', 'Giờ lễ Chúa Nhật và lễ buộc của giáo xứ'),
          ('🎒', 'Tối trước buổi học: “Mai con học Bài…” + 2 câu ôn'),
          ('✨', 'Lễ trọng, lễ buộc'),
          ('🕯️', 'Mùa Vọng, Lễ Tro, Tuần Thánh'),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Text(e, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(child: Text(t, style: Theme.of(ctx).textTheme.bodyLarge)),
            ]),
          ),
        const SizedBox(height: 16),
        BigButton('Bật lời nhắc',
            key: const ValueKey('link-reminders-yes'), emoji: '🔔', onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 8),
        BigButton('Để sau',
            key: const ValueKey('link-reminders-no'), outlined: true, onPressed: () => Navigator.pop(ctx, false)),
      ]),
    ),
  );
  if (yes != true) return;
  r
    ..massTimes = true
    ..classPrep = true
    ..holyDays = true
    ..seasonal = true;
  AppState.i.updateProfile(p);
  unawaited(ReminderService.i.reschedule());
}

/// Gợi ý điền ngày lãnh bí tích từ lớp (#44) — dùng trong khu phụ huynh.
class SacramentSuggestionCard extends StatelessWidget {
  final ChildProfile profile;
  final MyClassView view;
  const SacramentSuggestionCard({super.key, required this.profile, required this.view});

  @override
  Widget build(BuildContext context) {
    final s = sacramentSuggestion(profile, view, AppState.i.today);
    if (s == null) return const SizedBox.shrink();
    final d = parseYmd(s);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TapCard(
        key: const ValueKey('sacrament-suggest'),
        emoji: '🕊️',
        title: 'Lớp lãnh bí tích ngày ${dmy(d)}',
        subtitle: 'Điền vào hồ sơ để đếm ngược cùng con',
        color: AppColors.gold,
        compact: true,
        onTap: () => confirmSacramentDate(context, profile, s),
      ),
    );
  }
}

enum _Mode { choose, scan, manual }

class LinkClassScreen extends StatefulWidget {
  /// Hồ sơ cần liên kết; null = chọn trong màn này.
  final String? profileId;

  /// Phiếu liên kết đã có sẵn (mở app bằng đường dẫn `#link=` trên web).
  final LinkPayload? initial;

  /// Nguồn quét (FakeScanSource trong test).
  final ScanSource? scanSource;
  const LinkClassScreen({super.key, this.profileId, this.initial, this.scanSource});

  @override
  State<LinkClassScreen> createState() => _LinkClassScreenState();
}

class _LinkClassScreenState extends State<LinkClassScreen> {
  String? _pid;
  _Mode _mode = _Mode.choose;
  bool _busy = false;
  String? _error;
  LinkPayload? _initial;
  String? _server;
  final _url = TextEditingController();
  final _code = TextEditingController();
  final _personal = TextEditingController();
  final _paste = TextEditingController();

  @override
  void initState() {
    super.initState();
    _pid = widget.profileId ?? AppState.i.active?.id;
    _initial = widget.initial;
    final servers = knownServers();
    if (servers.isNotEmpty) {
      _server = servers.first;
      _url.text = servers.first;
    }
  }

  @override
  void dispose() {
    _url.dispose();
    _code.dispose();
    _personal.dispose();
    _paste.dispose();
    super.dispose();
  }

  ChildProfile? get _profile => profileById(_pid) ?? (widget.profileId == null ? AppState.i.active : null);

  Future<void> _link(ChildProfile p, LinkPayload payload) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final v = await Sync.i.links.link(p, payload);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _initial = null;
        _mode = _Mode.choose;
      });
      AppState.i.celebrate('🔗', 'Đã liên kết lớp ${v.classInfo.ten}', 'Lớp của ${p.name} ở trong khu phụ huynh.');
      unawaited(ReminderService.i.reschedule());
      await askParishReminders(context, p);
      if (!mounted) return;
      final s = sacramentSuggestion(p, v, AppState.i.today);
      if (s != null) await confirmSacramentDate(context, p, s);
    } on SyncError catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
          if (_mode == _Mode.scan) _mode = _Mode.choose;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Chưa liên kết được. Kiểm tra mạng rồi thử lại.';
          if (_mode == _Mode.scan) _mode = _Mode.choose;
        });
      }
    }
  }

  void _onScanned(ChildProfile p, String code) {
    final payload = LinkPayload.parse(code);
    if (payload == null || payload.kind != LinkKind.link) {
      setState(() => _error = 'Đây không phải mã trên phiếu liên kết lớp giáo lý.');
      return;
    }
    _link(p, payload);
  }

  /// Dán cả mã liên kết (HGL1|L|… hoặc đường dẫn #link=…) → tự điền các ô.
  void _onPaste(String raw) {
    final payload = LinkPayload.parse(raw);
    if (payload == null || payload.kind != LinkKind.link) return;
    setState(() {
      _url.text = payload.server!;
      _server = null;
      _code.text = payload.classCode.toString();
      _personal.text = PersonalCode.display(payload.personalCode!);
      _error = null;
    });
  }

  void _submitManual(ChildProfile p) {
    final pasted = LinkPayload.parse(_paste.text);
    if (pasted != null && pasted.kind == LinkKind.link) {
      _link(p, pasted);
      return;
    }
    final String server;
    try {
      server = Sync.normalizeServer(_url.text);
    } on FormatException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    final cc = ClassCode.parse(_code.text);
    if (cc == null) {
      setState(() => _error = 'Mã lớp có dạng MÃLỚP-MÃĐỌC, ví dụ TS2A-K7M2QX (in trên phiếu).');
      return;
    }
    final personal = PersonalCode.normalize(_personal.text);
    if (personal == null) {
      setState(() => _error = 'Mã cá nhân gồm 12 ký tự chữ và số, ví dụ TABP-5FP9-V37E.');
      return;
    }
    _link(p, LinkPayload.link(server: server, classCode: cc, personalCode: personal));
  }

  Future<void> _unlink(ChildProfile p) async {
    final ok = await confirmDialog(
      context,
      title: 'Huỷ liên kết lớp?',
      message:
          'Hồ sơ của ${p.name} sẽ không còn xem được “Lớp của con”, lịch lớp và bảng tin. Mã cá nhân bị xoá khỏi máy; '
          'muốn liên kết lại cần phiếu liên kết của lớp.',
      confirm: 'Huỷ liên kết',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await Sync.i.links.unlink(p);
    await BasketReporter.i.forget(p);
    unawaited(ReminderService.i.reschedule());
    if (mounted) showSnack(context, 'Đã huỷ liên kết lớp.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppState.i, Sync.i.links]),
      builder: (context, _) {
        final p = _profile;
        if (p == null) {
          return const AppPage(
              title: 'Liên kết lớp', children: [EmptyHint(emoji: '🌱', text: 'Chưa có hồ sơ nào trên máy.')]);
        }
        final profiles = AppState.i.profiles;
        final linked = isLinked(p);
        return AppPage(
          title: linked ? 'Lớp giáo lý của ${p.name}' : 'Liên kết lớp giáo lý',
          children: [
            if (widget.profileId == null && profiles.length > 1) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final x in profiles)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: ValueKey('link-pick-${x.id}'),
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        avatar: Text(x.avatar, style: const TextStyle(fontSize: 18)),
                        label: Text(x.name.isEmpty ? '(chưa đặt tên)' : x.name),
                        selected: x.id == p.id,
                        onSelected: (_) => setState(() {
                          _pid = x.id;
                          _error = null;
                        }),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 12),
            ],
            if (linked) ..._linkedView(context, p) else ..._linkForm(context, p),
          ],
        );
      },
    );
  }

  List<Widget> _linkedView(BuildContext context, ChildProfile p) {
    final v = viewOf(p);
    final t = Theme.of(context).textTheme;
    final code = PersonalCode.normalize(p.personalCode) ?? '';
    final masked = code.length == 12 ? '${code.substring(0, 2)}••-••••-••${code.substring(10)}' : '••••';
    return [
      FamilyPanel(
        color: AppColors.leaf,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            AnimatedAsset('check',
                width: 48,
                height: 48,
                repeat: false,
                fallback: const Text('✅', style: TextStyle(fontSize: 34)).animate().scale(
                    begin: const Offset(.6, .6),
                    duration: familyMotionOff(context) ? 1.ms : 400.ms,
                    curve: Curves.easeOutBack)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    v?.classInfo.ten.isNotEmpty == true
                        ? v!.classInfo.ten
                        : 'Lớp ${ClassCode.parse(p.classCode)?.lop ?? ''}',
                    style: t.titleLarge),
                Text(v?.pub?.tenXu.isNotEmpty == true ? v!.pub!.tenXu : serverLabel(p.classServer ?? ''),
                    style: softText(context)),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          if (v != null && v.classInfo.lichHoc.isNotEmpty)
            Text('🗓️ Lịch học: ${v.classInfo.lichHoc}', style: t.bodyMedium),
          Text('🔑 Mã cá nhân: $masked (chỉ lưu trên máy này)', style: t.bodyMedium),
        ]),
      ),
      if (v != null && v.record == null) ...[
        const SizedBox(height: 12),
        const InfoNote(
          emoji: '⚠️',
          color: AppColors.rose,
          text: 'Mã cá nhân không còn mở được dữ liệu của con (mã đã đổi hoặc con đã chuyển lớp). '
              'Hãy xin giáo lý viên phiếu liên kết mới, rồi huỷ liên kết và liên kết lại.',
        ),
      ],
      const SizedBox(height: 12),
      BigButton('Xem lớp của ${p.name}',
          key: const ValueKey('link-open-myclass'),
          emoji: '🏫',
          onPressed: () => pushPage(context, MyClassScreen(profileId: p.id))),
      if (v != null) SacramentSuggestionCard(profile: p, view: v),
      const SizedBox(height: 12),
      SettingsCard(children: [
        SettingsTile(
          emoji: '🔔',
          title: 'Lời nhắc của giáo xứ',
          value: 'Giờ lễ, học bài, lễ buộc, mùa phụng vụ',
          onTap: () => pushPage(context, ReminderSettingsScreen(profileId: p.id)),
        ),
      ]),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          key: const ValueKey('link-unlink'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error.withValues(alpha: .5)),
          ),
          icon: const Icon(Icons.link_off_rounded),
          label: const Text('Huỷ liên kết lớp'),
          onPressed: () => _unlink(p),
        ),
      ),
    ];
  }

  List<Widget> _linkForm(BuildContext context, ChildProfile p) {
    final t = Theme.of(context).textTheme;
    final initial = _initial;
    final servers = knownServers();
    return [
      InfoNote(
        emoji: p.ageGroup.emoji,
        text:
            'Dùng phiếu liên kết giáo lý viên phát cho ${p.name.isEmpty ? 'con' : p.name}. Khi liên kết, app chỉ TẢI lịch lớp, '
            'điểm danh và tin của giáo xứ về máy — không gửi nhật ký, ý nguyện hay tiến độ học của con. '
            'Mã cá nhân chỉ lưu trong hồ sơ con trên máy này.',
      ),
      const SizedBox(height: 12),
      if (initial != null) ...[
        FamilyPanel(
          color: AppColors.gold,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('🎫 Phiếu liên kết lớp ${initial.classCode?.lop ?? ''}', style: t.titleMedium),
            const SizedBox(height: 4),
            Text(serverLabel(initial.server ?? ''), style: softText(context)),
            const SizedBox(height: 12),
            BigButton('Liên kết hồ sơ của ${p.name}',
                key: const ValueKey('link-initial'), emoji: '🔗', onPressed: _busy ? null : () => _link(p, initial)),
          ]),
        ),
        const SizedBox(height: 12),
      ],
      if (_busy)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Column(children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Đang kiểm tra phiếu với giáo xứ…', textAlign: TextAlign.center),
          ]),
        )
      else ...[
        if (_error != null) ...[
          InfoNote(key: const ValueKey('link-error'), emoji: '⚠️', color: AppColors.rose, text: _error!),
          const SizedBox(height: 12),
        ],
        switch (_mode) {
          _Mode.choose => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TapCard(
                key: const ValueKey('link-mode-scan'),
                emoji: '📷',
                title: 'Quét mã QR trên phiếu',
                subtitle: 'Nhanh nhất — đưa mã vào khung máy ảnh',
                onTap: () => setState(() {
                  _mode = _Mode.scan;
                  _error = null;
                }),
              ),
              const SizedBox(height: 10),
              TapCard(
                key: const ValueKey('link-mode-manual'),
                emoji: '⌨️',
                title: 'Nhập mã bằng tay',
                subtitle: 'Mã lớp + mã cá nhân in trên phiếu',
                onTap: () => setState(() {
                  _mode = _Mode.manual;
                  _error = null;
                }),
              ),
            ]),
          _Mode.scan => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                height: 320,
                child: QrScanView(
                  source: widget.scanSource,
                  hint: 'Đưa mã QR trên phiếu liên kết vào khung',
                  accept: (c) => LinkPayload.parse(c)?.kind == LinkKind.link,
                  onCode: (c) => _onScanned(p, c),
                  onManualEntry: () => setState(() => _mode = _Mode.manual),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: () => setState(() => _mode = _Mode.choose), child: const Text('Quay lại')),
            ]),
          _Mode.manual => _manualForm(context, p, servers),
        },
      ],
    ];
  }

  Widget _manualForm(BuildContext context, ChildProfile p, List<String> servers) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Máy chủ của giáo xứ', style: t.titleMedium),
      const SizedBox(height: 6),
      if (servers.isNotEmpty) ...[
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final s in servers)
            ChoiceChip(
              key: ValueKey('link-server-$s'),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              label: Text(serverLabel(s), overflow: TextOverflow.ellipsis),
              selected: _server == s,
              onSelected: (_) => setState(() {
                _server = s;
                _url.text = s;
              }),
            ),
          ChoiceChip(
            key: const ValueKey('link-server-other'),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            label: const Text('Giáo xứ khác'),
            selected: _server == null,
            onSelected: (_) => setState(() {
              _server = null;
              _url.clear();
            }),
          ),
        ]),
        const SizedBox(height: 8),
      ],
      if (_server == null || servers.isEmpty) ...[
        TextField(
          key: const ValueKey('link-url'),
          controller: _url,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: const InputDecoration(
              labelText: 'URL máy chủ (in trên phiếu)', hintText: 'https://script.google.com/macros/s/…/exec'),
        ),
        const SizedBox(height: 12),
      ],
      TextField(
        key: const ValueKey('link-code'),
        controller: _code,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        decoration: const InputDecoration(labelText: 'Mã lớp', hintText: 'TS2A-K7M2QX'),
      ),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('link-personal'),
        controller: _personal,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        decoration: const InputDecoration(labelText: 'Mã cá nhân của con', hintText: 'TABP-5FP9-V37E'),
      ),
      const SizedBox(height: 12),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text('Hoặc dán cả mã liên kết', style: t.titleSmall),
        children: [
          TextField(
            key: const ValueKey('link-paste'),
            controller: _paste,
            autocorrect: false,
            minLines: 1,
            maxLines: 3,
            onChanged: _onPaste,
            decoration: const InputDecoration(hintText: 'HGL1|L|… hoặc đường dẫn có #link='),
          ),
          const SizedBox(height: 8),
        ],
      ),
      const SizedBox(height: 12),
      BigButton('Liên kết', key: const ValueKey('link-submit'), emoji: '🔗', onPressed: () => _submitManual(p)),
      const SizedBox(height: 8),
      TextButton(onPressed: () => setState(() => _mode = _Mode.choose), child: const Text('Quay lại')),
      if (p.ageGroup == AgeGroup.monDe) ...[
        const SizedBox(height: 8),
        const InfoNote(emoji: '🔥', text: 'Bạn trẻ có thể cùng bố mẹ nhập mã; phụ huynh vẫn là người đồng ý liên kết.'),
      ],
    ]);
  }
}
