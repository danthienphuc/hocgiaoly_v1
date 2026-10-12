// Dữ liệu cho "Chuẩn bị bí tích" & các tính năng trẻ em bổ sung — assets/content/kids_extras.json.
// Module tự nạp bằng rootBundle (không sửa lib/core/content.dart / models.dart).
// Mọi câu tự soạn trong file JSON thuộc trạng thái "status" (bản nháp — cần GLV / cha xứ duyệt);
// câu nguyên văn có ghi nguồn ("source" / "quoteSource").
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/age_group.dart';
import '../explore/common/explore_common.dart' show foldVi;

Map<String, dynamic> _m(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _ml(dynamic v) =>
    (v is List ? v : const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
List<String> _sl(dynamic v) => (v is List ? v : const []).map((e) => '$e').toList();
String _s(dynamic v) => v == null ? '' : '$v';
String? _opt(dynamic v) => v is String && v.trim().isNotEmpty ? v : null;
Map<AgeGroup, String> _byGroup(dynamic v) {
  final m = _m(v);
  return {for (final g in AgeGroup.values) g: _s(m[g.name])};
}

Map<AgeGroup, List<String>> _byGroupList(dynamic v) {
  final m = _m(v);
  return {for (final g in AgeGroup.values) g: _sl(m[g.name])};
}

Color _color(dynamic v, [Color fallback = const Color(0xFF7A5CFA)]) {
  final s = _s(v).replaceAll('#', '');
  final n = int.tryParse(s, radix: 16);
  if (n == null) return fallback;
  return Color(s.length <= 6 ? 0xFF000000 | n : n);
}

Set<AgeGroup> _groups(dynamic v) => {
      for (final n in _sl(v)) ...AgeGroup.values.where((g) => g.name == n),
    };

// ───────────────────────────── Lộ trình ─────────────────────────────

class KxRoadmapItem {
  final String id;

  /// Số tuần trước ngày lễ (T−week); 0 = ngày lễ.
  final int week;

  /// lesson | prayer | examen | confession | communion | gesture | note | parent
  final String kind;
  final String title;
  final String emoji;
  final String? lessonId;
  final String? prayerId;
  final String? detail;
  const KxRoadmapItem(this.id, this.week, this.kind, this.title, this.emoji, {this.lessonId, this.prayerId, this.detail});
  factory KxRoadmapItem.fromJson(Map<String, dynamic> j) => KxRoadmapItem(
        _s(j['id']),
        (j['week'] as num? ?? 0).toInt(),
        _s(j['kind']),
        _s(j['title']),
        _s(j['emoji']).isEmpty ? '✨' : _s(j['emoji']),
        lessonId: _opt(j['lessonId']),
        prayerId: _opt(j['prayerId']),
        detail: _opt(j['detail']),
      );
}

// ───────────────────────────── Xét mình ─────────────────────────────

class KxExamenSection {
  final String title;
  final String note;
  final List<String> items;
  const KxExamenSection(this.title, this.note, this.items);
}

class KxExamenSet {
  final String id;
  final String emoji;
  final String title;
  final Set<AgeGroup> groups;
  final String source;
  final List<KxExamenSection> sections;
  final String closing;
  const KxExamenSet(this.id, this.emoji, this.title, this.groups, this.source, this.sections, this.closing);
  int get itemCount => sections.fold(0, (a, s) => a + s.items.length);
}

class KxExamen {
  final String intro;
  final String introSource;
  final String prayer;
  final String privacy;
  final String note;
  final List<KxExamenSet> sets;
  const KxExamen(this.intro, this.introSource, this.prayer, this.privacy, this.note, this.sets);
  factory KxExamen.fromJson(Map<String, dynamic> j) => KxExamen(
        _s(j['intro']),
        _s(j['introSource']),
        _s(j['prayer']),
        _s(j['privacy']),
        _s(j['note']),
        [
          for (final s in _ml(j['sets']))
            KxExamenSet(
              _s(s['id']),
              _s(s['emoji']),
              _s(s['title']),
              _groups(s['groups']),
              _s(s['source']),
              [for (final sec in _ml(s['sections'])) KxExamenSection(_s(sec['title']), _s(sec['note']), _sl(sec['items']))],
              _s(s['closing']),
            ),
        ],
      );

  /// Bản xét mình mặc định theo tuổi.
  KxExamenSet? defaultFor(AgeGroup g) {
    for (final s in sets) {
      if (s.groups.contains(g)) return s;
    }
    return sets.isEmpty ? null : sets.first;
  }
}

// ───────────────────────────── Tập xưng tội ─────────────────────────────

class KxSample {
  final String text;
  final String source;
  const KxSample(this.text, this.source);
  bool get isDraft => source == 'nháp' || source.isEmpty;
}

class KxConfession {
  final Map<String, dynamic> raw;
  KxConfession(this.raw);
  String t(String k) => _s(raw[k]);
  List<String> get fingers => _sl(raw['fingers']);
  List<KxSample> _samples(String k) => [for (final s in _ml(raw[k])) KxSample(_s(s['text']), _s(s['source']))];
  List<KxSample> get heavy => _samples('heavySamples');
  List<KxSample> get light => _samples('lightSamples');
  bool get isEmpty => fingers.length < 5;
}

// ───────────────────────────── Tập rước lễ ─────────────────────────────

class KxCommunionStep {
  final Map<String, dynamic> raw;
  KxCommunionStep(this.raw);
  String get id => _s(raw['id']);
  String get emoji => _s(raw['emoji']);
  String get title => _s(raw['title']);
  String get text => _s(raw['text']);
  String? get quote => _opt(raw['quote']);
  String get quoteSource => _s(raw['quoteSource']);
  String? get qaId => _opt(raw['qaId']);
  String? get priest => _opt(raw['priest']);
  String? get reply => _opt(raw['reply']);
  String? get hand => _opt(raw['hand']);
  String? get tongue => _opt(raw['tongue']);
  String? get prayer => _opt(raw['prayer']);
}

// ───────────────────────────── Cử điệu ─────────────────────────────

class KxGesture {
  final String id;
  final String emoji;
  final String title;
  final String text;
  final List<String> cues;
  final String? prayerId;
  final String? qaId;
  final String? quote;
  final String quoteSource;
  final String? note;
  const KxGesture(this.id, this.emoji, this.title, this.text, this.cues,
      {this.prayerId, this.qaId, this.quote, this.quoteSource = '', this.note});
  factory KxGesture.fromJson(Map<String, dynamic> j) => KxGesture(
        _s(j['id']),
        _s(j['emoji']),
        _s(j['title']),
        _s(j['text']),
        _sl(j['cues']),
        prayerId: _opt(j['prayerId']),
        qaId: _opt(j['qaId']),
        quote: _opt(j['quote']),
        quoteSource: _s(j['quoteSource']),
        note: _opt(j['note']),
      );
}

// ───────────────────────────── 7 ơn Chúa Thánh Thần ─────────────────────────────

class KxGift {
  final String name;
  final String emoji;
  final Color color;
  final String meaning;
  final String example;
  final String question;
  const KxGift(this.name, this.emoji, this.color, this.meaning, this.example, this.question);

  /// "ơn khôn ngoan" → "Ơn khôn ngoan".
  String get title => name.isEmpty ? name : name[0].toUpperCase() + name.substring(1);
}

class KxGifts {
  final String intro;
  final String introSource;
  final String practice;
  final String qaId;
  final List<KxGift> items;
  const KxGifts(this.intro, this.introSource, this.practice, this.qaId, this.items);
  factory KxGifts.fromJson(Map<String, dynamic> j) => KxGifts(
        _s(j['intro']),
        _s(j['introSource']),
        _s(j['practice']),
        _s(j['qaId']),
        [
          for (final g in _ml(j['items']))
            KxGift(_s(g['name']), _s(g['emoji']), _color(g['color']), _s(g['meaning']), _s(g['example']), _s(g['question'])),
        ],
      );
}

class KxMission {
  final String id;
  final String emoji;
  final String tag;
  final String text;
  const KxMission(this.id, this.emoji, this.tag, this.text);
}

// ───────────────────────────── Ơn gọi, dự án phục vụ ─────────────────────────────

class KxVocationPath {
  final String id;
  final String emoji;
  final Color color;
  final String title;
  final String text;
  final List<String> qaIds;
  const KxVocationPath(this.id, this.emoji, this.color, this.title, this.text, this.qaIds);
}

// ───────────────────────────── Câu vè ─────────────────────────────

class KxRhymeLine {
  final String text;
  final String emoji;
  final String blank;
  const KxRhymeLine(this.text, this.emoji, this.blank);
}

class KxRhyme {
  final String id;
  final String emoji;
  final String title;
  final String intro;
  final String? officialQaId;
  final String officialRef;
  final String? officialPrayerId;
  final List<KxRhymeLine> lines;
  const KxRhyme(this.id, this.emoji, this.title, this.intro, this.officialQaId, this.officialRef, this.officialPrayerId, this.lines);
}

// ───────────────────────────── Thiệp ─────────────────────────────

class KxCardOccasion {
  final String id;
  final String emoji;
  final String title;

  /// rays | stars | sunrise | flowers | balloons
  final String bg;
  final List<Color> colors;
  final List<String> greetings;
  final List<String> stickers;
  const KxCardOccasion(this.id, this.emoji, this.title, this.bg, this.colors, this.greetings, this.stickers);
}

// ───────────────────────────── Từ điển từ khó ─────────────────────────────

class KxTerm {
  final String term;
  final String emoji;
  final List<String> aliases;
  final String cl;
  final String cn;
  final String md;
  KxTerm(this.term, this.emoji, this.aliases, this.cl, this.cn, this.md);

  /// Giải thích theo hồ sơ: 🐑 rất ngắn, 🕊️ một đoạn, 🔥 chính xác hơn.
  String textFor(AgeGroup g) => switch (g) {
        AgeGroup.chienCon => cl.isEmpty ? cn : cl,
        AgeGroup.chungNhan => cn.isEmpty ? cl : cn,
        AgeGroup.monDe => md.isEmpty ? cn : md,
      };

  /// Các dạng không dấu để dò trong bài học.
  late final List<String> keys = {foldVi(term), for (final a in aliases) foldVi(a)}.where((k) => k.trim().isNotEmpty).toList();

  String get display => term.isEmpty ? term : term[0].toUpperCase() + term.substring(1);
}

// ───────────────────────────── Kho dữ liệu ─────────────────────────────

class KidsExtras {
  final Map<String, dynamic> raw;
  KidsExtras(this.raw);

  static KidsExtras data = KidsExtras(const {});
  static bool get loaded => _loadedOk;
  static bool _loadedOk = false;
  static Future<void>? _loading;

  /// Nạp một lần (gọi lại không tốn gì).
  static Future<void> load({AssetBundle? bundle}) => _loading ??= _load(bundle ?? rootBundle);

  static Future<void> _load(AssetBundle b) async {
    try {
      final j = jsonDecode(await b.loadString('assets/content/kids_extras.json'));
      data = KidsExtras(_m(j));
    } catch (e) {
      debugPrint('Không đọc được kids_extras.json: $e');
      data = KidsExtras(const {});
    }
    _loadedOk = true;
  }

  @visibleForTesting
  static void setForTest(Map<String, dynamic> json) {
    data = KidsExtras(json);
    _loadedOk = true;
    _loading = Future.value();
  }

  String get status => _s(raw['status']).isEmpty ? 'Bản nháp — cần GLV / cha xứ duyệt trước khi phát hành' : _s(raw['status']);

  late final List<KxRoadmapItem> fcRoadmap = [for (final r in _ml(raw['fcRoadmap'])) KxRoadmapItem.fromJson(r)];
  late final KxExamen examen = KxExamen.fromJson(_m(raw['examen']));
  late final KxConfession confession = KxConfession(_m(raw['confession']));
  late final Map<String, dynamic> _communion = _m(raw['communion']);
  String get communionIntro => _s(_communion['intro']);
  String get communionPrayer => _s(_communion['prayer']);
  String get communionPrayerSource => _s(_communion['prayerSource']);
  late final List<KxCommunionStep> communionSteps = [for (final s in _ml(_communion['steps'])) KxCommunionStep(s)];
  late final List<KxGesture> gestures = [for (final g in _ml(raw['gestures'])) KxGesture.fromJson(g)];
  late final KxGifts gifts = KxGifts.fromJson(_m(raw['gifts']));
  late final List<KxMission> witnessMissions = [
    for (final m in _ml(raw['witnessMissions'])) KxMission(_s(m['id']), _s(m['emoji']), _s(m['tag']), _s(m['text'])),
  ];
  late final Map<String, dynamic> patron = _m(raw['patron']);
  List<String> get patronExclude => _sl(patron['exclude']);

  late final Map<String, dynamic> vocation = _m(raw['vocation']);
  late final List<KxVocationPath> vocationPaths = [
    for (final p in _ml(vocation['paths']))
      KxVocationPath(_s(p['id']), _s(p['emoji']), _color(p['color']), _s(p['title']), _s(p['text']), _sl(p['qaIds'])),
  ];
  List<String> get vocationQuestions => _sl(vocation['questions']);

  late final Map<String, dynamic> service = _m(raw['service']);
  List<String> serviceList(String k) => _sl(service[k]);

  late final Map<String, dynamic> _school = _m(raw['school']);
  String get sangSoiId => _s(_school['sangSoiId']).isEmpty ? 'kinh_sang_soi' : _s(_school['sangSoiId']);
  late final Map<AgeGroup, String> beforeClass = _byGroup(_school['beforeClass']);
  late final Map<AgeGroup, String> beforeExam = _byGroup(_school['beforeExam']);

  late final Map<String, dynamic> _sunday = _m(raw['sunday']);
  late final Map<AgeGroup, List<String>> sundayThink = _byGroupList(_sunday['think']);
  late final Map<AgeGroup, List<String>> sundayFamily = _byGroupList(_sunday['family']);
  late final Map<AgeGroup, String> afterMass = _byGroup(_sunday['afterMass']);
  String get massTip => _s(_sunday['massTip']);
  String colorMeaning(String color) => _s(_m(_sunday['colors'])[color]);

  late final Map<String, dynamic> _angelus = _m(raw['angelus']);
  String get angelusPrayerId => _s(_angelus['prayerId']).isEmpty ? 'kinh_truyen_tin' : _s(_angelus['prayerId']);
  late final Map<AgeGroup, String> angelusIntro = _byGroup(_angelus['intro']);
  String get angelusEasterNote => _s(_angelus['easterNote']);
  String get bellNote => _s(_angelus['bellNote']);

  late final List<KxRhyme> rhymes = [
    for (final r in _ml(raw['rhymes']))
      KxRhyme(
        _s(r['id']),
        _s(r['emoji']),
        _s(r['title']),
        _s(r['intro']),
        _opt(r['officialQaId']),
        _s(r['officialRef']),
        _opt(r['officialPrayerId']),
        [for (final l in _ml(r['lines'])) KxRhymeLine(_s(l['text']), _s(l['emoji']), _s(l['blank']))],
      ),
  ];

  late final List<KxCardOccasion> cardOccasions = [
    for (final o in _ml(_m(raw['cards'])['occasions']))
      KxCardOccasion(
        _s(o['id']),
        _s(o['emoji']),
        _s(o['title']),
        _s(o['bg']),
        [for (final c in _sl(o['colors'])) _color(c)],
        _sl(o['greetings']),
        _sl(o['stickers']),
      ),
  ];

  late final List<KxTerm> glossary = [
    for (final t in _ml(raw['glossary']))
      KxTerm(_s(t['term']), _s(t['emoji']).isEmpty ? '📘' : _s(t['emoji']), _sl(t['aliases']), _s(t['cl']), _s(t['cn']),
          _s(t['md'])),
  ]..sort((a, b) => foldVi(a.term).compareTo(foldVi(b.term)));

  KxTerm? term(String name) {
    final k = foldVi(name);
    for (final t in glossary) {
      if (t.keys.contains(k)) return t;
    }
    return null;
  }
}
