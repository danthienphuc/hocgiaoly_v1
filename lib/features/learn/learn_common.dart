// Tiện ích dùng chung cho tab Học, Kinh nguyện và Lớp học:
// làm sạch chữ trích từ thủ bản, bỏ dấu tiếng Việt để tìm kiếm, thẻ học thuộc (Leitner),
// liên kết xoắn ốc giữa các cấp (#3) và hàng đợi ôn tập (#68, #75, #77).
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/content.dart';
import '../../core/models.dart';
import '../../core/profile.dart';

// ───────────────────────────── Chuyển động ─────────────────────────────

/// Người dùng (hoặc phụ huynh) có yêu cầu giảm chuyển động không.
bool reduceMotionOf(BuildContext context) => MediaQuery.of(context).disableAnimations || AppState.i.reduceMotion;

/// Thời lượng hoạt cảnh, rút còn 1ms khi giảm chuyển động (không dùng 0 để các callback onEnd vẫn chạy sau khung hình).
Duration motion(BuildContext context, Duration d) => reduceMotionOf(context) ? const Duration(milliseconds: 1) : d;

// ───────────────────────────── Chữ ─────────────────────────────

final _junkTail = RegExp(r'\s*(Ä\s*TÌM BÀI.*|TUYÊN XƯNG\s*ĐỨC TIN|#)\s*$', dotAll: true);

/// Bỏ các mảnh rác do trích xuất từ file Word (vd. "Ä TÌM BÀI", tiêu đề phần dính cuối câu).
/// Không đổi câu chữ nguyên văn.
String cleanText(String s) => s.replaceAll(_junkTail, '').trim();

const _foldGroups = {
  'a': 'àáạảãâầấậẩẫăằắặẳẵ',
  'e': 'èéẹẻẽêềếệểễ',
  'i': 'ìíịỉĩ',
  'o': 'òóọỏõôồốộổỗơờớợởỡ',
  'u': 'ùúụủũưừứựửữ',
  'y': 'ỳýỵỷỹ',
  'd': 'đ',
};
final Map<int, int> _foldMap = {
  for (final e in _foldGroups.entries)
    for (final r in e.value.runes) r: e.key.codeUnitAt(0),
};

/// Chữ thường, bỏ dấu tiếng Việt ("Lạy Cha" → "lay cha"). Giữ nguyên độ dài nếu chữ đã dựng sẵn (NFC).
String foldVi(String s) {
  final sb = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    if (r >= 0x300 && r <= 0x36f) continue; // dấu tổ hợp rời
    sb.writeCharCode(_foldMap[r] ?? r);
  }
  return sb.toString();
}

const _stop = {
  'va',
  'cua',
  'la',
  'trong',
  'cac',
  'nhung',
  'voi',
  'cho',
  'nguoi',
  'ta',
  'em',
  'con',
  'bai',
  'mot',
  'thien',
  'chua',
  'duc',
  'thi',
  'ma',
  'de',
  'nhu',
  'nao',
  'gi',
  'co',
  'khong',
  'da',
  'se',
  'duoc',
  'nay',
  'ay',
  'do',
};

/// Các từ có nghĩa (đã bỏ dấu) để so khớp tiêu đề.
Set<String> keywords(String s) =>
    foldVi(s).split(RegExp(r'[^a-z0-9]+')).where((w) => w.length >= 2 && !_stop.contains(w)).toSet();

/// Rút gọn một đoạn dài (cắt ở ranh giới từ).
String shorten(String s, int max) {
  final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (t.length <= max) return t;
  final cut = t.lastIndexOf(' ', max);
  return '${t.substring(0, cut < max * .6 ? max : cut)}…';
}

/// Chia một văn bản thành các "từ" (âm tiết) theo khoảng trắng.
List<String> words(String s) => s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

// ───────────────────────────── Hồ sơ ─────────────────────────────

extension AgeUi on AgeGroup {
  bool get isKid => this == AgeGroup.chienCon;
  bool get isTeen => this == AgeGroup.monDe;

  /// Cỡ chữ thân bài cho phần đọc (kinh, hỏi–đáp).
  double get readingSize => switch (this) {
        AgeGroup.chienCon => 21,
        AgeGroup.chungNhan => 19,
        AgeGroup.monDe => 18,
      };

  /// Lời khen dịu dàng (không so sánh, không chấm điểm).
  String get praise => switch (this) {
        AgeGroup.chienCon => 'Con giỏi lắm!',
        AgeGroup.chungNhan => 'Tuyệt vời!',
        AgeGroup.monDe => 'Tốt lắm.',
      };

  int get reviewLimit => switch (this) {
        AgeGroup.chienCon => 5,
        AgeGroup.chungNhan => 10,
        AgeGroup.monDe => 20,
      };

  int get newCardsPerDay => switch (this) {
        AgeGroup.chienCon => 2,
        AgeGroup.chungNhan => 3,
        AgeGroup.monDe => 5,
      };
}

// ───────────────────────────── Cấp học ─────────────────────────────

const levelOrder = ['cap1', 'cap2', 'cap3', 'tuyenhua'];

String levelEmoji(Level l) => switch (l.program) {
      'tuyenhua' => '🕯️',
      'honNhan' => '💍',
      _ => l.ageGroup.emoji,
    };

String levelName(Level l) => l.title.contains(l.short) ? l.title : '${l.short} · ${l.title}';

/// Thứ tự chung của mọi cấp: Hồng Ân → Tuyên hứa → Hiệp Thông HT1…HT12 → Hôn Nhân.
int levelSortKey(Level l) {
  final i = levelOrder.indexOf(l.id);
  if (i >= 0) return i;
  final m = RegExp(r'^ht(\d+)$').firstMatch(l.id);
  if (m != null) return 10 + int.parse(m.group(1)!);
  return l.program == 'honNhan' ? 50 : 99;
}

/// Các cấp có hỏi–đáp dành cho thiếu nhi (trò chơi, Rung Chuông Vàng) — không gồm Giáo lý Hôn Nhân
/// và các năm Hiệp Thông chưa có hỏi–đáp.
List<Level> get orderedLevels {
  final all = Content.i.levels.where((l) => l.hasQa && l.program != 'honNhan').toList();
  all.sort((a, b) => levelSortKey(a).compareTo(levelSortKey(b)));
  return all;
}

String programLabel(String program) => switch (program) {
      'hiepThong' => 'Hiệp Thông',
      'honNhan' => 'Hôn Nhân',
      'tuyenhua' => 'Tuyên hứa',
      _ => 'Hồng Ân',
    };

/// Một nhóm cấp để chọn (vd. "Thiếu nhi I · 7–9 tuổi" gồm HT1–HT3).
class LevelGroup {
  final String title;
  final String subtitle;
  final List<Level> levels;
  const LevelGroup(this.title, this.subtitle, this.levels);
}

/// Giai đoạn của một năm Hiệp Thông ("Thiếu nhi I" trong "Thiếu nhi I · Năm 1").
String levelStage(Level l) => l.title.contains(' · ') ? l.title.split(' · ').first : l.title;

/// Các cấp của một chương trình, nhóm để hiển thị (Hiệp Thông: theo giai đoạn).
List<LevelGroup> levelGroups(String program) {
  final lv = [...Content.i.levelsFor(program)]..sort((a, b) => levelSortKey(a).compareTo(levelSortKey(b)));
  if (lv.isEmpty) return const [];
  if (program != 'hiepThong') return [LevelGroup(programLabel(program), '', lv)];
  final out = <LevelGroup>[];
  for (final l in lv) {
    final stage = levelStage(l);
    if (out.isEmpty || out.last.title != stage) {
      out.add(LevelGroup(stage, '', [l]));
    } else {
      out.last.levels.add(l);
    }
  }
  return [
    for (final g in out)
      LevelGroup(g.title, _agesSpan(g.levels), g.levels),
  ];
}

String _agesSpan(List<Level> levels) {
  final ages = [
    for (final l in levels)
      if (RegExp(r'^(\d+)').firstMatch(l.ages) case final m?) int.parse(m.group(1)!),
  ];
  if (ages.isEmpty) return '';
  ages.sort();
  return ages.first == ages.last ? '${ages.first} tuổi' : '${ages.first}–${ages.last} tuổi';
}

/// Cấp gợi ý theo chương trình và lứa tuổi (Hiệp Thông: năm đầu của giai đoạn tương ứng).
String defaultLevelFor(String program, AgeGroup g) {
  if (program == 'hiepThong') {
    final want = switch (g) {
      AgeGroup.chienCon => 'ht1',
      AgeGroup.chungNhan => 'ht4',
      AgeGroup.monDe => 'ht7',
    };
    if (Content.i.level(want) != null) return want;
  }
  if (program == 'honNhan' && Content.i.level('honnhan') != null) return 'honnhan';
  return g.defaultLevelId;
}

/// Các bài có thể dùng cho trò chơi / thẻ (có hỏi–đáp hoặc văn bản câu Lời Chúa).
List<Lesson> memoLessons(Iterable<Lesson> lessons) => lessons.where((l) => l.hasMemoContent).toList();

/// Đổi cấp đang học của hồ sơ (vd. 🔥 chuyển sang ngân hàng Tuyên hứa).
void switchLevel(String levelId) {
  final p = AppState.i.active;
  final lv = Content.i.level(levelId);
  if (p == null || lv == null) return;
  p.levelId = levelId;
  // Hồ sơ ghi chương trình Hồng Ân / Hiệp Thông theo cấp đang học (Hôn Nhân giữ nguyên).
  if (lv.program == 'hiepThong') p.program = 'hiepThong';
  if (lv.program == 'hongAn' || lv.program == 'tuyenhua') p.program = 'hongAn';
  final done = AppState.i.progress.lessonsDone;
  final next = lv.lessons.firstWhere((l) => !done.contains(l.id), orElse: () => lv.lessons.first);
  p.currentLessonId = next.id;
  AppState.i.updateProfile(p);
}

/// Bài nên học tiếp: bài hiện tại, hoặc bài đầu tiên chưa học kể từ bài hiện tại.
Lesson? nextLesson() {
  final s = AppState.i;
  final lv = s.level;
  final cur = s.currentLesson;
  if (lv == null || cur == null) return cur;
  if (!s.progress.lessonsDone.contains(cur.id)) return cur;
  final idx = lv.lessons.indexOf(cur);
  for (var k = 1; k <= lv.lessons.length; k++) {
    final l = lv.lessons[(idx + k) % lv.lessons.length];
    if (!s.progress.lessonsDone.contains(l.id)) return l;
  }
  return cur;
}

String verseId(Lesson l) => 'verse:${l.id}';

/// Mọi thẻ học thuộc của một bài: các câu hỏi–đáp và câu Lời Chúa.
List<String> lessonCardIds(Lesson l) => [
      if (l.verse != null && l.verse!.text.isNotEmpty) verseId(l),
      for (final q in l.qa) q.id,
    ];

// ───────────────────────────── Thẻ học thuộc ─────────────────────────────

enum MemoKind { qa, prayer, verse }

/// Một thẻ học thuộc: mặt trước là gợi ý, mặt sau là nguyên văn cần thuộc.
class MemoCard {
  final String id;
  final MemoKind kind;
  final String prompt;
  final String answer;
  final String ref;
  final Lesson? lesson;
  const MemoCard(
      {required this.id, required this.kind, required this.prompt, required this.answer, this.ref = '', this.lesson});

  /// Khoá để xen kẽ thẻ khác bài (#75).
  String get groupKey => lesson?.id ?? id;

  String get kindLabel => switch (kind) {
        MemoKind.qa => 'Hỏi – đáp',
        MemoKind.prayer => 'Kinh',
        MemoKind.verse => 'Lời Chúa',
      };

  String get emoji => switch (kind) {
        MemoKind.qa => '💬',
        MemoKind.prayer => '🙏',
        MemoKind.verse => '📖',
      };

  /// Tiêu đề ngắn cho màn học thuộc.
  String get title => switch (kind) {
        MemoKind.qa => 'Hỏi – đáp',
        MemoKind.prayer => prompt,
        MemoKind.verse => 'Lời Chúa · $ref',
      };
}

class _Index {
  List<Level>? _src;
  final Map<String, Lesson> qaLesson = {};
  final Map<String, QA> qa = {};

  void ensure() {
    final levels = Content.i.levels;
    if (identical(_src, levels)) return;
    _src = levels;
    qaLesson.clear();
    qa.clear();
    for (final lv in levels) {
      for (final les in lv.lessons) {
        for (final q in les.qa) {
          qaLesson[q.id] = les;
          qa[q.id] = q;
        }
      }
    }
  }
}

final _index = _Index();

Lesson? lessonOfQa(String qaId) {
  _index.ensure();
  return _index.qaLesson[qaId];
}

/// Dựng thẻ từ id: id hỏi–đáp (`cap1_b01_q1`), id kinh (`kinh_lay_cha`) hoặc `verse:lessonId`.
MemoCard? memoCard(String id) {
  if (id.startsWith('verse:')) {
    final les = Content.i.lesson(id.substring(6));
    final v = les?.verse;
    if (les == null || v == null || v.text.isEmpty) return null;
    return MemoCard(id: id, kind: MemoKind.verse, prompt: les.label, answer: v.text, ref: v.ref, lesson: les);
  }
  final p = Content.i.prayer(id);
  if (p != null) return MemoCard(id: id, kind: MemoKind.prayer, prompt: p.title, answer: p.text);
  _index.ensure();
  final q = _index.qa[id];
  if (q != null) {
    return MemoCard(
        id: id,
        kind: MemoKind.qa,
        prompt: cleanText(q.q),
        answer: cleanText(q.a),
        ref: q.ref,
        lesson: _index.qaLesson[id]);
  }
  return null;
}

/// Xen kẽ để không có hai thẻ liên tiếp cùng một bài (#75).
List<MemoCard> interleave(List<MemoCard> cards) {
  final buckets = <String, List<MemoCard>>{};
  for (final c in cards) {
    buckets.putIfAbsent(c.groupKey, () => []).add(c);
  }
  final out = <MemoCard>[];
  String? last;
  while (out.length < cards.length) {
    final keys = buckets.keys.where((k) => buckets[k]!.isNotEmpty).toList()
      ..sort((a, b) => buckets[b]!.length.compareTo(buckets[a]!.length));
    final pick = keys.firstWhere((k) => k != last, orElse: () => keys.first);
    out.add(buckets[pick]!.removeAt(0));
    last = pick;
  }
  return out;
}

DateTime _dueOf(CardState? s) => s == null ? DateTime(2000) : parseYmd(s.due);

/// Hàng đợi ôn tập hôm nay (#68): thẻ đến hạn (quá hạn lâu nhất trước) + vài thẻ mới, có giới hạn theo hồ sơ.
List<String> todayReviewIds() {
  final s = AppState.i;
  final g = s.group;
  final progress = s.progress;
  final seen = progress.cards.keys.where((id) => memoCard(id) != null).toList();
  final due = s.dueCards(seen)..sort((a, b) => _dueOf(progress.cards[a]).compareTo(_dueOf(progress.cards[b])));
  final review = due.take(g.reviewLimit).toList();

  final candidates = <String>[];
  if (g.isKid) candidates.addAll(Prayer.foundational);
  final lv = s.level;
  final cur = s.currentLesson;
  if (lv != null) {
    for (final l in lv.lessons) {
      if (progress.lessonsDone.contains(l.id) || l.id == cur?.id) candidates.addAll(lessonCardIds(l));
    }
  }
  if (g == AgeGroup.chungNhan) candidates.addAll(Prayer.catechismLists);
  final fresh = candidates
      .where((id) => !progress.cards.containsKey(id) && !review.contains(id) && memoCard(id) != null)
      .toSet()
      .take(g.newCardsPerDay);
  return [...review, ...fresh];
}

/// Ôn trộn nhiều bài (#75): lấy ngẫu nhiên các câu của những bài đã học (hoặc đến bài hiện tại).
List<String> mixedReviewIds({int count = 10, Random? random}) {
  final s = AppState.i;
  final lv = s.level;
  if (lv == null) return const [];
  final done = lv.lessons.where((l) => s.progress.lessonsDone.contains(l.id)).toList();
  var pool = done;
  if (pool.length < 2) {
    final cur = s.currentLesson;
    final idx = cur == null ? 0 : lv.lessons.indexOf(cur);
    pool = lv.lessons.take(max(idx + 1, 3)).toList();
  }
  final ids = [for (final l in pool) ...lessonCardIds(l)]..shuffle(random ?? Random());
  final cards = ids.take(count).map(memoCard).whereType<MemoCard>().toList();
  return interleave(cards).map((c) => c.id).toList();
}

// ───────────────────────────── Liên kết xoắn ốc (#3) ─────────────────────────────

class SpiralLink {
  final Lesson lesson;
  final Level level;
  final bool deeper;
  const SpiralLink(this.lesson, this.level, this.deeper);
}

final Map<String, List<SpiralLink>> _spiralCache = {};

/// Tìm bài cùng chủ đề ở các cấp khác (so tiêu đề, câu hỏi trùng, câu Lời Chúa cùng chương).
List<SpiralLink> spiralLinks(Lesson lesson) {
  final cached = _spiralCache[lesson.id];
  if (cached != null) return cached;
  final myIdx = levelOrder.indexOf(lesson.levelId);
  if (myIdx < 0 || myIdx > 2) return _spiralCache[lesson.id] = const [];
  final myWords = keywords(lesson.title);
  final myQs = lesson.qa.map((q) => foldVi(cleanText(q.q)).replaceAll(RegExp(r'[^a-z0-9]'), '')).toSet();
  String chapter(String ref) => foldVi(ref).replaceAll(' ', '').split(RegExp(r'[,.:]')).first;
  final myVerse = lesson.verse == null ? '' : chapter(lesson.verse!.ref);
  final out = <SpiralLink>[];
  for (final lvId in levelOrder.take(3)) {
    if (lvId == lesson.levelId) continue;
    final lv = Content.i.level(lvId);
    if (lv == null) continue;
    Lesson? best;
    var bestScore = 0.0;
    for (final other in lv.lessons) {
      final w = keywords(other.title);
      final inter = w.intersection(myWords).length;
      final union = w.union(myWords).length;
      var score = union == 0 ? 0.0 : inter / union;
      final shared =
          other.qa.where((q) => myQs.contains(foldVi(cleanText(q.q)).replaceAll(RegExp(r'[^a-z0-9]'), ''))).length;
      if (shared > 0) score += .45;
      if (myVerse.isNotEmpty && other.verse != null && chapter(other.verse!.ref) == myVerse) score += .25;
      if (score > bestScore) {
        bestScore = score;
        best = other;
      }
    }
    if (best != null && bestScore >= .5) out.add(SpiralLink(best, lv, levelOrder.indexOf(lvId) > myIdx));
  }
  return _spiralCache[lesson.id] = out;
}

// ───────────────────────────── Tìm kiếm toàn văn (#16) ─────────────────────────────

enum HitKind { lesson, qa, prayer, verse }

class SearchHit {
  final HitKind kind;
  final String title;
  final String text;
  final String? lessonId;
  final String? prayerId;
  final String? qaId;
  final int score;
  const SearchHit(this.kind, this.title, this.text, {this.lessonId, this.prayerId, this.qaId, this.score = 0});
}

class _Doc {
  final HitKind kind;
  final String title;
  final String text;
  final String foldedTitle;
  final String foldedText;
  final String? lessonId;
  final String? prayerId;
  final String? qaId;
  _Doc(this.kind, this.title, this.text, {this.lessonId, this.prayerId, this.qaId})
      : foldedTitle = foldVi(title),
        foldedText = foldVi(text);
}

class SearchIndex {
  SearchIndex._();
  static final SearchIndex i = SearchIndex._();
  List<Level>? _src;
  bool? _adult;
  final List<_Doc> _docs = [];

  void _ensure() {
    // Nội dung Giáo lý Hôn Nhân (người lớn) chỉ hiện trong kết quả khi hồ sơ đang học cấp này.
    final adult = AppState.i.level?.program == 'honNhan';
    if (identical(_src, Content.i.levels) && _adult == adult && _docs.isNotEmpty) return;
    _src = Content.i.levels;
    _adult = adult;
    _docs.clear();
    for (final lv in Content.i.levels) {
      if (lv.program == 'honNhan' && !adult) continue;
      for (final les in lv.lessons) {
        _docs.add(_Doc(HitKind.lesson, les.label,
            '${lv.short} · ${les.title}${les.scriptureRef.isEmpty ? '' : ' · ${les.scriptureRef}'}',
            lessonId: les.id));
        final v = les.verse;
        if (v != null && v.text.isNotEmpty) {
          _docs.add(_Doc(HitKind.verse, '${v.ref} · ${lv.short}', v.text, lessonId: les.id));
        }
        for (final q in les.qa) {
          _docs.add(_Doc(HitKind.qa, cleanText(q.q), cleanText(q.a), lessonId: les.id, qaId: q.id));
        }
      }
    }
    for (final p in Content.i.prayers) {
      _docs.add(_Doc(HitKind.prayer, p.title, p.text, prayerId: p.id));
    }
  }

  /// Tìm không phân biệt dấu: mọi từ trong câu tìm phải xuất hiện.
  List<SearchHit> search(String query, {int limit = 60}) {
    final q = foldVi(query).trim();
    if (q.length < 2) return const [];
    _ensure();
    final terms = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final hits = <SearchHit>[];
    for (final d in _docs) {
      var score = 0;
      var ok = true;
      for (final t in terms) {
        final inTitle = d.foldedTitle.contains(t);
        final inText = d.foldedText.contains(t);
        if (!inTitle && !inText) {
          ok = false;
          break;
        }
        score += inTitle ? 3 : 1;
      }
      if (!ok) continue;
      if (d.foldedTitle.contains(q)) score += 5;
      if (d.kind == HitKind.prayer || d.kind == HitKind.lesson) score += 2;
      hits.add(
          SearchHit(d.kind, d.title, d.text, lessonId: d.lessonId, prayerId: d.prayerId, qaId: d.qaId, score: score));
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits.take(limit).toList();
  }
}

/// Vị trí các đoạn khớp trong [text] (bỏ dấu), để tô đậm. Trả về rỗng nếu không so được.
List<(int, int)> matchRanges(String text, String query) {
  final folded = foldVi(text);
  if (folded.length != text.length) return const [];
  final terms = foldVi(query).trim().split(RegExp(r'\s+')).where((t) => t.length >= 2);
  final out = <(int, int)>[];
  for (final t in terms) {
    var from = 0;
    while (true) {
      final idx = folded.indexOf(t, from);
      if (idx < 0) break;
      out.add((idx, idx + t.length));
      from = idx + t.length;
    }
  }
  out.sort((a, b) => a.$1.compareTo(b.$1));
  return out;
}

// ───────────────────────────── Câu đố tự sinh (#6, #71, #76) ─────────────────────────────

/// Câu trắc nghiệm từ một câu hỏi–đáp: đáp án đúng + đáp án nhiễu lấy từ câu khác cùng cấp.
class Mcq {
  final String cardId;
  final String prompt;
  final List<String> options;
  final int correct;
  const Mcq(this.cardId, this.prompt, this.options, this.correct);
}

List<QA> levelQas(String levelId) => [for (final l in Content.i.level(levelId)?.lessons ?? const <Lesson>[]) ...l.qa];

Mcq mcqFor(QA qa, String levelId, Random r, {int options = 4, int maxLen = 150}) {
  final right = shorten(cleanText(qa.a), maxLen);
  final rightKey = foldVi(right);
  final pool = levelQas(levelId)
      .map((q) => shorten(cleanText(q.a), maxLen))
      .where((a) => foldVi(a) != rightKey)
      .toSet()
      .toList()
    ..shuffle(r);
  final opts = [right, ...pool.take(options - 1)]..shuffle(r);
  return Mcq(qa.id, cleanText(qa.q), opts, opts.indexOf(right));
}

/// Kỷ lục cá nhân và số ván chơi trong ngày (lưu trong khoá tự do của hồ sơ).
int dailyCount(String key) {
  final m = AppState.i.extraGet<Map>(key);
  return (m?[ymd(AppState.i.today)] as num?)?.toInt() ?? 0;
}

void bumpDailyCount(String key) {
  final today = ymd(AppState.i.today);
  AppState.i.extraSet(key, {today: dailyCount(key) + 1});
}
