import 'package:flutter/material.dart';

import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';
import 'approvals.dart';
import 'batch_certificates.dart';
import 'bulletins.dart';
import 'church_door.dart';
import 'eligibility.dart';
import 'link_slips_screen.dart';
import 'mass_times.dart';
import 'org_tree.dart';
import 'registry_export.dart';
import 'school_calendar.dart';
import 'student_import.dart';
import 'year_end_guide.dart';

/// Trang chủ quản trị xứ đoàn: tổng quan, lối vào các màn #31–#36 / #48, sức khoẻ hệ thống, mục chờ duyệt.
/// Dữ liệu tổng (`Sync.i.admin.org`) CHỈ trong bộ nhớ.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});
  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> with AdminBusy {
  bool _loading = false;
  String? _loadError;
  Map<String, dynamic>? _health;
  String? _healthError;
  Duration? _rebuildTook;

  @override
  void initState() {
    super.initState();
    // Không gọi setState trong initState: đặt cờ trực tiếp rồi mới tải.
    _loading = Sync.i.admin.org == null;
    _load();
  }

  Future<void> _load({bool force = false}) async {
    final a = Sync.i.admin;
    if (a.org == null || force) {
      if (!_loading || _loadError != null) {
        setState(() {
          _loading = true;
          _loadError = null;
        });
      }
      try {
        await a.pull();
      } catch (e) {
        if (mounted) setState(() => _loadError = adminErrorText(e));
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }
    if (mounted && _loadError == null) await _loadHealth();
  }

  Future<void> _loadHealth() async {
    try {
      final h = await Sync.i.admin.health();
      if (mounted) {
        setState(() {
          _health = h;
          _healthError = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _healthError = adminErrorText(e));
    }
  }

  Future<void> _rebuild() async {
    final sw = Stopwatch()..start();
    final r = await guard(() => Sync.i.admin.rebuild());
    if (r == null || !mounted) return;
    setState(() => _rebuildTook = sw.elapsed);
    showAdminSnack(
      context,
      switch (r) {
        'built' => 'Đã dựng lại snapshot — gia đình sẽ thấy dữ liệu mới khi làm mới.',
        'busy' => 'Máy chủ đang bận dựng snapshot, thử lại sau ít phút.',
        'setup' => 'Máy chủ chưa cài đặt xong — chạy caiDatLanDau() trong Apps Script.',
        'skip' => 'Không có thay đổi cần dựng lại.',
        _ => 'Kết quả: $r',
      },
    );
    await _loadHealth();
  }

  Future<void> _makeViews() async {
    final views = await guard(() => Sync.i.admin.makeViews());
    if (views == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đã tạo tab xem theo lớp'),
        content: SingleChildScrollView(
          child: Text(views.isEmpty
              ? 'Chưa có lớp nào đang mở.'
              : '${views.join(', ')}\n\nMở Google Sheet của xứ để xem điểm danh / điểm từng lớp (chỉ người được chia sẻ Sheet mới thấy).'),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Sync.i.admin,
      builder: (context, _) {
        final org = Sync.i.admin.org;
        return AppPage(
          title: 'Quản trị xứ đoàn',
          actions: [
            IconButton(
              key: const ValueKey('admin-refresh'),
              tooltip: 'Tải lại dữ liệu',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: busy || _loading ? null : () => _load(force: true),
            ),
          ],
          children: [
            BusyBar(busy || _loading),
            if (!Sync.i.auth.isAdmin)
              const NoticeCard(emoji: '🔒', text: 'Chức năng này chỉ dành cho admin xứ đoàn.', color: AppColors.rose)
            else if (org == null)
              _loadError == null
                  ? const NoticeCard(emoji: '⏳', text: 'Đang tải dữ liệu xứ đoàn từ máy chủ giáo xứ…')
                  : NoticeCard(
                      emoji: '⚠️',
                      title: 'Chưa tải được dữ liệu xứ đoàn',
                      text: _loadError!,
                      color: AppColors.rose,
                      action: OutlinedButton(onPressed: _loading ? null : () => _load(force: true), child: const Text('Thử lại')),
                    )
            else
              ..._content(context, org),
          ],
        );
      },
    );
  }

  List<Widget> _content(BuildContext context, OrgData org) {
    final t = Theme.of(context).textTheme;
    final pending = pendingApprovals(org);
    return [
      fadeIn(AdminCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(org.tenXu.isEmpty ? 'Giáo xứ' : org.tenXu, style: t.titleLarge),
          if (org.namHoc.isNotEmpty) Text('Năm học ${org.namHoc}', style: t.bodyMedium),
          const SizedBox(height: 6),
          Text('Tải lúc ${shortStamp(org.pulledAt)} · chỉ giữ trong bộ nhớ, không lưu xuống máy.',
              style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            StatPill(key: const ValueKey('stat-khoi'), emoji: '🏫', value: '${org.khoi.length}', label: 'khối', color: AppColors.grape),
            StatPill(key: const ValueKey('stat-lop'), emoji: '📚', value: '${org.lop.length}', label: 'lớp', color: const Color(0xFF3E8ED0)),
            StatPill(key: const ValueKey('stat-glv'), emoji: '🧑‍🏫', value: '${org.glv.length}', label: 'giáo lý viên', color: AppColors.leaf),
            StatPill(
                key: const ValueKey('stat-hs'), emoji: '🧒', value: '${org.activeStudentCount}', label: 'em đang học', color: AppColors.rose),
          ]),
        ]),
      )),
      const SizedBox(height: 12),
      if (pending.total > 0)
        TapCard(
          key: const ValueKey('admin-approvals'),
          emoji: '📝',
          title: 'Chờ duyệt: ${pending.total} mục',
          subtitle: 'Giáo án ${pending.plans.length} · Sinh hoạt ${pending.activities.length} · Tài nguyên ${pending.media.length}',
          color: const Color(0xFFB7791F),
          onTap: () => pushPage(context, const ApprovalsScreen()),
        )
      else
        const TapCard(key: ValueKey('admin-approvals'), emoji: '✅', title: 'Không có mục chờ duyệt', compact: true, color: AppColors.leaf),
      const SectionTitle('Tổ chức & học sinh', emoji: '🌳'),
      TileGrid(tiles: [
        _tile('admin-org', '🌳', 'Cây tổ chức', 'Khối · lớp · GLV', AppColors.leaf, const OrgTreeScreen()),
        _tile('admin-import', '📋', 'Nhập học sinh', 'Dán bảng từ Excel', const Color(0xFF3E8ED0), const StudentImportScreen()),
      ]),
      const SectionTitle('Lịch', emoji: '📅'),
      TileGrid(tiles: [
        _tile('admin-calendar', '📅', 'Lịch năm học', '${org.lichNamHoc.length} mục', AppColors.gold, const SchoolCalendarScreen()),
        _tile('admin-mass', '⛪', 'Giờ lễ', '${org.lichLe.length} giờ lễ', AppColors.grape, const MassTimesScreen()),
      ]),
      const SectionTitle('Bí tích & hồ sơ', emoji: '🕊️'),
      TileGrid(tiles: [
        _tile('admin-eligibility', '🕊️', 'Xét đủ điều kiện', 'Đủ / Cần xem xét', const Color(0xFF2BB3A6), const EligibilityScreen()),
        _tile('admin-registry', '📒', 'Xuất sổ bộ', 'CSV (Excel) · PDF', const Color(0xFF7A5CFA), const RegistryExportScreen()),
        _tile('admin-certs', '📜', 'Chứng nhận hàng loạt', 'PDF A4 ngang', AppColors.gold, const BatchCertificatesScreen()),
      ]),
      const SectionTitle('Gia đình', emoji: '👨‍👩‍👧'),
      TileGrid(tiles: [
        _tile('admin-bulletins', '📣', 'Bảng tin', '${org.bangTin.length} tin', AppColors.rose, const BulletinsScreen()),
        _tile('admin-slips', '🔗', 'Phiếu liên kết', 'QR cho phụ huynh', const Color(0xFF2BB3A6), const LinkSlipsScreen()),
        if (org.churchDoorEnabled)
          _tile('admin-door', '🚪', 'QR cửa nhà thờ', 'Điểm danh lễ theo tháng', AppColors.grape, const ChurchDoorQrScreen()),
      ]),
      const SectionTitle('Sức khoẻ hệ thống', emoji: '🩺'),
      _healthCard(context),
      const SizedBox(height: 12),
      BigButton('Dựng lại snapshot', key: const ValueKey('admin-rebuild'), emoji: '🔄', outlined: true, onPressed: busy ? null : _rebuild),
      const SizedBox(height: 10),
      BigButton('Tạo tab xem theo lớp', key: const ValueKey('admin-views'), emoji: '🗂️', outlined: true, onPressed: busy ? null : _makeViews),
      const SizedBox(height: 16),
      TapCard(
        key: const ValueKey('admin-yearend'),
        emoji: '🧹',
        title: 'Hướng dẫn kết thúc năm học',
        subtitle: 'Xuất sổ bộ, sao lưu Sheet, xoá dữ liệu năm cũ (làm trong Apps Script)',
        color: AppColors.inkSoft,
        compact: true,
        onTap: () => pushPage(context, const YearEndGuideScreen()),
      ),
    ];
  }

  Widget _tile(String key, String emoji, String title, String sub, Color c, Widget page) =>
      SquareTile(key: ValueKey(key), emoji: emoji, title: title, subtitle: sub, color: c, onTap: () => pushPage(context, page));

  Widget _healthCard(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final h = _health;
    if (h == null) {
      return NoticeCard(
        emoji: _healthError == null ? '⏳' : '⚠️',
        text: _healthError ?? 'Đang hỏi máy chủ…',
        color: _healthError == null ? null : AppColors.rose,
        action: _healthError == null ? null : OutlinedButton(onPressed: _loadHealth, child: const Text('Thử lại')),
      );
    }
    final now = Sync.i.now();
    final lastMs = numOf(h['lastBuild'])?.toInt() ?? 0;
    final last = lastMs > 0 ? DateTime.fromMillisecondsSinceEpoch(lastMs) : null;
    String ago(DateTime d) {
      final m = now.difference(d).inMinutes;
      if (m < 1) return 'vừa xong';
      if (m < 60) return '$m phút trước';
      if (m < 60 * 24) return '${m ~/ 60} giờ trước';
      return '${m ~/ (60 * 24)} ngày trước';
    }

    final buildMs = numOf(h['buildMs']) ?? numOf(h['thoiGianDung']);
    final took = buildMs != null
        ? '${(buildMs / 1000).toStringAsFixed(1)} giây'
        : _rebuildTook != null
            ? '≈ ${(_rebuildTook!.inMilliseconds / 1000).toStringAsFixed(1)} giây (lần bấm gần nhất)'
            : 'bấm "Dựng lại snapshot" để đo';
    final errors = h['errors24h'] ?? h['loi24h'];
    final triggers = numOf(h['triggers'])?.toInt();
    final dirty = '${h['dirty'] ?? ''}';
    final warnings = (h['warnings'] is List ? h['warnings'] as List : const []).whereType<Map>().toList();

    Widget row(String k, String v, {Key? key}) => Padding(
          key: key,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 5, child: Text(k, style: t.bodyMedium?.copyWith(color: AppColors.inkSoft))),
            const SizedBox(width: 8),
            Expanded(flex: 6, child: Text(v, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
          ]),
        );

    return fadeIn(AdminCard(
      key: const ValueKey('admin-health'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        row('Lần dựng gần nhất', last == null ? 'Chưa dựng lần nào' : '${shortStamp(last)} (${ago(last)})'),
        row('Thời gian dựng', took),
        row('Lượt ghi hôm nay', '${h['postsToday'] ?? 0}'),
        row('Lỗi 24 giờ qua', errors == null ? 'xem tab NhatKy trong Sheet' : '$errors'),
        if (h['seq'] != null) row('Số thứ tự ghi', '${h['seq']}'),
        if (triggers == 0) ...[
          const SizedBox(height: 8),
          const NoticeCard(
            emoji: '⏰',
            text: 'Chưa bật cập nhật tự động 15 phút. Mở Apps Script và chạy hàm taoTrigger() một lần.',
            color: AppColors.rose,
          ),
        ],
        if (dirty.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Có thay đổi chờ dựng (${dirty == '*' ? 'toàn bộ' : dirty}) — tự dựng trong ≤ 15 phút.', style: t.bodySmall),
        ],
        for (final w in warnings) ...[
          const SizedBox(height: 6),
          Text('${w['muc'] == 'loi' ? '❌' : '⚠️'} ${w['msg'] ?? ''}', style: t.bodySmall),
        ],
      ]),
    ));
  }
}
