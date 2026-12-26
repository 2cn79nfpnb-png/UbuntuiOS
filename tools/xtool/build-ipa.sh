#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Build UbuntuiOS (Kernarium app) into an unsigned IPA locally with xtool.
# Uses the precompiled Kernarium frameworks + Ubuntu rootfs from a base IPA
# (cached after first extraction), then repacks the xtool .app into Payload/.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$ROOT"
CONFIG="${CONFIG:-release}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/ubuntui-xtool"
OUT="${OUT:-$ROOT/dist/Kernarium-unsigned.ipa}"
BASE_URL="${BASE_IPA_URL:-https://aka.doubaocdn.com/s/idPdRV6O64}"
BASE_SHA="${BASE_IPA_SHA256-4eeee9bde44e81a4d39bf9642dd838b1cd9ba173ea4a6b8e75b5b1bb650a542c}"
ROOTFS_NAME="ubuntu-26.04.1-arm64-kernarium.ext4"
GHOSTTY_URL="https://github.com/Lakr233/libghostty-spm/releases/download/upstream.3c47ca159368-2/GhosttyKit.xcframework.zip"
GHOSTTY_SHA="804d4c92cad153eb8d85ed86f4c98ca587e90ff47ac0a62c846c985ece02a9c3"
ART_REL="org.swift.swiftpm/artifacts/https___github_com_Lakr233_libghostty_spm_releases_download_upstream_3c47ca159368_2_GhosttyKit_xcframework_zip"
mkdir -p "$CACHE" "$ROOT/tools/xtool/Sources/KernariumApp"

echo "[1/6] staging Swift sources (Kernarium + GuestHost/Sources)"
rm -rf "$ROOT/tools/xtool/Sources/KernariumApp"
mkdir -p "$ROOT/tools/xtool/Sources/KernariumApp"
cp "$ROOT"/Kernarium/Kernarium/*.swift "$ROOT"/GuestHost/Sources/*.swift "$ROOT/tools/xtool/Sources/KernariumApp/"

echo "[2/6] preparing local GuestHostCore copy (precompiled Localizable.strings)"
rm -rf "$ROOT/tools/xtool/Vendor/Core"
mkdir -p "$ROOT/tools/xtool/Vendor"
cp -R "$ROOT/GuestHost/Core" "$ROOT/tools/xtool/Vendor/Core"
rm -rf "$ROOT/tools/xtool/Vendor/Core/Tests"
python3 "$ROOT/tools/xtool/make_lproj.py" "$ROOT/tools/xtool/Vendor/Core/Sources/GuestHostCore/Resources/Localizable.xcstrings"
rm -f "$ROOT/tools/xtool/Vendor/Core/Sources/GuestHostCore/Resources/Localizable.xcstrings"
cp "$ROOT/tools/xtool/vendor-core-Package.swift" "$ROOT/tools/xtool/Vendor/Core/Package.swift"

echo "[3/6] ensuring GhosttyKit binary artifact is cached"
ART="${XDG_CACHE_HOME:-$HOME/.cache}/$ART_REL"
if [ ! -f "$ART" ] || [ "$(sha256sum "$ART" | awk '{print $1}')" != "$GHOSTTY_SHA" ]; then
  mkdir -p "$(dirname "$ART")"
  python3 "$ROOT/tools/xtool/pdl.py" "$GHOSTTY_URL" "$CACHE/GhosttyKit.xcframework.zip" 24
  echo "$GHOSTTY_SHA  $CACHE/GhosttyKit.xcframework.zip" | sha256sum -c -
  cp "$CACHE/GhosttyKit.xcframework.zip" "$ART"
fi

echo "[4/6] locating base IPA (frameworks, Assets.car, rootfs)"
BASE_IPA="${BASE_IPA:-}"
if [ -z "$BASE_IPA" ]; then
  for c in "$CACHE/base-v12.ipa" "$HOME/base-v12.ipa"; do
    if [ -f "$c" ]; then BASE_IPA="$c"; break; fi
  done
fi
if [ -z "$BASE_IPA" ] || [ ! -f "$BASE_IPA" ]; then
  BASE_IPA="$CACHE/base-v12.ipa"
fi
if [ ! -f "$BASE_IPA" ]; then
  echo "downloading base IPA from $BASE_URL"
  python3 "$ROOT/tools/xtool/pdl.py" "$BASE_URL" "$BASE_IPA" 32
fi
if [ -n "$BASE_SHA" ]; then
  echo "$BASE_SHA  $BASE_IPA" | sha256sum -c -
fi
ASSETS="$CACHE/assets"
FP_FILE="$ASSETS/.sha256"
if [ ! -f "$ASSETS/.done" ] || [ "$(cat "$FP_FILE" 2>/dev/null || true)" != "$BASE_SHA" ]; then
  rm -rf "$ASSETS"; mkdir -p "$ASSETS"
  unzip -oq "$BASE_IPA" 'Payload/Kernarium.app/Frameworks/*' 'Payload/Kernarium.app/Assets.car' \
    'Payload/Kernarium.app/AppIcon60x60@2x.png' 'Payload/Kernarium.app/AppIcon76x76@2x~ipad.png' \
    "Payload/Kernarium.app/$ROOTFS_NAME" -d "$ASSETS"
  echo "$BASE_SHA" > "$FP_FILE"; touch "$ASSETS/.done"
fi
BASE_APP="$ASSETS/Payload/Kernarium.app"
ROOTFS="$BASE_APP/$ROOTFS_NAME"
test -d "$BASE_APP/Frameworks" && test -f "$BASE_APP/Assets.car" && test -f "$ROOTFS"
echo "rootfs sha256: $(sha256sum "$ROOTFS" | awk '{print $1}')"

echo "[5/6] building with xtool ($CONFIG)"
xtool dev build -c "$CONFIG"
APP="$ROOT/xtool/Kernarium.app"
test -x "$APP/Kernarium"
rm -rf "$APP/Frameworks"
cp -R "$BASE_APP/Frameworks" "$APP/Frameworks"
cp "$BASE_APP/Assets.car" "$BASE_APP/AppIcon60x60@2x.png" "$BASE_APP/AppIcon76x76@2x~ipad.png" "$APP/"
cp "$ROOTFS" "$APP/$ROOTFS_NAME"
printf 'APPL????' > "$APP/PkgInfo"
find "$APP" -type d -name _CodeSignature -prune -exec rm -rf {} +

echo "[6/6] packing IPA"
mkdir -p "$ROOT/xtool/Payload" "$(dirname "$OUT")"
rm -rf "$ROOT/xtool/Payload/Kernarium.app"
mv "$APP" "$ROOT/xtool/Payload/Kernarium.app"
rm -f "$OUT"
( cd "$ROOT/xtool" && zip -q -r -1 "$OUT" Payload )
( cd "$(dirname "$OUT")" && sha256sum "$(basename "$OUT")" > "$(basename "${OUT%.ipa}").sha256" )
echo "IPA: $OUT ($(du -h "$OUT" | cut -f1))"
cat "${OUT%.ipa}.sha256"
