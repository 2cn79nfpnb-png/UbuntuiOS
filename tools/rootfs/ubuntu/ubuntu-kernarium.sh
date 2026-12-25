#!/bin/bash
# 把官方 Ubuntu 26.04 arm64 云镜像 rootfs 改造成可被 Kernarium 引导的镜像策略。
# 只做文件级改动，不执行 guest 代码，因此在任意 x86_64 主机上都能跑。
set -euo pipefail

ROOT="${1:?用法: ubuntu-kernarium.sh <rootfs 目录>}"
[ -f "$ROOT/etc/os-release" ] || { echo "不是 rootfs: $ROOT" >&2; exit 1; }
. "$ROOT/etc/os-release"
[ "${ID:-}" = ubuntu ] || { echo "需要 Ubuntu rootfs" >&2; exit 1; }

# 往 rootfs 的某个附加组里追加成员，保留原有成员（不覆盖 systemd/系统自带账号）
add_group_member() {
  local group="$1" member="$2" current updated
  grep -q "^${group}:" "$ROOT/etc/group" || return 0
  current=$(awk -F: -v g="$group" '$1==g{print $4}' "$ROOT/etc/group")
  case ",$current," in
    *",$member,"*) return 0 ;;
  esac
  updated="${current:+$current,}$member"
  sed -i "s|^${group}:\([^:]*\):\([0-9]*\):.*|${group}:\1:\2:${updated}|" "$ROOT/etc/group"
}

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
  add_group_member "$g" "$U"
done

echo "== 关闭 cloud-init"
# 云镜像的 cloud.cfg 会给默认用户 ubuntu 设置 lock_passwd: True；即使 datasource=None，
# cloud-init 的 config 阶段仍会跑 users-groups 模块把已设好的 ubuntu 密码锁掉（passwd -l），
# 表现为串口和 Phrog 锁屏输入 123456 都提示密码错误。彻底屏蔽 cloud-init。
mkdir -p "$ROOT/etc/cloud/cloud.cfg.d"
printf 'datasource_list: [ None ]\nsystem_info:\n  default_user:\n    lock_passwd: false\n' > "$ROOT/etc/cloud/cloud.cfg.d/99-kernarium.cfg"
printf 'verbose: false\n' > "$ROOT/etc/cloud/cloud.cfg.d/99-kernarium-log.cfg"
if [ -f "$ROOT/etc/cloud/cloud.cfg" ]; then
  sed -i 's/^\([[:space:]]*lock_passwd:[[:space:]]*\)[Tt]rue[[:space:]]*$/\1False/' "$ROOT/etc/cloud/cloud.cfg"
fi
for unit in cloud-init.target cloud-init-main.service cloud-init-local.service \
  cloud-init-network.service cloud-config.service cloud-config.target \
  cloud-final.service cloud-init-hotplugd.service cloud-init-hotplugd.socket; do
  ln -sf /dev/null "$ROOT/etc/systemd/system/$unit"
done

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

echo "== GNOME 性能优化：关闭动画、屏蔽本地搜索索引与 snap 用户自启"
mkdir -p "$ROOT/etc/systemd/user" "$ROOT/etc/xdg/autostart"
for u in localsearch-3.service localsearch-control-3.service localsearch-writeback-3.service \
  snapd.session-agent.service snapd.session-agent.socket; do
  ln -sf /dev/null "$ROOT/etc/systemd/user/$u"
done
for d in localsearch-3.desktop snap-userd-autostart.desktop; do
  ln -sf /dev/null "$ROOT/etc/xdg/autostart/$d"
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

# 输入法环境变量：GNOME Wayland 使用标准 IBus（GNOME Shell 内置集成），Xwayland 应用也走 IBus。
if [ -f "$ROOT/etc/environment" ]; then
  sed -i '/^XDG_CURRENT_DESKTOP=/d; /^\(LANG\|LANGUAGE\|LC_ALL\|XMODIFIERS\|GTK_IM_MODULE\|QT_IM_MODULE\|SDL_IM_MODULE\)=/d' "$ROOT/etc/environment"
  cat >> "$ROOT/etc/environment" <<'ENVIRON'
XMODIFIERS=@im=ibus
GTK_IM_MODULE=ibus
QT_IM_MODULE=ibus
SDL_IM_MODULE=ibus
ENVIRON
  chmod 644 "$ROOT/etc/environment"
fi

# 显式声明 Kernarium 的触摸屏/键盘，保证 libinput 能识别（以及无 ACL 时的组权限兜底）
cat > "$ROOT/etc/udev/rules.d/59-kernarium-input.rules" <<'RULES'
ACTION=="add|change", SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Kernarium Touchscreen", ENV{ID_INPUT}="1", ENV{ID_INPUT_TOUCHSCREEN}="1", GROUP="input", MODE="0660"
ACTION=="add|change", SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Kernarium Keyboard", ENV{ID_INPUT}="1", ENV{ID_INPUT_KEYBOARD}="1", GROUP="input", MODE="0660"
RULES
chmod 644 "$ROOT/etc/udev/rules.d/59-kernarium-input.rules"

echo "== Ubuntu 标准桌面：GDM3 + GNOME 50 (Wayland) + 手机 2× 缩放"
# GDM3 的 postinst 只创建 gdm 系统账号；dpkg-deb -x 不执行 postinst，这里手工补。
if command -v systemd-sysusers >/dev/null 2>&1; then
  # 所有 deb 都只做 dpkg-deb -x，没跑 postinst；统一按 /usr/lib/sysusers.d 补建
  # gdm、colord、geoclue、localsearch 等 GNOME 服务账号。
  systemd-sysusers --root="$ROOT" >/dev/null 2>&1 || true
fi
if ! grep -q '^gdm:' "$ROOT/etc/group"; then
  groupadd -R "$ROOT" --system gdm
fi
if ! grep -q '^gdm:' "$ROOT/etc/passwd"; then
  useradd -R "$ROOT" --system --gid gdm --home-dir /var/lib/gdm3 \
    --no-create-home --shell /bin/false gdm
fi
mkdir -p "$ROOT/var/lib/gdm3/.config" "$ROOT/var/lib/gdm3/.local" \
  "$ROOT/var/cache/gdm" "$ROOT/var/log/gdm3"
GDM_UID_GID=$(awk -F: '$1=="gdm"{print $3":"$4}' "$ROOT/etc/passwd")
chown -R "$GDM_UID_GID" "$ROOT/var/lib/gdm3" "$ROOT/var/cache/gdm" "$ROOT/var/log/gdm3"
chmod 711 "$ROOT/var/lib/gdm3"
for g in video render input audio plugdev; do
  add_group_member "$g" gdm
done

# 默认显示管理器改为 GDM3（标准 Ubuntu 桌面登录界面）
mkdir -p "$ROOT/etc/systemd/system/graphical.target.wants"
ln -sf /usr/lib/systemd/system/gdm.service "$ROOT/etc/systemd/system/display-manager.service"
printf '/usr/sbin/gdm3\n' > "$ROOT/etc/X11/default-display-manager"
chmod 644 "$ROOT/etc/X11/default-display-manager"
cat > "$ROOT/etc/gdm3/custom.conf" <<'GDM_CFG'
[daemon]
WaylandEnable=true
AutomaticLoginEnable=false

[security]

[debug]
GDM_CFG

# GDM greeter 的 dconf 默认值（/usr/share/gdm/dconf/90-debian-settings 指向 /etc/gdm3/greeter.dconf-defaults）
cp -f "$ROOT/usr/share/gdm/greeter.dconf-defaults" "$ROOT/etc/gdm3/greeter.dconf-defaults"
chmod 644 "$ROOT/etc/gdm3/greeter.dconf-defaults"
# 追加独立 dconf 片段，不修改发行版原文件（generate-config 会编译整个 /usr/share/gdm/dconf）
cat > "$ROOT/usr/share/gdm/dconf/99-ubuntui" <<'GDM_DCONF'
[org/gnome/desktop/interface]
text-scaling-factor=1.5
gtk-theme='Yaru'
icon-theme='Yaru'
cursor-theme='Yaru'
font-name='Ubuntu Sans 11'

[org/gnome/login-screen]
disable-user-list=false
GDM_DCONF
chmod 644 "$ROOT/usr/share/gdm/dconf/99-ubuntui"

# 客户机渲染 603×1311（App Retina mode = 1.5×），GNOME 用 1× 缩放：逻辑分辨率仍是 603×1311，
# 但虚拟 GPU 每帧只合成约 79 万像素而不是 316 万像素，随后由显示扫描输出放大 2× 铺满屏幕。
# 不写死 mode，旋转屏幕后仍只对 Virtual-1 应用比例；EDID 厂商为 UML、产品 0x0001。
cat > "$ROOT/var/lib/gdm3/.config/monitors.xml" <<'MONITORS'
<monitors version="2">
  <configuration>
    <logicalmonitor>
      <x>0</x>
      <y>0</y>
      <scale>1</scale>
      <primary>yes</primary>
      <monitor>
        <monitorspec>
          <connector>Virtual-1</connector>
          <vendor>UML</vendor>
          <product>0x0001</product>
          <serial>0x00000000</serial>
        </monitorspec>
      </monitor>
    </logicalmonitor>
  </configuration>
</monitors>
MONITORS
chown "$GDM_UID_GID" "$ROOT/var/lib/gdm3/.config/monitors.xml"
chmod 644 "$ROOT/var/lib/gdm3/.config/monitors.xml"

# gnome-terminal 的 postinst 本应注册 x-terminal-emulator；手工补齐替代链接。
if [ -x "$ROOT/usr/bin/gnome-terminal" ] && [ ! -e "$ROOT/usr/bin/x-terminal-emulator" ]; then
  mkdir -p "$ROOT/etc/alternatives"
  ln -sf /usr/bin/gnome-terminal "$ROOT/etc/alternatives/x-terminal-emulator"
  ln -sf /etc/alternatives/x-terminal-emulator "$ROOT/usr/bin/x-terminal-emulator"
fi

echo "== 中英双语支持：locale / 字体 / IBus 拼音输入法 / 语言切换"
# 生成 en_US.UTF-8 与 zh_CN.UTF-8（真正的 localedef 由 build-ubuntu-img.sh 在 arm64 chroot 里执行）
if [ -f "$ROOT/etc/locale.gen" ]; then
  sed -i -E 's/^#[[:space:]]*(en_US\.UTF-8[[:space:]]+UTF-8)/\1/; s/^#[[:space:]]*(zh_CN\.UTF-8[[:space:]]+UTF-8)/\1/' "$ROOT/etc/locale.gen"
else
  printf 'en_US.UTF-8 UTF-8\nzh_CN.UTF-8 UTF-8\n' > "$ROOT/etc/locale.gen"
fi

# 默认中文界面，英文作为第二语言回退（GDM 登录界面右上角可切语言）。
cat > "$ROOT/etc/default/locale" <<'LOCALE'
LANG=zh_CN.UTF-8
LANGUAGE=zh_CN:en_US
LOCALE
chmod 644 "$ROOT/etc/default/locale"

# 字体：西文优先 Ubuntu Sans（标准 Ubuntu 外观），中文回退 Noto Sans CJK SC。
mkdir -p "$ROOT/etc/fonts"
cat > "$ROOT/etc/fonts/local.conf" <<'FONTCONF'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <alias><family>sans-serif</family><prefer><family>Ubuntu Sans</family><family>Noto Sans CJK SC</family><family>Noto Color Emoji</family></prefer></alias>
  <alias><family>serif</family><prefer><family>Ubuntu Serif</family><family>Noto Serif CJK SC</family></prefer></alias>
  <alias><family>monospace</family><prefer><family>Ubuntu Sans Mono</family><family>Noto Sans Mono CJK SC</family></prefer></alias>
</fontconfig>
FONTCONF
chmod 644 "$ROOT/etc/fonts/local.conf"

# 命令行一键切换系统界面语言（注销重新登录后生效）。
cat > "$ROOT/usr/local/bin/ubuntui-language" <<'LANGSWITCH'
#!/bin/sh
# 用法: sudo ubuntui-language zh | en
set -eu
case "${1:-}" in
  zh) LOCALE=zh_CN.UTF-8; LANG_LIST=zh_CN:en_US ;;
  en) LOCALE=en_US.UTF-8; LANG_LIST=en_US:zh_CN ;;
  *) echo "用法: sudo ubuntui-language zh|en"; exit 1 ;;
esac
[ "$(id -u)" = 0 ] || { echo "请用 sudo 运行: sudo ubuntui-language $1"; exit 1; }
printf 'LANG=%s\nLANGUAGE=%s\n' "$LOCALE" "$LANG_LIST" > /etc/default/locale
U="${SUDO_USER:-$(awk -F: '$3==1000{print $1;exit}' /etc/passwd)}"
if [ -n "${U:-}" ]; then
  F="/var/lib/AccountsService/users/$U"
  if [ -f "$F" ]; then
    sed -i '/^Language=/d' "$F"
    printf 'Language=%s\n' "$LOCALE" >> "$F"
  fi
fi
echo "系统界面语言已切换为 $LOCALE；注销并重新登录后生效。"
LANGSWITCH
chmod 755 "$ROOT/usr/local/bin/ubuntui-language"

echo "== GNOME 系统级默认设置（dconf）与 ubuntu 账户会话"
UBUNTU_UID_GID=$(awk -F: -v u="$U" '$1==u{print $3":"$4}' "$ROOT/etc/passwd")
mkdir -p "$ROOT/etc/dconf/db/local.d" "$ROOT/etc/dconf/profile" "$ROOT/var/lib/AccountsService/users"
cat > "$ROOT/etc/dconf/profile/user" <<'DPROFILE'
user-db:user
system-db:local
DPROFILE
cat > "$ROOT/etc/dconf/db/local.d/00-ubuntui" <<'DCONF'
[org/gnome/desktop/interface]
scaling-factor=uint32 1
text-scaling-factor=1.25
gtk-theme='Yaru'
icon-theme='Yaru'
cursor-theme='Yaru'
font-name='Ubuntu Sans 11'
document-font-name='Ubuntu Sans 11'
monospace-font-name='Ubuntu Sans Mono 11'
enable-animations=false

[org/gnome/desktop/input-sources]
sources=[('xkb', 'us'), ('ibus', 'libpinyin')]
xkb-options=@as []
per-window=false

[org/gnome/desktop/session]
idle-delay=uint32 0

[org/gnome/settings-daemon/plugins/power]
sleep-inactive-ac-timeout=0
sleep-inactive-battery-timeout=0

[org/gnome/desktop/screensaver]
lock-enabled=false
DCONF
chmod 644 "$ROOT/etc/dconf/profile/user" "$ROOT/etc/dconf/db/local.d/00-ubuntui"

# AccountsService：让 GDM 直接显示 ubuntu 用户并默认进入标准 Ubuntu 会话（ubuntu.desktop）。
cat > "$ROOT/var/lib/AccountsService/users/$U" <<'ACCT'
[User]
Language=zh_CN.UTF-8
Session=ubuntu
XSession=ubuntu
SystemAccount=false
ACCT
chmod 600 "$ROOT/var/lib/AccountsService/users/$U"
mkdir -p "$ROOT/var/lib/AccountsService/icons"

# 用户会话同样应用 2× 缩放（与 GDM greeter 保持一致），并预置到 /etc/skel。
mkdir -p "$ROOT/home/$U/.config" "$ROOT/etc/skel/.config"
cat > "$ROOT/var/lib/gdm3/.config/monitors.xml" <<'MONITORS2'
<monitors version="2">
  <configuration>
    <logicalmonitor>
      <x>0</x>
      <y>0</y>
      <scale>1</scale>
      <primary>yes</primary>
      <monitor>
        <monitorspec>
          <connector>Virtual-1</connector>
          <vendor>UML</vendor>
          <product>0x0001</product>
          <serial>0x00000000</serial>
        </monitorspec>
      </monitor>
    </logicalmonitor>
  </configuration>
</monitors>
MONITORS2
cp -f "$ROOT/var/lib/gdm3/.config/monitors.xml" "$ROOT/home/$U/.config/monitors.xml"
cp -f "$ROOT/var/lib/gdm3/.config/monitors.xml" "$ROOT/etc/skel/.config/monitors.xml"
chown -R "$UBUNTU_UID_GID" "$ROOT/home/$U/.config"
chown "$GDM_UID_GID" "$ROOT/var/lib/gdm3/.config/monitors.xml"
chmod 644 "$ROOT/home/$U/.config/monitors.xml" "$ROOT/var/lib/gdm3/.config/monitors.xml" "$ROOT/etc/skel/.config/monitors.xml"
chmod -R u+rwX,go+rX "$ROOT/home/$U/.config"

echo "== 清理镜像身份与临时状态"
: > "$ROOT/etc/machine-id"
rm -f "$ROOT/var/lib/dbus/machine-id"
: > "$ROOT/etc/fstab"
rm -rf "$ROOT/var/lib/cloud"/* "$ROOT/var/log"/* "$ROOT/var/cache/apt/archives"/*.deb \
       "$ROOT/var/lib/apt/lists"/* "$ROOT/tmp"/* 2>/dev/null || true
mkdir -p "$ROOT/var/lib/apt/lists/partial"

echo "== 终端界面美化：UbuntuiOS 彩色登录横幅与 MOTD"
if [ -d "$ROOT/etc/update-motd.d" ]; then
  for f in 10-help-text 50-motd-news 85-fwupd 90-updates-available \
    91-contract-ua-esm-status 91-release-upgrade 92-unattended-upgrades \
    95-hwe-eol 97-overlayroot 98-fsck-at-reboot 98-reboot-required; do
    chmod -x "$ROOT/etc/update-motd.d/$f" 2>/dev/null || true
  done
  rm -f "$ROOT/etc/update-motd.d/50-landscape-sysinfo"
  rm -f "$ROOT/etc/update-motd.d/00-header"
fi
mkdir -p "$ROOT/etc/update-motd.d"
cat > "$ROOT/etc/update-motd.d/00-ubuntui" <<'BANNER'
#!/bin/sh
printf '%b\n' \
"\033[1;38;2;233;84;32m  UbuntuiOS\033[0m \033[1;38;2;255;255;255mUbuntu 26.04.1 LTS\033[0m \033[2mResolute Raccoon · arm64 · on iOS\033[0m" \
"\033[2m  ────────────────────────────────────────────────────────────\033[0m" \
"  \033[1;38;2;233;84;32m●\033[0m 内核 $(uname -r)   GPU \033[38;2;160;230;175mVirtio-GPU 3D 已启用\033[0m \033[2m(virgl + Vulkan Venus)\033[0m" \
""
BANNER
chmod 755 "$ROOT/etc/update-motd.d/00-ubuntui"

cat > "$ROOT/etc/motd.in" <<'MOTD'
\033[1;38;2;233;84;32m  ●\033[0m 用户 \033[1mubuntu\033[0m (sudo)   密码 \033[1m123456\033[0m   root 密码 \033[1m123456\033[0m
\033[1;38;2;233;84;32m  ●\033[0m 图形桌面  Ubuntu 标准桌面（GDM3 + GNOME 50 / Wayland），登录 ubuntu / 密码 123456  \033[2m(点右侧显示器图标切到 framebuffer)\033[0m
\033[1;38;2;233;84;32m  ●\033[0m 中英双语  默认 zh_CN.UTF-8 中文界面；\033[1m sudo ubuntui-language zh|en \033[0m 切换并重新登录  \033[2m(Noto CJK 已内置)\033[0m
\033[1;38;2;233;84;32m  ●\033[0m 中文输入  标准 IBus 拼音；桌面内按 \033[1mSuper+Space\033[0m 切换英文 / 中文（顶部栏也会显示输入源）
\033[1;38;2;233;84;32m  ●\033[0m 查看设备  \033[1mvulkaninfo --summary\033[0m | \033[1meglinfo\033[0m | \033[1mes2_info\033[0m | dmesg | grep -i virtio_gpu
\033[1;38;2;233;84;32m  ●\033[0m 屏幕 3D   \033[1msudo glmark2-es2-drm\033[0m | \033[1msudo glmark2-drm\033[0m  \033[2m(tty1 · Ctrl+C 退出)\033[0m
MOTD
printf '%b\n' "$(cat "$ROOT/etc/motd.in")" > "$ROOT/etc/motd"
rm -f "$ROOT/etc/motd.in"
chmod 644 "$ROOT/etc/motd"

printf '%b\n' "\033[1;38;2;233;84;32mUbuntuiOS\033[0m \033[1;38;2;255;255;255mUbuntu 26.04.1 LTS\033[0m \033[2m· arm64 · on iOS\033[0m" "\033[2m\l\033[0m" "" > "$ROOT/etc/issue"
chmod 644 "$ROOT/etc/issue"

echo "== 完成: $ROOT"
