// #74 Mỗi câu một hình: gắn một biểu tượng cho mỗi câu hỏi–đáp (nhớ bằng cả chữ lẫn hình).
// Quy tắc (idea/03 §11): cùng một khái niệm luôn dùng cùng một hình ở mọi bài — "bộ chữ hình" nhất quán;
// không có hình nào vẽ Chúa Giêsu đang nói một câu mới. Bảng từ khoá → hình là bản nháp, GLV duyệt.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/app_state.dart';
import '../../core/models.dart';
import '../explore/common/explore_common.dart' show foldVi;

/// (từ khoá không dấu, hình, chú thích) — xếp từ cụ thể đến chung: dòng đầu tiên khớp sẽ được dùng.
const qaPictureRules = <(List<String>, String, String)>[
  (['rua toi'], '💧', 'Rửa tội'),
  (['them suc'], '🔥', 'Thêm sức'),
  (['xuc dau'], '🫒', 'Xức dầu'),
  (['truyen chuc', 'linh muc', 'giam muc', 'pho te', 'chu chan'], '🙌', 'Chức thánh'),
  (['hon phoi', 'vo chong', 'gia dinh'], '💍', 'Gia đình'),
  (['xet minh'], '🔍', 'Xét mình'),
  (['den toi'], '💝', 'Đền tội'),
  (['hoa giai', 'giai toi', 'xung toi', 'an nan', 'thong hoi', 'sam hoi', 'tha toi', 'tha thu'], '🤝', 'Tha thứ'),
  (['ruoc le', 'thanh the', 'minh mau', 'minh thanh', 'banh ruou'], '🍞', 'Thánh Thể'),
  (['thanh le'], '🕯️', 'Thánh Lễ'),
  (['bi tich'], '✨', 'Bí tích'),
  (['ba ngoi'], '☘️', 'Ba Ngôi'),
  (['chua thanh than', 'than khi', 'bay on'], '🕊️', 'Chúa Thánh Thần'),
  (['duc maria', 'duc ma ri a', 'ma ri a', 'duc me', 'trinh nu'], '🌹', 'Đức Maria'),
  (['thien than'], '👼', 'Thiên thần'),
  (['dieu ran', 'luat chua', 'muoi dieu'], '📜', 'Điều răn'),
  (['thao kinh', 'cha me'], '👨‍👩‍👧', 'Cha mẹ'),
  (['su song', 'giet nguoi'], '🌱', 'Sự sống'),
  (['trong sach', 'dam duc'], '🤍', 'Trong sạch'),
  (['cong bang', 'cua nguoi', 'lay cua'], '⚖️', 'Công bằng'),
  (['su that', 'lam chung doi', 'noi doi'], '🗣️', 'Sự thật'),
  (['toi to tong', 'sa nga'], '🍎', 'Tội tổ tông'),
  (['toi trong', 'toi nhe', 'toi la gi', 'toi loi', 'cam do'], '🌧️', 'Tội'),
  (['kho nan', 'thap gia', 'thanh gia', 'chiu chet'], '✝️', 'Thánh giá'),
  (['song lai', 'phuc sinh'], '🌅', 'Phục sinh'),
  (['len troi', 'thien dang', 'nuoc troi', 'song muon doi', 'vinh cuu', 'doi doi'], '☁️', 'Nước Trời'),
  (['phan xet'], '⚖️', 'Phán xét'),
  (['lam nguoi', 'nhap the', 'giang sinh', 'be lem'], '👶', 'Giáng sinh'),
  (['sang tao', 'tao dung', 'tao thanh', 'quan phong'], '🌍', 'Sáng tạo'),
  (['lay cha', 'cau nguyen', 'kinh nguyen'], '🙏', 'Cầu nguyện'),
  (['kinh thanh', 'loi chua', 'tin mung', 'mac khai'], '📖', 'Lời Chúa'),
  (['hoi thanh', 'giao hoi'], '⛪', 'Hội Thánh'),
  (['chua nhat', 'ngay le'], '📅', 'Ngày Chúa nhật'),
  (['danh chua', 'danh thanh'], '🔆', 'Danh Thánh'),
  (['phung vu'], '🎶', 'Phụng vụ'),
  (['on goi', 'dang minh', 'tu tri'], '🌾', 'Ơn gọi'),
  (['luong tam'], '🧭', 'Lương tâm'),
  (['nhan duc', 'duc tin', 'duc cay', 'duc men'], '🌟', 'Nhân đức'),
  (['on chua', 'an sung', 'on thanh'], '🎁', 'Ơn Chúa'),
  (['cac thanh', 'hiep thong'], '😇', 'Các thánh'),
  (['tong do', 'mon de', 'lam chung', 'truyen giao'], '📢', 'Làm chứng'),
  (['thien chua', 'chua cha'], '☀️', 'Thiên Chúa'),
  (['giesu', 'gie su', 'ki to', 'kito'], '✝️', 'Chúa Giêsu'),
];

String _fold(String s) => ' ${foldVi(s).replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').replaceAll(RegExp(r'\s+'), ' ')} ';

(String, String)? _match(String text) {
  final f = _fold(text);
  for (final (keys, emoji, label) in qaPictureRules) {
    for (final k in keys) {
      if (f.contains(' $k ')) return (emoji, label);
    }
  }
  return null;
}

/// Hình (emoji) cho một câu hỏi–đáp: dò câu hỏi trước, rồi đến câu trả lời.
String qaPicture(QA qa) => qaPictureFor(qa.q, qa.a).$1;

/// (hình, chú thích ngắn) — dùng chung cho thẻ ôn khi chỉ có chữ.
(String, String) qaPictureFor(String question, [String answer = '']) =>
    _match(question) ?? _match(answer) ?? ('💡', 'Ghi nhớ');

/// Hình của câu hỏi–đáp kèm chú thích (quy tắc vẽ #74: hình luôn có chữ bên dưới). Bồng bềnh nhẹ.
class QaPictureBadge extends StatelessWidget {
  final String question;
  final String answer;
  final double size;
  final bool caption;
  const QaPictureBadge({super.key, required this.question, this.answer = '', this.size = 44, this.caption = true});
  @override
  Widget build(BuildContext context) {
    final (emoji, label) = qaPictureFor(question, answer);
    final off = AppState.i.reduceMotion || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    Widget e = Text(emoji, style: TextStyle(fontSize: size));
    if (!off) {
      e = e
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .moveY(begin: -2, end: 2, duration: 1600.ms, curve: Curves.easeInOut);
    }
    return Semantics(
      label: 'Hình: $label',
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        e,
        if (caption)
          Text(label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}
