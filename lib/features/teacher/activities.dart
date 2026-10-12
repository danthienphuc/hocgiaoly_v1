// #26 Kho sinh hoạt vòng tròn: trò chơi, băng reo, cử điệu, bài hát — lọc theo lứa tuổi / loại / chủ đề.
// Nguồn: assets/content/activities.json (bản nháp, cần GLV duyệt) + mục đã duyệt từ máy chủ giáo xứ.
// GLV đề xuất mục mới qua activity.put (chờ admin duyệt).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../learn/learn_common.dart' show foldVi;
import 'teacher_common.dart';

const activityKinds = ['tro_choi', 'bang_reo', 'cu_dieu', 'bai_hat'];
const ageBands = ['6-8', '9-11', '12+'];

String activityKindLabel(String k) => switch (k) {
      'tro_choi' => 'Trò chơi',
      'bang_reo' => 'Băng reo',
      'cu_dieu' => 'Cử điệu',
      'bai_hat' => 'Bài hát',
      _ => 'Sinh hoạt',
    };

String activityKindEmoji(String k) => switch (k) {
      'tro_choi' => '🎲',
      'bang_reo' => '👏',
      'cu_dieu' => '🙌',
      'bai_hat' => '🎵',
      _ => '✨',
    };

String ageBandLabel(String a) => switch (a) {
      '6-8' => '6–8 tuổi',
      '9-11' => '9–11 tuổi',
      '12+' => '12+ tuổi',
      _ => a,
    };

/// Một sinh hoạt (trong app hoặc từ máy chủ).
class Activity {
  final String id;
  final String loai;
  final String ten;
  final List<String> luaTuoi;
  final List<String> chuDe;
  final String moTa;
  final String link;

  /// Từ máy chủ giáo xứ (false = có sẵn trong app, bản nháp).
  final bool fromServer;
  final bool duyet;
  final bool cuaToi;
  const Activity({
    required this.id,
    required this.loai,
    required this.ten,
    this.luaTuoi = const [],
    this.chuDe = const [],
    this.moTa = '',
    this.link = '',
    this.fromServer = false,
    this.duyet = false,
    this.cuaToi = false,
  });

  factory Activity.fromJson(Map<String, dynamic> j) => Activity(
        id: '${j['id'] ?? ''}',
        loai: '${j['loai'] ?? ''}',
        ten: '${j['ten'] ?? ''}',
        luaTuoi: (j['luaTuoi'] is List ? j['luaTuoi'] as List : const []).map((e) => '$e').toList(),
        chuDe: (j['chuDe'] is List ? j['chuDe'] as List : const []).map((e) => '$e').toList(),
        moTa: '${j['moTa'] ?? ''}',
        link: '${j['link'] ?? ''}',
      );

  /// Mục từ máy chủ: `lua_tuoi`, `chu_de` là chữ tự do ("6-8, 9-11", "Lời Chúa, Ôn bài").
  factory Activity.fromShared(SharedActivity a) {
    final ages = [
      for (final b in ageBands)
        if (a.luaTuoi.replaceAll('–', '-').replaceAll(' ', '').contains(b)) b,
    ];
    return Activity(
      id: a.id,
      loai: a.loai,
      ten: a.ten,
      luaTuoi: ages,
      chuDe: a.chuDe.split(RegExp(r'[,;]')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      moTa: a.moTa,
      link: a.link,
      fromServer: true,
      duyet: a.duyet,
      cuaToi: a.cuaToi,
    );
  }

  /// Hợp mọi lứa tuổi khi không ghi lứa tuổi.
  bool fitsAge(String band) => luaTuoi.isEmpty || luaTuoi.contains(band);

  String get statusLabel => !fromServer ? 'Bản nháp — cần GLV duyệt' : (duyet ? 'Đã duyệt' : 'Chờ admin duyệt');

  /// Dòng tóm tắt để chèn vào giáo án.
  String get planText => '${activityKindLabel(loai)}: $ten${moTa.isEmpty ? '' : ' — $moTa'}';
}

class ActivityLibrary {
  final String status;
  final String about;
  final List<String> topics;
  final List<Activity> items;
  const ActivityLibrary({this.status = '', this.about = '', this.topics = const [], this.items = const []});

  factory ActivityLibrary.fromJson(Map<String, dynamic> j) => ActivityLibrary(
        status: '${j['status'] ?? ''}',
        about: '${j['about'] ?? ''}',
        topics: (j['topics'] is List ? j['topics'] as List : const []).map((e) => '$e').toList(),
        items: (j['items'] is List ? j['items'] as List : const []).whereType<Map>().map((e) => Activity.fromJson(Map<String, dynamic>.from(e))).toList(),
      );
}

ActivityLibrary? _cached;

/// Đọc assets/content/activities.json (một lần).
Future<ActivityLibrary> loadActivities({AssetBundle? bundle}) async {
  final c = _cached;
  if (c != null && bundle == null) return c;
  try {
    final raw = await (bundle ?? rootBundle).loadString('assets/content/activities.json');
    return _cached = ActivityLibrary.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  } catch (e) {
    debugPrint('Không đọc được activities.json: $e');
    return const ActivityLibrary();
  }
}

/// Lọc theo lứa tuổi / loại / chủ đề / từ khoá (không dấu).
List<Activity> filterActivities(Iterable<Activity> items, {String? age, String? kind, String? topic, String query = ''}) {
  final q = foldVi(query.trim());
  return [
    for (final a in items)
      if ((age == null || a.fitsAge(age)) &&
          (kind == null || a.loai == kind) &&
          (topic == null || a.chuDe.contains(topic)) &&
          (q.isEmpty || foldVi('${a.ten} ${a.moTa} ${a.chuDe.join(' ')}').contains(q)))
        a,
  ];
}

/// Lứa tuổi tương ứng một cấp (theo hồ sơ tuổi của cấp).
String ageBandForLevel(String ageGroupName) => switch (ageGroupName) {
      'chienCon' => '6-8',
      'chungNhan' => '9-11',
      _ => '12+',
    };

class ActivitiesScreen extends StatefulWidget {
  /// Mở để chọn một sinh hoạt cho giáo án — trả về [Activity] qua Navigator.pop.
  final bool pickMode;
  final String? initialAge;
  const ActivitiesScreen({super.key, this.pickMode = false, this.initialAge});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  ActivityLibrary _lib = const ActivityLibrary();
  List<Activity> _server = const [];
  String? _serverError;
  bool _loading = true;
  late String? _age = widget.initialAge;
  String? _kind;
  String? _topic;
  String _query = '';

  bool get _online => Sync.i.configured && Sync.i.auth.state == TeacherAuthState.unlocked;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool force = false}) async {
    final lib = await loadActivities();
    if (!mounted) return;
    setState(() {
      _lib = lib;
      _loading = false;
    });
    if (!_online) return;
    try {
      final shared = await Sync.i.teacher.shared(force: force);
      if (!mounted) return;
      setState(() {
        _server = shared.sinhHoat.where((a) => a.duyet || a.cuaToi).map(Activity.fromShared).toList();
        _serverError = null;
      });
    } catch (e) {
      if (mounted) setState(() => _serverError = errorText(e));
    }
  }

  List<String> get _topics => {..._lib.topics, for (final a in _server) ...a.chuDe}.toList();

  Future<void> _open(Activity a) async {
    final use = await showAppSheet<bool>(context, child: _ActivityDetail(activity: a, pickMode: widget.pickMode));
    if (use == true && mounted) Navigator.pop(context, a);
  }

  Future<void> _propose() async {
    if (!_online) {
      showMsg(context, 'Cần đăng nhập giáo lý viên để gửi đề xuất.');
      return;
    }
    final p = await showAppSheet<Map<String, dynamic>>(context, child: _ProposeSheet(topics: _topics));
    if (p == null || !mounted) return;
    try {
      await Sync.i.teacher.putActivity(p);
      if (mounted) showMsg(context, 'Đã gửi đề xuất "${p['ten']}" — chờ admin duyệt.');
    } catch (e) {
      if (mounted) showErr(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = [..._server, ..._lib.items];
    final list = filterActivities(all, age: _age, kind: _kind, topic: _topic, query: _query);
    final t = Theme.of(context).textTheme;
    return AppPage(
      title: widget.pickMode ? 'Chọn sinh hoạt' : 'Kho sinh hoạt',
      actions: [
        if (!widget.pickMode)
          IconButton(tooltip: 'Đề xuất sinh hoạt', onPressed: _propose, icon: const Icon(Icons.add_circle_outline_rounded)),
      ],
      children: [
        if (_lib.status.isNotEmpty)
          InfoBox(emoji: '📝', text: '${_lib.status}. Bài hát chỉ ghi tên — lời xem trong sách hát của giáo xứ.', color: const Color(0xFFD99A1E)),
        if (_serverError != null) ...[const SizedBox(height: 8), InfoBox(emoji: '📴', text: _serverError!, color: AppColors.inkSoft)],
        const SizedBox(height: 10),
        TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Tìm (không cần dấu)'),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        _chips<String?>(
          [null, ...activityKinds],
          _kind,
          (k) => k == null ? 'Mọi loại' : '${activityKindEmoji(k)} ${activityKindLabel(k)}',
          (k) => setState(() => _kind = k),
        ),
        _chips<String?>([null, ...ageBands], _age, (a) => a == null ? 'Mọi lứa tuổi' : ageBandLabel(a), (a) => setState(() => _age = a)),
        _chips<String?>([null, ..._topics], _topic, (c) => c ?? 'Mọi chủ đề', (c) => setState(() => _topic = c)),
        const SizedBox(height: 6),
        Text('${list.length} sinh hoạt', style: t.labelLarge),
        const SizedBox(height: 6),
        if (_loading)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else if (list.isEmpty)
          const InfoBox(emoji: '🔎', text: 'Không có sinh hoạt phù hợp bộ lọc.')
        else
          ...staggered([
            for (final a in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TapCard(
                  key: ValueKey('act-${a.id}'),
                  emoji: activityKindEmoji(a.loai),
                  compact: true,
                  color: a.fromServer ? AppColors.leaf : null,
                  title: a.ten,
                  subtitle: [
                    activityKindLabel(a.loai),
                    a.luaTuoi.isEmpty ? 'mọi lứa tuổi' : a.luaTuoi.map(ageBandLabel).join(', '),
                    if (a.fromServer) a.statusLabel,
                  ].join(' · '),
                  onTap: () => _open(a),
                ),
              ),
          ], stepMs: 25),
        if (!widget.pickMode) ...[
          const SizedBox(height: 8),
          BigButton('Đề xuất sinh hoạt mới', emoji: '➕', outlined: true, onPressed: _propose),
        ],
      ],
    );
  }

  Widget _chips<T>(List<T> values, T selected, String Function(T) label, ValueChanged<T> onSelect) => SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final v in values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: Text(label(v)), selected: v == selected, onSelected: (_) => onSelect(v)),
            ),
        ]),
      );
}

class _ActivityDetail extends StatelessWidget {
  final Activity activity;
  final bool pickMode;
  const _ActivityDetail({required this.activity, this.pickMode = false});
  @override
  Widget build(BuildContext context) {
    final a = activity;
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${activityKindEmoji(a.loai)} ${a.ten}', style: t.titleLarge),
      const SizedBox(height: 4),
      Text([
        activityKindLabel(a.loai),
        a.luaTuoi.isEmpty ? 'mọi lứa tuổi' : a.luaTuoi.map(ageBandLabel).join(', '),
        if (a.chuDe.isNotEmpty) a.chuDe.join(', '),
      ].join(' · '), style: t.bodyMedium?.copyWith(color: AppColors.inkSoft)),
      const SizedBox(height: 12),
      Text(a.moTa.isEmpty ? '(Chưa có mô tả)' : a.moTa, style: t.bodyLarge),
      if (a.link.isNotEmpty) ...[const SizedBox(height: 8), SelectableText(a.link, style: t.bodyMedium)],
      const SizedBox(height: 12),
      Text(a.statusLabel, style: t.labelMedium?.copyWith(color: a.fromServer && a.duyet ? AppColors.leaf : const Color(0xFFB7791F))),
      if (pickMode) ...[
        const SizedBox(height: 14),
        BigButton('Dùng cho giáo án', emoji: '✅', onPressed: () => Navigator.pop(context, true)),
      ],
    ]).animate().fadeIn(duration: 200.ms);
  }
}

class _ProposeSheet extends StatefulWidget {
  final List<String> topics;
  const _ProposeSheet({required this.topics});
  @override
  State<_ProposeSheet> createState() => _ProposeSheetState();
}

class _ProposeSheetState extends State<_ProposeSheet> {
  final _ten = TextEditingController();
  final _moTa = TextEditingController();
  String _loai = 'tro_choi';
  final Set<String> _ages = {};
  final Set<String> _topics = {};
  String? _error;

  @override
  void dispose() {
    _ten.dispose();
    _moTa.dispose();
    super.dispose();
  }

  void _submit() {
    final ten = _ten.text.trim();
    if (ten.isEmpty) {
      setState(() => _error = 'Hãy nhập tên sinh hoạt.');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'loai': _loai,
      'ten': ten,
      'luaTuoi': ageBands.where(_ages.contains).join(', '),
      'chuDe': _topics.join(', '),
      'moTa': _moTa.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Đề xuất sinh hoạt', style: t.titleLarge),
      const SizedBox(height: 4),
      Text('Gửi lên kho chung của xứ đoàn; admin duyệt rồi mới hiện cho GLV khác. Bài hát: chỉ ghi tên, không chép lời.', style: t.bodyMedium),
      const SizedBox(height: 12),
      TextField(controller: _ten, decoration: const InputDecoration(labelText: 'Tên sinh hoạt'), textCapitalization: TextCapitalization.sentences),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final k in activityKinds)
          ChoiceChip(label: Text(activityKindLabel(k)), selected: k == _loai, onSelected: (_) => setState(() => _loai = k)),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final a in ageBands)
          FilterChip(
              label: Text(ageBandLabel(a)),
              selected: _ages.contains(a),
              onSelected: (on) => setState(() => on ? _ages.add(a) : _ages.remove(a))),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in widget.topics)
          FilterChip(label: Text(c), selected: _topics.contains(c), onSelected: (on) => setState(() => on ? _topics.add(c) : _topics.remove(c))),
      ]),
      const SizedBox(height: 10),
      TextField(
        controller: _moTa,
        minLines: 3,
        maxLines: 6,
        decoration: const InputDecoration(labelText: 'Mô tả ngắn (cách chơi, ý nghĩa)'),
        textCapitalization: TextCapitalization.sentences,
      ),
      if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: t.bodyMedium?.copyWith(color: AppColors.rose))],
      const SizedBox(height: 14),
      BigButton('Gửi đề xuất', emoji: '📤', onPressed: _submit),
    ]);
  }
}
