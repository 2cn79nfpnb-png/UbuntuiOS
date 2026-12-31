#!/bin/bash
# 将 Mozilla 官方 Firefox Linux arm64 中文版装入 guest rootfs 的 /opt/firefox。
# Ubuntu 26.04 的 firefox deb 只是 snap 过渡包，UML 客户机没有 snapd，因此使用官方 tar.xz。
set -euo pipefail
ROOT="$1"
WORK="$2"
URL="https://download.mozilla.org/?product=firefox-latest-ssl&os=linux64-aarch64&lang=zh-CN"
ARCHIVE="$WORK/firefox-arm64-zh-CN.tar.xz"

echo "== 下载 Firefox Linux arm64 中文版"
curl -fL --retry 3 --retry-delay 5 -o "$ARCHIVE" "$URL"
rm -rf "$ROOT/opt/firefox"
mkdir -p "$ROOT/opt" "$ROOT/usr/local/bin"
tar -xJf "$ARCHIVE" -C "$ROOT/opt"
ln -sfn /opt/firefox/firefox "$ROOT/usr/local/bin/firefox"
chmod 755 "$ROOT/usr/local/bin/firefox" 2>/dev/null || true

# 桌面入口与图标，让 GNOME / LXQt 的应用菜单直接看到 Firefox。
mkdir -p "$ROOT/usr/share/applications"
for size in 128 64 48; do
  src="$ROOT/opt/firefox/browser/chrome/icons/default/default${size}.png"
  if [ -f "$src" ]; then
    mkdir -p "$ROOT/usr/share/icons/hicolor/${size}x${size}/apps"
    cp -f "$src" "$ROOT/usr/share/icons/hicolor/${size}x${size}/apps/firefox.png"
  fi
done
cat > "$ROOT/usr/share/applications/firefox.desktop" <<'DESKTOP'
[Desktop Entry]
Version=1.0
Name=Firefox
Name[zh_CN]=Firefox 浏览器
GenericName=Web Browser
GenericName[zh_CN]=网页浏览器
Comment=Browse the World Wide Web
Comment[zh_CN]=浏览互联网
Exec=/opt/firefox/firefox %u
Icon=firefox
Terminal=false
Type=Application
Categories=Network;WebBrowser;
StartupNotify=true
StartupWMClass=firefox
MimeType=text/html;text/xml;application/xhtml+xml;x-scheme-handler/http;x-scheme-handler/https;
DESKTOP
chmod 644 "$ROOT/usr/share/applications/firefox.desktop"
echo "== Firefox 已内置: $(basename "$ARCHIVE") ($(du -sh "$ROOT/opt/firefox" | cut -f1))"
