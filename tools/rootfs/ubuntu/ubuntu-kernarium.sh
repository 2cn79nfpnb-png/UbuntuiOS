#!/bin/bash
# 把官方 Ubuntu 26.04 arm64 云镜像 rootfs 改造成可被 Kernarium 引导的镜像策略。
# 只做文件级改动，不执行 guest 代码，因此在任意 x86_64 主机上都能跑。
set -euo pipefail

ROOT="${1:?用法: ubuntu-kernarium.sh <rootfs 目录>}"
[ -f "$ROOT/etc/os-release" ] || { echo "不是 rootfs: $ROOT" >&2; exit 1; }
. "$ROOT/etc/os-release"
[ "${ID:-}" = ubuntu ] || { echo "需要 Ubuntu rootfs" >&2; exit 1; }

echo "== 主机名 / 时区"
printf 'ubuntu-ios\n' > "$ROOT/etc/hostname"
printf '127.0.0.1 localhost\n127.0.1.1 ubuntu-ios\n' > "$ROOT/etc/hosts"
printf 'Asia/Shanghai\n' > "$ROOT/etc/timezone"
ln -sf /usr/share/zoneinfo/Asia/Shanghai "$ROOT/etc/localtime"

echo "== 账户"
ROOT_PW=$(openssl passwd -6 '123456')
USER_PW=$(openssl passwd -6 '123456')
sed -i "s|^root:[^:]*:|root:${ROOT_PW}:|" "$ROOT/etc/shadow"
# 云镜像的 ubuntu 用户由 cloud-init 在首启创建；这里关掉了 cloud-init，所以自己补上
U=$(awk -F: '$3==1000{print $1}' "$ROOT/etc/passwd")
if [ -z "$U" ]; then
    U=ubuntu
    grep -q '^ubuntu:' "$ROOT/etc/group" || echo 'ubuntu:x:1000:' >> "$ROOT/etc/group"
    echo "ubuntu:x:1000:1000:Ubuntu:/home/ubuntu:/bin/bash" >> "$ROOT/etc/passwd"
    echo "ubuntu:${USER_PW}:20500:0:99999:7:::" >> "$ROOT/etc/shadow"
    mkdir -p "$ROOT/home/ubuntu"
    cp -a "$ROOT/etc/skel/." "$ROOT/home/ubuntu/"
    chown -R 1000:1000 "$ROOT/home/ubuntu"
    chmod 750 "$ROOT/home/ubuntu"
fi
sed -i "s|^${U}:[^:]*:|${U}:${USER_PW}:|" "$ROOT/etc/shadow"
for g in sudo adm video render input audio plugdev; do
  grep -q "^${g}:" "$ROOT/etc/group" && sed -i "s|^${g}:\([^:]*\):\([0-9]*\):.*|${g}:\1:\2:${U}|" "$ROOT/etc/group"
done

echo "== 关闭 cloud-init"
mkdir -p "$ROOT/etc/cloud/cloud.cfg.d"
printf 'datasource_list: [ None ]\n' > "$ROOT/etc/cloud/cloud.cfg.d/99-kernarium.cfg"
printf 'verbose: false\n' > "$ROOT/etc/cloud/cloud.cfg.d/99-kernarium-log.cfg"

echo "== 屏蔽 snapd（UML 里没有 squashfs 挂载路径，留着只会拖慢启动）"
for unit in snapd.service snapd.socket snapd.seeded.service snapd.apparmor.service snap.lxd.activate.service; do
  ln -sf /dev/null "$ROOT/etc/systemd/system/$unit"
done
rm -rf "$ROOT/var/lib/snapd"/snaps "$ROOT/var/lib/snapd"/cache "$ROOT/var/lib/snapd"/seed 2>/dev/null || true
rm -rf "$ROOT/snap"/* 2>/dev/null || true

echo "== 网络：systemd-networkd + netplan DHCP"
cat > "$ROOT/etc/netplan/50-kernarium.yaml" <<'YAML'
network:
  version: 2
  renderer: networkd
  ethernets:
    all-en:
      match:
        name: "en*"
      dhcp4: true
      dhcp6: false
      optional: true
    all-eth:
      match:
        name: "eth*"
      dhcp4: true
      dhcp6: false
      optional: true
YAML
chmod 600 "$ROOT/etc/netplan/50-kernarium.yaml"
mkdir -p "$ROOT/etc/systemd/system/multi-user.target.wants"
ln -sf /lib/systemd/system/systemd-networkd.service "$ROOT/etc/systemd/system/multi-user.target.wants/systemd-networkd.service"
ln -sf /lib/systemd/system/systemd-networkd.socket "$ROOT/etc/systemd/system/sockets.target.wants/systemd-networkd.socket" 2>/dev/null || true
ln -sf /lib/systemd/system/systemd-resolved.service "$ROOT/etc/systemd/system/multi-user.target.wants/systemd-resolved.service"
rm -f "$ROOT/etc/resolv.conf"
printf 'nameserver 10.0.2.3\nnameserver 1.1.1.1\n' > "$ROOT/etc/resolv.conf"

echo "== 控制台：串口 + tty1 getty"
mkdir -p "$ROOT/etc/systemd/system/getty.target.wants"
ln -sf /lib/systemd/system/serial-getty@.service "$ROOT/etc/systemd/system/getty.target.wants/serial-getty@ttyS0.service"
ln -sf /lib/systemd/system/serial-getty@.service "$ROOT/etc/systemd/system/getty.target.wants/serial-getty@hvc0.service"
ln -sf /lib/systemd/system/getty@.service "$ROOT/etc/systemd/system/getty.target.wants/getty@tty1.service"

echo "== 关闭后台自动更新"
for t in apt-daily.timer apt-daily-upgrade.timer motd-news.timer update-notifier-download.timer e2scrub_all.timer fstrim.timer; do
  rm -f "$ROOT/etc/systemd/system/timers.target.wants/$t"
  ln -sf /dev/null "$ROOT/etc/systemd/system/$t"
done
for s in unattended-upgrades.service apt-daily.service apt-daily-upgrade.service; do
  ln -sf /dev/null "$ROOT/etc/systemd/system/$s"
done

echo "== 启动加速：屏蔽云镜像里用不到的慢服务"
for s in ModemManager.service open-vm-tools.service vgauth.service \
  lxd-installer.socket ubuntu-advantage.service ua-reboot-cmds.service \
  networkd-dispatcher.service chrony.service chronyd.service \
  secureboot-db.service udisks2.service sysstat.service mdmonitor.service \
  mdmonitor-oneshot.timer e2scrub_reap.service iscsi.service iscsid.socket \
  dm-event.socket dm-event.service uuidd.socket apport.service \
  apport-autoreport.path apport-forward.socket rsyslog.service \
  dmesg.service systemd-networkd-wait-online.service \
  multipathd.service multipathd.socket lvm2-monitor.service; do
  rm -f "$ROOT/etc/systemd/system/multi-user.target.wants/$s" \
        "$ROOT/etc/systemd/system/sockets.target.wants/$s" \
        "$ROOT/etc/systemd/system/paths.target.wants/$s" \
        "$ROOT/etc/systemd/system/network-online.target.wants/$s" \
        "$ROOT/etc/systemd/system/graphical.target.wants/$s" 2>/dev/null || true
  ln -sf /dev/null "$ROOT/etc/systemd/system/$s"
done

echo "== 日志只写内存（volatile），减少磁盘写入与开机等待"
mkdir -p "$ROOT/etc/systemd/journald.conf.d"
cat > "$ROOT/etc/systemd/journald.conf.d/50-kernarium.conf" <<'JOURNAL'
[Journal]
Storage=volatile
RuntimeMaxUse=16M
JOURNAL

echo "== GPU 3D：确保 ubuntu 用户可访问 /dev/dri/renderD*"
mkdir -p "$ROOT/etc/udev/rules.d"
cat > "$ROOT/etc/udev/rules.d/99-kernarium-gpu.rules" <<'UDEV'
SUBSYSTEM=="drm", KERNEL=="renderD*", GROUP="render", MODE="0666"
SUBSYSTEM=="drm", KERNEL=="card*", GROUP="video", MODE="0660"
UDEV

echo "== 清理镜像身份与临时状态"
: > "$ROOT/etc/machine-id"
rm -f "$ROOT/var/lib/dbus/machine-id"
: > "$ROOT/etc/fstab"
rm -rf "$ROOT/var/lib/cloud"/* "$ROOT/var/log"/* "$ROOT/var/cache/apt/archives"/*.deb \
       "$ROOT/var/lib/apt/lists"/* "$ROOT/tmp"/* 2>/dev/null || true
mkdir -p "$ROOT/var/lib/apt/lists/partial"

cat > "$ROOT/etc/motd" <<'MOTD'
Ubuntu 26.04.1 LTS (Resolute Raccoon) — arm64, on iOS via UbuntuiOS
用户: ubuntu (sudo) / 密码: 123456     root 密码: 123456
GPU 3D 已启用（Virtio-GPU: OpenGL/GLES virgl + Vulkan Venus）
  查看设备: vulkaninfo --summary | eglinfo | es2_info | dmesg | grep -i virtio_gpu
  屏幕 3D 演示: sudo glmark2-es2-drm | sudo glmark2-drm   (在 tty1 运行，Ctrl+C 退出)
MOTD
chmod 644 "$ROOT/etc/motd"

echo "== 完成: $ROOT"
