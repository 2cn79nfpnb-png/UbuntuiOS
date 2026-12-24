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


echo "== 安装 guest 3D 驱动（Mesa virtio-gpu / virgl / Venus）、Phosh 与 LXQt/XFCE 双桌面、中英双语环境"
APT_OPTS=(
  -o "Dir=$WORK/rootfs"
  -o APT::Architecture=arm64
  -o "APT::Architectures::=arm64"
  -o Debug::NoLocking=1
  -o Acquire::Retries=3
)
apt-get "${APT_OPTS[@]}" update
# phosh 的 Recommends 里的 gnome-session / gnome-settings-daemon / phosh-mobile-tweaks
# 是它真正运行所需的组件，必须显式列出（--no-install-recommends 不会带入）。
# phrog + greetd 是仓库已验证的 Phosh 启动链路（greetd -> Phrog 锁屏 -> phosh-session）。
apt-get "${APT_OPTS[@]}" -y --download-only --no-install-recommends install \
  libgl1-mesa-dri mesa-vulkan-drivers libegl1 libgles2 libgl1 libgbm1 \
  libvulkan1 mesa-utils vulkan-tools glmark2-es2-drm glmark2-drm \
  phosh phoc phosh-common phosh-osk-stevia phosh-mobile-settings phosh-mobile-tweaks \
  phrog greetd gnome-session-bin gnome-session-common gnome-settings-daemon \
  feedbackd kbd libcap2-bin dconf-gsettings-backend gsettings-desktop-schemas \
  xdg-desktop-portal xdg-desktop-portal-phosh xdg-desktop-portal-gtk xdg-desktop-portal-wlr \
  lxqt-core openbox xfce4 lightdm lightdm-gtk-greeter \
  xserver-xorg xinit xauth dbus-x11 \
  locales language-selector-common fonts-noto-cjk fonts-noto-color-emoji \
  fcitx5 fcitx5-chinese-addons fcitx5-frontend-gtk3 fcitx5-frontend-gtk4 \
  fcitx5-frontend-qt6 fcitx5-config-qt im-config \
  liblxqt-l10n lxqt-about-l10n lxqt-admin-l10n lxqt-archiver-l10n \
  lxqt-config-l10n lxqt-globalkeys-l10n lxqt-notificationd-l10n \
  lxqt-openssh-askpass-l10n lxqt-panel-l10n lxqt-policykit-l10n \
  lxqt-powermanagement-l10n lxqt-runner-l10n lxqt-session-l10n lxqt-sudo-l10n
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
      dpkg-deb -x "$deb" "$WORK/rootfs"
      ;;
  esac
done
rm -f "$DEBS"/*.deb
echo "== 刷新 guest ld.so.cache"
ldconfig -r "$WORK/rootfs" 2>/dev/null || true

echo "== 应用 Kernarium 引导策略"
bash "$(dirname "$0")/ubuntu-kernarium.sh" "$WORK/rootfs"

echo "== 刷新 guest 桌面缓存（GSettings / GIO / gdk-pixbuf / GTK 输入法 / 图标）"
if [ "$(uname -m)" = "aarch64" ] && [ "$(id -u)" = "0" ]; then
  chroot "$WORK/rootfs" /usr/bin/glib-compile-schemas /usr/share/glib-2.0/schemas
  if [ -x "$WORK/rootfs/usr/sbin/locale-gen" ]; then
    echo "== 生成中英文 locale（en_US.UTF-8 / zh_CN.UTF-8）"
    chroot "$WORK/rootfs" /usr/sbin/locale-gen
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
    [ -d "$WORK/rootfs/usr/share/icons/Adwaita" ] && chroot "$WORK/rootfs" /usr/bin/gtk-update-icon-cache -q -t -f /usr/share/icons/Adwaita || true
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
truncate -s 7G "$IMG"
mkfs.ext4 -q -F -L ubuntu2604 -m 0 -d "$WORK/rootfs" "$IMG"
resize2fs -M "$IMG" >/dev/null
e2fsck -fn "$IMG" >/dev/null

DEST="$OUT_DIR/$OUT_NAME"
mv -f "$IMG" "$DEST"

echo "== 产物: $DEST"
ls -lh "$DEST"
sha256sum "$DEST"
