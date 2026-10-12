// Vào khu giáo lý viên: chưa kết nối → SyncSetupScreen; chưa đăng nhập → mã GLV + PIN 6 số;
// máy đang khoá → PinPad mở khoá (không cần mạng); đã mở → TeacherHomeScreen.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/sync/sync.dart';
import '../onboarding/onboarding.dart';
import '../sync_setup/queue_screen.dart';
import '../sync_setup/sync_setup_screen.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'teacher_common.dart';
import 'teacher_home.dart';
import 'teacher_store.dart';

/// Mở khu GLV từ bất cứ đâu (bảng hồ sơ, màn chào…).
/// [toRoot]: mở từ màn chào của máy chưa có hồ sơ trẻ — đăng nhập xong thì về gốc (gốc tự chuyển sang khu GLV).
Future<void> openTeacherArea(NavigatorState nav, {bool toRoot = false}) async {
  if (!Sync.i.configured) {
    final ok = await nav.push<bool>(MaterialPageRoute(builder: (_) => const SyncSetupScreen()));
    if (ok != true || !Sync.i.configured) return;
  }
  await nav.push(MaterialPageRoute(builder: (_) => TeacherGate(popToRootOnSignIn: toRoot)));
}

/// Gốc app khi máy chưa có hồ sơ trẻ: màn chào như cũ, hoặc khu GLV nếu máy đã kết nối + có phiên GLV.
/// Tự lắng nghe Sync.i nên chuyển ngay khi đăng nhập / đăng xuất, không phụ thuộc việc dựng lại route gốc.
class NoProfileHome extends StatelessWidget {
  const NoProfileHome({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Sync.i,
        builder: (context, _) {
          final s = Sync.i;
          final teacher = s.configured && s.auth.state != TeacherAuthState.signedOut;
          return AnimatedSwitcher(
            duration: Duration(milliseconds: MediaQuery.of(context).disableAnimations ? 1 : 320),
            child: teacher
                ? const TeacherGate(key: ValueKey('glv-root'), root: true)
                : const OnboardingScreen(key: ValueKey('onboarding-root')),
          );
        },
      );
}

/// Chọn màn theo trạng thái phiên GLV. [root] = máy chỉ dùng cho GLV (không có hồ sơ trẻ).
class TeacherGate extends StatefulWidget {
  final bool root;

  /// Mở từ màn chào: đăng nhập xong thì đóng về gốc.
  final bool popToRootOnSignIn;
  const TeacherGate({super.key, this.root = false, this.popToRootOnSignIn = false});

  @override
  State<TeacherGate> createState() => _TeacherGateState();
}

class _TeacherGateState extends State<TeacherGate> {
  bool _popped = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Sync.i,
      builder: (context, _) {
        final s = Sync.i;
        final root = widget.root;
        if (widget.popToRootOnSignIn && !_popped && s.configured && s.auth.state == TeacherAuthState.unlocked) {
          _popped = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
          });
        }
        final Widget page;
        if (!s.configured) {
          page = _NotConfigured(root: root);
        } else {
          page = switch (s.auth.state) {
            TeacherAuthState.signedOut => TeacherLoginScreen(root: root),
            TeacherAuthState.locked => TeacherLockScreen(root: root),
            TeacherAuthState.unlocked => TeacherHomeScreen(root: root),
          };
        }
        return AnimatedSwitcher(
          duration: Duration(milliseconds: MediaQuery.of(context).disableAnimations ? 1 : 320),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (w, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(scale: Tween(begin: .98, end: 1.0).animate(a), child: w),
          ),
          child: KeyedSubtree(key: ValueKey('${s.configured}|${s.auth.state}'), child: page),
        );
      },
    );
  }
}

/// Nút "Dùng app cho thiếu nhi" trên máy chỉ dành cho GLV.
Widget _kidsButton(BuildContext context) => TextButton(
      onPressed: () => pushPage(context, const OnboardingScreen()),
      child: const Text('Dùng app học giáo lý cho thiếu nhi'),
    );

class _NotConfigured extends StatelessWidget {
  final bool root;
  const _NotConfigured({required this.root});
  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Khu giáo lý viên',
        showBack: !root,
        children: [
          const InfoBox(emoji: '⛪', text: 'Máy này chưa kết nối máy chủ giáo xứ. Hãy dán URL Web App hoặc quét mã QR "Cài máy giáo lý viên" do admin gửi.'),
          const SizedBox(height: 14),
          BigButton('Kết nối máy chủ giáo xứ', emoji: '🔌', onPressed: () => pushPage(context, const SyncSetupScreen())),
          if (root) _kidsButton(context),
        ],
      );
}

class TeacherLoginScreen extends StatefulWidget {
  final bool root;
  const TeacherLoginScreen({super.key, this.root = false});
  @override
  State<TeacherLoginScreen> createState() => _TeacherLoginScreenState();
}

class _TeacherLoginScreenState extends State<TeacherLoginScreen> {
  late final TextEditingController _ma = TextEditingController(text: Sync.i.config?.maGlvHint ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _ma.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final ma = _ma.text.trim().toUpperCase();
    if (ma.isEmpty) {
      setState(() => _error = 'Hãy nhập mã giáo lý viên (vd. GLV01).');
      return;
    }
    FocusScope.of(context).unfocus();
    final pin = await showAppSheet<String>(
      context,
      child: PinPad(title: 'Mã PIN của $ma', subtitle: 'Nhập 6 chữ số', length: 6, check: (_) => true),
    );
    if (pin == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Sync.i.auth.login(ma, pin);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = Sync.i.config;
    final t = Theme.of(context).textTheme;
    return AppPage(
      title: 'Đăng nhập giáo lý viên',
      showBack: !widget.root,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.leaf.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(AppSpace.radiusSm),
          ),
          child: Row(children: [
            const Text('⛪', style: TextStyle(fontSize: 26)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cfg?.tenXu.isNotEmpty == true ? cfg!.tenXu : 'Máy chủ giáo xứ', style: t.titleMedium),
                if (cfg?.namHoc.isNotEmpty == true) Text('Năm học ${cfg!.namHoc}', style: t.bodyMedium),
              ]),
            ),
          ]),
        ).animate().fadeIn(duration: 300.ms).slideY(begin: .1),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('glv-code'),
          controller: _ma,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          decoration: const InputDecoration(labelText: 'Mã giáo lý viên', hintText: 'vd. GLV01', prefixIcon: Icon(Icons.badge_outlined)),
          onSubmitted: (_) => _login(),
        ),
        const SizedBox(height: 14),
        BigButton(_busy ? 'Đang đăng nhập…' : 'Nhập mã PIN', emoji: '🔑', onPressed: _busy ? null : _login),
        if (_error != null) ...[
          const SizedBox(height: 12),
          InfoBox(emoji: '⚠️', text: _error!, color: AppColors.rose),
        ],
        const SizedBox(height: 16),
        Text('Mã GLV và PIN 6 số do admin xứ đoàn cấp. Sau khi đăng nhập, máy tự khoá khi để ở nền quá 10 phút; mở lại bằng PIN, không cần mạng.',
            style: t.bodyMedium?.copyWith(color: AppColors.inkSoft)),
        const SizedBox(height: 8),
        TextButton(onPressed: () => pushPage(context, const SyncSetupScreen()), child: const Text('Đổi máy chủ giáo xứ')),
        if (widget.root) _kidsButton(context),
      ],
    );
  }
}

class TeacherLockScreen extends StatefulWidget {
  final bool root;
  const TeacherLockScreen({super.key, this.root = false});
  @override
  State<TeacherLockScreen> createState() => _TeacherLockScreenState();
}

class _TeacherLockScreenState extends State<TeacherLockScreen> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _unlock();
    });
  }

  Future<void> _unlock() async {
    if (_open) return;
    _open = true;
    await showAppSheet<String>(
      context,
      child: PinPad(title: 'Mở khoá khu giáo lý viên', subtitle: 'Nhập PIN 6 số', length: 6, check: (p) => Sync.i.auth.unlock(p)),
    );
    _open = false;
  }

  @override
  Widget build(BuildContext context) {
    final me = Sync.i.auth.me;
    final t = Theme.of(context).textTheme;
    return AppPage(
      title: 'Khu giáo lý viên',
      showBack: !widget.root,
      children: [
        const SizedBox(height: 24),
        const Center(child: Icon(Icons.lock_rounded, size: 64))
            .animate()
            .fadeIn(duration: 300.ms)
            .scale(begin: const Offset(.85, .85), curve: Curves.easeOutBack),
        const SizedBox(height: 12),
        Text(me == null ? 'Máy đang khoá' : 'Xin chào, ${me.ten}', textAlign: TextAlign.center, style: t.titleLarge),
        const SizedBox(height: 6),
        Text('Máy đã khoá để bảo vệ dữ liệu lớp. Mở bằng PIN 6 số — không cần mạng.', textAlign: TextAlign.center, style: t.bodyMedium),
        const SizedBox(height: 20),
        BigButton('Mở khoá bằng PIN', emoji: '🔓', onPressed: _unlock),
        const SizedBox(height: 8),
        TextButton(onPressed: () => confirmLogout(context), child: const Text('Đăng xuất')),
        if (widget.root) _kidsButton(context),
      ],
    );
  }
}

/// Đổi PIN: PIN hiện tại → PIN mới → nhập lại.
Future<void> changePinFlow(BuildContext context) async {
  final old = await showAppSheet<String>(context, child: PinPad(title: 'PIN hiện tại', length: 6, check: (_) => true));
  if (old == null || !context.mounted) return;
  final neu = await showAppSheet<String>(context, child: PinPad(title: 'PIN mới', subtitle: '6 chữ số, không dùng ngày sinh', length: 6, check: (_) => true));
  if (neu == null || !context.mounted) return;
  final again = await showAppSheet<String>(context, child: PinPad(title: 'Nhập lại PIN mới', length: 6, check: (p) => p == neu));
  if (again == null || !context.mounted) return;
  try {
    await Sync.i.auth.changePin(old, neu);
    if (context.mounted) showMsg(context, 'Đã đổi PIN.');
  } catch (e) {
    if (context.mounted) showErr(context, e);
  }
}

/// Đăng xuất (cảnh báo nếu còn thay đổi chưa gửi — đăng xuất sẽ xoá chúng).
Future<void> confirmLogout(BuildContext context) async {
  final me = Sync.i.auth.me?.ma;
  final pending = Sync.i.writer.ops.where((o) => !o.anon && o.owner == me).length;
  final r = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Đăng xuất?'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (pending > 0) ...[
          Text('⚠️ Còn $pending thay đổi chưa gửi lên máy chủ. Nếu đăng xuất bây giờ, các thay đổi này sẽ bị xoá.',
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.rose)),
          const SizedBox(height: 8),
        ],
        const Text('Dữ liệu lớp, sơ đồ chỗ ngồi và ghi chú riêng về các em trên máy này sẽ bị xoá. Giáo án đã soạn vẫn giữ.'),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, 'stay'), child: const Text('Ở lại')),
        if (pending > 0) TextButton(onPressed: () => Navigator.pop(ctx, 'queue'), child: const Text('Gửi trước')),
        FilledButton(
          style: pending > 0 ? FilledButton.styleFrom(backgroundColor: AppColors.rose) : null,
          onPressed: () => Navigator.pop(ctx, 'logout'),
          child: Text(pending > 0 ? 'Vẫn đăng xuất' : 'Đăng xuất'),
        ),
      ],
    ),
  );
  if (!context.mounted) return;
  if (r == 'queue') {
    await pushPage(context, const QueueScreen());
    return;
  }
  if (r != 'logout') return;
  TeacherStore.i.clearStudentData();
  await Sync.i.auth.logout();
}
