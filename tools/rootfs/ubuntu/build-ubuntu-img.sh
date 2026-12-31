#!/bin/bash
# 从官方 Ubuntu 26.04 arm64 云镜像 rootfs 构建可被 Kernarium 引导的 ext4 镜像。
# 产物: <output>/ubuntu-26.04.1-arm64-kernarium.ext4
set -euo pipefail

REL=26.04
CODENAME=resolute
OUT_NAME="ubuntu-${REL}.1-arm64-kernarium.ext4"
URL="https://cloud-images.ubuntu.com/releases/${CODENAME}/release/ubuntu-${REL}-server-cloudimg-arm64-root.tar.xz"

WORK=""; OUT_DIR="."
while [ $# -gt 0 ]; do
  case "$1" in
    --output) OUT_DIR="$2"; shift 2 ;;
    --work) WORK="$2"; shift 2 ;;
    --rootfs-tar) ROOTFS_TAR="$2"; shift 2 ;;
    *) echo "未知参数: $1" >&2; exit 1 ;;
  esac
done

[ -n "$WORK" ] || WORK="$(mktemp -d)"
mkdir -p "$OUT_DIR" "$WORK/rootfs"

if [ "${ROOTFS_TAR:-}" = "" ]; then
  ROOTFS_TAR="$WORK/root.tar.xz"
  echo "== 下载 Ubuntu rootfs: $URL"
  curl -fL --retry 3 -o "$ROOTFS_TAR" "$URL"
fi

echo "== 解包 rootfs（跳过 dev 设备节点，容器无 CAP_MKNOD）"
mkdir -p "$WORK/rootfs/dev"
tar -xpf "$ROOTFS_TAR" -C "$WORK/rootfs" \
  --exclude='dev/*' --exclude='./dev/*'
# 容器里无法还原设备节点；UML 首启由 devtmpfs 重建，保留空目录即可

# 最新 26.04 云镜像 rootfs 的 /lib 是普通目录而非 -> usr/lib 的符号链接，
# 且 tar 包内没有 /lib/ld-linux-aarch64.so.1；补齐它，否则 chroot 与真机都无法执行任何动态链接程序。
for ld in lib/ld-linux-aarch64.so.1 lib64/ld-linux-aarch64.so.1; do
  if [ ! -e "$WORK/rootfs/$ld" ]; then
    mkdir -p "$(dirname "$WORK/rootfs/$ld")"
    ln -s ../usr/lib/aarch64-linux-gnu/ld-linux-aarch64.so.1 "$WORK/rootfs/$ld"
    echo "== 补齐动态加载器符号链接: /$ld"
  fi
done

echo "== 安装 guest 3D 驱动（Mesa virtio-gpu / virgl / Venus）、Ubuntu 标准 GNOME 桌面与中英双语环境"
APT_OPTS=(
  -o "Dir=$WORK/rootfs"
  -o APT::Architecture=arm64
  -o "APT::Architectures::=arm64"
  -o Debug::NoLocking=1
  -o Acquire::Retries=3
)
apt-get "${APT_OPTS[@]}" update
# 标准 Ubuntu Desktop：ubuntu-desktop-minimal 负责 GNOME Shell / GDM3 / Nautilus /
# GNOME Control Center / Yaru 主题 / Ubuntu 会话；再补常用 GNOME 应用与中文语言包。
# 不使用 snap（Firefox/Thunderbird 在 Ubuntu 上是 snap 过渡包，UML 里无 squashfs），
# 浏览器改为同为 GNOME 官方的 Web（Epiphany），输入法使用标准的 IBus + libpinyin。
apt-get "${APT_OPTS[@]}" -y --download-only --no-install-recommends install \
  libgl1-mesa-dri mesa-vulkan-drivers libegl1 libgles2 libgl1 libgbm1 \
  libvulkan1 mesa-utils vulkan-tools glmark2-es2-drm glmark2-drm \
  ubuntu-desktop-minimal ubuntu-desktop \
  gnome-terminal gnome-text-editor gnome-calculator gnome-system-monitor \
  gnome-disk-utility gnome-font-viewer gnome-logs gnome-clocks gnome-weather \
  gnome-calendar gnome-maps gnome-music gnome-contacts gnome-keyring seahorse \
  file-roller loupe shotwell epiphany-browser gnome-tweaks dconf-editor \
  gnome-shell-extension-manager \
  yaru-theme-gtk yaru-theme-icon yaru-theme-gnome-shell ubuntu-wallpapers \
  fonts-ubuntu fonts-noto-core fonts-noto-cjk fonts-noto-color-emoji \
  locales language-selector-common language-selector-gnome \
  language-pack-zh-hans language-pack-zh-hans-base \
  language-pack-gnome-zh-hans language-pack-gnome-zh-hans-base \
  language-pack-en language-pack-gnome-en \
  ibus ibus-gtk3 ibus-gtk4 ibus-libpinyin gir1.2-ibus-1.0 im-config dconf-cli \
  libglib2.0-bin desktop-file-utils gtk-update-icon-cache shared-mime-info \
  xdg-user-dirs xdg-user-dirs-gtk \
  dbus-x11 xwayland \
  libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-gtk3 \
  libreoffice-l10n-zh-cn vlc \
  libgtk-3-0t64 libdbus-glib-1-2 libasound2t64 libxtst6 libxt6t64 \
  libxcomposite1 libxdamage1 libxfixes3 libxrandr2
DEBS="$WORK/rootfs/var/cache/apt/archives"
for deb in "$DEBS"/*.deb; do
  case "$(basename "$deb")" in
    mesa-vulkan-drivers_*)
      # 只要 Venus (virtio) ICD；其余厂商 Vulkan 驱动约 150 MB，丢弃
      dpkg-deb --fsys-tarfile "$deb" | tar -x -C "$WORK/rootfs" \
        ./usr/lib/aarch64-linux-gnu/libvulkan_virtio.so \
        ./usr/share/vulkan/icd.d/virtio_icd.json
      ;;
    *)
      # 用 --keep-directory-symlink 保留 Ubuntu 的 merged-/usr 符号链接（/lib -> usr/lib、/bin -> usr/bin）；
      # 否则个别含 ./lib/... 路径的 GNOME 依赖包会把 /lib 变成普通目录，导致 /lib/ld-linux-aarch64.so.1 消失、系统无法启动。
      dpkg-deb --fsys-tarfile "$deb" | tar --keep-directory-symlink -xf - -C "$WORK/rootfs"
      ;;
  esac
done
rm -f "$DEBS"/*.deb
# 兜底：若仍有包把 /lib、/bin、/sbin 落成普通目录，则合并回 /usr 并恢复符号链接。
for d in lib bin sbin; do
  if [ -d "$WORK/rootfs/$d" ] && [ ! -L "$WORK/rootfs/$d" ]; then
    echo "== 修复 merged-/usr：合并 /$d 到 /usr/$d 并恢复符号链接"
    cp -a "$WORK/rootfs/$d/." "$WORK/rootfs/usr/$d/"
    rm -rf "$WORK/rootfs/$d"
    ln -s "usr/$d" "$WORK/rootfs/$d"
  fi
done
echo "== 刷新 guest ld.so.cache"
ldconfig -r "$WORK/rootfs" 2>/dev/null || true

echo "== 安装内置 Firefox（Mozilla 官方 arm64 中文版）"
bash "$(dirname "$0")/install-firefox.sh" "$WORK/rootfs" "$WORK"

echo "== 应用 Kernarium 引导策略"
bash "$(dirname "$0")/ubuntu-kernarium.sh" "$WORK/rootfs"

echo "== 刷新 guest 桌面缓存（GSettings / GIO / gdk-pixbuf / GTK 输入法 / 图标）"
if [ "$(uname -m)" = "aarch64" ] && [ "$(id -u)" = "0" ]; then
  echo "-- 诊断: $(readlink -f "$WORK/rootfs/usr/bin/glib-compile-schemas")"
  ls -ld "$WORK/rootfs/lib" "$WORK/rootfs/usr/lib" 2>&1 || true
  for p in /lib/ld-linux-aarch64.so.1 /usr/lib/ld-linux-aarch64.so.1 /usr/lib/aarch64-linux-gnu/ld-linux-aarch64.so.1 /usr/lib/aarch64-linux-gnu/glib-2.0/glib-compile-schemas /usr/bin/dconf /bin/true; do
    if [ -e "$WORK/rootfs$p" ] || [ -L "$WORK/rootfs$p" ]; then echo "存在: $p -> $(readlink "$WORK/rootfs$p" 2>/dev/null || echo regular)"; else echo "缺失: $p"; fi
  done
  chroot "$WORK/rootfs" /bin/true && echo "-- 诊断: chroot /bin/true 正常" || echo "-- 诊断: chroot /bin/true 失败" >&2
  if ! chroot "$WORK/rootfs" /usr/bin/glib-compile-schemas /usr/share/glib-2.0/schemas; then
    echo "警告: 容器内 glib-compile-schemas 失败，改用宿主工具编译 schema" >&2
    if command -v glib-compile-schemas >/dev/null 2>&1; then
      glib-compile-schemas "$WORK/rootfs/usr/share/glib-2.0/schemas"
    else
      echo "警告: 宿主也无 glib-compile-schemas，跳过" >&2
    fi
  fi
  if [ -x "$WORK/rootfs/usr/sbin/locale-gen" ]; then
    echo "== 生成中英文 locale（en_US.UTF-8 / zh_CN.UTF-8）"
    chroot "$WORK/rootfs" /usr/sbin/locale-gen || echo "警告: locale-gen 失败，保留镜像自带 locale" >&2
  fi
  if [ -d "$WORK/rootfs/usr/lib/aarch64-linux-gnu/gio/modules" ]; then
    chroot "$WORK/rootfs" /usr/lib/aarch64-linux-gnu/glib-2.0/gio-querymodules /usr/lib/aarch64-linux-gnu/gio/modules
  fi
  if [ -x "$WORK/rootfs/usr/lib/aarch64-linux-gnu/gdk-pixbuf-2.0/gdk-pixbuf-query-loaders" ]; then
    chroot "$WORK/rootfs" /bin/sh -c 'd=/usr/lib/aarch64-linux-gnu/gdk-pixbuf-2.0/2.10.0/loaders; f=$(find "$d" -name "*.so" 2>/dev/null | LC_ALL=C sort); [ -n "$f" ] && /usr/lib/aarch64-linux-gnu/gdk-pixbuf-2.0/gdk-pixbuf-query-loaders $f > /usr/lib/aarch64-linux-gnu/gdk-pixbuf-2.0/2.10.0/loaders.cache'
  fi
  if [ -x "$WORK/rootfs/usr/lib/aarch64-linux-gnu/libgtk-3-0t64/gtk-query-immodules-3.0" ]; then
    chroot "$WORK/rootfs" /usr/lib/aarch64-linux-gnu/libgtk-3-0t64/gtk-query-immodules-3.0 --update-cache || true
  fi
  if [ -x "$WORK/rootfs/usr/bin/gtk-update-icon-cache" ]; then
    chroot "$WORK/rootfs" /usr/bin/gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
    for theme in Adwaita Yaru hicolor; do
      [ -d "$WORK/rootfs/usr/share/icons/$theme" ] && chroot "$WORK/rootfs" /usr/bin/gtk-update-icon-cache -q -t -f "/usr/share/icons/$theme" || true
    done
  fi
  if [ -x "$WORK/rootfs/usr/bin/dconf" ]; then
    echo "== 编译 dconf 系统数据库（GNOME 默认缩放 / Yaru 主题 / IBus 拼音）"
    chroot "$WORK/rootfs" /usr/bin/dconf update || echo "警告: dconf update 失败" >&2
    if [ -d "$WORK/rootfs/usr/share/gdm/dconf" ]; then
      echo "== 重新编译 GDM greeter dconf"
      if chroot "$WORK/rootfs" /usr/bin/dconf compile /var/lib/gdm3/greeter-dconf-defaults /usr/share/gdm/dconf; then
        GDM_UID_GID=$(awk -F: '$1=="gdm"{print $3":"$4}' "$WORK/rootfs/etc/passwd" || true)
        [ -n "${GDM_UID_GID:-}" ] && chown "$GDM_UID_GID" "$WORK/rootfs/var/lib/gdm3/greeter-dconf-defaults" || true
        chmod 644 "$WORK/rootfs/var/lib/gdm3/greeter-dconf-defaults" || true
      else
        echo "警告: dconf compile GDM greeter 失败" >&2
      fi
    fi
  fi
  if [ -x "$WORK/rootfs/usr/bin/fc-cache" ]; then
    echo "== 预生成 fontconfig 缓存"
    chroot "$WORK/rootfs" /usr/bin/fc-cache -f || echo "警告: fc-cache 失败" >&2
  fi
else
  if command -v glib-compile-schemas >/dev/null 2>&1; then
    glib-compile-schemas "$WORK/rootfs/usr/share/glib-2.0/schemas"
  else
    echo "警告: 非 arm64 主机缺少 glib-compile-schemas，跳过 GSettings schema 编译" >&2
  fi
  GIO_DIR="$WORK/rootfs/usr/lib/aarch64-linux-gnu/gio/modules"
  if [ -d "$GIO_DIR" ]; then
    {
      [ -f "$GIO_DIR/libdconfsettings.so" ] && echo "libdconfsettings.so: gsettings-backend"
      [ -f "$GIO_DIR/libgiognomeproxy.so" ] && echo "libgiognomeproxy.so: gio-proxy-resolver"
      [ -f "$GIO_DIR/libgiognutls.so" ] && echo "libgiognutls.so: gio-tls-backend"
      [ -f "$GIO_DIR/libgiolibproxy.so" ] && echo "libgiolibproxy.so: gio-proxy-resolver"
    } > "$GIO_DIR/giomodule.cache"
  fi
  echo "警告: 非 arm64 主机跳过 gdk-pixbuf / GTK / 图标缓存生成（CI 在 arm64 runner 上生成）" >&2
fi

echo "== 生成 ext4 镜像"
IMG="$WORK/img"
truncate -s 12G "$IMG"
mkfs.ext4 -q -F -L ubuntu2604 -m 0 -d "$WORK/rootfs" "$IMG"
resize2fs -M "$IMG" >/dev/null
e2fsck -fn "$IMG" >/dev/null

DEST="$OUT_DIR/$OUT_NAME"
mv -f "$IMG" "$DEST"

echo "== 产物: $DEST"
ls -lh "$DEST"
sha256sum "$DEST"
