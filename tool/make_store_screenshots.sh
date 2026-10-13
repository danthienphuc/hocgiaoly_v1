#!/usr/bin/env bash
# Chụp ảnh màn hình cho trang Google Play (1080×1920, dọc 9:16) từ bản web ở chế độ xem thử (?demo=1|2|3).
#
#   flutter build web --release --no-web-resources-cdn --pwa-strategy=offline-first
#   bash tool/make_store_screenshots.sh            # → store/play-store/screenshots/phone-*.png
#
# Cần Google Chrome (hoặc Chromium: CHROME=chromium bash tool/…). Màn hình 360×640 điểm × 3 = 1080×1920 điểm ảnh.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WEB="$ROOT/build/web"
OUT="$ROOT/store/play-store/screenshots"
CHROME="${CHROME:-google-chrome}"
PORT="${PORT:-8799}"

[ -f "$WEB/index.html" ] || { echo "Chưa có build/web — chạy flutter build web trước." >&2; exit 1; }
mkdir -p "$OUT"
TMP="$(mktemp -d)"

python3 -I -m http.server "$PORT" --bind 127.0.0.1 --directory "$WEB" >/dev/null 2>&1 &
SERVER=$!
trap 'kill "$SERVER" 2>/dev/null || true; rm -rf "$TMP"' EXIT
sleep 1

# tên ảnh | tham số xem thử | thời gian chờ (ms, thời gian ảo của Chrome)
SHOTS=(
  "phone-01-hom-nay|demo=2|20000"
  "phone-02-phut-gap-chua|demo=2&open=encounter|26000"
  "phone-03-hoc|demo=2&tab=1|20000"
  "phone-04-cau-nguyen|demo=1&tab=2|20000"
  "phone-05-kham-pha|demo=1&tab=3|20000"
  "phone-06-vuon-nho|demo=1&tab=4|20000"
  "phone-07-chien-con|demo=1|20000"
  "phone-08-mon-de|demo=3|20000"
)

for s in "${SHOTS[@]}"; do
  IFS='|' read -r name query budget <<<"$s"
  # Mỗi ảnh một hồ sơ trình duyệt mới → không dính dữ liệu của lần chụp trước.
  "$CHROME" --headless=new --no-sandbox --disable-gpu --hide-scrollbars \
    --user-data-dir="$TMP/$name" --window-size=360,640 --force-device-scale-factor=3 \
    --virtual-time-budget="$budget" --screenshot="$OUT/$name.png" \
    "http://127.0.0.1:$PORT/?$query" >/dev/null 2>&1
  echo "  $name.png"
done
echo "Đã ghi ảnh vào ${OUT#$ROOT/}"
