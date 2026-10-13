import 'package:flutter/material.dart';

import '../../ui/widgets.dart';
import '../settings/settings_widgets.dart';
import 'privacy_policy.dart';

/// Giới thiệu: nguồn nội dung, tình trạng duyệt, quyền riêng tư (nói thật, không hứa quá mức).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget para(String s) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(s, style: t.bodyLarge));
    Widget bullet(String emoji, String s) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 30, child: Text(emoji, style: const TextStyle(fontSize: 18))),
            Expanded(child: Text(s, style: t.bodyLarge)),
          ]),
        );

    return AppPage(
      title: 'Về Hoa Thiêng',
      children: [
        Center(
          child: Column(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.asset('assets/images/logo.png', width: 96, height: 96, semanticLabel: 'Biểu tượng Hoa Thiêng'),
            ),
            const SizedBox(height: 10),
            Text('Hoa Thiêng', style: t.headlineSmall),
            Text('Học giáo lý, cầu nguyện và sống đạo mỗi ngày', style: t.bodyMedium, textAlign: TextAlign.center),
          ]),
        ),
        const SectionTitle('Nguồn nội dung', emoji: '📚'),
        para('Kinh, hỏi–đáp giáo lý và câu Lời Chúa được trích nguyên văn từ bộ thủ bản Hồng Ân Huấn Giáo '
            '(Ban Giáo lý Giáo phận Xuân Lộc).'),
        const InfoNote(
          emoji: '⚠️',
          text: 'Cần xin phép Ban Giáo lý Giáo phận Xuân Lộc (và nhóm dịch Kinh Thánh) trước khi phát hành app công khai.',
        ),
        const SizedBox(height: 10),
        para('Các nội dung soạn thêm (câu nhắc, hạnh các thánh, gợi ý cầu nguyện, tình huống, việc lành…) '
            'hiện là bản nháp, cần giáo lý viên và cha xứ duyệt trước khi dùng chính thức.'),
        const SectionTitle('Quyền riêng tư', emoji: '🔒'),
        bullet('📱', 'Mọi dữ liệu (hồ sơ, tiến độ, nhật ký, ý nguyện) chỉ lưu trong máy này.'),
        bullet('🚫', 'App không thu thập dữ liệu, không cần tài khoản, không có quảng cáo, không gửi gì ra ngoài.'),
        bullet('🔔', 'Lời nhắc là thông báo cục bộ do chính máy hẹn giờ, không đi qua máy chủ nào.'),
        bullet('🐑', 'Chiên Con, Chứng Nhân Nhỏ: phụ huynh xem được tiến độ và nhật ký (nên hỏi ý con trước khi đọc).'),
        bullet('🔥', 'Môn Đệ: phụ huynh chỉ thấy “có cầu nguyện hay không” khi bạn trẻ đồng ý. '
            'Không bao giờ thấy nội dung nhật ký, xét mình hay ý nguyện.'),
        bullet('💾', 'Bản sao lưu do phụ huynh tự sao chép và cất giữ; không chứa mã PIN và nội dung riêng tư của hồ sơ Môn Đệ.'),
        const SizedBox(height: 6),
        const InfoNote(
          emoji: '🤍',
          text: 'Nói cho thật: app không thể ngăn người lớn cầm máy của con. App chỉ cam kết không thiết kế '
              'cổng nào để xem nội dung riêng tư. Mã PIN phụ huynh để các con không tự đổi cài đặt, '
              'không nhằm bảo mật cao.',
        ),
        const SizedBox(height: 10),
        TapCard(
          emoji: '📄',
          title: 'Chính sách quyền riêng tư',
          subtitle: 'Bản đầy đủ: dữ liệu nào ở đâu, phần giáo xứ, quyền của bạn',
          compact: true,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen())),
        ),
        const SectionTitle('Tinh thần', emoji: '🌿'),
        para('App là cánh cửa, không phải đích đến. Mỗi phiên ngắn và tự kết thúc để đưa các con ra đời thật: '
            'cầu nguyện cùng gia đình, đi lễ, làm việc lành. Không xếp hạng lòng đạo đức, không phạt khi lỡ một ngày.'),
        const SizedBox(height: 12),
        Center(child: Text('Phiên bản 2.0.0', style: t.bodyMedium)),
      ],
    );
  }
}
