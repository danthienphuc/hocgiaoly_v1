// #20b Điểm danh đi lễ bằng mã QR dán ở cửa nhà thờ (tuỳ chọn, khi giáo xứ bật `qr_cua_nha_tho`).
// Dùng lõi đồng bộ: op ẩn danh `mass.checkin` {c, id16, ngay, door, proof} qua hàng đợi (lib/core/sync) —
// id16 là bí danh công khai trong snapshot, `proof` chứng minh biết mã cá nhân (Seal.checkinProof). Không gửi tên.
// Thành công → một bông hồng 🌹 cục bộ (AppState.logMass). Chỉ để ghi nhận, không bao giờ phạt.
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
import '../settings/settings_widgets.dart';
import 'family_common.dart';

class MassCheckin {
  MassCheckin._();

  /// Giáo xứ của hồ sơ có bật điểm danh lễ bằng QR ở cửa nhà thờ không (từ snapshot công khai đã đệm).
  static bool enabledFor(ChildProfile? p) => viewOf(p)?.pub?.congKhai.qrCuaNhaTho ?? false;

  /// Hôm nay có lễ Chúa Nhật / lễ buộc (để hiện nút trên "Hôm nay").
  static bool isMassDay(DateTime d) => d.weekday == DateTime.sunday || isHolyDayOfObligation(d);

  /// Gửi điểm danh lễ. Trả về null nếu đã ghi nhận (gửi xong, hoặc đang chờ mạng để tự gửi), hoặc lời báo lỗi tiếng Việt.
  static Future<String?> submit(ChildProfile p, LinkPayload door, {DateTime? today}) async {
    if (door.kind != LinkKind.churchDoor || door.doorCode == null || door.month == null) {
      return 'Đây không phải mã QR ở cửa nhà thờ.';
    }
    final server = p.classServer;
    final code = ClassCode.parse(p.classCode);
    final personal = PersonalCode.normalize(p.personalCode);
    if (server == null || code == null || personal == null) return 'Hồ sơ chưa liên kết lớp giáo lý.';
    final d = dateOnly(today ?? AppState.i.today);
    final ngay = ymd(d);
    final month = '${d.year}${d.month.toString().padLeft(2, '0')}';
    if (door.month != month) return 'Mã này dùng cho tháng khác. Hãy quét mã dán ở cửa nhà thờ tháng này.';
    final PendingOp op;
    try {
      op = await Sync.i.writer.enqueue(
        Act.massCheckin,
        {
          'c': code.toString(),
          'id16': Seal.id16(personal, code.lop),
          'ngay': ngay,
          'door': door.doorCode,
          'proof': Seal.checkinProof(personal, code.lop, ngay, door.doorCode!),
        },
        mergeKey: 'mass|$code|$ngay',
        server: server,
      );
    } on SyncError catch (e) {
      return e.message;
    }
    try {
      await Sync.i.writer.flush();
    } catch (_) {}
    final left = Sync.i.writer.ops.where((o) => o.cid == op.cid).toList();
    if (left.isNotEmpty && left.first.failed) {
      final msg = left.first.error?.message;
      await Sync.i.writer.remove(op.cid);
      return msg ?? 'Giáo xứ chưa nhận điểm danh này.';
    }
    if (AppState.i.active?.id == p.id) AppState.i.logMass(day: d);
    return null;
  }
}

/// Nút "Con đi lễ — quét mã ở cửa nhà thờ" (chỉ khi xứ bật). [compact] cho tab Cầu nguyện.
class MassDoorCard extends StatelessWidget {
  final bool compact;
  const MassDoorCard({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([Sync.i.links, AppState.i]), builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final s = AppState.i;
    final p = s.active;
    if (p == null || !isLinked(p) || !MassCheckin.enabledFor(p)) return const SizedBox.shrink();
    final done = s.peekDay(s.today)?.mass ?? false;
    final g = p.ageGroup;
    final title = done
        ? (g == AgeGroup.monDe ? 'Đã ghi nhận đi lễ hôm nay' : 'Hôm nay con đã đi lễ 🌹')
        : switch (g) {
            AgeGroup.chienCon => 'Con đi lễ',
            AgeGroup.chungNhan => 'Con đi lễ — quét mã ở cửa nhà thờ',
            AgeGroup.monDe => 'Điểm danh lễ ở cửa nhà thờ',
          };
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TapCard(
        key: const ValueKey('family-mass-door'),
        emoji: done ? '🌹' : '⛪',
        title: title,
        subtitle: done || g == AgeGroup.chienCon ? null : 'Quét mã QR dán ở cửa nhà thờ',
        color: AppColors.rose,
        compact: compact,
        onTap: done ? null : () => pushPage(context, const MassCheckinScreen()),
      ),
    );
  }
}

class MassCheckinScreen extends StatefulWidget {
  final ScanSource? scanSource;
  const MassCheckinScreen({super.key, this.scanSource});
  @override
  State<MassCheckinScreen> createState() => _MassCheckinScreenState();
}

class _MassCheckinScreenState extends State<MassCheckinScreen> {
  bool _busy = false;
  bool _done = false;
  String? _error;
  int _attempt = 0;

  Future<void> _onCode(String code) async {
    final p = AppState.i.active;
    final payload = LinkPayload.parse(code);
    if (p == null || payload == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await MassCheckin.submit(p, payload);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = err == null;
      _error = err;
      if (err != null) _attempt++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = AppState.i.group;
    final t = Theme.of(context).textTheme;
    final motionOff = familyMotionOff(context);
    return AppPage(
      title: 'Điểm danh đi lễ',
      children: [
        if (_done) ...[
          const SizedBox(height: 24),
          Center(
            child: AnimatedAsset('bloom',
                width: 160,
                height: 160,
                repeat: false,
                fallback: const Text('🌹', style: TextStyle(fontSize: 96)).animate().scale(
                    begin: const Offset(.3, .3), duration: motionOff ? 1.ms : 600.ms, curve: Curves.easeOutBack)),
          ),
          const SizedBox(height: 12),
          Text(
              g == AgeGroup.monDe
                  ? 'Đã ghi nhận. Chúc bạn một Thánh lễ bình an.'
                  : 'Đã ghi nhận! Một bông hồng cho Thánh lễ 🌹',
              key: const ValueKey('mass-done'),
              textAlign: TextAlign.center,
              style: t.titleLarge),
          const SizedBox(height: 20),
          BigButton('Xong', emoji: '🙏', onPressed: () => Navigator.of(context).maybePop()),
        ] else ...[
          Text(
            switch (g) {
              AgeGroup.chienCon => 'Bố mẹ giúp con quét mã ở cửa nhà thờ nhé.',
              AgeGroup.chungNhan => 'Quét mã QR dán ở cửa nhà thờ để ghi nhận con đã đến lễ.',
              AgeGroup.monDe => 'Quét mã ở cửa nhà thờ để ghi nhận bạn đã dự lễ.',
            },
            style: t.bodyLarge,
          ),
          const SizedBox(height: 12),
          if (_error != null) ...[
            InfoNote(key: const ValueKey('mass-error'), emoji: '⚠️', color: AppColors.rose, text: _error!),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 320,
            child: _busy
                ? const Center(child: CircularProgressIndicator())
                : QrScanView(
                    key: ValueKey('mass-scan-$_attempt'),
                    source: widget.scanSource,
                    hint: 'Đưa mã QR ở cửa nhà thờ vào khung',
                    accept: (c) => LinkPayload.parse(c)?.kind == LinkKind.churchDoor,
                    onCode: _onCode,
                  ),
          ),
          const SizedBox(height: 12),
          const InfoNote(
              emoji: '🤍',
              text: 'Quét mã chỉ để ghi nhận — không quét cũng không sao. Chúa luôn vui khi gặp con ở nhà thờ.'),
        ],
      ],
    );
  }
}
