import 'content.dart';
import 'profile.dart';

/// Hộp thẻ Leitner 5 ngăn nhìn thấy được (#68), thay cho SM-2/FSRS ẩn (#4):
/// trả lời đúng → thẻ lên ngăn sau; chưa nhớ → chỉ lùi 1 ngăn (không bắt học lại từ đầu, tránh nản).
/// Khoảng ôn: 1–2–4–8–16 ngày.
class Leitner {
  static const boxes = 5;
  static const intervalDays = [0, 1, 2, 4, 8, 16];

  static CardState review(CardState? current, bool correct, DateTime today) {
    final s = current ?? CardState(box: 1, due: ymd(today));
    s.reps += 1;
    if (correct) {
      s.box = (s.box + 1).clamp(1, boxes);
    } else {
      s.lapses += 1;
      s.box = (s.box - 1).clamp(1, boxes);
    }
    s.due = ymd(dateOnly(today).add(Duration(days: intervalDays[s.box])));
    return s;
  }

  static bool isDue(CardState? s, DateTime today) => s == null || !parseYmd(s.due).isAfter(dateOnly(today));

  /// Thẻ ở ngăn 5 coi như "đã thuộc".
  static bool isMastered(CardState? s) => s != null && s.box >= boxes;
}
