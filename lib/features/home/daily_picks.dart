import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';

/// Nội dung "của hôm nay" — ổn định trong ngày, đổi qua ngày, khác nhau theo hồ sơ.
class DailyPicks {
  static AppState get _s => AppState.i;
  static AgeGroup get _g => _s.group;

  static bool isMorning([DateTime? now]) => (now ?? _s.clock()).hour < 14;

  /// Lời Chúa hôm nay: câu đầu bài trong thủ bản của cấp đang học (nguyên văn).
  static (Verse, Lesson)? verseOfDay() {
    final levelId = _s.active?.levelId ?? _g.defaultLevelId;
    var verses = Content.i.versesFor(levelId);
    if (verses.isEmpty) verses = Content.i.allVerses;
    if (verses.isEmpty) return null;
    return pickForDay(verses, _s.today);
  }

  /// Câu Lời Chúa của tuần (#78): câu của bài đang học.
  static (Verse, Lesson)? verseOfWeek() {
    final les = _s.currentLesson;
    if (les?.verse != null) return (les!.verse!, les);
    return verseOfDay();
  }

  static Mission? missionOfDay() {
    final pool = Content.i.missionsFor(_g);
    if (pool.isEmpty) {
      final les = _s.currentLesson;
      if (les?.practice != null) {
        return Mission(id: 'lesson:${les!.id}', text: les.practice!, emoji: '💛', tag: 'lesson', groups: AgeGroup.values.toSet());
      }
      return const Mission(
          id: 'default', text: 'Nói một lời cảm ơn thật lòng với một người trong nhà', emoji: '💛', tag: 'family', groups: {});
    }
    return pickForDay(pool, _s.today);
  }

  static String _pick(Map<AgeGroup, List<String>> m, String fallback, {int salt = 0}) {
    final list = m[_g] ?? const [];
    return list.isEmpty ? fallback : pickForDay(list, _s.today, salt: salt);
  }

  static String thinkQuestion() => _pick(Content.i.daily.thinkQuestions,
      _g == AgeGroup.monDe ? 'Lời Chúa hôm nay chạm đến bạn ở điểm nào?' : 'Lời Chúa hôm nay muốn nói gì với con?');

  static String gratitudePrompt() =>
      _pick(Content.i.daily.gratitudePrompts, 'Hôm nay ${_g.you} muốn cảm ơn Chúa vì điều gì?', salt: 3);

  static String encouragement() => _pick(Content.i.daily.encouragements, 'Chúa luôn vui khi gặp ${_g.you}!', salt: 5);

  static String morningOffering() => _pick(Content.i.daily.morningOfferings,
      'Lạy Chúa, con dâng cho Chúa ngày hôm nay: mọi việc con làm, mọi lời con nói. Xin ở cùng con. Amen.');

  static String blessing() {
    final b = Content.i.daily.blessings;
    return b.isEmpty ? 'Xin Chúa chúc lành và gìn giữ ${_g.you} hôm nay.' : pickForDay(b, _s.today, salt: 7);
  }

  static String angelTip() {
    final tips = Content.i.daily.angelTips;
    return tips.isEmpty ? 'Mỗi lần ${_g.you} cầu nguyện, cây nho lại lớn thêm một chút đó!' : pickForDay(tips, _s.today, salt: 11);
  }

  static List<ExamenStep> examen() {
    final steps = Content.i.daily.examen[_g] ?? const [];
    if (steps.isNotEmpty) return steps;
    return const [
      ExamenStep('Cảm ơn', 'Hôm nay con vui vì điều gì?', '😊'),
      ExamenStep('Xin lỗi', 'Có lúc nào con chưa ngoan không? Chúa luôn sẵn sàng tha thứ.', '💗'),
      ExamenStep('Ngày mai', 'Ngày mai con muốn cố gắng điều gì?', '🌅'),
    ];
  }

  /// Thẻ ôn tập cho Phút Gặp Chúa / trước giờ ngủ (#77): ưu tiên thẻ đến hạn của bài đang học.
  static List<String> reviewCards({int limit = 3}) {
    final les = _s.currentLesson;
    final lv = _s.level;
    final ids = <String>[
      if (les != null) ...les.qa.map((q) => q.id),
      if (lv != null)
        for (final l in lv.lessons)
          if (_s.progress.lessonsDone.contains(l.id)) ...l.qa.map((q) => q.id),
    ];
    final due = _s.dueCards(ids.toSet());
    return due.take(limit).toList();
  }
}
