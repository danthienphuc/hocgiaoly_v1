// #28 Liên lạc phụ huynh: mẫu tin nhắn điền sẵn, mở ứng dụng có sẵn trên máy (gọi điện, SMS, Zalo) — 0 đồng.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/sync/sync.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'teacher_common.dart';

/// Mở đường dẫn bằng ứng dụng ngoài. Đổi trong test để ghi lại thay vì mở thật.
class ContactLauncher {
  ContactLauncher._();
  static Future<bool> Function(Uri uri) launch = (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Chỉ giữ chữ số (và dấu + ở đầu).
String phoneDigits(String raw) {
  final t = raw.trim();
  final d = t.replaceAll(RegExp(r'[^0-9]'), '');
  return t.startsWith('+') ? '+$d' : d;
}

Uri telUri(String phone) => Uri(scheme: 'tel', path: phoneDigits(phone));

/// `sms:<dt>?body=<nội dung>` (mã hoá %20 thay vì '+', để ứng dụng SMS hiện đúng dấu cách).
Uri smsUri(String phone, String body) => Uri.parse('sms:${phoneDigits(phone)}?body=${Uri.encodeComponent(body)}');

/// Zalo không nhận nội dung soạn sẵn qua đường dẫn — chép vào bộ nhớ tạm trước khi mở.
Uri zaloUri(String phone) {
  var d = phoneDigits(phone).replaceAll('+', '');
  if (d.startsWith('84') && d.length > 10) d = '0${d.substring(2)}';
  return Uri.parse('https://zalo.me/$d');
}

enum ContactTemplate { absent, streak, schedule, praise, general }

extension ContactTemplateX on ContactTemplate {
  String get label => switch (this) {
        ContactTemplate.absent => 'Vắng buổi học',
        ContactTemplate.streak => 'Vắng nhiều buổi',
        ContactTemplate.schedule => 'Nhắc lịch học',
        ContactTemplate.praise => 'Khen ngợi',
        ContactTemplate.general => 'Tin chung',
      };
}

/// Soạn sẵn tin nhắn lịch sự gửi phụ huynh.
String contactMessage(ContactTemplate t, {required StudentLite s, required ClassInfo lop, String glv = '', String? day, int streak = 0}) {
  final ph = s.phTen.trim().isEmpty ? 'Quý phụ huynh' : 'anh/chị ${s.phTen.trim()}';
  final em = 'em ${s.displayName}';
  final tenLop = lop.ten.isEmpty ? lop.ma : lop.ten;
  final sign = glv.trim().isEmpty ? '' : '\n— GLV ${glv.trim()}';
  final body = switch (t) {
    ContactTemplate.absent =>
      '$em (lớp $tenLop) vắng buổi giáo lý${day == null ? '' : ' ngày ${shortDay(day)}'}. Xin gia đình cho GLV biết lý do và nhắc em đi học đều. Cảm ơn ${s.phTen.isEmpty ? 'gia đình' : 'anh/chị'}.',
    ContactTemplate.streak =>
      '$em (lớp $tenLop) đã vắng $streak buổi giáo lý liên tiếp. Nếu gia đình có khó khăn gì, xin nhắn cho GLV để cùng giúp em tiếp tục học. Cảm ơn ${s.phTen.isEmpty ? 'gia đình' : 'anh/chị'}.',
    ContactTemplate.schedule =>
      'lớp $tenLop học giáo lý${lop.lichHoc.isEmpty ? '' : ' ${lop.lichHoc}'}${lop.phong.isEmpty ? '' : ' tại ${lop.phong}'}. Xin gia đình nhắc $em đi học đúng giờ. Cảm ơn ${s.phTen.isEmpty ? 'gia đình' : 'anh/chị'}.',
    ContactTemplate.praise =>
      '$em (lớp $tenLop) học giáo lý rất chăm chỉ và ngoan. Xin gia đình tiếp tục khích lệ em. Cảm ơn ${s.phTen.isEmpty ? 'gia đình' : 'anh/chị'}.',
    ContactTemplate.general => 'GLV lớp $tenLop xin thông báo về $em: ',
  };
  return 'Kính chào $ph, $body$sign';
}

/// Bảng liên lạc phụ huynh của một em.
Future<void> showParentContact(BuildContext context,
    {required StudentLite student, required TeacherClassData data, ContactTemplate template = ContactTemplate.general, String? day, int streak = 0}) {
  return showAppSheet<void>(
    context,
    child: ParentContactSheet(student: student, data: data, template: template, day: day, streak: streak),
  );
}

class ParentContactSheet extends StatefulWidget {
  final StudentLite student;
  final TeacherClassData data;
  final ContactTemplate template;
  final String? day;
  final int streak;
  const ParentContactSheet({super.key, required this.student, required this.data, this.template = ContactTemplate.general, this.day, this.streak = 0});

  @override
  State<ParentContactSheet> createState() => _ParentContactSheetState();
}

class _ParentContactSheetState extends State<ParentContactSheet> {
  late ContactTemplate _t = widget.template;
  late final TextEditingController _text = TextEditingController(text: _compose());

  String _compose() => contactMessage(_t,
      s: widget.student, lop: widget.data.lop, glv: Sync.i.auth.me?.ten ?? '', day: widget.day, streak: widget.streak);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _open(Uri uri) async {
    try {
      final ok = await ContactLauncher.launch(uri);
      if (!ok && mounted) showMsg(context, 'Máy này chưa có ứng dụng để mở liên kết này.');
    } catch (_) {
      if (mounted) showMsg(context, 'Không mở được ứng dụng trên máy này.');
    }
  }

  Future<void> _zalo(String phone) async {
    await Clipboard.setData(ClipboardData(text: _text.text));
    if (mounted) showMsg(context, 'Đã chép nội dung — dán vào khung chat Zalo.');
    await _open(zaloUri(phone));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final phone = s.phDt.trim();
    final t = Theme.of(context).textTheme;
    final templates = [
      ContactTemplate.absent,
      if (widget.streak > 0) ContactTemplate.streak,
      ContactTemplate.schedule,
      ContactTemplate.praise,
      ContactTemplate.general,
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Liên lạc phụ huynh', style: t.titleLarge),
      const SizedBox(height: 4),
      Text('${s.displayName}${s.phTen.isEmpty ? '' : ' · PH: ${s.phTen}'}', style: t.bodyMedium),
      if (phone.isNotEmpty) Text(phone, style: t.titleMedium),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final x in templates)
          ChoiceChip(
            label: Text(x.label),
            selected: x == _t,
            onSelected: (_) => setState(() {
              _t = x;
              _text.text = _compose();
            }),
          ),
      ]),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('contact-text'),
        controller: _text,
        minLines: 3,
        maxLines: 7,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Nội dung tin nhắn'),
      ),
      const SizedBox(height: 14),
      if (phone.isEmpty)
        const InfoBox(emoji: 'ℹ️', text: 'Chưa có số điện thoại phụ huynh. Admin xứ đoàn có thể bổ sung trong danh sách học sinh.')
      else
        Row(children: [
          Expanded(child: _ActionButton(icon: Icons.call_rounded, label: 'Gọi', onTap: () => _open(telUri(phone)))),
          const SizedBox(width: 8),
          Expanded(child: _ActionButton(icon: Icons.sms_rounded, label: 'SMS', onTap: () => _open(smsUri(phone, _text.text)))),
          const SizedBox(width: 8),
          Expanded(child: _ActionButton(icon: Icons.chat_rounded, label: 'Zalo', onTap: () => _zalo(phone))),
        ]),
      const SizedBox(height: 8),
      Text('App chỉ mở ứng dụng có sẵn trên máy — không gửi tin thay bạn, không tốn phí.',
          style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
    ]);
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionButton({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => FilledButton.tonal(
        onPressed: onTap,
        style: FilledButton.styleFrom(minimumSize: const Size(0, AppSpace.button), padding: const EdgeInsets.symmetric(horizontal: 8)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 20),
          const SizedBox(width: 6),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ]),
      );
}
