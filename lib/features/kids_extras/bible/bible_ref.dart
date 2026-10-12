// #7 Ký hiệu Kinh Thánh: bảng 73 sách viết tắt + đọc hiểu ký hiệu "Mc 10,13-16", "1 Cr 13,4-7", "St 1,6-10; 2,1".
//
// Nguồn bảng: "KÝ HIỆU CÁC SÁCH KINH THÁNH (Theo Bản dịch của Phụng Vụ Giờ Kinh)" trong giáo án cấp I
// (đủ 73 sách), đối chiếu mục "CÁC CHỮ VIẾT TẮT" của thủ bản (các sách thủ bản có dùng — [BibleBook.inThuBan],
// giữ cách viết tên của thủ bản). Bản trích văn bản giáo án có hai chỗ lỗi in: "Ga = Giô-na" (đúng là "Gn")
// và "Mi = Ma-la-khi" (bản dịch CGKPV viết "Ml") — app dùng Gn / Ml và vẫn hiểu "Mi". Cần GLV đối chiếu bản in.
import '../../explore/common/explore_common.dart' show foldVi;

class BibleBook {
  final String abbr;
  final String name;
  final bool oldTestament;

  /// Có trong mục "CÁC CHỮ VIẾT TẮT" của thủ bản.
  final bool inThuBan;
  final List<String> aliases;
  const BibleBook(this.abbr, this.name, this.oldTestament, {this.inThuBan = false, this.aliases = const []});

  String get testament => oldTestament ? 'Cựu Ước' : 'Tân Ước';

  /// "Mát-thêu" → "Tin Mừng theo thánh Mát-thêu" cho 4 sách Tin Mừng; sách khác giữ tên.
  String get longName => const {'Mt', 'Mc', 'Lc', 'Ga'}.contains(abbr) ? 'Tin Mừng theo thánh $name' : 'Sách $name';
}

const bibleBooks = <BibleBook>[
  // ── Cựu Ước (46) ──
  BibleBook('St', 'Sáng Thế', true, inThuBan: true),
  BibleBook('Xh', 'Xuất Hành', true, inThuBan: true),
  BibleBook('Lv', 'Lê-vi', true),
  BibleBook('Ds', 'Dân số', true),
  BibleBook('Đnl', 'Đệ Nhị Luật', true, inThuBan: true),
  BibleBook('Gs', 'Giô-suê', true),
  BibleBook('Tl', 'Thủ lãnh', true),
  BibleBook('R', 'Rút', true),
  BibleBook('1 Sm', 'Sa-mu-en quyển 1', true),
  BibleBook('2 Sm', 'Sa-mu-en quyển 2', true),
  BibleBook('1 V', 'Các Vua quyển 1', true),
  BibleBook('2 V', 'Các Vua quyển 2', true),
  BibleBook('1 Sb', 'Sử biên niên quyển 1', true),
  BibleBook('2 Sb', 'Sử biên niên quyển 2', true),
  BibleBook('Er', 'Ét-ra', true),
  BibleBook('Nkm', 'Nơ-khe-mi-a', true),
  BibleBook('Tb', 'Tô-bi-a', true),
  BibleBook('Gđt', 'Giu-đi-tha', true),
  BibleBook('Et', 'Ét-te', true),
  BibleBook('1 Mcb', 'Ma-ca-bê quyển 1', true),
  BibleBook('2 Mcb', 'Ma-ca-bê quyển 2', true),
  BibleBook('G', 'Gióp', true),
  BibleBook('Tv', 'Thánh vịnh', true),
  BibleBook('Cn', 'Châm ngôn', true),
  BibleBook('Gv', 'Giảng viên', true),
  BibleBook('Dc', 'Diễm ca', true),
  BibleBook('Kn', 'Khôn ngoan', true),
  BibleBook('Hc', 'Huấn ca', true),
  BibleBook('Is', 'I-sai-a', true, inThuBan: true),
  BibleBook('Gr', 'Giê-rê-mi-a', true, inThuBan: true),
  BibleBook('Ac', 'Ai-ca', true),
  BibleBook('Br', 'Ba-rúc', true),
  BibleBook('Ed', 'Ê-dê-ki-en', true),
  BibleBook('Đn', 'Đa-ni-en', true),
  BibleBook('Hs', 'Hô-sê', true),
  BibleBook('Ge', 'Giô-en', true),
  BibleBook('Am', 'A-mốt', true),
  BibleBook('Ôv', 'Ô-va-đi-a', true),
  BibleBook('Gn', 'Giô-na', true),
  BibleBook('Mk', 'Mi-kha', true),
  BibleBook('Nk', 'Na-khum', true),
  BibleBook('Kb', 'Kha-ba-cúc', true),
  BibleBook('Xp', 'Xô-phô-ni-a', true),
  BibleBook('Kg', 'Khác-gai', true),
  BibleBook('Dcr', 'Da-ca-ri-a', true),
  BibleBook('Ml', 'Ma-la-khi', true, aliases: ['Mi']),
  // ── Tân Ước (27) ──
  BibleBook('Mt', 'Mát-thêu', false, inThuBan: true),
  BibleBook('Mc', 'Mác-cô', false, inThuBan: true),
  BibleBook('Lc', 'Lu-ca', false, inThuBan: true),
  BibleBook('Ga', 'Gio-an', false, inThuBan: true),
  BibleBook('Cv', 'Công vụ Tông đồ', false, inThuBan: true),
  BibleBook('Rm', 'Rô-ma', false, inThuBan: true),
  BibleBook('1 Cr', '1 Cô-rin-tô', false, inThuBan: true),
  BibleBook('2 Cr', '2 Cô-rin-tô', false, inThuBan: true),
  BibleBook('Gl', 'Ga-lát', false, inThuBan: true),
  BibleBook('Ep', 'Ê-phê-sô', false, inThuBan: true),
  BibleBook('Pl', 'Phi-líp-phê', false, inThuBan: true),
  BibleBook('Cl', 'Cô-lô-xê', false),
  BibleBook('1 Tx', '1 Thê-xa-lô-ni-ca', false, inThuBan: true),
  BibleBook('2 Tx', '2 Thê-xa-lô-ni-ca', false, inThuBan: true),
  BibleBook('1 Tm', '1 Ti-mô-thê', false),
  BibleBook('2 Tm', '2 Ti-mô-thê', false, inThuBan: true),
  BibleBook('Tt', 'Ti-tô', false),
  BibleBook('Plm', 'Phi-lê-môn', false),
  BibleBook('Dt', 'Do Thái', false, inThuBan: true),
  BibleBook('Gc', 'Gia-cô-bê', false, inThuBan: true),
  BibleBook('1 Pr', '1 Phê-rô', false, inThuBan: true),
  BibleBook('2 Pr', '2 Phê-rô', false, inThuBan: true),
  BibleBook('1 Ga', '1 Gio-an', false, inThuBan: true),
  BibleBook('2 Ga', '2 Gio-an', false, inThuBan: true),
  BibleBook('3 Ga', '3 Gio-an', false),
  BibleBook('Gđ', 'Giu-đa', false),
  BibleBook('Kh', 'Khải huyền', false, inThuBan: true),
];

String _key(String abbr) => abbr.replaceAll(RegExp(r'\s+'), '');

final Map<String, BibleBook> _byKey = {
  for (final b in bibleBooks) ...{
    _key(b.abbr): b,
    for (final a in b.aliases) _key(a): b,
  },
};

BibleBook? bibleBook(String abbr) => _byKey[_key(abbr.trim())];

/// Một đoạn câu: [from]..[to] (to == from nếu chỉ một câu).
class VerseSpan {
  final int from;
  final int to;
  const VerseSpan(this.from, this.to);
  @override
  String toString() => from == to ? '$from' : '$from-$to';
}

/// Một ký hiệu đã hiểu: sách + chương (+ chương cuối khi là khoảng chương) + các câu.
class BibleRef {
  final BibleBook book;
  final int? chapter;
  final int? chapterEnd;
  final List<VerseSpan> verses;
  const BibleRef(this.book, {this.chapter, this.chapterEnd, this.verses = const []});

  String get label {
    if (chapter == null) return book.abbr;
    final ch = chapterEnd != null && chapterEnd != chapter ? '$chapter-$chapterEnd' : '$chapter';
    return verses.isEmpty ? '${book.abbr} $ch' : '${book.abbr} $ch,${verses.join('.')}';
  }

  /// Lời giải thích cho trẻ: "Sách Mác-cô, chương 10, từ câu 13 đến câu 16."
  String describe() {
    final b = StringBuffer(book.longName);
    if (chapter != null) {
      if (chapterEnd != null && chapterEnd != chapter) {
        b.write(', từ chương $chapter đến chương $chapterEnd');
      } else {
        b.write(', chương $chapter');
      }
    }
    if (verses.isNotEmpty) {
      final parts = [
        for (final v in verses) v.from == v.to ? 'câu ${v.from}' : 'từ câu ${v.from} đến câu ${v.to}',
      ];
      b.write(', ${parts.join(' và ')}');
    }
    b.write('.');
    return b.toString();
  }

  bool sameChapter(BibleRef o) => o.book == book && chapter != null && o.chapter != null && _chaptersOverlap(o);
  bool _chaptersOverlap(BibleRef o) {
    final a1 = chapter!, a2 = chapterEnd ?? chapter!;
    final b1 = o.chapter!, b2 = o.chapterEnd ?? o.chapter!;
    return a1 <= b2 && b1 <= a2;
  }
}

final _bookStart = RegExp(r'^((?:[123]\s?)?[A-ZĐÔ][a-zđ]{0,3})\.?\s*(.*)$');
final _num = RegExp(r'\d+');

int? _int(String s) {
  final m = _num.firstMatch(s);
  return m == null ? null : int.tryParse(m.group(0)!);
}

/// Đọc chuỗi ký hiệu ("St 1,6-10; 2,1", "x. Mt 1,18-25; 2,13-23", "Ga 20, 22-23"…). Bỏ qua phần không hiểu.
List<BibleRef> parseBibleRefs(String input) {
  var s = input
      .replaceAll('–', '-')
      .replaceAll('—', '-')
      .replaceAll(RegExp(r'[()“”"]'), ' ')
      .replaceAll(RegExp(r'\bx\.\s*'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (s.isEmpty) return const [];
  s = s.replaceAll(RegExp(r'\s*;\s*'), ';');
  final out = <BibleRef>[];
  BibleBook? current;
  for (var part in s.split(';')) {
    part = part.trim();
    if (part.isEmpty) continue;
    var rest = part;
    final m = _bookStart.firstMatch(part);
    if (m != null) {
      final b = bibleBook(m.group(1)!);
      if (b != null) {
        current = b;
        rest = m.group(2)!.trim();
      } else if (!RegExp(r'^\d').hasMatch(part)) {
        current = null;
        continue;
      }
    }
    if (current == null) continue;
    if (rest.isEmpty || _int(rest) == null) {
      out.add(BibleRef(current));
      continue;
    }
    final comma = rest.indexOf(',');
    if (comma < 0) {
      // "St 1-3" (khoảng chương) hoặc "Lc 15" (cả chương).
      final bits = rest.split('-');
      final c1 = _int(bits.first);
      final c2 = bits.length > 1 ? _int(bits[1]) : null;
      out.add(BibleRef(current, chapter: c1, chapterEnd: c2));
      continue;
    }
    final ch = _int(rest.substring(0, comma));
    final spans = <VerseSpan>[];
    for (final seg in rest.substring(comma + 1).split(RegExp(r'[.,]'))) {
      final ab = seg.split('-');
      final a = _int(ab.first);
      if (a == null) continue;
      final b = ab.length > 1 ? (_int(ab[1]) ?? a) : a;
      final span = VerseSpan(a, b < a ? a : b);
      if (!spans.any((x) => x.from == span.from && x.to == span.to)) spans.add(span);
    }
    out.add(BibleRef(current, chapter: ch, verses: spans));
  }
  return out;
}

/// Dò mọi ký hiệu Kinh Thánh trong một đoạn văn (câu trả lời, hạnh thánh…).
List<BibleRef> findBibleRefs(String text) {
  final out = <BibleRef>[];
  for (final m in _finder.allMatches(text)) {
    out.addAll(parseBibleRefs(m.group(0)!));
  }
  return out;
}

final RegExp _finder = () {
  final abbrs = {
    for (final b in bibleBooks) ...[b.abbr, ...b.aliases],
  }.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  final alt = abbrs.map((a) => RegExp.escape(a).replaceAll(' ', r'\s?')).join('|');
  const verses = r'(?:\s?,\s?\d+[a-z]?(?:\s?[-.]\s?\d+[a-z]?)*)?';
  return RegExp('(?<![\\p{L}\\d])(?:$alt)\\.?\\s?\\d+$verses(?:\\s?;\\s?\\d+$verses)*', unicode: true);
}();

/// Tìm sách theo từ khoá (viết tắt hoặc tên, không dấu).
List<BibleBook> searchBooks(String q) {
  final k = foldVi(q.trim());
  if (k.isEmpty) return bibleBooks;
  return bibleBooks
      .where((b) => foldVi(b.abbr).replaceAll(' ', '').contains(k.replaceAll(' ', '')) || foldVi(b.name).contains(k))
      .toList();
}
