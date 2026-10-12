import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'age_group.dart';
import 'badges.dart';
import 'content.dart';
import 'models.dart';
import 'profile.dart';
import 'srs.dart';

/// Một khoảnh khắc ăn mừng (pháo giấy + lời chúc). Lớp vỏ app lắng nghe để hiện hiệu ứng.
class Celebration {
  final String emoji;
  final String title;
  final String? subtitle;
  final DateTime at;
  Celebration(this.emoji, this.title, [this.subtitle]) : at = DateTime.now();
}

/// Trạng thái Vườn Nho (#98): chỉ lớn lên, không bao giờ héo.
class GardenState {
  final int prayerDays;
  final int deeds;
  final int flowers;
  final int memorized;
  const GardenState(this.prayerDays, this.deeds, this.flowers, this.memorized);

  /// 0..1 — độ cao/độ dày của cây nho.
  double get growth => (prayerDays / 60).clamp(0.08, 1.0);
  int get leaves => min(4 + prayerDays * 2, 80);
  int get blossoms => min(deeds, 40);
  int get grapes => min(memorized ~/ 1, 30);
}

/// Cấp bậc "Hạt Cải" (#102) — theo đời sống cầu nguyện và học thuộc, không theo điểm thi.
class MustardLevel {
  final int index;
  final int points;
  const MustardLevel(this.index, this.points);
  static const names = ['Hạt giống', 'Mầm non', 'Cây non', 'Cây cải lớn'];
  static const emojis = ['🌰', '🌱', '🌿', '🌳'];
  static const thresholds = [0, 15, 60, 150];
  String get name => names[index];
  String get emoji => emojis[index];
  int? get nextAt => index + 1 < thresholds.length ? thresholds[index + 1] : null;
  double get progressToNext {
    final next = nextAt;
    if (next == null) return 1;
    final base = thresholds[index];
    return ((points - base) / (next - base)).clamp(0.0, 1.0);
  }
}

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState i = AppState._();

  SharedPreferences? _prefs;
  final List<ChildProfile> profiles = [];
  String? _activeId;
  String? parentPin;
  bool reduceMotion = false;
  bool soundOn = true;
  final Map<String, Progress> _progress = {};
  Timer? _saveTimer;

  /// Ngày "hôm nay" — có thể ghi đè trong test.
  DateTime Function() clock = DateTime.now;

  final ValueNotifier<Celebration?> celebration = ValueNotifier(null);

  /// Hồ sơ 🔥 đã mở khoá không gian riêng trong lần mở app này (chỉ trong bộ nhớ, khoá lại khi app vào nền).
  final Set<String> privateUnlocked = {};

  bool get ready => _prefs != null;
  ChildProfile? get active {
    for (final p in profiles) {
      if (p.id == _activeId) return p;
    }
    return profiles.isEmpty ? null : profiles.first;
  }

  AgeGroup get group => active?.ageGroup ?? AgeGroup.chungNhan;
  Progress get progress => _progress.putIfAbsent(active?.id ?? '_', Progress.new);
  Progress progressOf(String profileId) => _progress.putIfAbsent(profileId, Progress.new);
  DateTime get today => dateOnly(clock());
  bool get hasParentPin => (parentPin ?? '').isNotEmpty;

  // ───────────────────────────── Lưu / nạp ─────────────────────────────

  Future<void> load({SharedPreferences? prefs}) async {
    _prefs = prefs ?? await SharedPreferences.getInstance();
    final raw = _prefs!.getString('app');
    if (raw != null) {
      try {
        final j = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        profiles
          ..clear()
          ..addAll((j['profiles'] as List? ?? const [])
              .map((e) => ChildProfile.fromJson(Map<String, dynamic>.from(e as Map))));
        _activeId = j['active'];
        parentPin = j['pin'];
        reduceMotion = j['reduceMotion'] ?? false;
        soundOn = j['soundOn'] ?? true;
      } catch (e) {
        debugPrint('Không đọc được dữ liệu app: $e');
      }
    }
    for (final p in profiles) {
      final pr = _prefs!.getString('progress_${p.id}');
      if (pr != null) {
        try {
          _progress[p.id] = Progress.fromJson(Map<String, dynamic>.from(jsonDecode(pr) as Map));
        } catch (e) {
          debugPrint('Không đọc được tiến độ ${p.id}: $e');
        }
      }
    }
    notifyListeners();
  }

  void _changed({bool immediate = false}) {
    notifyListeners();
    _saveTimer?.cancel();
    if (immediate) {
      unawaited(save());
    } else {
      _saveTimer = Timer(const Duration(milliseconds: 400), () => unawaited(save()));
    }
  }

  Future<void> save() async {
    final prefs = _prefs;
    if (prefs == null) return;
    // Chụp lại danh sách trước khi await để không lỗi khi hồ sơ được thêm/xoá giữa chừng.
    final snapshot = List.of(profiles);
    final progress = {for (final p in snapshot) p.id: _progress[p.id]};
    await prefs.setString(
      'app',
      jsonEncode({
        'profiles': snapshot.map((p) => p.toJson()).toList(),
        'active': _activeId,
        'pin': parentPin,
        'reduceMotion': reduceMotion,
        'soundOn': soundOn,
      }),
    );
    for (final e in progress.entries) {
      final pr = e.value;
      if (pr != null) await prefs.setString('progress_${e.key}', jsonEncode(pr.toJson()));
    }
  }

  // ───────────────────────────── Hồ sơ ─────────────────────────────

  ChildProfile addProfile({
    required String name,
    required AgeGroup group,
    String saintName = '',
    String? avatar,
    String? levelId,
    String program = 'hongAn',
  }) {
    final p = ChildProfile(
      id: 'p${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      saintName: saintName.trim(),
      ageGroup: group,
      avatar: avatar,
      levelId: levelId,
      program: program,
    );
    final lv = Content.i.level(p.levelId);
    if (lv != null && lv.lessons.isNotEmpty) p.currentLessonId = lv.lessons.first.id;
    profiles.add(p);
    _activeId = p.id;
    _progress[p.id] = Progress(extra: {'lastLevel': p.levelId});
    _changed(immediate: true);
    return p;
  }

  void switchProfile(String id) {
    _activeId = id;
    _changed(immediate: true);
  }

  void updateProfile(ChildProfile p) {
    final idx = profiles.indexWhere((x) => x.id == p.id);
    if (idx >= 0) profiles[idx] = p;
    // Lên cấp (cap1 → cap2 → cap3): giữ nguyên vườn, album, câu đã thuộc; hẹn "lễ lớn lên" ở lần mở Hôm nay kế tiếp.
    final pr = progressOf(p.id);
    final last = pr.extra['lastLevel'] as String?;
    if (last != null && last != p.levelId && sameTrack(last, p.levelId) && levelRank(p.levelId) > levelRank(last)) {
      pr.extra['growUp'] = {'from': last, 'to': p.levelId};
    }
    pr.extra['lastLevel'] = p.levelId;
    // Thẻ thánh bổn mạng được mở sẵn trong Album (#100).
    final patron = p.patronSaintId;
    if (patron != null && Content.i.saint(patron) != null) progressOf(p.id).saints.add(patron);
    _changed(immediate: true);
  }

  Future<void> deleteProfile(String id) async {
    profiles.removeWhere((p) => p.id == id);
    _progress.remove(id);
    await _prefs?.remove('progress_$id');
    if (_activeId == id) _activeId = profiles.isEmpty ? null : profiles.first.id;
    _changed(immediate: true);
  }

  void setParentPin(String? pin) {
    parentPin = (pin ?? '').isEmpty ? null : pin;
    _changed(immediate: true);
  }

  bool checkParentPin(String pin) => !hasParentPin || pin == parentPin;

  void setReduceMotion(bool v) {
    reduceMotion = v;
    _changed();
  }

  void setSoundOn(bool v) {
    soundOn = v;
    _changed();
  }

  // ───────────────────────────── Thời gian dùng (#108) ─────────────────────────────

  /// Cộng thời gian dùng app hôm nay. Không làm dựng lại giao diện, trừ khi vừa chạm giới hạn.
  void addUsage(int seconds) {
    if (active == null) return;
    final wasOver = overLimit;
    todayLog.usageSeconds += seconds;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () => unawaited(save()));
    if (!wasOver && overLimit) notifyListeners();
  }

  int get usedMinutesToday => todayLog.usageSeconds ~/ 60;

  /// Giới hạn hôm nay (đã cộng phút phụ huynh cho thêm); null = không giới hạn.
  int? get limitMinutesToday {
    final l = active?.dailyLimitMinutes;
    return l == null ? null : l + todayLog.bonusMinutes;
  }

  bool get overLimit {
    final l = limitMinutesToday;
    return l != null && usedMinutesToday >= l;
  }

  /// Phụ huynh cho thêm phút hôm nay (sau khi nhập PIN).
  void grantBonusMinutes(int minutes) {
    todayLog.bonusMinutes += minutes;
    _changed(immediate: true);
  }

  // ───────────────────────────── Lên cấp ─────────────────────────────

  static const _levelOrder = ['cap1', 'cap2', 'cap3', 'tuyenhua'];

  /// Thứ bậc cấp học để biết "lên cấp" (cấp ngoài Hồng Ân trả về -1).
  static int levelRank(String levelId) {
    final i = _levelOrder.indexOf(levelId);
    if (i >= 0) return i;
    final m = RegExp(r'^ht(\d+)$').firstMatch(levelId);
    return m == null ? -1 : 10 + int.parse(m.group(1)!);
  }

  /// Hai cấp cùng một chương trình (Hồng Ân + Tuyên hứa, hoặc Hiệp Thông) — chỉ khi đó mới có "lễ lớn lên".
  static bool sameTrack(String a, String b) {
    bool ht(String id) => id.startsWith('ht');
    final ra = levelRank(a), rb = levelRank(b);
    if (ra < 0 || rb < 0) return false;
    return ht(a) == ht(b);
  }

  /// Lễ lớn lên đang chờ (from, to) — hiện một lần rồi xoá bằng [finishGrowUp].
  (String, String)? get pendingGrowUp {
    final g = progress.extra['growUp'];
    if (g is Map && g['from'] is String && g['to'] is String) return (g['from'] as String, g['to'] as String);
    return null;
  }

  void finishGrowUp() {
    progress.extra.remove('growUp');
    _changed(immediate: true);
  }

  // ───────────────────────────── Nhật ký ngày ─────────────────────────────

  DayLog dayLog(DateTime d) => progress.days.putIfAbsent(ymd(d), DayLog.new);
  DayLog get todayLog => dayLog(today);
  DayLog? peekDay(DateTime d, [Progress? p]) => (p ?? progress).days[ymd(d)];

  /// Hoàn thành "Phút Gặp Chúa" (#80): tưới vườn + 1 hoa thiêng.
  void completeEncounter({required bool morning, int minutes = 3}) {
    final log = todayLog;
    final first = !log.prayedToday;
    if (morning) {
      log.morning = true;
    } else {
      log.evening = true;
    }
    log.minutes += minutes;
    progress.flowers.add(FlowerEvent(ymd(today), FlowerKind.prayer, morning ? 'Phút Gặp Chúa buổi sáng' : 'Phút Gặp Chúa buổi tối'));
    _afterAction();
    if (first) {
      _celebrate('💧', '${group.youCap} đã tưới Vườn Nho hôm nay!', 'Cây nho của ${group.you} lớn thêm một chút.');
    }
  }

  void logPrayer(String prayerId, {FlowerKind kind = FlowerKind.prayer}) {
    final log = todayLog;
    if (!log.prayed.contains(prayerId)) {
      log.prayed.add(prayerId);
      progress.flowers.add(FlowerEvent(ymd(today), kind, Content.i.prayer(prayerId)?.title ?? prayerId));
    }
    _afterAction();
  }

  void logMass({DateTime? day}) {
    final d = day ?? today;
    final log = dayLog(d);
    if (log.mass) return;
    log.mass = true;
    progress.flowers.add(FlowerEvent(ymd(d), FlowerKind.mass, 'Tham dự Thánh Lễ'));
    _afterAction();
    _celebrate('🌹', 'Một bông hồng cho Thánh Lễ!', 'Chúa vui khi gặp ${group.you} ở nhà thờ.');
  }

  void completeMission(String missionId, {String? text}) {
    todayLog.deeds += 1;
    progress.missionsDone.add('${ymd(today)}|$missionId');
    progress.flowers.add(FlowerEvent(ymd(today), FlowerKind.deed, text ?? 'Việc lành'));
    _afterAction();
    _celebrate('🌼', 'Một việc lành nở hoa!', text);
  }

  bool missionDoneToday(String missionId) => progress.missionsDone.contains('${ymd(today)}|$missionId');

  void addFlower(FlowerKind kind, {String note = '', bool celebrate = false}) {
    progress.flowers.add(FlowerEvent(ymd(today), kind, note));
    _afterAction();
    if (celebrate) _celebrate(kind.emoji, 'Thêm một bông hoa thiêng!', note.isEmpty ? kind.label : note);
  }

  int get flowersOffered => progress.offerings.fold(0, (a, o) => a + o.count);
  int get flowersInBasket => max(0, progress.flowers.length - flowersOffered);

  /// Dâng giỏ hoa thiêng (#99) vào một dịp: tháng Hoa, Rước Lễ Lần Đầu, lễ quan thầy cha xứ…
  void offerFlowers(String occasion) {
    final n = flowersInBasket;
    if (n == 0) return;
    progress.offerings.add(Offering(ymd(today), occasion, n));
    _afterAction();
    _celebrate('💐', 'Đã dâng $n bông hoa thiêng', occasion);
  }

  // ───────────────────────────── Học thuộc ─────────────────────────────

  CardState? card(String id) => progress.cards[id];

  void reviewCard(String id, bool correct) {
    final s = Leitner.review(progress.cards[id], correct, today);
    progress.cards[id] = s;
    if (Leitner.isMastered(s) && !progress.memorized.contains(id)) {
      markMemorized(id, silent: true);
      _celebrate('🌻', 'Đã thuộc lòng!', Content.i.prayer(id)?.title);
      return;
    }
    _changed();
  }

  List<String> dueCards(Iterable<String> ids) => ids.where((id) => Leitner.isDue(progress.cards[id], today)).toList();

  int boxOf(String id) => progress.cards[id]?.box ?? 0;

  void markMemorized(String id, {bool silent = false}) {
    if (progress.memorized.add(id)) {
      progress.flowers.add(FlowerEvent(ymd(today), FlowerKind.memorize, Content.i.prayer(id)?.title ?? id));
      _afterAction();
      if (!silent) _celebrate('🌻', 'Đã thuộc lòng!', Content.i.prayer(id)?.title);
    }
  }

  int get versesMemorized => progress.memorized.where((id) => id.startsWith('verse:')).length;

  // ───────────────────────────── Bài học ─────────────────────────────

  Level? get level => Content.i.level(active?.levelId ?? group.defaultLevelId);

  Lesson? get currentLesson {
    final lv = level;
    if (lv == null || lv.lessons.isEmpty) return null;
    final id = active?.currentLessonId;
    return lv.lessons.firstWhere((l) => l.id == id, orElse: () {
      return lv.lessons.firstWhere((l) => !progress.lessonsDone.contains(l.id), orElse: () => lv.lessons.first);
    });
  }

  void setCurrentLesson(String lessonId) {
    final p = active;
    if (p == null) return;
    p.currentLessonId = lessonId;
    _changed();
  }

  void completeLesson(String lessonId) {
    if (progress.lessonsDone.add(lessonId)) {
      progress.flowers.add(FlowerEvent(ymd(today), FlowerKind.lesson, Content.i.lesson(lessonId)?.title ?? ''));
      // Tự chuyển sang bài kế tiếp.
      final lv = level;
      if (lv != null) {
        final idx = lv.lessons.indexWhere((l) => l.id == lessonId);
        if (idx >= 0 && idx + 1 < lv.lessons.length && active?.currentLessonId == lessonId) {
          active!.currentLessonId = lv.lessons[idx + 1].id;
        }
      }
      _afterAction();
      _celebrate('🎒', 'Học xong một bài!', Content.i.lesson(lessonId)?.title);
    }
  }

  // ───────────────────────────── Các thánh ─────────────────────────────

  void unlockSaint(String id) {
    if (progress.saints.add(id)) {
      _afterAction();
      final s = Content.i.saint(id);
      _celebrate(s?.emoji ?? '👼', 'Thẻ mới trong Album!', s?.name);
    }
  }

  // ───────────────────────────── Nhật ký, ý nguyện ─────────────────────────────

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(999)}';

  JournalEntry addJournal(String kind, String text, {String emoji = '💛'}) {
    final e = JournalEntry(id: _newId(), date: ymd(today), kind: kind, text: text.trim(), emoji: emoji);
    progress.journal.insert(0, e);
    _afterAction();
    return e;
  }

  void deleteJournal(String id) {
    progress.journal.removeWhere((e) => e.id == id);
    _changed();
  }

  void addIntention(String text) {
    progress.intentions.insert(0, Intention(id: _newId(), text: text.trim(), created: ymd(today)));
    _changed();
  }

  void answerIntention(String id, bool answered) {
    for (final i in progress.intentions) {
      if (i.id == id) i.answered = answered ? ymd(today) : null;
    }
    _afterAction();
    if (answered) _celebrate('💌', 'Tạ ơn Chúa!', 'Chúa luôn lắng nghe ${group.you}.');
  }

  void deleteIntention(String id) {
    progress.intentions.removeWhere((i) => i.id == id);
    _changed();
  }

  // ───────────────────────────── Mùa phụng vụ ─────────────────────────────

  void addLentBean() {
    final k = ymd(today);
    progress.lentBeans[k] = (progress.lentBeans[k] ?? 0) + 1;
    progress.flowers.add(FlowerEvent(k, FlowerKind.sacrifice, 'Hy sinh Mùa Chay'));
    _afterAction();
  }

  int get lentBeanTotal => progress.lentBeans.values.fold(0, (a, b) => a + b);

  void openJesse(int day) {
    if (progress.jesseOpened.add('$day')) _afterAction();
  }

  void addStraw() {
    progress.straws += 1;
    _afterAction();
  }

  void addDeceased(String name) {
    progress.deceased.add(name.trim());
    _changed();
  }

  void removeDeceased(String name) {
    progress.deceased.remove(name);
    _changed();
  }

  // ───────────────────────────── Khoá tự do cho tính năng ─────────────────────────────

  T? extraGet<T>(String key) {
    final v = progress.extra[key];
    return v is T ? v : null;
  }

  void extraSet(String key, Object? value) {
    if (value == null) {
      progress.extra.remove(key);
    } else {
      progress.extra[key] = value;
    }
    _afterAction();
  }

  // ───────────────────────────── Số liệu dẫn xuất ─────────────────────────────

  int prayerDaysTotal([Progress? p]) => (p ?? progress).days.values.where((d) => d.prayedToday).length;
  int massDaysTotal([Progress? p]) => (p ?? progress).days.values.where((d) => d.mass).length;
  int deedsTotal([Progress? p]) => (p ?? progress).days.values.fold(0, (a, d) => a + d.deeds);

  DateTime weekStart(DateTime d) => dateOnly(d).subtract(Duration(days: d.weekday - 1));

  /// Số ngày cầu nguyện trong tuần chứa [d].
  int prayerDaysInWeek(DateTime d, [Progress? p]) {
    final start = weekStart(d);
    var n = 0;
    for (var k = 0; k < 7; k++) {
      if (peekDay(start.add(Duration(days: k)), p)?.prayedToday ?? false) n++;
    }
    return n;
  }

  /// Chuỗi tuần (#13 mở rộng): tuần nào đạt mục tiêu (vd. 4/7 ngày, còn lại là "ngày ân sủng").
  /// Tuần hiện tại chưa xong thì không làm đứt chuỗi.
  int weekStreak([ChildProfile? profile]) {
    final prof = profile ?? active;
    if (prof == null) return 0;
    final p = progressOf(prof.id);
    final goal = prof.weeklyGoal;
    var streak = prayerDaysInWeek(today, p) >= goal ? 1 : 0;
    var w = weekStart(today).subtract(const Duration(days: 7));
    for (var k = 0; k < 520; k++) {
      if (prayerDaysInWeek(w, p) >= goal) {
        streak++;
        w = w.subtract(const Duration(days: 7));
      } else {
        break;
      }
    }
    return streak;
  }

  int bestWeekStreak() {
    final best = (progress.extra['bestWeekStreak'] as num?)?.toInt() ?? 0;
    return max(best, weekStreak());
  }

  GardenState get garden =>
      GardenState(prayerDaysTotal(), deedsTotal(), progress.flowers.length, progress.memorized.length);

  MustardLevel get mustard {
    final points = prayerDaysTotal() + progress.memorized.length * 2 + deedsTotal() + massDaysTotal() * 2;
    var idx = 0;
    for (var k = 0; k < MustardLevel.thresholds.length; k++) {
      if (points >= MustardLevel.thresholds[k]) idx = k;
    }
    return MustardLevel(idx, points);
  }

  BadgeContext get badgeContext => BadgeContext(
        p: progress,
        weekStreak: weekStreak(),
        bestWeekStreak: bestWeekStreak(),
        prayerDays: prayerDaysTotal(),
        massDays: massDaysTotal(),
        deeds: deedsTotal(),
        versesMemorized: versesMemorized,
      );

  /// Ngày đặc biệt của hồ sơ (#89).
  int? daysUntilSacrament() {
    final s = active?.sacramentDate;
    if (s == null) return null;
    final d = parseYmd(s).difference(today).inDays;
    return d < 0 ? null : d;
  }

  // ───────────────────────────── Nội bộ ─────────────────────────────

  void _afterAction() {
    final ws = weekStreak();
    final best = (progress.extra['bestWeekStreak'] as num?)?.toInt() ?? 0;
    if (ws > best) progress.extra['bestWeekStreak'] = ws;
    final ctx = badgeContext;
    for (final b in badgeDefs) {
      if (!progress.badges.containsKey(b.id) && b.earned(ctx)) {
        progress.badges[b.id] = ymd(today);
        Future.microtask(() => _celebrate(b.emoji, 'Huy hiệu mới: ${b.title}', b.description));
      }
    }
    _changed();
  }

  void _celebrate(String emoji, String title, [String? subtitle]) {
    celebration.value = Celebration(emoji, title, subtitle);
  }

  void celebrate(String emoji, String title, [String? subtitle]) => _celebrate(emoji, title, subtitle);

  /// Chỉ dùng cho test.
  @visibleForTesting
  void resetForTest() {
    profiles.clear();
    _progress.clear();
    _activeId = null;
    parentPin = null;
  }
}
