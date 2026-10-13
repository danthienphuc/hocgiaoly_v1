#!/usr/bin/env python3
"""Sinh web/privacy.html (trang chính sách quyền riêng tư công khai — dán đường dẫn vào Google Play Console)
từ assets/content/privacy_policy.json — cùng nguồn với màn "Chính sách quyền riêng tư" trong app.

Chạy:  python3 -I tool/make_privacy_html.py
Trang được build cùng bản web: https://<địa chỉ PWA>/privacy.html  (mục #xoa-du-lieu dùng cho ô "xoá dữ liệu").
"""
from __future__ import annotations

import html
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "content" / "privacy_policy.json"
OUT = ROOT / "web" / "privacy.html"

CSS = """
:root { --bg: #FFFBF4; --card: #FFFFFF; --ink: #2B2440; --soft: #5E5873; --line: #EADFCF; --accent: #8A5A2B; }
@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) { --bg: #15121F; --card: #201C2E; --ink: #F1ECFA; --soft: #B9B2CC; --line: #332D45; --accent: #E2B77A; }
}
:root[data-theme="dark"] { --bg: #15121F; --card: #201C2E; --ink: #F1ECFA; --soft: #B9B2CC; --line: #332D45; --accent: #E2B77A; }
* { box-sizing: border-box; }
body { margin: 0; background: var(--bg); color: var(--ink);
  font: 17px/1.6 system-ui, -apple-system, "Segoe UI", Roboto, "Noto Sans", sans-serif; }
main { max-width: 720px; margin: 0 auto; padding: 24px 16px 48px; }
header { display: flex; gap: 14px; align-items: center; margin-bottom: 8px; }
header img { width: 56px; height: 56px; border-radius: 14px; flex: none; }
h1 { font-size: 1.5rem; line-height: 1.25; margin: 0; }
.meta { color: var(--soft); font-size: .95rem; margin: 4px 0 20px; }
nav { background: var(--card); border: 1px solid var(--line); border-radius: 14px; padding: 12px 16px; margin-bottom: 8px; }
nav ol { margin: 0; padding-left: 1.2em; columns: 2 220px; }
nav a, a { color: var(--accent); }
section { border-top: 1px solid var(--line); padding-top: 4px; margin-top: 20px; }
h2 { font-size: 1.15rem; margin: 14px 0 8px; scroll-margin-top: 12px; }
p { margin: 0 0 10px; }
ul { margin: 0 0 10px; padding-left: 1.2em; }
li { margin-bottom: 6px; }
footer { margin-top: 32px; color: var(--soft); font-size: .9rem; }
"""


def fill(s: str, d: dict) -> str:
    contact = d.get("contact") or d.get("contactFallback", "")
    return s.replace("{developer}", d["developer"]).replace("{contact}", contact)


def render(d: dict) -> str:
    e = html.escape
    y, m, dd = d["updated"].split("-")
    toc = "\n".join(f'      <li><a href="#{e(s["id"])}">{e(s["h"])}</a></li>' for s in d["sections"])
    parts = []
    for s in d["sections"]:
        lang = f' lang="{e(s["lang"])}"' if s.get("lang") else ""
        body, bullets = [], []

        def flush():
            if bullets:
                body.append("      <ul>\n" + "\n".join(f"        <li>{b}</li>" for b in bullets) + "\n      </ul>")
                bullets.clear()

        for b in s["blocks"]:
            text = e(fill(b, d))
            if b.startswith("• "):
                bullets.append(text[2:])
            else:
                flush()
                body.append(f"      <p>{text}</p>")
        flush()
        parts.append(f'    <section id="{e(s["id"])}"{lang}>\n      <h2>{e(s["h"])}</h2>\n' + "\n".join(body) + "\n    </section>")
    return f"""<!DOCTYPE html>
<!-- Sinh bởi tool/make_privacy_html.py từ assets/content/privacy_policy.json — đừng sửa tay. -->
<html lang="vi">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="description" content="{e(d["title"])} của ứng dụng {e(d["app"])}.">
  <link rel="icon" type="image/png" href="favicon.png">
  <title>{e(d["title"])} — {e(d["app"])}</title>
  <style>{CSS}  </style>
</head>
<body>
  <main>
    <header>
      <img src="icons/Icon-192.png" alt="">
      <div>
        <h1>{e(d["title"])}</h1>
        <div class="meta">{e(d["app"])} · cập nhật {dd}/{m}/{y}</div>
      </div>
    </header>
    <nav aria-label="Mục lục">
      <ol>
{toc}
      </ol>
    </nav>
{chr(10).join(parts)}
    <footer>© {y} {e(d["developer"])} · <a href="./">Mở {e(d["app"])}</a></footer>
  </main>
</body>
</html>
"""


def main() -> int:
    d = json.loads(SRC.read_text(encoding="utf-8"))
    OUT.write_text(render(d), encoding="utf-8")
    print(f"Đã ghi {OUT.relative_to(ROOT)}")
    if not d.get("contact"):
        print("  ! Chưa điền \"contact\" (email liên hệ) — đang dùng câu dự phòng trỏ tới trang Google Play.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
