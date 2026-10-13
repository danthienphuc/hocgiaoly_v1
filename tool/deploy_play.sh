#!/usr/bin/env bash
#
# Build + tải Hoa Thiêng lên Google Play bằng một lệnh (theo eco-system/deploy_play.sh).
#
# Cách dùng:
#   bash tool/deploy_play.sh [track] [release_status] [--skip-tests]
#
#   [track]          : alpha (mặc định, Kiểm thử kín) | internal | beta | production
#   [release_status] : completed (mặc định, phát hành ngay cho track đó) | draft (bản nháp, tự bấm trên Play Console)
#   --skip-tests     : bỏ qua dart analyze + flutter test + test máy chủ (không khuyến khích)
#
# Ví dụ:
#   bash tool/deploy_play.sh                    # test → build → đẩy lên Kiểm thử kín
#   bash tool/deploy_play.sh internal           # đẩy lên Kiểm thử nội bộ
#   bash tool/deploy_play.sh alpha draft        # tạo bản nháp, kiểm tra lại rồi bấm phát hành trên Console
#
# Yêu cầu (một lần): service account JSON tại ~/.secrets/eco-play-service-account.json (hoặc PLAY_JSON_KEY=…)
# đã được cấp quyền cho app này; android/key.properties (khoá tải lên); fastlane. Xem store/README.md §9.
set -euo pipefail

export JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}"
export PATH="$PATH:/usr/local/bin"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLAY_JSON_KEY="${PLAY_JSON_KEY:-$HOME/.secrets/eco-play-service-account.json}"
export PLAY_JSON_KEY
PACKAGE="com.csavietnam.hocgiaoly"
AAB="$ROOT/build/app/outputs/bundle/release/app-release.aab"

TRACK="alpha"
RELEASE_STATUS="completed"
SKIP_TESTS=0
pos=0
for a in "$@"; do
  case "$a" in
    --skip-tests) SKIP_TESTS=1 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *)
      pos=$((pos + 1))
      if (( pos == 1 )); then TRACK="$a"; elif (( pos == 2 )); then RELEASE_STATUS="$a"; fi
      ;;
  esac
done
case "$TRACK" in alpha|internal|beta|production) ;; *) echo "❌ track không hợp lệ: $TRACK" >&2; exit 1 ;; esac
case "$RELEASE_STATUS" in completed|draft) ;; *) echo "❌ release_status không hợp lệ: $RELEASE_STATUS" >&2; exit 1 ;; esac

cd "$ROOT"
echo "════════════════════════════════════════════════════════════"
echo "📦  Hoa Thiêng ($PACKAGE)  →  track=$TRACK  status=$RELEASE_STATUS"
echo "════════════════════════════════════════════════════════════"

# ── 0) Điều kiện ────────────────────────────────────────────────────────────
[[ -f android/key.properties ]] || { echo "❌ Thiếu android/key.properties — bản release sẽ ký bằng khoá debug, Play không nhận." >&2; exit 1; }
[[ -f "$PLAY_JSON_KEY" ]] || { echo "❌ Không thấy service account JSON: $PLAY_JSON_KEY (xem store/README.md §9)." >&2; exit 1; }
command -v fastlane >/dev/null || { echo "❌ Chưa cài fastlane (sudo gem install fastlane)." >&2; exit 1; }

# ── 1) versionCode = (lớn nhất từng tải lên Play) + 1 ───────────────────────
old_ver="$(grep -m1 '^version:' pubspec.yaml | sed 's/version:[[:space:]]*//')"
ver_name="${old_ver%%+*}"
local_code="${old_ver#*+}"; [[ "$local_code" =~ ^[0-9]+$ ]] || local_code=0
first_upload=0
set +e
play_max="$(python3 "$ROOT/tool/play_max_version_code.py" "$PACKAGE" 2>/tmp/hgl_play_err.$$)"
q=$?
set -e
if (( q == 0 )) && [[ "$play_max" =~ ^[0-9]+$ ]]; then
  echo "🔎 versionCode lớn nhất trên Play: $play_max"
  new_code=$(( play_max + 1 ))
  (( local_code >= new_code )) && new_code=$(( local_code + 1 ))
  (( play_max == 0 )) && first_upload=1
elif (( q == 3 )); then
  cat /tmp/hgl_play_err.$$ >&2
  echo "⚠️  Vẫn build gói AAB để tải tay lần đầu." >&2
  first_upload=2
  new_code=$(( local_code + 1 ))
else
  cat /tmp/hgl_play_err.$$ >&2
  echo "⚠️  Không hỏi được Play (mạng/quyền) — dùng số cục bộ + 1." >&2
  new_code=$(( local_code + 1 ))
fi
rm -f /tmp/hgl_play_err.$$

# ── 2) Kiểm tra trước khi build ─────────────────────────────────────────────
# pub.dev hay không vào được từ máy này → ưu tiên giải gói offline, rồi build với --no-pub.
flutter pub get --offline >/dev/null 2>&1 || timeout 300 flutter pub get
if (( SKIP_TESTS == 0 )); then
  echo "🧪 dart analyze + flutter test ..."
  dart analyze lib test
  flutter test --no-pub --reporter=failures-only
  if command -v node >/dev/null; then
    echo "🧪 test máy chủ giáo xứ ..."
    node --test backend/apps_script/test/ >/dev/null
  fi
fi

# ── 3) Ghi số phiên bản + build AAB ─────────────────────────────────────────
new_ver="${ver_name}+${new_code}"
sed -i "s#^version:.*#version: ${new_ver}#" pubspec.yaml
echo "🔢 Phiên bản: ${old_ver}  →  ${new_ver}"
flutter pub get --offline >/dev/null 2>&1 || timeout 300 flutter pub get
echo "🔨 flutter build appbundle --release ..."
flutter build appbundle --release --no-pub
echo "✓ $AAB"

if (( first_upload == 2 )); then
  echo ""
  echo "👉 Tải tay gói trên lên Play Console (Kiểm thử → $TRACK → Tạo bản phát hành), cấp quyền cho service account,"
  echo "   rồi từ lần sau chạy lại lệnh này."
  exit 3
fi

# ── 4) Tải lên ───────────────────────────────────────────────────────────────
echo "🚀 fastlane deploy (track:$TRACK release_status:$RELEASE_STATUS) ..."
cd "$ROOT/android"
if ! fastlane deploy track:"$TRACK" release_status:"$RELEASE_STATUS"; then
  if (( first_upload == 1 )); then
    echo "" >&2
    echo "⚠️  Đây là lần tải lên đầu tiên của app. Google Play có thể bắt buộc bản đầu tiên tải tay qua Play Console:" >&2
    echo "   Play Console → Hoa Thiêng → Kiểm thử → chọn track → Tạo bản phát hành → tải $AAB" >&2
    echo "   Lần sau chạy lại lệnh này (số phiên bản ${new_ver} đã ghi vào pubspec.yaml)." >&2
  fi
  exit 1
fi
echo "✅ Đã tải phiên bản ${new_ver} lên Google Play (track=$TRACK, status=$RELEASE_STATUS)."
echo "   Nhớ commit pubspec.yaml để lưu số phiên bản."
