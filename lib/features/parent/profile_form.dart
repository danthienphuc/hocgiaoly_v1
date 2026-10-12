import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/notifications.dart';
import '../../core/profile.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../settings/settings_widgets.dart';

/// Thêm / sửa hồ sơ một em (khu phụ huynh #108). Form dài: cuộn mượt, ô nhập không bị bàn phím che.
class ProfileFormScreen extends StatefulWidget {
  /// null = thêm hồ sơ mới.
  final String? profileId;
  const ProfileFormScreen({super.key, this.profileId});

  @override
  State<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

const _avatars = [
  '🐑', '🕊️', '🔥', '😊', '👧', '👦', '🧒', '👶', '🌟', '🌸', '🌻', '🍀', //
  '⚽', '🎨', '🎵', '🚀', '🦁', '🐻', '🐰', '🦊', '🐼', '🐥', '🐬', '🦋',
];

String fmtYmd(String? s) {
  if (s == null || s.isEmpty) return '';
  final p = s.split('-');
  if (p.length == 3) return '${p[2]}/${p[1]}/${p[0]}';
  if (p.length == 2) return '${p[1]}/${p[0]}';
  return s;
}

class _ProfileFormScreenState extends State<ProfileFormScreen> {
  late final TextEditingController _name;
  late final TextEditingController _saint;
  late final TextEditingController _classCode;
  late AgeGroup _group;
  late String _levelId;
  late String _program;
  late String _avatar;
  String? _birthday;
  String? _baptism;
  String? _patronFeast;
  String? _patronSaintId;
  String? _sacrament;
  late int _weeklyGoal;
  late double _textScale;
  bool _goalTouched = false;

  ChildProfile? get _existing {
    final id = widget.profileId;
    if (id == null) return null;
    for (final p in AppState.i.profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  bool get _isNew => _existing == null;

  @override
  void initState() {
    super.initState();
    final p = _existing;
    _name = TextEditingController(text: p?.name ?? '');
    _saint = TextEditingController(text: p?.saintName ?? '');
    _classCode = TextEditingController(text: p?.classCode ?? '');
    _group = p?.ageGroup ?? AgeGroup.chungNhan;
    _levelId = p?.levelId ?? _group.defaultLevelId;
    _program = p?.program ?? 'hongAn';
    _avatar = p?.avatar ?? _group.emoji;
    _birthday = p?.birthday;
    _baptism = p?.baptismDate;
    _patronFeast = p?.patronFeast;
    _patronSaintId = p?.patronSaintId;
    _sacrament = p?.sacramentDate;
    _weeklyGoal = p?.weeklyGoal ?? (_group == AgeGroup.chienCon ? 3 : 4);
    _textScale = p?.textScale ?? 1.0;
  }

  @override
  void dispose() {
    _name.dispose();
    _saint.dispose();
    _classCode.dispose();
    super.dispose();
  }

  void _setGroup(AgeGroup g) {
    setState(() {
      if (_avatar == _group.emoji) _avatar = g.emoji;
      _group = g;
      _levelId = g.defaultLevelId;
      if (_isNew && !_goalTouched) _weeklyGoal = g == AgeGroup.chienCon ? 3 : 4;
    });
  }

  List<(String, String)> get _levels {
    final ls = [
      ...Content.i.levelsFor(_program),
      if (_group == AgeGroup.monDe) ...Content.i.levelsFor('honNhan'),
    ];
    if (ls.isNotEmpty) return [for (final l in ls) (l.id, '${l.short} · ${l.title}')];
    return const [
      ('cap1', 'Cấp I · Đến Bàn Tiệc Thánh'),
      ('cap2', 'Cấp II · Lớn Lên Trong Chúa Thánh Thần'),
      ('cap3', 'Cấp III · Sống Đạo'),
      ('tuyenhua', 'Tuyên hứa Vào Đời'),
    ];
  }

  Future<String?> _pickDate({String? initial, required DateTime first, required DateTime last, String? help}) async {
    DateTime init;
    try {
      init = initial == null || initial.split('-').length != 3 ? DateTime.now() : parseYmd(initial);
    } catch (_) {
      init = DateTime.now();
    }
    if (init.isBefore(first)) init = first;
    if (init.isAfter(last)) init = last;
    final d = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: first,
      lastDate: last,
      helpText: help,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    return d == null ? null : ymd(d);
  }

  Future<void> _pickPatron() async {
    final r = await showAppSheet<Object>(context, child: _SaintPicker(selectedId: _patronSaintId));
    if (!mounted || r == null) return;
    if (r is Saint) {
      setState(() {
        _patronSaintId = r.id;
        _patronFeast = r.feast.isEmpty ? _patronFeast : r.feast;
        if (_saint.text.trim().isEmpty) _saint.text = _shortSaintName(r.name);
      });
    } else if (r == 'date') {
      final d = await _pickDate(
        initial: _patronFeast == null ? null : '${DateTime.now().year}-$_patronFeast',
        first: DateTime(DateTime.now().year, 1, 1),
        last: DateTime(DateTime.now().year, 12, 31),
        help: 'Ngày lễ thánh bổn mạng',
      );
      if (d != null && mounted) setState(() => _patronFeast = d.substring(5));
    } else if (r == 'clear') {
      setState(() {
        _patronFeast = null;
        _patronSaintId = null;
      });
    }
  }

  static String _shortSaintName(String name) {
    var n = name.trim();
    for (final pre in const ['Thánh ', 'Chân phước ', 'Đức Mẹ ']) {
      if (n.startsWith(pre)) n = n.substring(pre.length);
    }
    final cut = n.indexOf(RegExp(r'[,(–-]'));
    return (cut > 0 ? n.substring(0, cut) : n).trim();
  }

  bool _saving = false;

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showSnack(context, 'Hãy nhập tên gọi của con.');
      return;
    }
    if (_saving) return;
    _saving = true;
    final state = AppState.i;
    // Chờ lần lưu đang chạy xong trước khi thêm hồ sơ (AppState.save duyệt danh sách hồ sơ).
    await state.save();
    if (!mounted) return;
    ChildProfile p;
    final old = _existing;
    if (old == null) {
      final prevActive = state.profiles.isEmpty ? null : state.active?.id;
      p = state.addProfile(
        name: name,
        group: _group,
        saintName: _saint.text.trim(),
        avatar: _avatar,
        levelId: _levelId,
        program: _program,
      );
      // Thêm hồ sơ cho anh chị em không tự chuyển hồ sơ đang dùng.
      if (prevActive != null) state.switchProfile(prevActive);
    } else {
      p = old;
      if (p.levelId != _levelId) {
        final lv = Content.i.level(_levelId);
        p.currentLessonId = lv == null || lv.lessons.isEmpty ? null : lv.lessons.first.id;
      }
      p
        ..name = name
        ..saintName = _saint.text.trim()
        ..ageGroup = _group
        ..levelId = _levelId
        ..program = _program
        ..avatar = _avatar;
    }
    final code = _classCode.text.trim();
    p
      ..birthday = _birthday
      ..baptismDate = _baptism
      ..patronFeast = _patronFeast
      ..patronSaintId = _patronSaintId
      ..sacramentDate = _sacrament
      ..classCode = code.isEmpty ? null : code
      ..weeklyGoal = _weeklyGoal
      ..textScale = _textScale;
    state.updateProfile(p);
    unawaited(ReminderService.i.reschedule());
    Navigator.pop(context, p.id);
    showSnack(context, old == null ? 'Đã thêm hồ sơ $name.' : 'Đã lưu hồ sơ $name.');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final now = DateTime.now();
    final today = dateOnly(now);
    final saint = _patronSaintId == null ? null : Content.i.saint(_patronSaintId!);
    final patronText = [
      if (saint != null) saint.name,
      if (_patronFeast != null) 'lễ ${fmtYmd(_patronFeast)}',
    ].join(' · ');
    int? daysLeft;
    if (_sacrament != null) {
      try {
        daysLeft = parseYmd(_sacrament!).difference(today).inDays;
      } catch (_) {}
    }

    return AppPage(
      title: _isNew ? 'Thêm hồ sơ' : 'Sửa hồ sơ',
      bottom: BigButton(_isNew ? 'Thêm hồ sơ' : 'Lưu hồ sơ', emoji: '💾', onPressed: _save),
      children: [
        // ── Hình đại diện
        Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Container(
              key: ValueKey(_avatar),
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _group.seed.withValues(alpha: .16), shape: BoxShape.circle),
              child: Text(_avatar, style: const TextStyle(fontSize: 44)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final a in _avatars)
              Semantics(
                button: true,
                selected: a == _avatar,
                label: 'Hình đại diện $a',
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _avatar = a),
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: a == _avatar ? Theme.of(context).colorScheme.primaryContainer : null,
                      border: a == _avatar ? Border.all(color: Theme.of(context).colorScheme.primary, width: 2) : null,
                    ),
                    child: Text(a, style: const TextStyle(fontSize: 24)),
                  ),
                ),
              ),
          ],
        ),

        // ── Tên
        const SectionTitle('Tên gọi', emoji: '✏️'),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Tên gọi của con', hintText: 'Ví dụ: Na, Bình, Minh'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _saint,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Tên thánh', hintText: 'Ví dụ: Maria, Giuse, Têrêsa'),
        ),

        // ── Hồ sơ lứa tuổi
        const SectionTitle('Hồ sơ lứa tuổi', emoji: '🌱'),
        SettingsCard(children: [
          for (final g in AgeGroup.values)
            SelectTile(
              emoji: g.emoji,
              title: g.label,
              subtitle: '${g.ages} · ${g.sacramentGoal}',
              selected: _group == g,
              onTap: () => _setGroup(g),
            ),
        ]),
        if (!_isNew && _existing!.ageGroup != _group) ...[
          const SizedBox(height: 10),
          const InfoNote(emoji: '🎉', text: 'Lên cấp: Vườn Nho, Album và các câu đã thuộc được giữ nguyên.'),
        ],
        if (_group == AgeGroup.monDe) ...[
          const SizedBox(height: 10),
          const InfoNote(
            emoji: '🔒',
            text: 'Hồ sơ Môn Đệ tôn trọng riêng tư: phụ huynh không xem được nhật ký, xét mình hay ý nguyện của bạn trẻ. '
                'Bạn ấy có thể tự chọn cho bố mẹ thấy mình “có cầu nguyện hay không”.',
          ),
        ],

        // ── Cấp & chương trình
        const SectionTitle('Cấp giáo lý', emoji: '📚'),
        SettingsCard(children: [
          for (final (id, label) in _levels)
            SelectTile(title: label, selected: _levelId == id, onTap: () => setState(() => _levelId = id)),
        ]),
        const SizedBox(height: 12),
        Text('Chương trình', style: t.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(minimumSize: const Size(0, 48)),
            segments: const [
              ButtonSegment(value: 'hongAn', label: Text('Hồng Ân')),
              ButtonSegment(value: 'hiepThong', label: Text('Hiệp Thông')),
            ],
            selected: {_program},
            onSelectionChanged: (s) => setState(() {
              _program = s.first;
              // Giữ cấp nếu còn thuộc chương trình mới; nếu không thì chọn cấp mặc định theo lứa tuổi.
              if (!_levels.any((l) => l.$1 == _levelId)) {
                final ht = {AgeGroup.chienCon: 'ht1', AgeGroup.chungNhan: 'ht4', AgeGroup.monDe: 'ht7'}[_group]!;
                _levelId = _program == 'hiepThong' && Content.i.level(ht) != null ? ht : _group.defaultLevelId;
              }
            }),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _classCode,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Mã lớp (nếu có)', hintText: 'Do giáo lý viên cung cấp'),
        ),

        // ── Ngày đặc biệt
        const SectionTitle('Ngày đặc biệt', emoji: '📅'),
        SettingsCard(children: [
          _DateTile(
            emoji: '🎂',
            title: 'Sinh nhật',
            value: _birthday,
            onTap: () async {
              final d = await _pickDate(initial: _birthday, first: DateTime(1990), last: today, help: 'Sinh nhật của con');
              if (d != null) setState(() => _birthday = d);
            },
            onClear: () => setState(() => _birthday = null),
          ),
          _DateTile(
            emoji: '💧',
            title: 'Ngày Rửa Tội',
            value: _baptism,
            onTap: () async {
              final d = await _pickDate(initial: _baptism, first: DateTime(1990), last: today, help: 'Ngày Rửa Tội');
              if (d != null) setState(() => _baptism = d);
            },
            onClear: () => setState(() => _baptism = null),
          ),
          SettingsTile(
            emoji: '😇',
            title: 'Thánh bổn mạng',
            value: patronText.isEmpty ? 'Chưa chọn' : patronText,
            onTap: _pickPatron,
          ),
          _DateTile(
            emoji: '🕊️',
            title: 'Ngày ${_group.sacramentGoal}',
            value: _sacrament,
            extra: daysLeft == null
                ? null
                : daysLeft > 0
                    ? 'còn $daysLeft ngày'
                    : daysLeft == 0
                        ? 'hôm nay!'
                        : 'đã qua',
            onTap: () async {
              final d = await _pickDate(
                initial: _sacrament,
                first: today.subtract(const Duration(days: 365)),
                last: today.add(const Duration(days: 365 * 4)),
                help: 'Ngày lãnh bí tích',
              );
              if (d != null) setState(() => _sacrament = d);
            },
            onClear: () => setState(() => _sacrament = null),
          ),
        ]),
        const SizedBox(height: 8),
        Text('Các ngày này dùng cho lời nhắc ngày đặc biệt và đếm ngược bí tích. Chỉ lưu trong máy.',
            style: t.bodyMedium?.copyWith(color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : AppColors.inkSoft)),

        // ── Mục tiêu tuần
        const SectionTitle('Mục tiêu mỗi tuần', emoji: '🎯'),
        SettingsCard(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$_weeklyGoal/7 ngày cầu nguyện', style: t.titleMedium),
            Slider(
              value: _weeklyGoal.toDouble(),
              min: 2,
              max: 7,
              divisions: 5,
              label: '$_weeklyGoal ngày',
              onChanged: (v) => setState(() {
                _weeklyGoal = v.round();
                _goalTouched = true;
              }),
            ),
            Text(
              _weeklyGoal >= 7
                  ? 'Cả 7 ngày đều cầu nguyện thì tuần được tính vào chuỗi tuần.'
                  : 'Tuần nào đạt $_weeklyGoal ngày là được tính vào chuỗi tuần. ${7 - _weeklyGoal} ngày còn lại là '
                      '“ngày ân sủng”: lỡ một ngày không sao, con không mất gì cả.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: 8),
          ]),
        ]),

        // ── Cỡ chữ
        const SectionTitle('Cỡ chữ', emoji: '🔤'),
        SettingsCard(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              'Lạy Cha chúng con ở trên trời…',
              textScaler: TextScaler.linear(_group.textScale * _textScale),
              style: t.bodyLarge?.copyWith(fontFamily: scriptureFont),
            ),
            Slider(
              value: _textScale,
              min: 0.9,
              max: 1.4,
              divisions: 5,
              label: '${(_textScale * 100).round()}%',
              onChanged: (v) => setState(() => _textScale = (v * 10).round() / 10),
            ),
          ]),
        ]),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _DateTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String? value;
  final String? extra;
  final VoidCallback onTap;
  final VoidCallback onClear;
  const _DateTile({required this.emoji, required this.title, required this.value, this.extra, required this.onTap, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final has = value != null && value!.isNotEmpty;
    return SettingsTile(
      emoji: emoji,
      title: title,
      value: has ? [fmtYmd(value), if (extra != null) extra!].join(' · ') : 'Chưa nhập',
      onTap: onTap,
      trailing: has
          ? IconButton(tooltip: 'Xoá ngày', icon: const Icon(Icons.close_rounded), onPressed: onClear)
          : null,
    );
  }
}

/// Chọn thánh bổn mạng từ danh sách các thánh (tìm không cần gõ dấu).
class _SaintPicker extends StatefulWidget {
  final String? selectedId;
  const _SaintPicker({this.selectedId});
  @override
  State<_SaintPicker> createState() => _SaintPickerState();
}

class _SaintPickerState extends State<_SaintPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final saints = Content.i.saints;
    final q = foldVietnamese(_q);
    final matches = (q.isEmpty ? saints : saints.where((s) => foldVietnamese(s.name).contains(q))).take(40).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Thánh bổn mạng', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      if (saints.isEmpty)
        const InfoNote(
          emoji: '📖',
          text: 'Danh sách các thánh đang được soạn. Bạn có thể chọn ngày lễ bổn mạng bằng lịch.',
        )
      else ...[
        TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Tìm tên thánh (không cần dấu)'),
          onChanged: (v) => setState(() => _q = v),
        ),
        const SizedBox(height: 8),
        for (final s in matches)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            minVerticalPadding: 10,
            leading: Text(s.emoji, style: const TextStyle(fontSize: 26)),
            title: Text(s.name),
            subtitle: Text([if (s.feast.isNotEmpty) 'Lễ ${fmtYmd(s.feast)}', if (s.title.isNotEmpty) s.title].join(' · '),
                maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: s.id == widget.selectedId ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary) : null,
            onTap: () => Navigator.pop(context, s),
          ),
        if (matches.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Không tìm thấy — thử tên khác nhé.')),
      ],
      const SizedBox(height: 12),
      BigButton('Chọn ngày lễ bằng lịch', emoji: '📅', outlined: true, onPressed: () => Navigator.pop(context, 'date')),
      const SizedBox(height: 8),
      TextButton(onPressed: () => Navigator.pop(context, 'clear'), child: const Text('Bỏ chọn thánh bổn mạng')),
    ]);
  }
}

/// Bỏ dấu tiếng Việt để tìm kiếm ("Giuse" = "giuse", "Têrêsa" = "teresa").
String foldVietnamese(String s) {
  const groups = {
    'a': 'àáạảãâầấậẩẫăằắặẳẵ',
    'e': 'èéẹẻẽêềếệểễ',
    'i': 'ìíịỉĩ',
    'o': 'òóọỏõôồốộổỗơờớợởỡ',
    'u': 'ùúụủũưừứựửữ',
    'y': 'ỳýỵỷỹ',
    'd': 'đ',
  };
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    var out = ch;
    for (final e in groups.entries) {
      if (e.value.contains(ch)) {
        out = e.key;
        break;
      }
    }
    b.write(out);
  }
  return b.toString().trim();
}
