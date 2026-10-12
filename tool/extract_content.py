#!/usr/bin/env python3
"""Trích nội dung giáo lý từ tài liệu gốc (.docx) sang JSON cho app.

Chạy một lần mỗi khi tài liệu gốc thay đổi (chỉ cần Python 3, không cần thư viện ngoài):

    python3 -I tool/extract_content.py

Đầu vào  : .ref/giao-ly/THỦ BẢN *.docx, .ref/giao-ly/GIÁO ÁN ĐẾN BÀN TIỆC THÁNH.docx,
           assets/raws/data.json (ngân hàng hỏi–đáp Tuyên hứa / Rước lễ Trọng thể),
           .ref/giao-ly/bộ sách giáo lý hiệp thông.docx (khung chương trình Hiệp Thông HT1–HT12),
           .ref/giao-ly/GIÁO LÝ HÔN NHÂN.docx (21 bài Giáo lý Hôn Nhân)
Đầu ra   : assets/content/lessons.json, assets/content/prayers.json

Nguyên tắc: chép NGUYÊN VĂN câu hỏi–đáp, câu Lời Chúa và kinh; script chỉ tách cấu trúc,
không diễn giải lại nội dung. Bộ Hiệp Thông chỉ có tên bài + ký hiệu Kinh Thánh (không chép văn bản
Kinh Thánh). Phần "Quyết tâm sống" tự soạn cho cấp II, III nằm riêng ở assets/content/lesson_extras.json
(bản nháp, không do script này sinh).
"""
from __future__ import annotations

import difflib
import html
import json
import re
import sys
import unicodedata
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REF = ROOT / ".ref" / "giao-ly"
OUT = ROOT / "assets" / "content"

LEVELS = [
    {
        "id": "cap1",
        "file": "THỦ BẢN ĐẾN BÀN TIỆC THÁNH.docx",
        "lesson_plan": "GIÁO ÁN ĐẾN BÀN TIỆC THÁNH.docx",
        "title": "Đến Bàn Tiệc Thánh",
        "short": "Cấp I",
        "age_group": "chienCon",
        "ages": "6–8 tuổi",
        "goal": "Xưng tội và Rước Lễ Lần Đầu",
    },
    {
        "id": "cap2",
        "file": "THỦ BẢN LỚN LÊN TRONG CHÚA THÁNH THẦN.docx",
        "lesson_plan": None,
        "title": "Lớn Lên Trong Chúa Thánh Thần",
        "short": "Cấp II",
        "age_group": "chungNhan",
        "ages": "9–11 tuổi",
        "goal": "Thêm Sức",
    },
    {
        "id": "cap3",
        "file": "THỦ BẢN SỐNG ĐẠO.docx",
        "lesson_plan": None,
        "title": "Sống Đạo",
        "short": "Cấp III",
        "age_group": "monDe",
        "ages": "12–18 tuổi",
        "goal": "Tuyên hứa Vào Đời",
    },
]

ROMAN = {"I": 1, "II": 2, "III": 3, "IV": 4}
PART_NAMES = {
    "tuyên xưng đức tin": "Tuyên xưng Đức Tin",
    "sống trong chúa ki tô": "Sống trong Chúa Ki-tô",
    "cử hành mầu nhiệm ki tô giáo": "Cử hành Mầu nhiệm Ki-tô giáo",
    "kinh nguyện ki tô giáo": "Kinh nguyện Ki-tô giáo",
}
# Sửa lỗi đánh máy hiển nhiên trong tài liệu gốc (ghi rõ để người duyệt kiểm tra lại).
ROSARY_FIXES = {
    ("Năm sự thương", 5): "Đức Chúa Giê-su chịu chết trên cây thánh giá",
}
OPEN_Q = "“\""
CLOSE_Q = "”\""


def docx_lines(path: Path) -> list[str]:
    with zipfile.ZipFile(path) as z:
        xml = z.read("word/document.xml").decode("utf-8")
    lines: list[str] = []
    for p in re.findall(r"<w:p[ >].*?</w:p>", xml, flags=re.S):
        p = re.sub(r"<w:tab/>", "\t", p)
        p = re.sub(r"<w:br[^>]*/>", "\n", p)
        text = html.unescape("".join(re.findall(r"<w:t(?: [^>]*)?>(.*?)</w:t>", p, flags=re.S)))
        text = unicodedata.normalize("NFC", text)
        for part in text.split("\n"):
            part = part.strip()
            if part:
                lines.append(part)
    return lines


def docx_paragraphs(path: Path) -> list[list[str]]:
    """Như docx_lines nhưng giữ ngắt dòng mềm (<w:br/>) — mỗi đoạn là danh sách các dòng.

    Dùng cho tài liệu mới (Hôn Nhân, Hiệp Thông); docx_lines giữ nguyên cách cũ để id hỏi–đáp
    của ba cấp Hồng Ân không đổi.
    """
    with zipfile.ZipFile(path) as z:
        xml = z.read("word/document.xml").decode("utf-8")
    out: list[list[str]] = []
    for p in re.findall(r"<w:p[ >].*?</w:p>", xml, flags=re.S):
        p = re.sub(r"<w:tab/>", "<w:t>\t</w:t>", p)
        p = re.sub(r"<w:br[^>]*/>", "<w:t>\n</w:t>", p)
        text = html.unescape("".join(re.findall(r"<w:t(?: [^>]*)?>(.*?)</w:t>", p, flags=re.S)))
        text = unicodedata.normalize("NFC", text)
        rows = [x.strip() for x in text.split("\n") if x.strip()]
        if rows:
            out.append(rows)
    return out


def clean(s: str) -> str:
    s = s.replace("\t", " ").replace(" ", " ")
    s = re.sub(r"\s+", " ", s).strip()
    s = re.sub(r"\s+([,.;:?!])", r"\1", s)
    return s


def slug(s: str) -> str:
    s = unicodedata.normalize("NFD", s.lower().replace("đ", "d"))
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return re.sub(r"[^a-z0-9]+", "_", s).strip("_")


def norm_key(s: str) -> str:
    return re.sub(r"[^\w]+", " ", s.lower()).strip()


HEADER = re.compile(r"^Bài\s*(mở đầu|\d+[a-z]?)\s*:?\s*(.*)$", re.I)
PART = re.compile(r"^PHẦN\s+(IV|III|II|I)\b\s*:?\s*(.*)$")
CHAPTER = re.compile(r"^CHƯƠNG\s+([IV\d]+)\s*:?\s*(.*)$", re.I)
TOC_PART = re.compile(r"^Phần\s+(IV|III|II|I)\s*:\s*(.*)$")
QUESTION = re.compile(r"^H\s*\.\s*(.*)$")
# Tiêu đề mục viết HOA dính ở cuối câu đáp (lỗi dàn trang thủ bản cấp III).
SECTION_TAIL = re.compile(r"\s+((?:\d+\.\s*)?[A-ZĐÂÊÔƠƯĂ][A-ZĐÀ-Ỹ ]{6,})$")
# Lỗi gõ hiển nhiên trong thủ bản Hồng Ân (ghi rõ để người duyệt kiểm tra lại).
HB_FIXES = {
    "trongkinh": "trong kinh",
    "thÌ giờ": "thì giờ",
    "Giê-suKi-tô": "Giê-su Ki-tô",
}
# Dính chữ trong nguồn, gặp ở mọi trường (câu Lời Chúa, bài đọc…), sửa lần cuối trên toàn bộ dữ liệu.
TEXT_FIXES = {
    "Giê-suKi-tô": "Giê-su Ki-tô",
    "Thần.A-men": "Thần. A-men",
    "Thánh Kinh.Cả": "Thánh Kinh. Cả",
    "(Th.Giê-rô-ni-mô)": "(Th. Giê-rô-ni-mô)",
}


def fix_all_text(v):
    """Áp TEXT_FIXES cho mọi chuỗi trong dữ liệu (giữ nguyên cấu trúc, id)."""
    if isinstance(v, str):
        for bad, good in TEXT_FIXES.items():
            v = v.replace(bad, good)
        return v
    if isinstance(v, list):
        return [fix_all_text(x) for x in v]
    if isinstance(v, dict):
        return {k: fix_all_text(x) for k, x in v.items()}
    return v


REF_AT_END = re.compile(r"\(?\s*((?:GLCG|GLTĐ|GLHTCG|x\.)[^()]*)\)\s*$")
SKIP = ("Ä TÌM BÀI", "TÌM BÀI", "+ + +")


def sentence_case_from_toc(body_title: str, toc_title: str | None) -> str:
    body = clean(body_title).rstrip(".")
    if toc_title:
        toc = clean(toc_title)
        if norm_key(toc).startswith(norm_key(body)) and norm_key(body):
            # Cắt phần rác cột phụ của mục lục (vd. "Giữ sự công bằng Phụng vụ").
            words = len(norm_key(body).split())
            return " ".join(toc.split()[:words]) if words <= len(toc.split()) else toc
        ratio = difflib.SequenceMatcher(None, norm_key(body), norm_key(toc)).ratio()
        if ratio > 0.75:
            return toc
    if body.isupper():
        low = body[:1] + body[1:].lower()
        for name in ("Thiên Chúa", "Chúa Giê-su", "Chúa"):
            low = re.sub(r"(?<!\w)" + re.escape(name.lower()) + r"(?!\w)", name, low)
        return low
    return body


def _is_upper_word(w: str) -> bool:
    return any(c.isalpha() for c in w) and w == w.upper()


def split_glued_verse(title_raw: str) -> tuple[str, str]:
    """Tách câu Lời Chúa bị dính sau tiêu đề VIẾT HOA. Trả về (tiêu đề, phần câu Lời Chúa hoặc "")."""
    words = title_raw.split()
    if len(title_raw) < 60 or len(words) < 6:
        return title_raw, ""
    first = next((i for i, w in enumerate(words) if _is_upper_word(w)), None)
    if first is None:
        return title_raw, ""
    last = first
    i = first + 1
    while i < len(words):
        if _is_upper_word(words[i]):
            last = i
            i += 1
            continue
        # Cho phép một từ thường xen giữa hai cụm VIẾT HOA (vd. "THÁNH THỂ và THÁNH LỄ").
        if i + 1 < len(words) and _is_upper_word(words[i + 1]):
            i += 1
            continue
        break
    rest = " ".join(words[last + 1:])
    if len(words) - last - 1 < 4 or not re.search(r"[“”\"]|\([^()]*\d[^()]*\)\s*$", rest):
        return title_raw, ""
    return " ".join(words[: last + 1]), rest


def parse_handbook(level: dict) -> tuple[list[dict], list[dict], list[str]]:
    lines = docx_lines(REF / level["file"])
    # Mục lục: tiêu đề phần + tiêu đề bài có chữ hoa/thường đẹp.
    toc_titles: dict[str, str] = {}
    part_titles: dict[int, str] = {}
    for ln in lines[:140]:
        m = TOC_PART.match(ln)
        if m:
            part_titles.setdefault(ROMAN[m.group(1)], PART_NAMES.get(norm_key(m.group(2)), clean(m.group(2))))
        m = HEADER.match(ln)
        if m and m.group(1)[0].isdigit():
            chunks = re.split(r"\s{2,}|\t", m.group(2).strip())
            title = chunks[0]
            for nxt in chunks[1:]:
                if nxt[:1].islower():
                    title += " " + nxt
                else:
                    break
            toc_titles.setdefault(str(int(re.sub(r"\D", "", m.group(1)))), title)

    try:
        prayers_start = max(i for i, ln in enumerate(lines) if ln.startswith("NHỮNG KINH CẦN THUỘC"))
    except ValueError:
        prayers_start = len(lines)
    body = lines[:prayers_start]
    prayer_lines = lines[prayers_start + 1:]

    # Chia đoạn theo tiêu đề bài, giữ đoạn nào có câu hỏi "H."
    segments: list[tuple[int, str, int, list[str]]] = []
    current_part = 0
    current: list | None = None
    after_part = False
    for raw in body:
        # Rác định dạng của thủ bản: liên kết "Ä TÌM BÀI" dính cuối đoạn, dấu "#" thừa.
        ln = re.sub(r"\s*Ä?\s*TÌM BÀI.*$", "", raw).rstrip(" #\t").strip()
        if not ln:
            continue
        pm = PART.match(ln)
        if pm:
            current_part = ROMAN[pm.group(1)]
            after_part = not pm.group(2).strip()
            continue
        if after_part:
            after_part = False
            if ln == ln.upper() and not QUESTION.match(ln) and not HEADER.match(ln):
                continue  # dòng tên phần ("TUYÊN XƯNGĐỨC TIN") ngay sau "PHẦN I"

        if CHAPTER.match(ln) or any(ln.startswith(s) for s in SKIP):
            continue
        hm = HEADER.match(ln)
        if hm and not QUESTION.match(ln):
            current = [hm.group(1), current_part, [hm.group(2)]]
            segments.append(current)  # type: ignore[arg-type]
            continue
        if current is not None:
            current[2].append(ln)

    lessons: list[dict] = []
    seen: set[str] = set()
    for num_raw, part, seg in segments:  # type: ignore[misc]
        if not any(QUESTION.match(x) for x in seg):
            continue
        num = "0" if num_raw.lower() == "mở đầu" else str(int(re.sub(r"\D", "", num_raw)))
        if num in seen:
            continue
        seen.add(num)

        # Tiêu đề: dòng đầu + các dòng tiếp theo cho tới câu Lời Chúa / câu hỏi.
        title_parts = [seg[0]]
        i = 1
        while i < len(seg) and not seg[i].startswith(tuple(OPEN_Q)) and not QUESTION.match(seg[i]) and not seg[i].startswith("("):
            title_parts.append(seg[i])
            i += 1
        title_raw = " ".join(title_parts)
        verse_lines: list[str] = []
        # Tiêu đề VIẾT HOA dính liền câu Lời Chúa trên cùng một dòng (vd. "TỔ CHỨC HỘI THÁNH Người hỏi lần thứ ba: …").
        title_raw, glued = split_glued_verse(title_raw)
        if glued:
            verse_lines.append(glued)
        if title_raw.rstrip().endswith(tuple(OPEN_Q)):
            title_raw = title_raw.rstrip()[:-1]
            verse_lines.append("“")
        # Câu Lời Chúa đầu bài + ký hiệu (vd. "(Lc 11,28)").
        while i < len(seg) and not QUESTION.match(seg[i]):
            verse_lines.append(seg[i])
            i += 1
        verse_text, verse_ref = "", ""
        if verse_lines:
            joined = clean(" ".join(verse_lines)).replace("“ ", "“")
            m = re.search(r"\(([^()]*\d[^()]*)\)\s*$", joined)
            if m:
                verse_ref = clean(m.group(1))
                joined = joined[: m.start()].strip()
            verse_text = joined.strip().strip("“”\"").strip()

        qa: list[dict] = []
        for ln in seg[i:]:
            qm = QUESTION.match(ln)
            if qm:
                q = clean(qm.group(1))
                ref = ""
                rm = REF_AT_END.search(q)
                if rm:
                    ref = clean(rm.group(1))
                    q = q[: rm.start()].strip()
                q = q.rstrip(" #").strip()
                qa.append({"q": q, "a": [], "ref": ref})
            elif qa:
                qa[-1]["a"].append(ln)
        for n, item in enumerate(qa, 1):
            parts = [clean(x) for x in item["a"]]
            if parts and parts[0].startswith("T."):
                parts[0] = parts[0][2:].strip()
            text = ""
            for p in parts:
                if not text:
                    text = p
                elif p.startswith(("–", "-", "•", "+")):
                    text += "\n" + p
                else:
                    text += ("\n" if text.endswith(":") else " ") + p
            text = text.strip()
            while True:
                hm = SECTION_TAIL.search(text)
                if not hm or hm.group(1) != hm.group(1).upper():
                    break
                text = text[: hm.start()].rstrip()
            for bad, good in HB_FIXES.items():
                text = text.replace(bad, good)
                item["q"] = item["q"].replace(bad, good)
            item["a"] = text
            item["id"] = f"{level['id']}_b{int(num):02d}_q{n}"

        title = sentence_case_from_toc(re.sub(r"\s*:\s*", " : ", title_raw), toc_titles.get(num))
        title = re.sub(r"\bTC\b", "Thiên Chúa", title)
        if num == "0":
            title = sentence_case_from_toc(title_raw, None)
        lessons.append({
            "id": f"{level['id']}_b{int(num):02d}",
            "num": int(num),
            "part": part,
            "title": title.strip(" .:"),
            "verse": {"text": verse_text, "ref": verse_ref} if verse_text else None,
            "qa": [{"id": x["id"], "q": x["q"], "a": x["a"], "ref": x["ref"]} for x in qa if x["a"]],
        })

    used = sorted({x["part"] for x in lessons})
    default = {1: "Tuyên xưng Đức Tin", 2: "Sống trong Chúa Ki-tô", 3: "Cử hành Mầu nhiệm Ki-tô giáo", 4: "Kinh nguyện Ki-tô giáo"}
    parts = [{"num": k, "title": "Bài mở đầu" if k == 0 else part_titles.get(k, default[k])} for k in used]
    return lessons, parts, prayer_lines


PRAYER_TITLE = re.compile(r"^(KINH|DẤU|INH|PHÉP)\b")
MYSTERY_SET = re.compile(r"^NĂM SỰ (VUI|SÁNG|THƯƠNG|MỪNG)\s*$")
MYSTERY = re.compile(r"^Thứ (nhất|hai|ba|bốn|năm) thì ngắm\s*:\s*(.*?)\.\s*(Ta hãy xin.*)$")


def parse_prayers(level_id: str, lines: list[str]) -> tuple[list[dict], list[dict]]:
    prayers: list[dict] = []
    mysteries: list[dict] = []
    cur: dict | None = None
    mset: dict | None = None
    for ln in lines:
        ms = MYSTERY_SET.match(ln)
        if ms:
            mset = {"name": f"Năm sự {ms.group(1).lower()}", "items": []}
            mysteries.append(mset)
            cur = None
            continue
        if mset is not None:
            mm = MYSTERY.match(clean(ln))
            if mm:
                n = len(mset["items"]) + 1
                mystery = ROSARY_FIXES.get((mset["name"], n), mm.group(2).strip())
                mystery = mystery.replace("Đức Ch. ", "Đức Chúa ")
                fruit = mm.group(3).strip().replace("Đ.Chúa", "Đức Chúa")
                mset["items"].append({"mystery": mystery, "fruit": fruit})
                continue
        if PRAYER_TITLE.match(ln) and len(ln) < 70 and re.sub(r"\(.*?\)", "", ln) == re.sub(r"\(.*?\)", "", ln).upper():
            title = clean(ln).rstrip(" :.")
            if title.startswith("INH "):
                title = "K" + title
            if title.startswith("PHÉP LẦN HẠT"):
                cur = None
                continue
            mset = None
            title = re.sub(r"\(.*?\)", "", title).strip()
            title = re.sub(r"-(\w)", lambda m: "-" + m.group(1).lower(), title.title())
            cur = {"title": title, "lines": [], "level": level_id}
            prayers.append(cur)
            continue
        if cur is not None:
            cur["lines"].append(clean(ln))
    out = []
    for p in prayers:
        text = "\n".join(p["lines"]).strip()
        if text:
            out.append({"title": p["title"], "text": text, "level": p["level"]})
    return out, mysteries


PRACTICE = re.compile(r"Thực hành\s*:\s*(.*?)(?:3\.\s*Bài làm ở nhà\s*:\s*(.*?))?(?:V\.\s*KẾT THÚC|$)", re.S)


def parse_lesson_plan_practices(path: Path) -> list[tuple[str, str, str]]:
    """Trả về (tiêu đề bài, việc thực hành, bài làm ở nhà) cho giáo án cấp I."""
    lines = docx_lines(path)
    out = []
    title = None
    for ln in lines:
        hm = re.match(r"^Bài\s*\d+[a-z.]*\s*(.*)$", ln)
        if hm and len(ln) < 120:
            title = re.sub(r"^(Điều răn\s*[\dIVX+]+\s*:?\s*)", "", hm.group(1)).strip()
            continue
        if title and "Thực hành" in ln and "EM SỐNG LỜI CHÚA" in ln:
            m = PRACTICE.search(ln[ln.index("EM SỐNG LỜI CHÚA"):])
            if not m:
                continue
            practice = re.sub(r"\([^)]*\)", "", m.group(1)).strip(" :.-“”\"")
            # Bỏ lời dặn GLV; với câu dẫn ("Biết…, em sốt sắng…") chỉ giữ quyết tâm của em.
            if practice.startswith("GLV"):
                continue
            if not practice.lower().startswith(("em ", "siêng", "luôn", "không", "mỗi", "hãnh")) and ":" in practice:
                tail = practice.rsplit(":", 1)[1].strip()
                if tail.lower().startswith("em "):
                    practice = tail
            if practice.startswith(("Biết", "Hiểu")) and ", em " in practice:
                practice = "Em " + practice.split(", em ", 1)[1]
            practice = practice[:1].upper() + practice[1:]
            homework = re.sub(r"\([^)]*\)", "", m.group(2) or "").strip(" :.-")
            homework = re.split(r"V\.\s*K", homework)[0].strip(" :.-")
            if 5 < len(practice) < 220:
                out.append((title, clean(practice), clean(homework)[:220]))
    return out


def attach_practices(lessons: list[dict], practices: list[tuple[str, str, str]]) -> int:
    n = 0
    for title, practice, homework in practices:
        best, score = None, 0.0
        for les in lessons:
            s = difflib.SequenceMatcher(None, norm_key(title), norm_key(les["title"])).ratio()
            if s > score:
                best, score = les, s
        if best is not None and score > 0.6 and "practice" not in best:
            best["practice"] = practice
            if homework:
                best["homework"] = homework
            n += 1
    return n


# ───────────────────────────── Giáo lý Hôn Nhân ─────────────────────────────

HN_FILE = "GIÁO LÝ HÔN NHÂN.docx"
HN_LESSON = re.compile(r"^Bài\s*(\d+)\s*\.\s*(.+)$")
HN_PART = re.compile(r"^PHẦN\s+(MỘT|HAI)\s*:")
HN_END = re.compile(r"^Lời kết\b")
HN_SECTION = re.compile(r"^\d+\s*\.?\s*(GHI NHỚ|GỢI Ý SUY NGHĨ|SUY NGHĨ|CẦU NGUYỆN)\s*:?\s*(.*)$")
HN_QUESTION = re.compile(r"^\d+\s*\.\s*H\s*\.\s*(.*)$")
HN_PARTS = [{"num": 1, "title": "Ơn gọi hôn nhân"}, {"num": 2, "title": "Gia đình là Hội Thánh tại gia"}]
FOOTNOTE = re.compile(r"\s*\[\d+\]")
BULLET_WORDS = r"(?:Một|Hai|Ba|Bốn|Năm|Sáu|Bảy|Tám|Chín|Mười)(?:\s+(?:một|hai))?\s+là\b"
# Lỗi đánh máy hiển nhiên trong phần trích của tài liệu gốc (ghi rõ để người duyệt kiểm tra lại).
HN_FIXES = {
    "cuộc phôn phối": "cuộc hôn phối",
    "hành vi phụng vu.": "hành vi phụng vụ.",
    "chắc chắén": "chắc chắn",
    "sẽù": "sẽ",
    "họï": "họ",
    "thờ laỵ": "thờ lạy",
    "Calcuttta": "Calcutta",
}
_hn_fixed: set[str] = set()


def hn_text(s: str) -> str:
    """Làm sạch một dòng trích: bỏ chú thích [n], khoảng trắng thừa, sửa lỗi đánh máy đã liệt kê."""
    s = clean(FOOTNOTE.sub("", s))
    for bad, good in HN_FIXES.items():
        if bad in s:
            s = s.replace(bad, good)
            _hn_fixed.add(bad)
    return s


def split_ref(text: str) -> tuple[str, str]:
    """Tách ký hiệu Kinh Thánh trong ngoặc ở cuối ("… (Mt 19,4-5)." → ("…", "Mt 19,4-5")).

    Hỗ trợ ngoặc lồng nhau như "(Tv 19(18),2-5a)".
    """
    t = text.rstrip().rstrip(".").rstrip()
    if not t.endswith(")"):
        return text.strip(), ""
    depth = 0
    for i in range(len(t) - 1, -1, -1):
        if t[i] == ")":
            depth += 1
        elif t[i] == "(":
            depth -= 1
            if depth == 0:
                inner = t[i + 1:-1]
                if not re.search(r"\d", inner):
                    return text.strip(), ""
                return t[:i].strip(), clean(inner)
    return text.strip(), ""


def strip_outer_quotes(s: str) -> str:
    s = s.strip()
    if s.startswith("“") and s.count("“") == 1 and s.count("”") == 1 and s.rstrip(".").endswith("”"):
        return s.rstrip(".")[1:-1].strip()
    return s


def join_answer(parts: list[str]) -> str:
    """Ghép các dòng trả lời; mỗi ý "- Một là…" xuống dòng (giữ nguyên chữ)."""
    lines: list[str] = []
    for p in parts:
        # Ý liệt kê dính liền trên một dòng: "…này:- Một là….- Hai là…"
        p = re.sub(r"\s*-\s*(?=" + BULLET_WORDS + ")", "\n- ", p)
        lines.extend(x.strip() for x in p.split("\n") if x.strip())
    text = ""
    for ln in lines:
        if ln.startswith(("-", "–")):
            ln = "- " + ln.lstrip("-– ").strip()
            text += ("\n" if text else "") + ln
        elif not text:
            text = ln
        else:
            text += ("\n" if text.endswith(":") else " ") + ln
    return text.strip()


def parse_hon_nhan() -> tuple[list[dict], list[str]]:
    paras = docx_paragraphs(REF / HN_FILE)
    lessons: list[dict] = []
    anomalies: list[str] = []
    part = 0
    cur: dict | None = None
    for para in paras:
        head = clean(para[0])
        if HN_PART.match(head):
            part += 1
            cur = None
            continue
        if HN_END.match(head):
            cur = None
            continue
        m = HN_LESSON.match(head) if len(para) == 1 else None
        if m:
            title = re.sub(r"\s*:\s*", ": ", clean(m.group(2))).strip(" .")
            cur = {"num": int(m.group(1)), "part": part, "title": title, "intro": [], "sections": {}, "sec": None}
            lessons.append(cur)
            continue
        if cur is None:
            continue
        for raw in para:
            ln = clean(raw)
            sm = HN_SECTION.match(ln)
            if sm:
                key = {"GHI NHỚ": "qa", "CẦU NGUYỆN": "prayer"}.get(sm.group(1), "reflect")
                cur["sec"] = key
                cur["sections"].setdefault(key, [])
                if sm.group(2).strip():
                    cur["sections"][key].append(sm.group(2).strip())
                continue
            if re.match(r"^\[\d+\]", ln):  # chú thích cuối bài → hết phần cầu nguyện
                cur["sec"] = "footnotes"
                continue
            if cur["sec"] is None:
                cur["intro"].append(raw)
            elif cur["sec"] != "footnotes":
                cur["sections"][cur["sec"]].append(raw)
        if cur["sec"] is None:
            cur["intro"].append(None)  # ranh giới đoạn (để lấy câu Lời Chúa mở đầu)

    out: list[dict] = []
    for les in lessons:
        num = les["num"]
        lid = f"honnhan_b{num:02d}"
        # Câu Lời Chúa mở đầu: đoạn đầu tiên (hoặc hai đoạn) cho tới ký hiệu trong ngoặc.
        verse_lines: list[str] = []
        for x in les["intro"]:
            if x is None:
                if verse_lines and split_ref(hn_text(" ".join(verse_lines)))[1]:
                    break
                if len(verse_lines) > 12:
                    break
                continue
            verse_lines.append(x)
        verse_text, verse_ref = split_ref(hn_text(" ".join(verse_lines)))
        verse_text = strip_outer_quotes(verse_text)
        if not verse_ref:
            anomalies.append(f"{lid}: không tách được ký hiệu câu Lời Chúa mở đầu")

        # Hỏi–đáp mục "GHI NHỚ".
        qa: list[list] = []
        nums: list[int] = []
        for raw in les["sections"].get("qa", []):
            ln = hn_text(raw)
            qm = HN_QUESTION.match(ln)
            if qm:
                nums.append(int(re.match(r"\d+", ln).group()))  # type: ignore[union-attr]
                rest = qm.group(1)
                tm = re.search(r"(?<=[?:.])\s*T\s*\.\s*", rest)
                if tm:
                    qa.append([rest[: tm.start()].strip(), [rest[tm.end():].strip()]])
                else:
                    qa.append([rest.strip(), []])
                continue
            if not qa:
                continue
            tm = re.match(r"^T\s*\.\s*(.*)$", ln)
            if tm:
                qa[-1][1].append(tm.group(1))
            elif qa[-1][1]:
                qa[-1][1].append(ln)
            else:
                qa[-1][0] += " " + ln
        if nums and nums != list(range(1, len(nums) + 1)):
            anomalies.append(f"{lid}: số thứ tự câu hỏi trong nguồn là {nums} (giữ nguyên các câu, đánh số lại)")
        qa_out = [
            {"id": f"{lid}_q{n}", "q": q.strip(), "a": join_answer(a), "ref": ""}
            for n, (q, a) in enumerate(((q, a) for q, a in qa if a), 1)
        ]

        # Gợi ý suy nghĩ: mỗi mục "N. …" là một câu; dòng tiếp theo không đánh số thuộc mục trước.
        reflect: list[str] = []
        for raw in les["sections"].get("reflect", []):
            ln = hn_text(raw)
            for piece in re.split(r"(?<=[?.!”\"])\s*(?=\d+\s*\.\s+\S)", ln):
                pm = re.match(r"^\d+\s*\.\s*(.*)$", piece)
                if pm:
                    reflect.append(pm.group(1).strip())
                elif reflect:
                    reflect[-1] += "\n" + piece
                else:
                    reflect.append(piece)

        prayer = "\n".join(hn_text(x) for x in les["sections"].get("prayer", []) if hn_text(x)).strip()
        if not qa_out:
            anomalies.append(f"{lid}: không có hỏi–đáp")
        if not prayer:
            anomalies.append(f"{lid}: không có lời cầu nguyện")
        if not reflect:
            anomalies.append(f"{lid}: không có gợi ý suy nghĩ")
        lesson = {
            "id": lid,
            "num": num,
            "part": les["part"],
            "title": les["title"],
            "kind": "lesson",
            "verse": {"text": verse_text, "ref": verse_ref} if verse_text else None,
            "qa": qa_out,
            "reflect": reflect,
            "prayer": prayer or None,
        }
        out.append(lesson)
    return out, anomalies


# ───────────────────────────── Khung bộ Hiệp Thông ─────────────────────────────

HT_FILE = "bộ sách giáo lý hiệp thông.docx"
HT_STAGES = [
    # (tên giai đoạn, hồ sơ lứa tuổi, số bài mỗi năm)
    ("Thiếu nhi I", "chienCon", 24),
    ("Thiếu nhi II", "chungNhan", 24),
    ("Thiếu niên I", "monDe", 12),
    ("Thiếu niên II", "monDe", 12),
]
HT_PART_NUM = {"MỘT": 1, "HAI": 2, "BA": 3}
# Lỗi / điểm khả nghi của bảng nguồn — giữ nguyên tên và ký hiệu như nguồn, ghi chú cho GLV kiểm tra.
HT_NOTES = {
    ("ht2", 8): "Nguồn ghi tên bài này trùng với bài 9 và ký hiệu “Mt 2,22-32” (Mt 2 chỉ có 23 câu; "
                "có lẽ là Lc 2,22-32). Giáo lý viên cần xác minh.",
    ("ht10", 8): "Bảng nguồn chép bài này trùng nguyên văn với HT12 bài 7 (cả tên bài lẫn ký hiệu) — "
                 "có thể là lỗi chép bảng. Giáo lý viên cần xác minh.",
    ("ht10", 9): "Ký hiệu “1Cr 1,22-25-30-31” giữ nguyên như nguồn (có lẽ là 1Cr 1,22-25.30-31). "
                 "Giáo lý viên cần xác minh.",
    ("ht8", 10): "Ký hiệu “Gal 4,6-7” viết khác thường (thường là Gl) và trùng ký hiệu HT9 bài 4. "
                 "Giáo lý viên cần xác minh.",
    ("ht12", 8): "Ký hiệu “Pr 3,15-17” giữ nguyên như nguồn (có lẽ là 1 Pr 3,15-17). Giáo lý viên cần xác minh.",
}
# Viết hoa lại danh từ riêng sau khi đổi tiêu đề VIẾT HOA sang chữ thường (thứ tự: cụm dài trước).
PROPER = [
    "Bí tích Thêm sức", "Dân Thiên Chúa", "Thiên Chúa", "Chúa Giêsu", "Chúa Cha", "Đấng Cứu Độ", "Hội Thánh",
    "Mẹ Maria", "Nước Trời", "Lời Chúa", "Tin Mừng", "Mục Tử", "Tổ phụ", "Giêsu", "Chúa", "Maria",
]


def sentence_case_vi(s: str) -> str:
    s = clean(s)
    if s != s.upper():
        return s
    low = s[:1] + s[1:].lower()
    for name in PROPER:
        low = re.sub(r"(?<!\w)" + re.escape(name.lower()) + r"(?!\w)", name, low)
    return low[:1].upper() + low[1:]


def parse_hiep_thong() -> list[dict]:
    lines = [clean(x) for x in docx_lines(REF / HT_FILE)]
    stop = next((i for i, ln in enumerate(lines) if ln.startswith("BÁO CÁO")), len(lines))
    starts = [i for i, ln in enumerate(lines[:stop]) if "CHƯƠNG TRÌNH GIÁO LÝ THIẾU" in ln]
    if len(starts) != len(HT_STAGES):
        raise SystemExit(f"Bảng Hiệp Thông: tìm thấy {len(starts)} chương trình, cần {len(HT_STAGES)}")
    levels: list[dict] = []
    year = 0
    for si, start in enumerate(starts):
        stage, group, per_year = HT_STAGES[si]
        block = lines[start + 1: starts[si + 1] if si + 1 < len(starts) else stop]
        ages = [m.group(1) for ln in block if (m := re.match(r"^NĂM\b.*\((\d+)\s*TUỔI\)$", ln))]
        themes = ["", "", ""]
        cols: list[dict] = [{"parts": [], "lessons": []} for _ in range(3)]
        part = 0
        i = 0
        while i < len(block):
            ln = block[i]
            if ln.lower() == "chủ đề":
                themes = [sentence_case_vi(x) for x in block[i + 1: i + 4]]
                i += 4
                continue
            pm = re.match(r"^PHẦN\s+(MỘT|HAI|BA)$", ln)
            if pm:
                part = HT_PART_NUM[pm.group(1)]
                for c in range(3):
                    cols[c]["parts"].append({"num": part, "title": sentence_case_vi(block[i + 1 + c])})
                i += 4
                continue
            if re.fullmatch(r"\d+", ln):
                num = int(ln)
                nxt = block[i + 1: i + 7]
                if "(" not in nxt[0] and len(nxt) > 1 and re.match(r"^\d?\s?[A-ZĐ][a-zđ]*\s?\d", nxt[1]):
                    cells = [(nxt[2 * c], nxt[2 * c + 1]) for c in range(3)]  # tên bài / ký hiệu ở hai ô riêng
                    i += 7
                else:
                    cells = [split_ref(x) for x in nxt[:3]]
                    i += 4
                for c, (title, ref) in enumerate(cells):
                    cols[c]["lessons"].append((num, part, title, ref))
                continue
            i += 1
        for c in range(3):
            year += 1
            lid = f"ht{year}"
            lessons = []
            for num, part_no, title, ref in cols[c]["lessons"]:
                review = title == title.upper()
                les = {
                    "id": f"{lid}_b{num:02d}",
                    "num": num,
                    "part": part_no,
                    "title": sentence_case_vi(title),
                    "kind": "review" if review else "lesson",
                    "verse": {"text": "", "ref": ref},
                    "qa": [],
                }
                note = HT_NOTES.get((lid, num))
                if note:
                    les["note"] = note
                lessons.append(les)
            if len(lessons) != per_year or [x["num"] for x in lessons] != list(range(1, per_year + 1)):
                raise SystemExit(f"{lid}: đọc được {len(lessons)} bài, cần {per_year}")
            levels.append({
                "id": lid,
                "program": "hiepThong",
                "title": f"{stage} · Năm {year}",
                "short": f"HT{year}",
                "ageGroup": group,
                "ages": f"{ages[c]} tuổi" if c < len(ages) else "",
                "goal": themes[c],
                "source": HT_FILE,
                "parts": cols[c]["parts"],
                "lessons": lessons,
            })
    return levels


def main() -> int:
    if not REF.exists():
        print(f"Không thấy thư mục tài liệu gốc: {REF}", file=sys.stderr)
        return 1
    OUT.mkdir(parents=True, exist_ok=True)
    levels_out = []
    all_prayers: dict[str, dict] = {}
    rosary: list[dict] = []
    for lv in LEVELS:
        lessons, parts, prayer_lines = parse_handbook(lv)
        if lv["lesson_plan"]:
            got = attach_practices(lessons, parse_lesson_plan_practices(REF / lv["lesson_plan"]))
            print(f"  {lv['id']}: gắn {got} việc thực hành từ giáo án")
        prayers, mysteries = parse_prayers(lv["id"], prayer_lines)
        for p in prayers:
            key = norm_key(p["title"])
            if key not in all_prayers:
                all_prayers[key] = {
                    "id": slug(p["title"]),
                    "title": p["title"],
                    "text": p["text"],
                    "level": p["level"],
                }
        if mysteries and not rosary:
            rosary = mysteries
        qa_count = sum(len(x["qa"]) for x in lessons)
        print(f"  {lv['id']}: {len(lessons)} bài, {qa_count} câu hỏi–đáp, {len(prayers)} kinh")
        levels_out.append({
            "id": lv["id"],
            "program": "hongAn",
            "title": lv["title"],
            "short": lv["short"],
            "ageGroup": lv["age_group"],
            "ages": lv["ages"],
            "goal": lv["goal"],
            "source": lv["file"],
            "parts": parts,
            "lessons": lessons,
        })

    # Ngân hàng hỏi–đáp Tuyên hứa / Rước lễ Trọng thể đã có sẵn trong repo.
    raw = json.loads((ROOT / "assets" / "raws" / "data.json").read_text(encoding="utf-8"))
    tuyen_hua = []
    for n, item in enumerate(raw.get("item", []), 1):
        q = clean(item["question"])
        q = re.sub(r"^Câu\s*\d+\s*:\s*", "", q)
        q = re.sub(r"^H\.\s*", "", q)
        a = item["answer"].replace("\\n", "\n").strip()
        a = re.sub(r"^T\.\s*", "", a)
        tuyen_hua.append({"id": f"tuyenhua_q{n}", "q": q, "a": "\n".join(clean(x) for x in a.split("\n")), "ref": ""})
    levels_out.append({
        "id": "tuyenhua",
        "program": "tuyenhua",
        "title": "Tuyên hứa Vào Đời",
        "short": "Tuyên hứa",
        "ageGroup": "monDe",
        "ages": "12–18 tuổi",
        "goal": "Rước lễ Trọng Thể / Tuyên hứa Vào Đời",
        "source": "assets/raws/data.json",
        "parts": [{"num": 1, "title": "Ngân hàng hỏi–đáp"}],
        "lessons": [{
            "id": "tuyenhua_b01",
            "num": 1,
            "part": 1,
            "title": "Hỏi–đáp Rước lễ Trọng Thể",
            "verse": None,
            "qa": tuyen_hua,
        }],
    })
    print(f"  tuyenhua: {len(tuyen_hua)} câu hỏi–đáp")

    # Bộ Hiệp Thông: khung 12 năm (tên bài + ký hiệu Kinh Thánh, chưa có hỏi–đáp).
    ht_levels = parse_hiep_thong()
    for lv in ht_levels:
        reviews = sum(1 for x in lv["lessons"] if x["kind"] == "review")
        notes = sum(1 for x in lv["lessons"] if x.get("note"))
        print(f"  {lv['id']}: {len(lv['lessons'])} bài ({reviews} bài ôn/cử hành, {notes} ghi chú nguồn)"
              f" · {lv['title']} · {lv['ageGroup']}")
    levels_out.extend(ht_levels)
    print(f"  Hiệp Thông: {sum(len(lv['lessons']) for lv in ht_levels)} bài / {len(ht_levels)} năm")

    # Giáo lý Hôn Nhân: 21 bài, hỏi–đáp "Ghi nhớ" + gợi ý suy nghĩ + lời cầu nguyện.
    hn_lessons, hn_anomalies = parse_hon_nhan()
    levels_out.append({
        "id": "honnhan",
        "program": "honNhan",
        "title": "Giáo lý Hôn Nhân",
        "short": "Hôn Nhân",
        "ageGroup": "monDe",
        "ages": "Người lớn · dự bị hôn nhân",
        "goal": "Bí tích Hôn Phối",
        "source": HN_FILE,
        "parts": HN_PARTS,
        "lessons": hn_lessons,
    })
    print(f"  honnhan: {len(hn_lessons)} bài, {sum(len(x['qa']) for x in hn_lessons)} câu hỏi–đáp, "
          f"{sum(len(x['reflect']) for x in hn_lessons)} gợi ý suy nghĩ, "
          f"{sum(1 for x in hn_lessons if x['prayer'])} lời cầu nguyện, "
          f"{sum(1 for x in hn_lessons if x['verse'])} câu Lời Chúa")
    for a in hn_anomalies:
        print(f"    ! {a}")
    if _hn_fixed:
        print(f"    ~ sửa lỗi đánh máy nguồn: {', '.join(sorted(_hn_fixed))}")

    levels_out = fix_all_text(levels_out)
    all_prayers = fix_all_text(all_prayers)
    (OUT / "lessons.json").write_text(
        json.dumps({"version": 1, "levels": levels_out}, ensure_ascii=False, indent=1), encoding="utf-8")
    (OUT / "prayers.json").write_text(
        json.dumps({"version": 1, "prayers": list(all_prayers.values()), "rosary": rosary},
                   ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"Đã ghi {OUT / 'lessons.json'} và {OUT / 'prayers.json'} ({len(all_prayers)} kinh)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
