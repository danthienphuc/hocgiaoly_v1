#!/usr/bin/env python3
"""Sinh biểu tượng app "Hoa Thiêng" cho mọi nền tảng từ bộ ảnh gốc trong store/.

Chạy:  python3 -I tool/make_icons.py        (cần Pillow: apt install python3-pil)

Nguồn (bộ ảnh do người thiết kế xuất, giữ nguyên trong store/):
  store/ios/AppIcon~ios-marketing.png   1024×1024 vuông tràn viền — ảnh gốc
  store/android/res/…                   biểu tượng Android cũ + lớp trước (foreground) của adaptive icon
  store/web/…  store/macos/…            bản web (bo góc), macOS (đã tạo hình sẵn)

Những gì script tự làm thay vì chép nguyên:
  - Lớp nền adaptive icon: bộ ảnh xuất ra nền tím đặc → thay bằng chính tranh, phóng to + làm mờ,
    để khi launcher co giãn / tạo hiệu ứng thì viền ngoài vẫn cùng tông ấm.
  - Lớp đơn sắc (Android 13 "themed icons"): bộ ảnh dùng lại ảnh màu (ra một khối vuông) → vẽ hình chén thánh,
    Mình Thánh, thánh giá bằng vector.
  - Icon "maskable" cho web: tranh thu vào 80% để thánh giá nằm trong vùng an toàn.
  - Icon iOS: bỏ kênh alpha (App Store không nhận icon có alpha).
"""
from __future__ import annotations

import json
import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
STORE = ROOT / "store"
MASTER = STORE / "ios" / "AppIcon~ios-marketing.png"

ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
DENSITIES = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}


def master() -> Image.Image:
    return Image.open(MASTER).convert("RGBA")


def save_png(im: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, optimize=True)


# ───────────────────────────── Android ─────────────────────────────

def blurred_fill(src: Image.Image, size: int) -> Image.Image:
    """Tranh phóng kín khung rồi làm mờ — nền "kéo dài" tự nhiên của chính tranh."""
    im = src.convert("RGB").resize((size, size), Image.LANCZOS)
    return im.filter(ImageFilter.GaussianBlur(radius=size * 0.06)).convert("RGBA")


def feathered(src: Image.Image, inner: int, edge: float = 0.05) -> Image.Image:
    """Tranh cỡ [inner] với mép mờ dần (≈5%) để hoà vào nền làm mờ — không lộ đường viền vuông khi bị mask tròn."""
    im = src.resize((inner, inner), Image.LANCZOS)
    steps = max(1, round(inner * edge))
    mask = Image.new("L", (inner, inner), 255)
    draw = ImageDraw.Draw(mask)
    for i in range(steps):
        t = (i + 1) / steps
        draw.rectangle((i, i, inner - 1 - i, inner - 1 - i), outline=round(255 * t * t * (3 - 2 * t)))
    im.putalpha(mask)
    return im


def foreground(src: Image.Image, size: int) -> Image.Image:
    """Tranh chiếm đúng 72/108 ở giữa lớp 108dp = vùng launcher hiển thị (mask cắt các góc)."""
    inner = round(size * 72 / 108)
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    off = (size - inner) // 2
    layer.alpha_composite(feathered(src, inner, edge=0.02), (off, off))
    return layer


# Hình đơn sắc trên khung 108×108 (viewport của adaptive icon), vẽ quanh tâm rồi thu nhỏ vào vùng an toàn.
# Mỗi hình là một chuỗi path SVG/VectorDrawable (chỉ M, H, V, L, C, A, Z).
GLYPH_SCALE = 0.84
GLYPH_CENTER = (54.0, 51.0)  # tâm hình gốc → đưa về (54, 54)


def _glyph_paths() -> list[str]:
    def circle(cx, cy, r):
        return f"M{cx - r},{cy} A{r},{r} 0 1,0 {cx + r},{cy} A{r},{r} 0 1,0 {cx - r},{cy} Z"

    def ellipse(cx, cy, rx, ry):
        return f"M{cx - rx},{cy} A{rx},{ry} 0 1,0 {cx + rx},{cy} A{rx},{ry} 0 1,0 {cx - rx},{cy} Z"

    def rect(x0, y0, x1, y1):
        return f"M{x0},{y0} H{x1} V{y1} H{x0} Z"

    return [
        # Thánh giá
        rect(52.2, 18.5, 55.8, 34.5),
        rect(47.0, 23.0, 61.0, 26.6),
        # Mình Thánh
        circle(54.0, 41.8, 6.2),
        # Chén: miệng + lòng chén
        "M38.5,50.0 H69.5 V52.6 C69.5,59.6 63.4,65.0 57.2,65.4 H50.8 C44.6,65.0 38.5,59.6 38.5,52.6 Z",
        # Thân + nút
        rect(52.1, 65.0, 55.9, 76.0),
        ellipse(54.0, 70.4, 4.2, 2.3),
        # Đế
        "M44.0,80.6 C44.0,77.6 49.5,75.6 54.0,75.6 C58.5,75.6 64.0,77.6 64.0,80.6 Z",
        rect(42.5, 80.0, 65.5, 82.8),
    ]


def glyph_transform() -> str:
    """Thu nhỏ quanh GLYPH_CENTER và dời về tâm khung — dùng <group> của VectorDrawable / transform của SVG."""
    s = GLYPH_SCALE
    cx, cy = GLYPH_CENTER
    return f"translate({54 - cx * s:.3f} {54 - cy * s:.3f}) scale({s})"


def monochrome_vector() -> str:
    s = GLYPH_SCALE
    cx, cy = GLYPH_CENTER
    paths = "\n".join(
        f'        <path android:fillColor="#FFFFFFFF" android:pathData="{d}"/>' for d in _glyph_paths())
    return f"""<?xml version="1.0" encoding="utf-8"?>
<!-- Sinh bởi tool/make_icons.py — lớp đơn sắc cho "themed icons" (Android 13+): chén thánh, Mình Thánh, thánh giá. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <group
        android:scaleX="{s}"
        android:scaleY="{s}"
        android:translateX="{54 - cx * s:.3f}"
        android:translateY="{54 - cy * s:.3f}">
{paths}
    </group>
</vector>
"""


def monochrome_svg(bg: str = "#3B5BA0", fg: str = "#E8EEFF") -> str:
    """Bản SVG xem trước (giống cách launcher tô màu icon đơn sắc)."""
    paths = "".join(f'<path fill="{fg}" d="{d}"/>' for d in _glyph_paths())
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="432" height="432">'
            f'<rect width="108" height="108" fill="#888"/><circle cx="54" cy="54" r="36" fill="{bg}"/>'
            f'<circle cx="54" cy="54" r="33" fill="none" stroke="#fff3" stroke-width=".3"/>'
            f'<g transform="{glyph_transform()}">{paths}</g></svg>')


ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<!-- Sinh bởi tool/make_icons.py -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>
</adaptive-icon>
"""


def make_android(src: Image.Image) -> None:
    for d, k in DENSITIES.items():
        out = ANDROID_RES / f"mipmap-{d}"
        layer = round(108 * k)
        out.mkdir(parents=True, exist_ok=True)
        # Biểu tượng cũ (Android 7.x) — bản bo góc trong bộ ảnh.
        shutil.copyfile(STORE / "android" / "res" / f"mipmap-{d}" / "ic_launcher.png", out / "ic_launcher.png")
        save_png(foreground(src, layer), out / "ic_launcher_foreground.png")
        save_png(blurred_fill(src, layer), out / "ic_launcher_background.png")
        old = out / "icon.jpg"
        if old.exists():
            old.unlink()
    (ANDROID_RES / "mipmap-anydpi-v26").mkdir(exist_ok=True)
    (ANDROID_RES / "mipmap-anydpi-v26" / "ic_launcher.xml").write_text(ADAPTIVE_XML, encoding="utf-8")
    (ANDROID_RES / "drawable" / "ic_launcher_monochrome.xml").write_text(monochrome_vector(), encoding="utf-8")


# ───────────────────────────── Web / PWA ─────────────────────────────

def maskable(src: Image.Image, size: int) -> Image.Image:
    """Vùng an toàn của icon maskable là hình tròn đường kính 80% → tranh thu vào 80%, nền là tranh làm mờ."""
    im = blurred_fill(src, size)
    inner = round(size * 0.8)
    off = (size - inner) // 2
    im.alpha_composite(feathered(src, inner), (off, off))
    return im.convert("RGB")


def make_web(src: Image.Image) -> None:
    web = ROOT / "web"
    icons = web / "icons"
    shutil.copyfile(STORE / "web" / "icon-192.png", icons / "Icon-192.png")
    shutil.copyfile(STORE / "web" / "icon-512.png", icons / "Icon-512.png")
    save_png(maskable(src, 192), icons / "Icon-maskable-192.png")
    save_png(maskable(src, 512), icons / "Icon-maskable-512.png")
    # iPhone tự bo góc → dùng ảnh vuông tràn viền, không alpha.
    src.convert("RGB").resize((180, 180), Image.LANCZOS).save(web / "apple-touch-icon.png", optimize=True)
    Image.open(STORE / "web" / "icon-192.png").convert("RGBA").resize((48, 48), Image.LANCZOS).save(
        web / "favicon.png", optimize=True)


# ───────────────────────────── iOS / macOS / Windows ─────────────────────────────

def make_ios() -> None:
    dst = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for f in dst.glob("*.png"):
        f.unlink()
    contents = json.loads((STORE / "ios" / "Contents.json").read_text(encoding="utf-8"))
    for img in contents["images"]:
        name = img.get("filename")
        if name:
            Image.open(STORE / "ios" / name).convert("RGB").save(dst / name, optimize=True)
    (dst / "Contents.json").write_text(json.dumps(contents, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def make_macos() -> None:
    dst = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for n in (16, 32, 64, 128, 256, 512, 1024):
        shutil.copyfile(STORE / "macos" / f"AppIcon{n}.png", dst / f"app_icon_{n}.png")


def make_windows() -> None:
    im = Image.open(STORE / "web" / "icon-512.png").convert("RGBA")
    im.save(ROOT / "windows" / "runner" / "resources" / "app_icon.ico",
            sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])


def make_in_app(src: Image.Image) -> None:
    """Logo dùng trong app (màn Giới thiệu, màn chờ web)."""
    src.convert("RGB").resize((256, 256), Image.LANCZOS).save(ROOT / "assets" / "images" / "logo.png", optimize=True)


def main() -> int:
    src = master()
    make_android(src)
    make_web(src)
    make_ios()
    make_macos()
    make_windows()
    make_in_app(src)
    print("Đã sinh biểu tượng Android, web, iOS, macOS, Windows và assets/images/logo.png")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
