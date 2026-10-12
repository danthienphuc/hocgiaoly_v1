// Mô hình nội dung tĩnh (đọc từ assets/content/*.json).
//
// - lessons.json, prayers.json: sinh tự động từ thủ bản bằng tool/extract_content.py (nguyên văn).
// - saints.json, daily.json, seasons.json, explore.json, family.json: soạn tay, trạng thái
//   "bản nháp — cần GLV / cha xứ duyệt".
import 'age_group.dart';

List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
    (v as List? ?? const []).map((e) => f(Map<String, dynamic>.from(e as Map))).toList();

List<String> _strings(dynamic v) => (v as List? ?? const []).map((e) => e.toString()).toList();

/// Nội dung có bản riêng cho từng hồ sơ: {"chienCon": [...], "chungNhan": [...], "monDe": [...], "all": [...]}
Map<AgeGroup, List<String>> _byGroup(dynamic v) {
  final m = Map<String, dynamic>.from(v as Map? ?? const {});
  final all = _strings(m['all']);
  return {for (final g in AgeGroup.values) g: [..._strings(m[g.name]), ...all]};
}

class Verse {
  final String text;
  final String ref;
  const Verse(this.text, this.ref);
  factory Verse.fromJson(Map<String, dynamic> j) => Verse(j['text'] ?? '', j['ref'] ?? '');
}

class QA {
  final String id;
  final String q;
  final String a;
  final String ref;
  const QA({required this.id, required this.q, required this.a, this.ref = ''});
  factory QA.fromJson(Map<String, dynamic> j) =>
      QA(id: j['id'], q: j['q'] ?? '', a: j['a'] ?? '', ref: j['ref'] ?? '');
}

class Lesson {
  final String id;
  final String levelId;
  final int num;
  final int part;
  final String title;

  /// Câu Lời Chúa nguyên văn đầu bài; null khi nguồn chỉ có ký hiệu (vd. bộ Hiệp Thông) — xem [scriptureRef].
  final Verse? verse;
  final List<QA> qa;
  final String? practice;
  final String? homework;

  /// 'lesson' (bài thường) | 'review' (bài ôn / cử hành — bộ Hiệp Thông).
  final String kind;

  /// "Gợi ý suy nghĩ" (Giáo lý Hôn Nhân) — mỗi phần tử một câu, nguyên văn.
  final List<String> reflect;

  /// Lời cầu nguyện riêng của bài (Giáo lý Hôn Nhân), nguyên văn.
  final String? prayer;

  /// Ghi chú cho giáo lý viên về điểm khả nghi của tài liệu nguồn.
  final String? note;

  /// Ký hiệu đoạn Kinh Thánh của bài — có cả khi không có văn bản câu Lời Chúa (bộ Hiệp Thông).
  final String scriptureRef;
  const Lesson({
    required this.id,
    required this.levelId,
    required this.num,
    required this.part,
    required this.title,
    required this.verse,
    required this.qa,
    this.practice,
    this.homework,
    this.kind = 'lesson',
    this.reflect = const [],
    this.prayer,
    this.note,
    this.scriptureRef = '',
  });
  factory Lesson.fromJson(String levelId, Map<String, dynamic> j) {
    final v = j['verse'] == null ? null : Verse.fromJson(Map<String, dynamic>.from(j['verse']));
    String? opt(dynamic x) => x is String && x.trim().isNotEmpty ? x : null;
    return Lesson(
      id: j['id'],
      levelId: levelId,
      num: j['num'] ?? 0,
      part: j['part'] ?? 0,
      title: j['title'] ?? '',
      // Câu Lời Chúa không có văn bản (chỉ có ký hiệu) không được coi là câu Lời Chúa để học thuộc / hiển thị.
      verse: v == null || v.text.trim().isEmpty ? null : v,
      qa: _list(j['qa'], QA.fromJson),
      practice: j['practice'],
      homework: j['homework'],
      kind: opt(j['kind']) ?? 'lesson',
      reflect: _strings(j['reflect']),
      prayer: opt(j['prayer']),
      note: opt(j['note']),
      scriptureRef: v?.ref ?? '',
    );
  }

  String get label => num == 0 ? title : 'Bài $num · $title';

  /// Bài ôn tập / cử hành (in HOA trong bảng chương trình Hiệp Thông).
  bool get isReview => kind == 'review';

  bool get hasQa => qa.isNotEmpty;

  /// Có văn bản câu Lời Chúa để đọc / học thuộc.
  bool get hasVerseText => verse != null && verse!.text.isNotEmpty;

  /// Có gì để ôn / chơi (hỏi–đáp hoặc câu Lời Chúa có văn bản).
  bool get hasMemoContent => hasQa || hasVerseText;
}

class LessonPart {
  final int num;
  final String title;
  const LessonPart(this.num, this.title);
}

class Level {
  final String id;
  final String title;
  final String short;
  final AgeGroup ageGroup;
  final String ages;
  final String goal;
  final List<LessonPart> parts;
  final List<Lesson> lessons;

  /// Chương trình: 'hongAn' (cap1–3) | 'tuyenhua' | 'hiepThong' (ht1–ht12) | 'honNhan'.
  final String program;
  const Level({
    required this.id,
    required this.title,
    required this.short,
    required this.ageGroup,
    required this.ages,
    required this.goal,
    required this.parts,
    required this.lessons,
    this.program = 'hongAn',
  });
  factory Level.fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String;
    return Level(
      id: id,
      title: j['title'] ?? '',
      short: j['short'] ?? '',
      ageGroup: AgeGroupX.fromName(j['ageGroup']),
      ages: j['ages'] ?? '',
      goal: j['goal'] ?? '',
      parts: _list(j['parts'], (p) => LessonPart(p['num'] ?? 0, p['title'] ?? '')),
      lessons: _list(j['lessons'], (l) => Lesson.fromJson(id, l)),
      program: j['program'] as String? ?? programOfLevelId(id),
    );
  }

  List<Lesson> lessonsInPart(int part) => lessons.where((l) => l.part == part).toList();

  /// Cấp có hỏi–đáp (dùng được cho trò chơi, thẻ, Rung Chuông Vàng).
  bool get hasQa => lessons.any((l) => l.qa.isNotEmpty);

  /// Cấp có văn bản câu Lời Chúa.
  bool get hasVerseText => lessons.any((l) => l.hasVerseText);

  /// Chương trình suy từ id cấp (cho dữ liệu cũ chưa có trường "program").
  static String programOfLevelId(String id) {
    if (RegExp(r'^ht\d+$').hasMatch(id)) return 'hiepThong';
    if (id == 'tuyenhua') return 'tuyenhua';
    if (id == 'honnhan') return 'honNhan';
    return 'hongAn';
  }
}

class Prayer {
  final String id;
  final String title;
  final String text;
  final String level;
  const Prayer({required this.id, required this.title, required this.text, required this.level});
  factory Prayer.fromJson(Map<String, dynamic> j) =>
      Prayer(id: j['id'], title: j['title'] ?? '', text: j['text'] ?? '', level: j['level'] ?? '');

  /// Kinh nền tảng cho 🐑 (thứ tự học gợi ý).
  static const foundational = [
    'dau_thanh_gia',
    'kinh_lay_cha',
    'kinh_kinh_mung',
    'kinh_sang_danh',
    'kinh_an_nan_toi',
  ];

  /// Phần Bổn cho 🕊️ (học thuộc + tra cứu khi học bài Điều Răn, Bí tích, Mối Phúc).
  static const catechismLists = [
    'kinh_muoi_dieu_ran',
    'kinh_sau_dieu_ran',
    'kinh_cai_toi_bay_moi',
    'kinh_tam_moi_phuc_that',
  ];

  /// Kinh sáng / tối dùng trong "Phút Gặp Chúa" và giờ kinh gia đình.
  static const morning = ['kinh_dang_minh_khi_thuc_day', 'kinh_phu_ho', 'kinh_sang_soi'];
  static const evening = ['kinh_xet_minh', 'kinh_an_nan_toi', 'kinh_pho_dang'];
}

class RosaryMystery {
  final String mystery;
  final String fruit;
  const RosaryMystery(this.mystery, this.fruit);
}

class RosarySet {
  final String name;
  final List<RosaryMystery> items;
  const RosarySet(this.name, this.items);
  factory RosarySet.fromJson(Map<String, dynamic> j) =>
      RosarySet(j['name'] ?? '', _list(j['items'], (i) => RosaryMystery(i['mystery'] ?? '', i['fruit'] ?? '')));
}

class Saint {
  final String id;
  final String name;

  /// "MM-DD"
  final String feast;
  final String title;
  final bool vietnamese;
  final String emoji;

  /// Bản 🐑: 1–2 câu.
  final String short;

  /// Bản 🕊️: một đoạn ngắn.
  final String story;

  /// Bản 🔥: đoạn sâu hơn + câu hỏi suy niệm.
  final String deeper;
  final String virtue;
  final String invocation;
  const Saint({
    required this.id,
    required this.name,
    required this.feast,
    required this.title,
    required this.vietnamese,
    required this.emoji,
    required this.short,
    required this.story,
    required this.deeper,
    required this.virtue,
    required this.invocation,
  });
  factory Saint.fromJson(Map<String, dynamic> j) => Saint(
        id: j['id'],
        name: j['name'] ?? '',
        feast: j['feast'] ?? '',
        title: j['title'] ?? '',
        vietnamese: j['vn'] == true,
        emoji: j['emoji'] ?? '✨',
        short: j['short'] ?? '',
        story: j['story'] ?? '',
        deeper: j['deeper'] ?? '',
        virtue: j['virtue'] ?? '',
        invocation: j['invocation'] ?? '',
      );

  String textFor(AgeGroup g) => switch (g) {
        AgeGroup.chienCon => short,
        AgeGroup.chungNhan => story.isEmpty ? short : story,
        AgeGroup.monDe => deeper.isEmpty ? story : deeper,
      };
}

class Mission {
  final String id;
  final String text;
  final String emoji;
  final String tag;
  final Set<AgeGroup> groups;
  const Mission({required this.id, required this.text, required this.emoji, required this.tag, required this.groups});
  factory Mission.fromJson(Map<String, dynamic> j) {
    final gs = _strings(j['groups']);
    return Mission(
      id: j['id'],
      text: j['text'] ?? '',
      emoji: j['emoji'] ?? '💛',
      tag: j['tag'] ?? '',
      groups: gs.isEmpty || gs.contains('all') ? AgeGroup.values.toSet() : gs.map(AgeGroupX.fromName).toSet(),
    );
  }
}

class ExamenStep {
  final String title;
  final String prompt;
  final String emoji;
  const ExamenStep(this.title, this.prompt, this.emoji);
}

class FingerPrayer {
  final String finger;
  final String emoji;
  final String who;
  final String prompt;
  const FingerPrayer(this.finger, this.emoji, this.who, this.prompt);
}

/// assets/content/daily.json — nội dung cho "Phút Gặp Chúa", lời nhắc, việc lành.
class DailyContent {
  final List<Mission> missions;
  final Map<AgeGroup, List<String>> reminders;
  final Map<AgeGroup, List<String>> encouragements;
  final Map<AgeGroup, List<String>> thinkQuestions;
  final Map<AgeGroup, List<String>> gratitudePrompts;
  final Map<AgeGroup, List<String>> morningOfferings;
  final Map<AgeGroup, List<ExamenStep>> examen;
  final List<String> blessings;
  final List<FingerPrayer> fiveFingers;
  final List<String> angelTips;
  const DailyContent({
    required this.missions,
    required this.reminders,
    required this.encouragements,
    required this.thinkQuestions,
    required this.gratitudePrompts,
    required this.morningOfferings,
    required this.examen,
    required this.blessings,
    required this.fiveFingers,
    required this.angelTips,
  });
  factory DailyContent.fromJson(Map<String, dynamic> j) {
    final ex = Map<String, dynamic>.from(j['examen'] as Map? ?? const {});
    return DailyContent(
      missions: _list(j['missions'], Mission.fromJson),
      reminders: _byGroup(j['reminders']),
      encouragements: _byGroup(j['encouragements']),
      thinkQuestions: _byGroup(j['thinkQuestions']),
      gratitudePrompts: _byGroup(j['gratitudePrompts']),
      morningOfferings: _byGroup(j['morningOfferings']),
      examen: {
        for (final g in AgeGroup.values)
          g: _list(ex[g.name], (s) => ExamenStep(s['title'] ?? '', s['prompt'] ?? '', s['emoji'] ?? '🙏')),
      },
      blessings: _strings(j['blessings']),
      fiveFingers: _list(j['fiveFingers'],
          (f) => FingerPrayer(f['finger'] ?? '', f['emoji'] ?? '✋', f['who'] ?? '', f['prompt'] ?? '')),
      angelTips: _strings(j['angelTips']),
    );
  }
  static const empty = DailyContent(
    missions: [],
    reminders: {},
    encouragements: {},
    thinkQuestions: {},
    gratitudePrompts: {},
    morningOfferings: {},
    examen: {},
    blessings: [],
    fiveFingers: [],
    angelTips: [],
  );
}

class JesseDay {
  final int day;
  final String figure;
  final String emoji;
  final String ref;
  final String story;
  const JesseDay(this.day, this.figure, this.emoji, this.ref, this.story);
}

class Station {
  final int n;
  final String title;
  final String prayer;
  const Station(this.n, this.title, this.prayer);
}

class Feast {
  /// "MM-DD"
  final String date;
  final String name;

  /// solemnity | feast | memorial
  final String rank;

  /// white | red | green | purple | rose
  final String color;
  const Feast(this.date, this.name, this.rank, this.color);
}

class MonthDevotion {
  final int month;
  final String title;
  final String emoji;
  final String practice;
  const MonthDevotion(this.month, this.title, this.emoji, this.practice);
}

/// assets/content/seasons.json
class SeasonsContent {
  final List<JesseDay> jesseTree;
  final Map<AgeGroup, List<String>> lentSacrifices;
  final List<String> adventWeekThemes;
  final List<Station> stations;
  final List<MonthDevotion> months;
  final List<Feast> feasts;
  final List<String> tetDays;
  const SeasonsContent({
    required this.jesseTree,
    required this.lentSacrifices,
    required this.adventWeekThemes,
    required this.stations,
    required this.months,
    required this.feasts,
    required this.tetDays,
  });
  factory SeasonsContent.fromJson(Map<String, dynamic> j) => SeasonsContent(
        jesseTree: _list(j['jesseTree'],
            (d) => JesseDay(d['day'] ?? 0, d['figure'] ?? '', d['emoji'] ?? '⭐', d['ref'] ?? '', d['story'] ?? '')),
        lentSacrifices: _byGroup(j['lentSacrifices']),
        adventWeekThemes: _strings(j['adventWeekThemes']),
        stations: _list(j['stations'], (s) => Station(s['n'] ?? 0, s['title'] ?? '', s['prayer'] ?? '')),
        months: _list(j['months'],
            (m) => MonthDevotion(m['month'] ?? 0, m['title'] ?? '', m['emoji'] ?? '🌸', m['practice'] ?? '')),
        feasts: _list(j['feasts'],
            (f) => Feast(f['date'] ?? '', f['name'] ?? '', f['rank'] ?? 'memorial', f['color'] ?? 'white')),
        tetDays: _strings(j['tetDays']),
      );
  static const empty = SeasonsContent(
      jesseTree: [], lentSacrifices: {}, adventWeekThemes: [], stations: [], months: [], feasts: [], tetDays: []);
}

class StoryPage {
  final String text;
  final String emoji;
  const StoryPage(this.text, this.emoji);
}

class BibleStory {
  final String id;
  final String title;
  final String ref;
  final String emoji;
  final List<StoryPage> pages;
  final String question;
  const BibleStory(this.id, this.title, this.ref, this.emoji, this.pages, this.question);
}

class ChurchSpot {
  final String id;
  final String name;
  final String emoji;
  final double x;
  final double y;
  final String short;
  final String more;
  const ChurchSpot(this.id, this.name, this.emoji, this.x, this.y, this.short, this.more);
}

class TimelineEvent {
  final String id;
  final String era;
  final String title;
  final String ref;
  final String emoji;
  final String text;
  const TimelineEvent(this.id, this.era, this.title, this.ref, this.emoji, this.text);
}

class ScenarioChoice {
  final String label;
  final String next;
  const ScenarioChoice(this.label, this.next);
}

class ScenarioNode {
  final String id;
  final String text;
  final List<ScenarioChoice> choices;

  /// Kết thúc: good=true/false; null nếu chưa kết thúc.
  final bool? good;
  final String verseRef;
  const ScenarioNode(this.id, this.text, this.choices, this.good, this.verseRef);
}

class Scenario {
  final String id;
  final String title;
  final String commandment;
  final Set<AgeGroup> groups;
  final String start;
  final Map<String, ScenarioNode> nodes;
  const Scenario(this.id, this.title, this.commandment, this.groups, this.start, this.nodes);
}

class WhyQuestion {
  final String q;
  final String a;
  final String refs;
  const WhyQuestion(this.q, this.a, this.refs);
}

class GuidedPrayer {
  final String id;
  final String title;
  final String ref;
  final List<String> steps;
  const GuidedPrayer(this.id, this.title, this.ref, this.steps);
}

class SacramentInfo {
  final String id;
  final String name;
  final String emoji;
  final String group;
  final String sign;
  final String meaning;
  const SacramentInfo(this.id, this.name, this.emoji, this.group, this.sign, this.meaning);
}

class PalaceRoom {
  final String commandment;
  final String place;
  final String image;
  const PalaceRoom(this.commandment, this.place, this.image);
}

/// assets/content/explore.json
class ExploreContent {
  final List<BibleStory> stories;
  final List<ChurchSpot> churchSpots;
  final List<TimelineEvent> timeline;
  final List<Scenario> scenarios;
  final List<WhyQuestion> whyQuestions;
  final List<GuidedPrayer> imaginative;
  final List<SacramentInfo> sacraments;
  final List<PalaceRoom> memoryPalace;
  const ExploreContent({
    required this.stories,
    required this.churchSpots,
    required this.timeline,
    required this.scenarios,
    required this.whyQuestions,
    required this.imaginative,
    required this.sacraments,
    required this.memoryPalace,
  });
  factory ExploreContent.fromJson(Map<String, dynamic> j) => ExploreContent(
        stories: _list(
            j['stories'],
            (s) => BibleStory(s['id'], s['title'] ?? '', s['ref'] ?? '', s['emoji'] ?? '📖',
                _list(s['pages'], (p) => StoryPage(p['text'] ?? '', p['emoji'] ?? '')), s['question'] ?? '')),
        churchSpots: _list(
            j['churchSpots'],
            (c) => ChurchSpot(c['id'], c['name'] ?? '', c['emoji'] ?? '⛪', (c['x'] as num? ?? .5).toDouble(),
                (c['y'] as num? ?? .5).toDouble(), c['short'] ?? '', c['more'] ?? '')),
        timeline: _list(j['timeline'],
            (t) => TimelineEvent(t['id'], t['era'] ?? '', t['title'] ?? '', t['ref'] ?? '', t['emoji'] ?? '📜', t['text'] ?? '')),
        scenarios: _list(j['scenarios'], (s) {
          final gs = _strings(s['groups']);
          final nodes = <String, ScenarioNode>{};
          (Map<String, dynamic>.from(s['nodes'] as Map? ?? const {})).forEach((k, v) {
            final n = Map<String, dynamic>.from(v as Map);
            nodes[k] = ScenarioNode(
              k,
              n['text'] ?? '',
              _list(n['choices'], (c) => ScenarioChoice(c['label'] ?? '', c['next'] ?? '')),
              n['good'] as bool?,
              n['verseRef'] ?? '',
            );
          });
          return Scenario(s['id'], s['title'] ?? '', s['commandment'] ?? '',
              gs.isEmpty ? AgeGroup.values.toSet() : gs.map(AgeGroupX.fromName).toSet(), s['start'] ?? 'start', nodes);
        }),
        whyQuestions: _list(j['whyQuestions'], (w) => WhyQuestion(w['q'] ?? '', w['a'] ?? '', w['refs'] ?? '')),
        imaginative:
            _list(j['imaginative'], (g) => GuidedPrayer(g['id'], g['title'] ?? '', g['ref'] ?? '', _strings(g['steps']))),
        sacraments: _list(
            j['sacraments'],
            (s) => SacramentInfo(
                s['id'], s['name'] ?? '', s['emoji'] ?? '✨', s['group'] ?? '', s['sign'] ?? '', s['meaning'] ?? '')),
        memoryPalace: _list(
            j['memoryPalace'], (r) => PalaceRoom(r['commandment'] ?? '', r['place'] ?? '', r['image'] ?? '')),
      );
  static const empty = ExploreContent(
      stories: [],
      churchSpots: [],
      timeline: [],
      scenarios: [],
      whyQuestions: [],
      imaginative: [],
      sacraments: [],
      memoryPalace: []);
}

class FamilyPrayerItem {
  /// "Cả nhà" | "Con xướng" | "Bố mẹ xướng" ...
  final String role;
  final String? prayerId;
  final String? text;
  const FamilyPrayerItem(this.role, this.prayerId, this.text);
}

class FamilyPrayerPlan {
  final String id;
  final String title;
  final String emoji;
  final List<FamilyPrayerItem> items;
  const FamilyPrayerPlan(this.id, this.title, this.emoji, this.items);
}

/// assets/content/family.json
class FamilyContent {
  final List<String> dinnerCards;
  final List<String> bedtimeBlessings;
  final List<FamilyPrayerPlan> prayerPlans;
  const FamilyContent(this.dinnerCards, this.bedtimeBlessings, this.prayerPlans);
  factory FamilyContent.fromJson(Map<String, dynamic> j) => FamilyContent(
        _strings(j['dinnerCards']),
        _strings(j['bedtimeBlessings']),
        _list(
            j['prayerPlans'],
            (p) => FamilyPrayerPlan(p['id'], p['title'] ?? '', p['emoji'] ?? '🏠',
                _list(p['items'], (i) => FamilyPrayerItem(i['role'] ?? 'Cả nhà', i['prayerId'], i['text'])))),
      );
  static const empty = FamilyContent([], [], []);
}
