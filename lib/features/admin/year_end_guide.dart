import 'package:flutter/material.dart';

import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'admin_common.dart';
import 'registry_export.dart';

/// Hướng dẫn kết thúc năm học — màn CHỈ ĐỌC. Không có nút xoá trong app:
/// xoá dữ liệu năm cũ chỉ chạy `ketThucNamHoc()` trong trình soạn thảo Apps Script.
class YearEndGuideScreen extends StatelessWidget {
  const YearEndGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget step(int n, String title, String body, {Widget? action}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AdminCard(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(radius: 16, child: Text('$n', style: const TextStyle(fontWeight: FontWeight.w800))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: t.titleMedium),
                  const SizedBox(height: 4),
                  Text(body, style: t.bodyMedium),
                  if (action != null) ...[const SizedBox(height: 8), action],
                ]),
              ),
            ]),
          ),
        );
    return AppPage(
      title: 'Kết thúc năm học',
      children: [
        const NoticeCard(
          emoji: '🧹',
          text: 'Cuối năm, xứ đoàn lưu sổ bộ rồi xoá điểm danh, điểm, giỏ hoa, ý nguyện của năm cũ để bảo vệ dữ liệu của các em. '
              'Việc xoá KHÔNG làm trong app — chỉ người giữ Google Sheet chạy hàm trong Apps Script.',
          color: AppColors.grape,
        ),
        const SizedBox(height: 12),
        ...staggered([
          step(1, 'Xuất sổ bộ', 'Xuất CSV (Excel) và PDF cho mọi lớp, gồm cả em đã chuyển / nghỉ. Gửi văn phòng giáo xứ lưu trữ.',
              action: OutlinedButton.icon(
                onPressed: () => pushPage(context, const RegistryExportScreen()),
                icon: const Icon(Icons.table_view_rounded),
                label: const Text('Mở Xuất sổ bộ'),
              )),
          step(2, 'In chứng nhận & danh sách bí tích', 'Nếu chưa in: chứng nhận hoàn thành và danh sách xét đủ điều kiện của các lớp.'),
          step(3, 'Tạo bản sao Google Sheet', 'Mở Sheet của xứ → Tệp → Tạo bản sao, đặt tên kiểu "Sổ giáo lý <năm học> (lưu trữ)". '
              'Chỉ chia sẻ bản sao cho người có trách nhiệm.'),
          step(4, 'Xác nhận xoá', 'Ở tab CauHinh, dòng xac_nhan_xoa, gõ vào cột gia_tri: XOA <năm học> (vd. "XOA 2026-2027"). '
              'Giá trị này chỉ sửa được trong Sheet, app không gửi được.'),
          step(5, 'Chạy ketThucNamHoc()', 'Tiện ích mở rộng → Apps Script → chọn hàm ketThucNamHoc → Chạy. Hàm xoá điểm danh, điểm, '
              'giỏ hoa, ý nguyện; bỏ em đã nghỉ; đổi mã đọc mọi lớp (phiếu liên kết cũ hết hiệu lực) rồi tự xoá ô xác nhận.'),
          step(6, 'Chuẩn bị năm mới', 'Sửa nam_hoc, ngay_bat_dau, ngay_ket_thuc trong CauHinh; chuyển lớp cho các em; '
              'in phiếu liên kết mới cho từng lớp.'),
        ]),
        const SizedBox(height: 4),
        Text('Nhật ký thao tác nằm ở tab NhatKy của Sheet.', style: t.bodySmall),
      ],
    );
  }
}
