#!/usr/bin/env python3
"""Sinh manifest.json cho cập nhật nội dung OTA (#49) — lib/core/ota/content_updater.dart.

Cách dùng:
    python3 tool/make_ota_manifest.py                      # đọc assets/content/, ghi ota/ (sao chép file + manifest.json)
    python3 tool/make_ota_manifest.py --src assets/content --out ota --version 2026.10.13-1
    python3 tool/make_ota_manifest.py --check ota          # kiểm lại sha256 của một thư mục đã phát hành

Đẩy thư mục `ota/` lên một kho GitHub công khai, gắn tag, rồi dùng địa chỉ jsDelivr (0 đồng):
    https://cdn.jsdelivr.net/gh/<owner>/<repo>@<tag>/ota/

App chỉ tải file có sha256 khác bản đang dùng, kiểm tra JSON + mọi id bài / hỏi–đáp / kinh / thánh cũ còn nguyên,
rồi áp dụng ở lần mở app sau. Script này cũng chặn trước những lỗi đó (so với assets/content/ trong mã nguồn).
"""
import argparse
import datetime as dt
import hashlib
import json
import os
import shutil
import sys

# Đúng danh sách ContentUpdater.contentFiles.
CONTENT_FILES = [
    "lessons.json",
    "prayers.json",
    "saints.json",
    "daily.json",
    "seasons.json",
    "explore.json",
    "family.json",
    "lesson_extras.json",
    "media.json",
]

MIN_APP = "2.0.0"


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def ids_of(name, data):
    """Các id phải giữ nguyên (khớp ContentUpdater.idsOf)."""
    out = set()
    if name == "lessons.json":
        for lv in data.get("levels", []):
            out.add("level:%s" % lv.get("id"))
            for les in lv.get("lessons", []):
                out.add(str(les.get("id")))
                for q in les.get("qa", []) or []:
                    out.add(str(q.get("id")))
    elif name == "prayers.json":
        out = {str(p.get("id")) for p in data.get("prayers", [])}
    elif name == "saints.json":
        out = {str(s.get("id")) for s in data.get("saints", [])}
    return out


def load_json(path):
    with open(path, "rb") as f:
        raw = f.read()
    if raw.startswith(b"\xef\xbb\xbf"):
        raise ValueError("%s có BOM UTF-8 — hãy lưu lại không BOM" % path)
    return json.loads(raw.decode("utf-8"))


def build(src, out, version, baseline):
    os.makedirs(out, exist_ok=True)
    files = []
    problems = []
    for name in CONTENT_FILES:
        path = os.path.join(src, name)
        if not os.path.exists(path):
            continue
        try:
            data = load_json(path)
        except Exception as e:  # noqa: BLE001
            problems.append("%s: không đọc được JSON (%s)" % (name, e))
            continue
        if not isinstance(data, dict):
            problems.append("%s: phải là một đối tượng JSON" % name)
            continue
        base_path = os.path.join(baseline, name) if baseline else None
        if base_path and os.path.exists(base_path) and os.path.abspath(base_path) != os.path.abspath(path):
            missing = ids_of(name, load_json(base_path)) - ids_of(name, data)
            if missing:
                problems.append("%s: làm mất %d id cũ (vd. %s)" % (name, len(missing), ", ".join(sorted(missing)[:3])))
                continue
        dest = os.path.join(out, name)
        if os.path.abspath(dest) != os.path.abspath(path):
            shutil.copyfile(path, dest)
        files.append({"name": name, "sha256": sha256_file(dest), "bytes": os.path.getsize(dest)})
    if problems:
        for p in problems:
            print("✗ " + p, file=sys.stderr)
        sys.exit(1)
    manifest = {
        "format": 1,
        "version": version,
        "minApp": MIN_APP,
        "generated": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
        "files": files,
    }
    with open(os.path.join(out, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print("✓ %s/manifest.json — phiên bản %s, %d tệp" % (out, version, len(files)))


def check(folder):
    with open(os.path.join(folder, "manifest.json"), encoding="utf-8") as f:
        manifest = json.load(f)
    ok = True
    for entry in manifest.get("files", []):
        path = os.path.join(folder, entry["name"])
        if entry["name"] not in CONTENT_FILES:
            print("✗ %s: không nằm trong danh sách được cập nhật" % entry["name"])
            ok = False
        elif not os.path.exists(path):
            print("✗ %s: thiếu tệp" % entry["name"])
            ok = False
        elif sha256_file(path) != entry["sha256"]:
            print("✗ %s: sha256 không khớp" % entry["name"])
            ok = False
    print("✓ manifest khớp" if ok else "✗ manifest có lỗi")
    sys.exit(0 if ok else 1)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--src", default="assets/content", help="thư mục nội dung nguồn (mặc định assets/content)")
    ap.add_argument("--out", default="ota", help="thư mục phát hành (mặc định ota)")
    ap.add_argument("--version", default=dt.date.today().strftime("%Y.%m.%d"), help="tên phiên bản gói nội dung")
    ap.add_argument("--baseline", default="assets/content", help="bản gốc để kiểm tra id không bị mất")
    ap.add_argument("--check", metavar="DIR", help="chỉ kiểm sha256 của thư mục đã phát hành")
    a = ap.parse_args()
    if a.check:
        check(a.check)
    else:
        build(a.src, a.out, a.version, a.baseline)


if __name__ == "__main__":
    main()
