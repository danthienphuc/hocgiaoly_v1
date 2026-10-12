import 'age_group.dart';
import 'content.dart';

/// Một lời nhắc gắn vào thói quen sẵn có ("sau khi đánh răng tối"…).
class HabitReminder {
  String id;
  String label;
  int hour;
  int minute;
  bool enabled;

  /// morning | evening | review | custom
  String kind;
  HabitReminder({
    required this.id,
    required this.label,
    required this.hour,
    required this.minute,
    this.enabled = true,
    this.kind = 'custom',
  });

  Map<String, dynamic> toJson() =>
      {'id': id, 'label': label, 'hour': hour, 'minute': minute, 'enabled': enabled, 'kind': kind};
  factory HabitReminder.fromJson(Map<String, dynamic> j) => HabitReminder(
        id: j['id'],
        label: j['label'] ?? '',
        hour: j['hour'] ?? 19,
        minute: j['minute'] ?? 0,
        enabled: j['enabled'] ?? true,
        kind: j['kind'] ?? 'custom',
      );
}

class ReminderSettings {
  bool enabled;
  List<HabitReminder> habits;
  bool angelus;
  bool mercyHour;
  bool sundayPrep;
  bool specialDays;
  bool avoidSchoolHours;
  int maxPerDay;
  int quietStartHour;
  int quietEndHour;

  /// #41 giờ lễ của giáo xứ (từ lịch lớp đã liên kết).
  bool massTimes;

  /// #38/#42 nhắc ôn bài trước buổi học giáo lý.
  bool classPrep;

  /// #43 lễ buộc / lễ trọng.
  bool holyDays;

  /// #45 Mùa Vọng / Mùa Chay.
  bool seasonal;

  /// #87 kinh trước giờ học / trước khi thi.
  bool schoolPrayer;
  ReminderSettings({
    this.enabled = true,
    List<HabitReminder>? habits,
    this.angelus = false,
    this.mercyHour = false,
    this.sundayPrep = true,
    this.specialDays = true,
    this.avoidSchoolHours = true,
    this.maxPerDay = 2,
    this.quietStartHour = 21,
    this.quietEndHour = 6,
    this.massTimes = false,
    this.classPrep = false,
    this.holyDays = false,
    this.seasonal = false,
    this.schoolPrayer = false,
  }) : habits = habits ?? [];

  factory ReminderSettings.defaultsFor(AgeGroup g) => ReminderSettings(
        massTimes: true,
        classPrep: true,
        holyDays: true,
        seasonal: true,
        habits: switch (g) {
          AgeGroup.chienCon => [
              HabitReminder(id: 'evening', label: 'Sau khi đánh răng buổi tối', hour: 19, minute: 45, kind: 'evening'),
            ],
          AgeGroup.chungNhan => [
              HabitReminder(id: 'morning', label: 'Sau bữa sáng', hour: 6, minute: 30, kind: 'morning'),
              HabitReminder(id: 'evening', label: 'Trước khi đi ngủ', hour: 20, minute: 0, kind: 'evening'),
            ],
          AgeGroup.monDe => [
              HabitReminder(id: 'evening', label: 'Sau khi học bài xong', hour: 20, minute: 30, kind: 'evening'),
            ],
        },
      );

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'habits': habits.map((h) => h.toJson()).toList(),
        'angelus': angelus,
        'mercyHour': mercyHour,
        'sundayPrep': sundayPrep,
        'specialDays': specialDays,
        'avoidSchoolHours': avoidSchoolHours,
        'maxPerDay': maxPerDay,
        'quietStartHour': quietStartHour,
        'quietEndHour': quietEndHour,
        'massTimes': massTimes,
        'classPrep': classPrep,
        'holyDays': holyDays,
        'seasonal': seasonal,
        'schoolPrayer': schoolPrayer,
      };
  factory ReminderSettings.fromJson(Map<String, dynamic> j) => ReminderSettings(
        enabled: j['enabled'] ?? true,
        habits: (j['habits'] as List? ?? const [])
            .map((e) => HabitReminder.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        angelus: j['angelus'] ?? false,
        mercyHour: j['mercyHour'] ?? false,
        sundayPrep: j['sundayPrep'] ?? true,
        specialDays: j['specialDays'] ?? true,
        avoidSchoolHours: j['avoidSchoolHours'] ?? true,
        maxPerDay: j['maxPerDay'] ?? 2,
        quietStartHour: j['quietStartHour'] ?? 21,
        quietEndHour: j['quietEndHour'] ?? 6,
        massTimes: j['massTimes'] ?? false,
        classPrep: j['classPrep'] ?? false,
        holyDays: j['holyDays'] ?? false,
        seasonal: j['seasonal'] ?? false,
        schoolPrayer: j['schoolPrayer'] ?? false,
      );
}

/// Hồ sơ một em (nhiều hồ sơ trên một máy — anh chị em dùng chung máy bố mẹ).
class ChildProfile {
  String id;
  String name;
  String saintName;
  AgeGroup ageGroup;
  String levelId;

  /// hongAn | hiepThong
  String program;
  String avatar;
  String createdAt;
  String? birthday;
  String? baptismDate;

  /// "MM-DD"
  String? patronFeast;
  String? patronSaintId;
  String? sacramentDate;
  String? currentLessonId;
  String? classCode;

  /// Mã cá nhân bí mật (12 ký tự Crockford) in trên phiếu liên kết lớp — mở được dữ liệu của riêng con (#37, #48).
  String? personalCode;

  /// URL Web App Apps Script của giáo xứ mà lớp thuộc về.
  String? classServer;

  /// Phụ huynh đồng ý góp số hoa thiêng (ẩn danh) vào giỏ hoa của lớp (#99).
  bool classFlowers;

  /// Giới hạn phút dùng app mỗi ngày do phụ huynh đặt (#108); null = không giới hạn.
  int? dailyLimitMinutes;

  /// 🔥: bạn trẻ đồng ý cho phụ huynh thấy "có làm hay không" (không bao giờ thấy nội dung).
  bool shareActivityWithParent;
  String? journalPin;

  /// Số ngày/tuần để tuần đó được tính vào chuỗi tuần (có "ngày ân sủng").
  int weeklyGoal;
  double textScale;
  ReminderSettings reminders;

  ChildProfile({
    required this.id,
    required this.name,
    this.saintName = '',
    required this.ageGroup,
    String? levelId,
    this.program = 'hongAn',
    String? avatar,
    String? createdAt,
    this.birthday,
    this.baptismDate,
    this.patronFeast,
    this.patronSaintId,
    this.sacramentDate,
    this.currentLessonId,
    this.classCode,
    this.personalCode,
    this.classServer,
    this.classFlowers = false,
    this.dailyLimitMinutes,
    this.shareActivityWithParent = false,
    this.journalPin,
    int? weeklyGoal,
    double? textScale,
    ReminderSettings? reminders,
  })  : levelId = levelId ?? ageGroup.defaultLevelId,
        avatar = avatar ?? ageGroup.emoji,
        createdAt = createdAt ?? ymd(DateTime.now()),
        weeklyGoal = weeklyGoal ?? (ageGroup == AgeGroup.chienCon ? 3 : 4),
        textScale = textScale ?? 1.0,
        reminders = reminders ?? ReminderSettings.defaultsFor(ageGroup);

  String get displayName => saintName.isEmpty ? name : '$saintName $name';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'saintName': saintName,
        'ageGroup': ageGroup.name,
        'levelId': levelId,
        'program': program,
        'avatar': avatar,
        'createdAt': createdAt,
        'birthday': birthday,
        'baptismDate': baptismDate,
        'patronFeast': patronFeast,
        'patronSaintId': patronSaintId,
        'sacramentDate': sacramentDate,
        'currentLessonId': currentLessonId,
        'classCode': classCode,
        'personalCode': personalCode,
        'classServer': classServer,
        'classFlowers': classFlowers,
        'dailyLimitMinutes': dailyLimitMinutes,
        'shareActivityWithParent': shareActivityWithParent,
        'journalPin': journalPin,
        'weeklyGoal': weeklyGoal,
        'textScale': textScale,
        'reminders': reminders.toJson(),
      };

  factory ChildProfile.fromJson(Map<String, dynamic> j) {
    final g = AgeGroupX.fromName(j['ageGroup']);
    return ChildProfile(
      id: j['id'],
      name: j['name'] ?? '',
      saintName: j['saintName'] ?? '',
      ageGroup: g,
      levelId: j['levelId'],
      program: j['program'] ?? 'hongAn',
      avatar: j['avatar'],
      createdAt: j['createdAt'],
      birthday: j['birthday'],
      baptismDate: j['baptismDate'],
      patronFeast: j['patronFeast'],
      patronSaintId: j['patronSaintId'],
      sacramentDate: j['sacramentDate'],
      currentLessonId: j['currentLessonId'],
      classCode: j['classCode'],
      personalCode: j['personalCode'],
      classServer: j['classServer'],
      classFlowers: j['classFlowers'] ?? false,
      dailyLimitMinutes: j['dailyLimitMinutes'],
      shareActivityWithParent: j['shareActivityWithParent'] ?? false,
      journalPin: j['journalPin'],
      weeklyGoal: j['weeklyGoal'],
      textScale: (j['textScale'] as num?)?.toDouble(),
      reminders: j['reminders'] == null
          ? ReminderSettings.defaultsFor(g)
          : ReminderSettings.fromJson(Map<String, dynamic>.from(j['reminders'])),
    );
  }
}

/// Một ngày đời sống thiêng liêng (chỉ lưu trong máy).
class DayLog {
  bool morning;
  bool evening;
  bool mass;
  int deeds;
  int minutes;
  List<String> prayed;

  /// Số giây dùng app trong ngày (#108).
  int usageSeconds;

  /// Phút phụ huynh cho thêm hôm nay.
  int bonusMinutes;
  DayLog({this.morning = false, this.evening = false, this.mass = false, this.deeds = 0, this.minutes = 0, List<String>? prayed, this.usageSeconds = 0, this.bonusMinutes = 0})
      : prayed = prayed ?? [];

  bool get prayedToday => morning || evening || prayed.isNotEmpty;

  Map<String, dynamic> toJson() =>
      {'m': morning, 'e': evening, 'mass': mass, 'd': deeds, 'min': minutes, 'p': prayed, 'u': usageSeconds, 'b': bonusMinutes};
  factory DayLog.fromJson(Map<String, dynamic> j) => DayLog(
        morning: j['m'] ?? false,
        evening: j['e'] ?? false,
        mass: j['mass'] ?? false,
        deeds: j['d'] ?? 0,
        minutes: j['min'] ?? 0,
        prayed: (j['p'] as List? ?? const []).map((e) => e.toString()).toList(),
        usageSeconds: j['u'] ?? 0,
        bonusMinutes: j['b'] ?? 0,
      );
}

/// Trạng thái thẻ học thuộc (hộp Leitner 5 ngăn).
class CardState {
  int box;
  String due;
  int reps;
  int lapses;
  CardState({this.box = 1, required this.due, this.reps = 0, this.lapses = 0});
  Map<String, dynamic> toJson() => {'b': box, 'due': due, 'r': reps, 'l': lapses};
  factory CardState.fromJson(Map<String, dynamic> j) =>
      CardState(box: j['b'] ?? 1, due: j['due'] ?? ymd(DateTime.now()), reps: j['r'] ?? 0, lapses: j['l'] ?? 0);
}

/// Loại hoa thiêng ↔ loại việc.
enum FlowerKind { prayer, mass, sacrifice, deed, rosary, memorize, lesson }

extension FlowerKindX on FlowerKind {
  String get emoji => switch (this) {
        FlowerKind.prayer => '🌸',
        FlowerKind.mass => '🌹',
        FlowerKind.sacrifice => '🌷',
        FlowerKind.deed => '🌼',
        FlowerKind.rosary => '💐',
        FlowerKind.memorize => '🌻',
        FlowerKind.lesson => '🪻',
      };
  String get label => switch (this) {
        FlowerKind.prayer => 'Cầu nguyện',
        FlowerKind.mass => 'Tham dự Thánh Lễ',
        FlowerKind.sacrifice => 'Hy sinh nhỏ',
        FlowerKind.deed => 'Việc lành',
        FlowerKind.rosary => 'Lần hạt Mân Côi',
        FlowerKind.memorize => 'Thuộc kinh / Lời Chúa',
        FlowerKind.lesson => 'Học bài giáo lý',
      };
}

class FlowerEvent {
  String date;
  FlowerKind kind;
  String note;
  FlowerEvent(this.date, this.kind, [this.note = '']);
  Map<String, dynamic> toJson() => {'d': date, 'k': kind.name, 'n': note};
  factory FlowerEvent.fromJson(Map<String, dynamic> j) => FlowerEvent(
      j['d'] ?? '', FlowerKind.values.firstWhere((k) => k.name == j['k'], orElse: () => FlowerKind.prayer), j['n'] ?? '');
}

class Offering {
  String date;
  String occasion;
  int count;
  Offering(this.date, this.occasion, this.count);
  Map<String, dynamic> toJson() => {'d': date, 'o': occasion, 'c': count};
  factory Offering.fromJson(Map<String, dynamic> j) => Offering(j['d'] ?? '', j['o'] ?? '', j['c'] ?? 0);
}

class JournalEntry {
  String id;
  String date;

  /// gratitude | journal | afterMass | letter | examen | mission
  String kind;
  String text;
  String emoji;
  JournalEntry({required this.id, required this.date, required this.kind, required this.text, this.emoji = '💛'});
  Map<String, dynamic> toJson() => {'id': id, 'd': date, 'k': kind, 't': text, 'e': emoji};
  factory JournalEntry.fromJson(Map<String, dynamic> j) =>
      JournalEntry(id: j['id'], date: j['d'] ?? '', kind: j['k'] ?? 'journal', text: j['t'] ?? '', emoji: j['e'] ?? '💛');
}

class Intention {
  String id;
  String text;
  String created;
  String? answered;
  Intention({required this.id, required this.text, required this.created, this.answered});
  Map<String, dynamic> toJson() => {'id': id, 't': text, 'c': created, 'a': answered};
  factory Intention.fromJson(Map<String, dynamic> j) =>
      Intention(id: j['id'], text: j['t'] ?? '', created: j['c'] ?? '', answered: j['a']);
}

/// Toàn bộ dữ liệu cá nhân của một hồ sơ — chỉ lưu trong máy, không đồng bộ.
class Progress {
  Map<String, DayLog> days;
  Map<String, CardState> cards;
  List<FlowerEvent> flowers;
  List<Offering> offerings;
  Set<String> saints;
  Map<String, String> badges;
  Set<String> lessonsDone;
  Set<String> memorized;
  List<JournalEntry> journal;
  List<Intention> intentions;
  List<String> deceased;
  Map<String, int> lentBeans;
  Set<String> jesseOpened;
  int straws;
  List<String> missionsDone;

  /// Khoá-giá trị tự do cho các tính năng (seasons, explore, family…) — tránh sửa lõi.
  Map<String, dynamic> extra;

  Progress({
    Map<String, DayLog>? days,
    Map<String, CardState>? cards,
    List<FlowerEvent>? flowers,
    List<Offering>? offerings,
    Set<String>? saints,
    Map<String, String>? badges,
    Set<String>? lessonsDone,
    Set<String>? memorized,
    List<JournalEntry>? journal,
    List<Intention>? intentions,
    List<String>? deceased,
    Map<String, int>? lentBeans,
    Set<String>? jesseOpened,
    this.straws = 0,
    List<String>? missionsDone,
    Map<String, dynamic>? extra,
  })  : days = days ?? {},
        cards = cards ?? {},
        flowers = flowers ?? [],
        offerings = offerings ?? [],
        saints = saints ?? {},
        badges = badges ?? {},
        lessonsDone = lessonsDone ?? {},
        memorized = memorized ?? {},
        journal = journal ?? [],
        intentions = intentions ?? [],
        deceased = deceased ?? [],
        lentBeans = lentBeans ?? {},
        jesseOpened = jesseOpened ?? {},
        missionsDone = missionsDone ?? [],
        extra = extra ?? {};

  Map<String, dynamic> toJson() => {
        'days': days.map((k, v) => MapEntry(k, v.toJson())),
        'cards': cards.map((k, v) => MapEntry(k, v.toJson())),
        'flowers': flowers.map((f) => f.toJson()).toList(),
        'offerings': offerings.map((o) => o.toJson()).toList(),
        'saints': saints.toList(),
        'badges': badges,
        'lessonsDone': lessonsDone.toList(),
        'memorized': memorized.toList(),
        'journal': journal.map((e) => e.toJson()).toList(),
        'intentions': intentions.map((e) => e.toJson()).toList(),
        'deceased': deceased,
        'lentBeans': lentBeans,
        'jesseOpened': jesseOpened.toList(),
        'straws': straws,
        'missionsDone': missionsDone,
        'extra': extra,
      };

  factory Progress.fromJson(Map<String, dynamic> j) {
    Map<String, dynamic> m(String k) => Map<String, dynamic>.from(j[k] as Map? ?? const {});
    List l(String k) => j[k] as List? ?? const [];
    return Progress(
      days: m('days').map((k, v) => MapEntry(k, DayLog.fromJson(Map<String, dynamic>.from(v as Map)))),
      cards: m('cards').map((k, v) => MapEntry(k, CardState.fromJson(Map<String, dynamic>.from(v as Map)))),
      flowers: l('flowers').map((e) => FlowerEvent.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      offerings: l('offerings').map((e) => Offering.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      saints: l('saints').map((e) => e.toString()).toSet(),
      badges: m('badges').map((k, v) => MapEntry(k, v.toString())),
      lessonsDone: l('lessonsDone').map((e) => e.toString()).toSet(),
      memorized: l('memorized').map((e) => e.toString()).toSet(),
      journal: l('journal').map((e) => JournalEntry.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      intentions: l('intentions').map((e) => Intention.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      deceased: l('deceased').map((e) => e.toString()).toList(),
      lentBeans: m('lentBeans').map((k, v) => MapEntry(k, (v as num).toInt())),
      jesseOpened: l('jesseOpened').map((e) => e.toString()).toSet(),
      straws: j['straws'] ?? 0,
      missionsDone: l('missionsDone').map((e) => e.toString()).toList(),
      extra: m('extra'),
    );
  }
}
