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

echo "== greetd / Phrog 系统账号"
if ! grep -q '^_greetd:' "$ROOT/etc/group"; then
  groupadd -R "$ROOT" --system _greetd
fi
if ! grep -q '^_greetd:' "$ROOT/etc/passwd"; then
  useradd -R "$ROOT" --system --gid _greetd --home-dir /var/lib/greetd \
    --no-create-home --shell /usr/sbin/nologin _greetd
fi
mkdir -p "$ROOT/var/lib/greetd"
chown "$(awk -F: '$1=="_greetd"{print $3":"$4}' "$ROOT/etc/passwd")" "$ROOT/var/lib/greetd"
for g in video render input audio plugdev; do
  add_group_member "$g" _greetd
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

echo "== Phosh 手机桌面：Phrog + greetd 自动启动"
# 仓库 tools/rootfs/desktop/setup/phrog 的既有约定：清空 phoc.ini，
# 让 Phoc 使用 Virtio-GPU EDID 给出的原生分辨率与密度，而不是固定的 720x1440 模式。
mkdir -p "$ROOT/etc/phosh" "$ROOT/etc/phrog"
: > "$ROOT/etc/phosh/phoc.ini"
: > "$ROOT/etc/phrog/phoc.ini"
chmod 644 "$ROOT/etc/phosh/phoc.ini" "$ROOT/etc/phrog/phoc.ini"

# phosh-osk-stevia 的 postinst 本来用 update-alternatives 创建这两个链接；
# 这里只做 dpkg-deb -x，必须手工补上，否则 gnome-session 找不到 sm.puri.OSK0。
if [ -f "$ROOT/usr/share/phosh-osk-stevia/mobi.phosh.Stevia.desktop" ]; then
  mkdir -p "$ROOT/usr/share/applications" "$ROOT/usr/lib/systemd/user"
  ln -sf /usr/share/phosh-osk-stevia/mobi.phosh.Stevia.desktop \
    "$ROOT/usr/share/applications/sm.puri.OSK0.desktop"
  ln -sf /usr/share/phosh-osk-stevia/mobi.phosh.Stevia.service \
    "$ROOT/usr/lib/systemd/user/mobi.phosh.OSK.service"
fi

# graphical.target 通过 display-manager.service 拉起 LightDM，锁屏可二选一进入 LXQt / XFCE。
mkdir -p "$ROOT/etc/systemd/system/graphical.target.wants"
ln -sf /usr/lib/systemd/system/lightdm.service "$ROOT/etc/systemd/system/display-manager.service"
rm -f "$ROOT/etc/systemd/system/graphical.target.wants/phosh.service"

# 默认壁纸（不额外塞 39MB 的 gnome-backgrounds 包）
mkdir -p "$ROOT/usr/share/backgrounds"
cat > "$ROOT/usr/share/backgrounds/ubuntui-os.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1440" height="3120" viewBox="0 0 720 1560" preserveAspectRatio="xMidYMid slice">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#f07b2f"/>
      <stop offset="0.45" stop-color="#e95420"/>
      <stop offset="1" stop-color="#5e2750"/>
    </linearGradient>
    <radialGradient id="glow" cx="0.18" cy="0.12" r="0.8">
      <stop offset="0" stop-color="#ffd2a8" stop-opacity="0.55"/>
      <stop offset="1" stop-color="#ffd2a8" stop-opacity="0"/>
    </radialGradient>
  </defs>
  <rect width="720" height="1560" fill="url(#bg)"/>
  <rect width="720" height="1560" fill="url(#glow)"/>
  <circle cx="610" cy="190" r="210" fill="none" stroke="#ffffff" stroke-opacity="0.16" stroke-width="2"/>
  <circle cx="610" cy="190" r="150" fill="none" stroke="#ffffff" stroke-opacity="0.13" stroke-width="2"/>
  <circle cx="70" cy="1340" r="250" fill="#2c001e" fill-opacity="0.26"/>
  <circle cx="700" cy="1180" r="110" fill="#ffb37a" fill-opacity="0.18"/>
  <g fill="#ffffff" font-family="DejaVu Sans, sans-serif">
    <circle cx="360" cy="650" r="54" fill="#e95420" stroke="#ffffff" stroke-opacity="0.9" stroke-width="10"/>
    <circle cx="360" cy="650" r="76" fill="none" stroke="#ffffff" stroke-opacity="0.35" stroke-width="6"/>
    <text x="360" y="790" text-anchor="middle" font-size="62" font-weight="bold" letter-spacing="1">UbuntuiOS</text>
    <text x="360" y="838" text-anchor="middle" font-size="23" fill-opacity="0.86">Ubuntu 26.04.1 LTS · LXQt / XFCE · arm64</text>
  </g>
</svg>
SVG
chmod 644 "$ROOT/usr/share/backgrounds/ubuntui-os.svg"
OVERRIDE="$ROOT/usr/share/glib-2.0/schemas/00_mobi.Phosh.gschema.override"
if [ -f "$OVERRIDE" ]; then
  sed -i 's#file:///usr/share/backgrounds/gnome/blobs-d.svg#file:///usr/share/backgrounds/ubuntui-os.svg#g; s#file:///usr/share/backgrounds/gnome/blobs-l.svg#file:///usr/share/backgrounds/ubuntui-os.svg#g; s/^idle-delay=60$/idle-delay=0/' "$OVERRIDE"
  # 这是专用的 Phosh 手机系统，把 [schema:Phosh] 的桌面专属默认值改成全局默认，
  # 这样不依赖 XDG_CURRENT_DESKTOP，也让旧版 x86 主机上的 glib-compile-schemas 能正确应用。
  sed -i 's/^\(\[[^]]*\):Phosh\]$/\1]/' "$OVERRIDE"
fi

# 双桌面由 LightDM 会话选择，不在 /etc/environment 里写死 XDG_CURRENT_DESKTOP=Phosh；
# 同时给所有 X11 会话注入 fcitx5 输入法环境变量（语言本身由 /etc/default/locale / LightDM 控制）。
if [ -f "$ROOT/etc/environment" ]; then
  sed -i '/^XDG_CURRENT_DESKTOP=/d; /^\(LANG\|LANGUAGE\|LC_ALL\|XMODIFIERS\|GTK_IM_MODULE\|QT_IM_MODULE\|SDL_IM_MODULE\)=/d' "$ROOT/etc/environment"
  cat >> "$ROOT/etc/environment" <<'ENVIRON'
XMODIFIERS=@im=fcitx
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
SDL_IM_MODULE=fcitx
ENVIRON
  chmod 644 "$ROOT/etc/environment"
fi

# 显式声明 Kernarium 的触摸屏/键盘，保证 libinput 能识别（以及无 ACL 时的组权限兜底）
cat > "$ROOT/etc/udev/rules.d/59-kernarium-input.rules" <<'RULES'
ACTION=="add|change", SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Kernarium Touchscreen", ENV{ID_INPUT}="1", ENV{ID_INPUT_TOUCHSCREEN}="1", GROUP="input", MODE="0660"
ACTION=="add|change", SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Kernarium Keyboard", ENV{ID_INPUT}="1", ENV{ID_INPUT_KEYBOARD}="1", GROUP="input", MODE="0660"
RULES
chmod 644 "$ROOT/etc/udev/rules.d/59-kernarium-input.rules"

echo "== LXQt / XFCE 双桌面 + LightDM 登录选择"
# LightDM 包只解包、不跑 postinst，手工创建 lightdm 系统账号和目录。
if ! grep -q '^lightdm:' "$ROOT/etc/group"; then
  groupadd -R "$ROOT" --system lightdm
fi
if ! grep -q '^lightdm:' "$ROOT/etc/passwd"; then
  useradd -R "$ROOT" --system --gid lightdm --home-dir /var/lib/lightdm \
    --no-create-home --shell /bin/false lightdm
fi
mkdir -p "$ROOT/var/lib/lightdm" "$ROOT/var/log/lightdm"
LIGHTDM_UID_GID=$(awk -F: '$1=="lightdm"{print $3":"$4}' "$ROOT/etc/passwd")
chown "$LIGHTDM_UID_GID" "$ROOT/var/lib/lightdm" "$ROOT/var/log/lightdm"
chmod 750 "$ROOT/var/lib/lightdm"
for g in video render input audio plugdev; do
  add_group_member "$g" lightdm
done

# lightdm-gtk-greeter 的 postinst 会用 update-alternatives 建这个链接。
if [ -f "$ROOT/usr/share/xgreeters/lightdm-gtk-greeter.desktop" ]; then
  ln -sf lightdm-gtk-greeter.desktop "$ROOT/usr/share/xgreeters/lightdm-greeter.desktop"
fi

# LightDM 只在 xsessions 里列出 LXQt / XFCE，不再显示 Phosh 入口。
rm -f "$ROOT/usr/share/wayland-sessions/phosh.desktop"

mkdir -p "$ROOT/etc/lightdm/lightdm.conf.d" "$ROOT/etc/lightdm/lightdm-gtk-greeter.conf.d" \
  "$ROOT/etc/X11/xorg.conf.d" "$ROOT/etc/X11/Xsession.d"
cat > "$ROOT/etc/lightdm/lightdm.conf.d/50-ubuntui.conf" <<'LDM'
[Seat:*]
greeter-session=lightdm-gtk-greeter
user-session=lxqt
greeter-hide-users=false
greeter-show-manual-login=true
allow-guest=false
LDM
cat > "$ROOT/etc/lightdm/lightdm-gtk-greeter.conf.d/50-ubuntui.conf" <<'GREETER'
[greeter]
theme-name=Adwaita
icon-theme-name=Adwaita
font-name=Noto Sans CJK SC 18
xft-antialias=true
xft-dpi=144
xft-hintstyle=slight
xft-rgba=rgb
background=#2c001e
indicators=~host;~spacer;~language;~session;~clock;~power;
clock-format=%d %b, %H:%M
GREETER

# 去掉 Xorg 的自动休眠/熄屏时间；Virtio-GPU 走内核 modesetting 驱动。
cat > "$ROOT/etc/X11/xorg.conf.d/10-ubuntui.conf" <<'XORG'
Section "ServerFlags"
    Option "BlankTime" "0"
    Option "StandbyTime" "0"
    Option "SuspendTime" "0"
    Option "OffTime" "0"
EndSection
XORG

# iPhone 原生物理分辨率很高（约 460 PPI），Xorg 会把这个 PPI 当成 DPI。
# 若不固定 Xft.dpi，Qt/GTK 会先按 400+ DPI 放大字体，再叠加 QT_SCALE_FACTOR，
# 导致 LXQt 菜单字体暴涨、右侧“喜爱/全部应用”被裁切。
# 这里固定 Xft.dpi=96，再用整数 3× 缩放：1206×2622 → 402×874 逻辑像素
# （等同 iPhone 的 @3x 点尺寸），图标、面板与菜单都能完整落在屏幕内。
mkdir -p "$ROOT/etc/X11/Xresources"
cat > "$ROOT/etc/X11/Xresources/99ubuntui-dpi" <<'DPI'
Xft.dpi: 96
Xcursor.size: 48
DPI
chmod 644 "$ROOT/etc/X11/Xresources/99ubuntui-dpi"

cat > "$ROOT/etc/X11/Xsession.d/99ubuntui-scale" <<'SCALE'
if [ -r "$HOME/.config/ubuntui-scale" ]; then
  . "$HOME/.config/ubuntui-scale"
fi
case "${UBUNTUI_SCALE:-3}" in
  1|2|3|4) ;;
  *) UBUNTUI_SCALE=3 ;;
esac
export QT_SCALE_FACTOR="$UBUNTUI_SCALE"
export QT_AUTO_SCREEN_SCALE_FACTOR=0
export QT_FONT_DPI=96
export GDK_SCALE="$UBUNTUI_SCALE"
export GDK_DPI_SCALE=1
export XMODIFIERS=@im=fcitx
export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
export SDL_IM_MODULE=fcitx
SCALE
chmod 644 "$ROOT/etc/X11/Xsession.d/99ubuntui-scale"

# 运行中可选缩放：ubuntui-scale 2|3|4（写用户配置，注销重登生效）。
cat > "$ROOT/usr/local/bin/ubuntui-scale" <<'SCALECMD'
#!/bin/sh
case "$1" in
  1|2|3|4) ;;
  *)
    echo "用法: ubuntui-scale 1|2|3|4（默认 3；请用 ubuntu 用户执行，不要加 sudo）" >&2
    exit 1
    ;;
esac
mkdir -p "$HOME/.config"
printf 'UBUNTUI_SCALE=%s\n' "$1" > "$HOME/.config/ubuntui-scale"
echo "已设置界面缩放为 ${1}×；注销并重新登录 LXQt / XFCE 后生效。"
SCALECMD
chmod 755 "$ROOT/usr/local/bin/ubuntui-scale"

echo "== 中英双语支持：locale / 字体 / fcitx5 拼音输入法 / 语言切换"
# 生成 en_US.UTF-8 与 zh_CN.UTF-8（真正的 localedef 由 build-ubuntu-img.sh 在 arm64 chroot 里执行）
if [ -f "$ROOT/etc/locale.gen" ]; then
  sed -i -E 's/^#[[:space:]]*(en_US\.UTF-8[[:space:]]+UTF-8)/\1/; s/^#[[:space:]]*(zh_CN\.UTF-8[[:space:]]+UTF-8)/\1/' "$ROOT/etc/locale.gen"
else
  printf 'en_US.UTF-8 UTF-8\nzh_CN.UTF-8 UTF-8\n' > "$ROOT/etc/locale.gen"
fi

# 默认中文界面，英文作为第二语言回退；LightDM 右上角语言菜单可切 English。
cat > "$ROOT/etc/default/locale" <<'LOCALE'
LANG=zh_CN.UTF-8
LANGUAGE=zh_CN:en_US
LOCALE
chmod 644 "$ROOT/etc/default/locale"

# 中文字体优先级：简体中文优先 Noto Sans CJK SC，保留 DejaVu 作为西文字体。
mkdir -p "$ROOT/etc/fonts"
cat > "$ROOT/etc/fonts/local.conf" <<'FONTCONF'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <match target="pattern">
    <test name="lang" compare="contains"><string>zh</string></test>
    <edit name="family" mode="prepend_first" binding="strong"><string>Noto Sans CJK SC</string></edit>
  </match>
  <alias><family>sans-serif</family><prefer><family>DejaVu Sans</family><family>Noto Sans CJK SC</family><family>Noto Color Emoji</family></prefer></alias>
  <alias><family>serif</family><prefer><family>DejaVu Serif</family><family>Noto Serif CJK SC</family></prefer></alias>
  <alias><family>monospace</family><prefer><family>DejaVu Sans Mono</family><family>Noto Sans Mono CJK SC</family></prefer></alias>
</fontconfig>
FONTCONF
chmod 644 "$ROOT/etc/fonts/local.conf"

# fcitx5：处于非激活状态时按英文键盘输入；Ctrl+Space 激活拼音（简体中文），再按一次回到英文。
mkdir -p "$ROOT/etc/xdg/fcitx5" "$ROOT/etc/xdg/autostart"
cat > "$ROOT/etc/xdg/fcitx5/profile" <<'FCITX'
[Groups/0]
Name=Default
Default Layout=us
DefaultIM=pinyin

[Groups/0/Items/0]
Name=keyboard-us
Layout=

[Groups/0/Items/1]
Name=pinyin
Layout=

[GroupOrder]
0=Default
FCITX
chmod 644 "$ROOT/etc/xdg/fcitx5/profile"
cat > "$ROOT/etc/xdg/autostart/ubuntui-fcitx5.desktop" <<'AUTOSTART'
[Desktop Entry]
Type=Application
Name=Fcitx 5
Name[zh_CN]=Fcitx 5 输入法
Comment=Start Fcitx 5 input method (Ctrl+Space switches English / Chinese pinyin)
Exec=fcitx5 -d
OnlyShowIn=LXQt;XFCE;
NoDisplay=true
X-GNOME-Autostart-enabled=true
AUTOSTART
chmod 644 "$ROOT/etc/xdg/autostart/ubuntui-fcitx5.desktop"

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
if [ -n "${U:-}" ] && [ -f "/var/lib/AccountsService/users/$U" ]; then
  sed -i '/^Language=/d' "/var/lib/AccountsService/users/$U"
fi
echo "系统界面语言已切换为 $LOCALE；注销并重新登录后生效。"
LANGSWITCH
chmod 755 "$ROOT/usr/local/bin/ubuntui-language"

echo "== LXQt 首启预配置：跳过窗口管理器欢迎框 + 手机紧凑面板 + 中文字体"
mkdir -p "$ROOT/etc/xdg/lxqt" "$ROOT/etc/skel/.config/lxqt" "$ROOT/home/$U/.config/lxqt"

cat > "$ROOT/etc/xdg/lxqt/session.conf" <<'LXQT_SESSION'
[General]
window_manager=openbox
leave_confirmation=false
LXQT_SESSION

cat > "$ROOT/etc/xdg/lxqt/lxqt.conf" <<'LXQT_MAIN'
[General]
theme=Clearlooks
icon_theme=Adwaita
single_click_activate=false
tool_button_style=ToolButtonTextBesideIcon

[Qt]
style=Fusion
LXQT_MAIN

cat > "$ROOT/etc/xdg/lxqt/panel.conf" <<'LXQT_PANEL'
[General]
panels=panel1

[panel1]
plugins=fancymenu,taskbar,statusnotifier,worldclock
position=Bottom
height=34
iconSize=20
desktop=0

[fancymenu]
type=fancymenu
alignment=Left
filterClear=true
autoSel=true
autoSelDelay=150

[taskbar]
type=taskbar
buttonWidth=64
closeOnMiddleClick=true
groupingEnabled=false

[statusnotifier]
alignment=Right
type=statusnotifier

[worldclock]
type=worldclock
LXQT_PANEL
chmod 644 "$ROOT/etc/xdg/lxqt/session.conf" "$ROOT/etc/xdg/lxqt/lxqt.conf" "$ROOT/etc/xdg/lxqt/panel.conf"

# LXQt::Settings 会优先读用户目录；预置一份到 ubuntu 与 /etc/skel，
# 否则首次进入 LXQt 时 window_manager 为空会弹出宽度超出手机竖屏的 WmSelectDialog。
for d in "$ROOT/home/$U" "$ROOT/etc/skel"; do
  mkdir -p "$d/.config/lxqt"
  cp "$ROOT/etc/xdg/lxqt/session.conf" "$ROOT/etc/xdg/lxqt/lxqt.conf" "$ROOT/etc/xdg/lxqt/panel.conf" "$d/.config/lxqt/"
done
UBUNTU_UID_GID=$(awk -F: -v u="$U" '$1==u{print $3":"$4}' "$ROOT/etc/passwd")
chown -R "$UBUNTU_UID_GID" "$ROOT/home/$U/.config"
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
\033[1;38;2;233;84;32m  ●\033[0m 图形桌面  LightDM 已启动，右上角菜单可选 LXQt / XFCE 会话，也可切换 中文 / English  \033[2m(登录 ubuntu / 密码 123456；点右侧显示器图标切到 framebuffer)\033[0m
\033[1;38;2;233;84;32m  ●\033[0m 中英双语  默认 zh_CN.UTF-8 中文界面；\033[1m sudo ubuntui-language zh|en \033[0m 切换并重新登录  \033[2m(Noto CJK 已内置)\033[0m
\033[1;38;2;233;84;32m  ●\033[0m 中文输入  桌面内按 \033[1mCtrl+Space\033[0m 切换拼音 (fcitx5)；若无反应: ps | grep fcitx5
\033[1;38;2;233;84;32m  ●\033[0m 查看设备  \033[1mvulkaninfo --summary\033[0m | \033[1meglinfo\033[0m | \033[1mes2_info\033[0m | dmesg | grep -i virtio_gpu
\033[1;38;2;233;84;32m  ●\033[0m 屏幕 3D   \033[1msudo glmark2-es2-drm\033[0m | \033[1msudo glmark2-drm\033[0m  \033[2m(tty1 · Ctrl+C 退出)\033[0m
MOTD
printf '%b\n' "$(cat "$ROOT/etc/motd.in")" > "$ROOT/etc/motd"
rm -f "$ROOT/etc/motd.in"
chmod 644 "$ROOT/etc/motd"

printf '%b\n' "\033[1;38;2;233;84;32mUbuntuiOS\033[0m \033[1;38;2;255;255;255mUbuntu 26.04.1 LTS\033[0m \033[2m· arm64 · on iOS\033[0m" "\033[2m\l\033[0m" "" > "$ROOT/etc/issue"
chmod 644 "$ROOT/etc/issue"

echo "== 完成: $ROOT"
