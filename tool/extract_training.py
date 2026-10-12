#!/usr/bin/env python3
"""Trích "Tài liệu huấn luyện giáo lý viên" (17 bài) từ tài liệu gốc (.docx) sang JSON cho app (#30).

Chạy lại mỗi khi tài liệu gốc thay đổi (chỉ cần Python 3, không cần thư viện ngoài):

    python3 -I tool/extract_training.py

Đầu vào : .ref/giao-ly/tài liệu huấn luyện giáo lý viên.docx
Đầu ra  : assets/content/glv_training.json

Nguyên tắc: chép NGUYÊN VĂN từng đoạn; script chỉ tách cấu trúc (bài, phần, tiêu đề mục, gạch đầu dòng,
chú thích) và bỏ dòng mục lục / dòng kẻ trang trí. Tiêu đề bài trong tài liệu gốc có khi dính số
("BÀI 2" + ngắt dòng + "GIÁO LÝ VIÊN LÀ AI ?", hoặc "BÀI 12 MỤC ĐÍCH…") — tách theo ^BÀI\\s*(\\d+).
"""
from __future__ import annotations

import html
import json
import re
import sys
import unicodedata
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / ".ref" / "giao-ly" / "tài liệu huấn luyện giáo lý viên.docx"
OUT = ROOT / "assets" / "content" / "glv_training.json"

EXPECTED_LESSONS = 17

# Các phần của khoá học (Bài 2 của tài liệu: "Bốn trục chính … trong 4 phần của khóa học").
PARTS = [
    ("mo_dau", "Mở đầu"),
    ("linh_dao", "Linh đạo"),
    ("nhan_ban", "Nhân bản"),
    ("than_hoc", "Thần học"),
    ("su_pham", "Sư phạm"),
]
ROMAN_PART = {"I": "linh_dao", "II": "nhan_ban", "III": "than_hoc", "IV": "su_pham"}

LESSON_HEAD = re.compile(r"^BÀI\s*(\d+)\s*[:.\-–]?\s*(.*)$", re.S)
PART_IN_TITLE = re.compile(r"PHẦN\s+(IV|III|II|I)\b")
TOC_LINE = re.compile(r"^Bài\s*\d+$")
FOOTNOTE = re.compile(r"^\[\d+\]")
BULLET = re.compile(r"^[-•*·–]\s*")
SEPARATOR = re.compile(r"^[_\-=.\s]{5,}$")


def docx_paragraphs(path: Path) -> list[list[str]]:
    """Mỗi đoạn Word là danh sách các dòng (giữ ngắt dòng mềm <w:br/>), đã chuẩn hoá NFC."""
    with zipfile.ZipFile(path) as z:
        xml = z.read("word/document.xml").decode("utf-8")
    out: list[list[str]] = []
    for p in re.findall(r"<w:p[ >].*?</w:p>", xml, flags=re.S):
        p = re.sub(r"<w:tab/>", "<w:t>\t</w:t>", p)
        p = re.sub(r"<w:br[^>]*/>", "<w:t>\n</w:t>", p)
        text = html.unescape("".join(re.findall(r"<w:t(?: [^>]*)?>(.*?)</w:t>", p, flags=re.S)))
        text = unicodedata.normalize("NFC", text)
        rows = [clean(x) for x in text.split("\n")]
        rows = [x for x in rows if x]
        if rows:
            out.append(rows)
    return out


def clean(s: str) -> str:
    """Chỉ chuẩn hoá khoảng trắng (không đổi chữ)."""
    s = s.replace("\t", " ").replace(" ", " ")
    return re.sub(r"\s+", " ", s).strip()


def is_heading(text: str) -> bool:
    letters = [c for c in text if c.isalpha()]
    if len(letters) < 3 or len(text) > 160:
        return False
    return all(c.isupper() for c in letters)


def block_of(rows: list[str]) -> dict | None:
    text = "\n".join(rows)
    if SEPARATOR.match(text):
        return None
    if FOOTNOTE.match(text):
        kind = "fn"
    elif BULLET.match(rows[0]):
        kind = "li"
    elif len(rows) == 1 and is_heading(text):
        kind = "h"
    else:
        kind = "p"
    return {"k": kind, "t": text}


def parse(paragraphs: list[list[str]]) -> list[dict]:
    lessons: list[dict] = []
    part = "mo_dau"
    for rows in paragraphs:
        joined = "\n".join(rows)
        # Mục lục đầu tài liệu: "Bài 1", "Bài 2"… (chữ thường) — bỏ.
        if all(TOC_LINE.match(r) for r in rows):
            continue
        m = LESSON_HEAD.match(joined)
        if m:
            num = int(m.group(1))
            title = clean(m.group(2).replace("\n", " "))
            if not title:
                raise SystemExit(f"Bài {num} không có tiêu đề")
            pm = PART_IN_TITLE.search(title.upper())
            if pm:
                part = ROMAN_PART[pm.group(1)]
            lessons.append({"id": f"glv_b{num:02d}", "num": num, "part": part, "title": title, "blocks": []})
            continue
        if not lessons:
            continue  # trang bìa
        b = block_of(rows)
        if b:
            lessons[-1]["blocks"].append(b)
    return lessons


def main() -> int:
    if not SRC.exists():
        print(f"Không thấy tài liệu gốc: {SRC}", file=sys.stderr)
        return 1
    lessons = parse(docx_paragraphs(SRC))
    nums = [x["num"] for x in lessons]
    if nums != list(range(1, EXPECTED_LESSONS + 1)):
        print(f"Cần đúng {EXPECTED_LESSONS} bài theo thứ tự, nhận được: {nums}", file=sys.stderr)
        return 2
    empty = [x["num"] for x in lessons if not x["blocks"]]
    if empty:
        print(f"Bài không có nội dung: {empty}", file=sys.stderr)
        return 3
    data = {
        "version": 1,
        "source": SRC.name,
        "status": "Nguyên văn từ tài liệu huấn luyện giáo lý viên — trích tự động bằng tool/extract_training.py",
        "parts": [{"id": pid, "title": t} for pid, t in PARTS],
        "lessons": lessons,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    for pid, t in PARTS:
        ls = [x for x in lessons if x["part"] == pid]
        print(f"  {t}: bài {', '.join(str(x['num']) for x in ls)}")
    blocks = sum(len(x["blocks"]) for x in lessons)
    print(f"Đã ghi {OUT.relative_to(ROOT)}: {len(lessons)} bài, {blocks} đoạn")
    return 0


if __name__ == "__main__":
    sys.exit(main())
