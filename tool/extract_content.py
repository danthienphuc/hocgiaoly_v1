#!/usr/bin/env python3
"""Trích nội dung giáo lý từ tài liệu gốc (.docx) sang JSON cho app.

Chạy một lần mỗi khi tài liệu gốc thay đổi (chỉ cần Python 3, không cần thư viện ngoài):

    python3 -I tool/extract_content.py

Đầu vào  : .ref/giao-ly/THỦ BẢN *.docx, .ref/giao-ly/GIÁO ÁN ĐẾN BÀN TIỆC THÁNH.docx,
           assets/raws/data.json (ngân hàng hỏi–đáp Tuyên hứa / Rước lễ Trọng thể)
Đầu ra   : assets/content/lessons.json, assets/content/prayers.json

Nguyên tắc: chép NGUYÊN VĂN câu hỏi–đáp, câu Lời Chúa và kinh; script chỉ tách cấu trúc,
không diễn giải lại nội dung.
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
REF_AT_END = re.compile(r"\(\s*((?:GLCG|GLTĐ|GLHTCG|x\.)[^()]*)\)\s*$")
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
        return body[:1] + body[1:].lower()
    return body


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
            title = re.split(r"\s{2,}|\t", m.group(2).strip())[0]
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
            item["a"] = text.strip()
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

    (OUT / "lessons.json").write_text(
        json.dumps({"version": 1, "levels": levels_out}, ensure_ascii=False, indent=1), encoding="utf-8")
    (OUT / "prayers.json").write_text(
        json.dumps({"version": 1, "prayers": list(all_prayers.values()), "rosary": rosary},
                   ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"Đã ghi {OUT / 'lessons.json'} và {OUT / 'prayers.json'} ({len(all_prayers)} kinh)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
