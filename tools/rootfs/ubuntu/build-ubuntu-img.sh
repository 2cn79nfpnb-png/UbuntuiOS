#!/bin/bash
# 从官方 Ubuntu 26.04 arm64 云镜像 rootfs 构建可被 Kernarium 引导的 ext4 镜像。
# 产物: <output>/ubuntu-26.04.1-arm64-kernarium.img
set -euo pipefail

REL=26.04
CODENAME=resolute
OUT_NAME="ubuntu-${REL}.1-arm64-kernarium.img"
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


echo "== 安装 guest 3D 驱动（Mesa virtio-gpu / virgl / Venus）"
APT_OPTS=(
  -o "Dir=$WORK/rootfs"
  -o APT::Architecture=arm64
  -o "APT::Architectures::=arm64"
  -o Debug::NoLocking=1
  -o Acquire::Retries=3
)
apt-get "${APT_OPTS[@]}" update
apt-get "${APT_OPTS[@]}" -y --download-only --no-install-recommends install \
  libgl1-mesa-dri mesa-vulkan-drivers libegl1 libgles2 libgl1 libgbm1 \
  libvulkan1 mesa-utils vulkan-tools
DEBS="$WORK/rootfs/var/cache/apt/archives"
for deb in "$DEBS"/*.deb; do
  case "$(basename "$deb")" in
    mesa-vulkan-drivers_*)
      # 只要 Venus (virtio) ICD；其余厂商 Vulkan 驱动约 150 MB，丢弃
      dpkg-deb --fsys-tarfile "$deb" | tar -x -C "$WORK/rootfs" \
        ./usr/lib/aarch64-linux-gnu/libvulkan_virtio.so \
        ./usr/share/vulkan/icd.d/virtio_icd.json
      ;;
    mesa-utils_*)
      # 只是文档包；glxinfo/eglinfo/es2_info/vkgears 在 mesa-utils-bin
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

echo "== 生成 ext4 镜像"
IMG="$WORK/img"
truncate -s 3G "$IMG"
mkfs.ext4 -q -F -L ubuntu2604 -m 0 -d "$WORK/rootfs" "$IMG"
resize2fs -M "$IMG" >/dev/null
e2fsck -fn "$IMG" >/dev/null

DEST="$OUT_DIR/$OUT_NAME"
mv -f "$IMG" "$DEST"

echo "== 产物: $DEST"
ls -lh "$DEST"
sha256sum "$DEST"
