<div align="center">

<img src="Kernarium/Kernarium/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" width="132" alt="UbuntuiOS icon">

# UbuntuiOS

**A complete Ubuntu 26.04.1 LTS desktop in your pocket — dual LXQt / XFCE desktops, Chinese / English UI, Virtio-GPU 3D acceleration and StikDebug JIT, all on a non-jailbroken iPhone / iPad.**

**把完整的 Ubuntu 26.04.1 LTS 桌面装进口袋：LXQt / XFCE 双桌面、中英双语界面与中文输入、Virtio-GPU 3D 加速和 StikDebug JIT，无需越狱，一个 IPA 开箱即用。**

[![build-kernarium-ipa](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions/workflows/build-kernarium-ipa.yml/badge.svg)](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions)
[![License: GPL v2+](https://img.shields.io/badge/License-GPL--2.0--or--later-blue.svg)](LICENSES/)
[![Platform](https://img.shields.io/badge/Platform-iOS%2026%2B%20%7C%20arm64-000000?logo=apple&logoColor=white)](#)
[![Guest OS](https://img.shields.io/badge/Guest-Ubuntu%2026.04.1%20LTS-E95420?logo=ubuntu&logoColor=white)](#)
[![Desktop](https://img.shields.io/badge/Desktop-LXQt%20%7C%20XFCE-1F6F8B)](#)
[![Languages](https://img.shields.io/badge/UI-%E4%B8%AD%E6%96%87%20%7C%20English-1F7A4D)](#)
[![README](https://img.shields.io/badge/README%20by-DeepSeek%20V4.1-6F42C1)](#)

[English](#english) · [中文](#中文) · [日本語](#日本語) · [한국어](#한국어)

<sub>📝 本 README 由 **DeepSeek V4.1** 编写与美化 · README written and polished by **DeepSeek V4.1**</sub>

</div>

---

## English

### Why UbuntuiOS?

> Your iPhone is no longer just a client — it is a full Ubuntu workstation in your pocket.

UbuntuiOS is a fork of [Kernarium](https://github.com/imxieyi/Kernarium) that bundles a ready-to-boot **Ubuntu 26.04.1 LTS (Resolute Raccoon, arm64)** ext4 image inside an iOS app. No jailbreak, no computer, no SSH client required: install the IPA, launch the app, and you are looking at a real Linux desktop on your iPhone or iPad.

- 🖥️ **Two desktops, one login** — LightDM GTK Greeter lets you pick **LXQt** or **XFCE** at login (LXQt is the default), with Xft.dpi pinned to 96 and clean 3× scaling (402×874 logical pixels, like an iPhone @3x grid).
- 🌏 **Chinese / English, first-class** — `zh_CN.UTF-8` is the default locale with `en_US.UTF-8` also generated; Noto CJK fonts, LXQt / XFCE / LightDM Chinese translations, and **fcitx5 + Pinyin** are preinstalled. Switch language at the login screen or with one command.
- 🚀 **Real 3D acceleration** — Bundled Mesa 26.2 Virtio-GPU userspace drivers: virgl for OpenGL 4.6 / GLES 3.2 and Venus for Vulkan 1.4, bridged through Zink and KosmicKrisp to Metal.
- ⚡ **StikDebug JIT** — A JIT handshake with StikDebug prepares executable memory and launches the guest on the JIT engine instead of the slow interpreter.
- 📦 **Battery-included image** — Desktop, fonts, input method, networking, 3D drivers and tools are all built into the bundled ext4 image; no first-boot downloads needed.
- 🔓 **No jailbreak, no Apple developer account** — An unsigned IPA for SideStore / AltStore.

### At a glance

| Item | Value |
|---|---|
| App name | UbuntuiOS (Bundle ID `com.imxieyi.Kernarium`, compatible with upstream) |
| Guest OS | Ubuntu 26.04.1 LTS, arm64, Mainline 6.18 LTS (User-mode Linux) |
| Desktops | LXQt (default) / XFCE via LightDM session menu |
| Languages | Chinese (default) + English UI; fcitx5 Pinyin input |
| Default accounts | `ubuntu` / `123456` (sudo), `root` / `123456` |
| Bundled image | `ubuntu-26.04.1-arm64-kernarium.ext4` — 3.1 GB, ext4 |
| Unsigned IPA | ≈ 828 MB, sideload with SideStore / AltStore |
| Minimum system | iOS 26.0, arm64 real device (iPhone / iPad) |
| License | GPL-2.0-or-later ([`LICENSES/`](LICENSES/)) |

### What's new: desktop + bilingual edition

- **Dual desktop**: `lxqt-core`, `openbox`, `xfce4`, `lightdm`, `lightdm-gtk-greeter`, Xorg and 3× phone scaling (Xft.dpi=96) are installed and configured.
- **Bilingual by default**: `LANG=zh_CN.UTF-8`, `LANGUAGE=zh_CN:en_US`; `en_US.UTF-8` and `zh_CN.UTF-8` locales; Noto Sans / Serif CJK + Noto Color Emoji.
- **Chinese input ready**: fcitx5 autostarts in LXQt / XFCE; press **Ctrl+Space** to toggle Pinyin. GTK3 immodule cache and the Qt6 platform-input plugin are generated during the image build.
- **Language switching**: pick 中文 / English from the LightDM language menu, or run `sudo ubuntui-language zh` / `sudo ubuntui-language en` and log out / back in.
- **Login reliability**: cloud-init is fully masked and `lock_passwd` is turned off so `ubuntu` / `123456` is not locked on first boot.
- **Phosh packages remain in the image**, but the Phosh Wayland session entry is hidden so LightDM only offers the desktop entries.

### Quick start

1. **Install** the IPA with SideStore / AltStore (see below). Keep at least **16 GB** free: a 3.1 GB image plus the writable overlay.
2. **First launch**: the app copies the bundled Ubuntu image to its Documents folder (~3.1 GB). Give it a moment.
3. The app opens on the **real serial console log** (ttyS0). Tap the **display / terminal** floating button to switch to the **framebuffer** — that is where the graphical LightDM login screen appears. The keyboard button toggles the soft keyboard.
4. **At LightDM**: select user `ubuntu` and enter password `123456`. In the top bar, use the **language** indicator for 中文 / English and the **session** indicator to choose **LXQt** or **XFCE** (default: LXQt).
5. **On the desktop**: layout is scaled 3× for phone screens and fits both orientations; rotate to **landscape** for a roomier view. If icons feel too large or small, run `ubuntui-scale 2|3|4` in a terminal and log out/in. Press **Ctrl+Space** to switch between English keyboard and Chinese Pinyin input. LXQt starts with Openbox and a compact phone panel preconfigured — no first-run window-manager wizard.
6. **Network**: systemd-networkd + netplan DHCP over slirp; `ip a` should show an address around `10.0.2.15`. External network access works out of the box.

You can also sign in directly on the serial console (ttyS0) with `ubuntu` / `123456` or `root` / `123456`.

### Download & install

1. Open [Actions](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions) and enter the latest successful `build-kernarium-ipa` run.
2. Download artifact **`Kernarium-unsigned-ipa`**, then extract `Kernarium-unsigned.ipa` and `sha256.txt`.
3. Verify the download: `shasum -a 256 Kernarium-unsigned.ipa`.
4. Open [SideStore](https://sidestore.io) or [AltStore](https://altstore.io) → **My Apps → +** → choose `Kernarium-unsigned.ipa`. A free Apple ID works; signatures expire after 7 days.

### Acceleration

| Area | What UbuntuiOS adds | Details |
|---|---|---|
| CPU JIT | `JitAcceleration.swift` | Ports the Andarium / StikDebug handshake: detect debugger → `kernarium_runtime_loader_prepare_jit` → launch guest with `use_jit = JIT(1)`, otherwise fall back to `GADGETS(2)` |
| Settings UI | Acceleration section | Shows JIT state (off / preparing / active / needsReopen / failed / waitingForDebugger) and offers **Turn on JIT with StikDebug**; `Info.plist` registers the `stikdebug` scheme |
| GPU guest 3D | Mesa 26.2 Virtio-GPU userspace driver | `virtio_gpu_dri.so` (virgl: OpenGL 4.6 / GLES 3.2) + `libvulkan_virtio.so` + `virtio_icd.json` (Vulkan 1.4 Venus); tools: `vulkaninfo`, `eglinfo`, `es2_info`, `glmark2-es2-drm`, `glmark2-drm` |
| Boot speed | Trimmed systemd services | Disabled ModemManager, open-vm-tools, lxd, chrony, udisks2, rsyslog, apport, networkd-wait-online and more; volatile journald; `/dev/dri/renderD*` exposed to the `render` group |

```
guest app → Mesa virtio_gpu (virgl) ─────────┐
                                              ├→ Virtio-GPU → vhost-user → virglrenderer
guest app → Mesa Venus (libvulkan_virtio) ───┘        → Mesa Zink over KosmicKrisp → Metal → UIKit
```

### Enable JIT (CPU acceleration)

Install [StikDebug](https://github.com/straight-tamago/StikDebug) and assign the `universal.js` script to UbuntuiOS once. Then either launch UbuntuiOS from StikDebug, or go to **Settings → Acceleration → Turn on JIT with StikDebug** and wait for attach (polled up to 90 seconds).

| State | Meaning |
|---|---|
| `off` | No debugger detected (or JIT disabled by environment) |
| `preparing` | Preparing executable memory through the debugger |
| `active` | Ready — the **next** guest launch runs on the JIT engine |
| `needsReopen` | Memory was prepared for different guest RAM / vCPU settings; reopen from StikDebug |
| `failed` | Preparation failed; this process falls back to the gadget engine |
| `waitingForDebugger` | StikDebug was launched; waiting for it to attach |

Environment: `UBUNTUIOS_JIT_DEBUGGER=0` forces JIT off; debug builds need `=1` to enable it.

### Verify 3D acceleration

After signing in to Ubuntu:

```bash
vulkaninfo --summary          # should list Virtio / Venus devices
eglinfo                       # should show virtio_gpu / virgl
es2_info                      # GLES version and extensions
dmesg | grep -i virtio_gpu    # kernel-side probe log
ls -l /dev/dri                # should contain card0 and renderD128
```

On-screen benchmark (takes over tty1; press `Ctrl+C` to exit):

```bash
sudo glmark2-es2-drm          # GLES2 / virgl benchmark
sudo glmark2-drm              # desktop OpenGL / virgl benchmark
```

### Notes & known limits

- **Every boot is a fresh Ubuntu**: the bundled `.ext4` is mounted read-only and the writable overlay is rebuilt on each boot, so installed packages and personal files **do not survive a restart**. For persistence, place a prepared ext4 image in the app's Documents and pick it under **Settings → Storage → Root filesystem**.
- **Large image, real device only**: the bundled image is 3.1 GB and JIT requires the StikDebug debugger attach; emulators are not supported.
- **Unsigned IPA**: sideload with SideStore / AltStore; free Apple ID signatures expire after 7 days.
- **Refresh rate**: the Linux guest runs at 60 Hz (120 Hz is for Android guests only).
- **Validation status**: the image contents (locales, fonts, fcitx5, LightDM config and desktop entries) are verified by unpacking the built image; on-device rendering and input behavior can vary by iOS version and device — feedback and issues are welcome.
- Upstream kernel / runtime capabilities (Docker, Wine, extra filesystems, etc.) depend on kernel configuration and memory and have not been individually verified on iPhone.

### Build

GitHub Actions workflow: [`.github/workflows/build-kernarium-ipa.yml`](.github/workflows/build-kernarium-ipa.yml)

| Job | Runner | Purpose |
|---|---|---|
| `boot-base` | `ubuntu-24.04-arm` | Build the aarch64 UML boot base (`boot-base-aarch64`) |
| `ubuntu-rootfs` | `ubuntu-24.04-arm` | Run `tools/rootfs/ubuntu/build-ubuntu-img.sh`: download the official Ubuntu 26.04 arm64 cloud rootfs → download arm64 Mesa / LXQt / XFCE / LightDM / Chinese-language packages → apply `ubuntu-kernarium.sh` → generate locales and caches → `mkfs.ext4` + `resize2fs -M` (`ubuntu-rootfs-img`) |
| `ipa` | `macos-26` | Build kernel, network libs, Apple GPU runtime and app; bundle the ext4 image into `Kernarium.app`; package the unsigned IPA with `sha256.txt` (`Kernarium-unsigned-ipa`) |

The image build script runs on any root-enabled Linux arm64 host:

```bash
sudo tools/rootfs/ubuntu/build-ubuntu-img.sh \
  --work /tmp/ubuntu-rootfs-work \
  --output /tmp/out
# Optional: --rootfs-tar /path/to/ubuntu-26.04-server-cloudimg-arm64-root.tar.xz
```

### Repository layout

```
Kernarium/                 iOS app (SwiftUI) + runtime (C++/CMake), Kernarium.xcodeproj
  Kernarium/               App sources (JitAcceleration.swift, settings, ContentView, assets)
  Runtime/                 Runtime sources and headers
GuestHost/                 Host-side runtime loader (KernariumRuntimeLoader)
kernel/mainline-6.18/      User-mode Linux kernel build
dependencies/              Third-party dependency build scripts
tools/rootfs/ubuntu/       Ubuntu image builder (packages, LightDM, LXQt/XFCE, zh/en, Mesa 3D)
tools/rootfs/boot-ramdisk/ Boot base and verification
docs/                      Architecture and graphics docs + UBUNTUIOS.md
.github/workflows/         CI workflow
```

### Upstream & credits

- [imxieyi/Kernarium](https://github.com/imxieyi/Kernarium) — base runtime and app (GPL-2.0-or-later).
- [Andarium](https://github.com/imxieyi/Kernarium/tree/main/Andarium) — JIT preparation and StikDebug integration reference.
- [StikDebug](https://github.com/straight-tamago/StikDebug) and `universal.js` — iOS debugger and JIT support.
- [KosmicKrisp](https://docs.mesa3d.org/drivers/kosmickrisp.html), [Zink](https://docs.mesa3d.org/drivers/zink.html), Mesa, virglrenderer — GPU translation and virtualization stack.
- Ubuntu 26.04 cloud images — guest rootfs.

> 📝 This README was written and polished by **DeepSeek V4.1**.

---

## 中文

### 为什么是 UbuntuiOS？

> 你的 iPhone 不再只是客户端，而是一台随身的完整 Ubuntu 工作站。

UbuntuiOS 基于 [Kernarium](https://github.com/imxieyi/Kernarium) 运行时改造，把一个可以直接启动的 **Ubuntu 26.04.1 LTS（Resolute Raccoon，arm64）** ext4 镜像内嵌进 iOS App。**无需越狱、无需电脑、无需 SSH 客户端**：装上 IPA，打开 App，就能在 iPhone / iPad 上看到真正的 Linux 桌面。

- 🖥️ **双桌面，登录时任选**：LightDM GTK Greeter 提供 **LXQt** 与 **XFCE** 两个会话（默认 LXQt），固定 `Xft.dpi=96` 并预置 3× 缩放（逻辑分辨率约 402×874，等同 iPhone @3x 点阵），适配手机高分屏。
- 🌏 **中英双语一等公民**：默认 `zh_CN.UTF-8`，同时生成 `en_US.UTF-8`；内置 Noto CJK 中文字体、LXQt / XFCE / LightDM 中文翻译，以及 **fcitx5 + 拼音输入法**。登录界面可切语言，终端也能一键切换。
- 🚀 **真 3D 加速**：内嵌 Mesa 26.2 Virtio-GPU 用户态驱动——virgl 提供 OpenGL 4.6 / GLES 3.2，Venus 提供 Vulkan 1.4，经 Zink 与 KosmicKrisp 转译到 Metal。
- ⚡ **StikDebug JIT**：通过 StikDebug 调试握手准备可执行内存，让 guest 运行在 JIT 引擎上，而不是慢速解释器。
- 📦 **开箱即用镜像**：桌面、字体、输入法、网络、3D 驱动与测试工具全部打进内置 ext4 镜像，首次启动无需联网下载。
- 🔓 **免越狱、免开发者账号**：未签名 IPA，SideStore / AltStore 自签安装。

### 一眼看懂

| 项目 | 值 |
|---|---|
| 应用名 | UbuntuiOS（Bundle ID `com.imxieyi.Kernarium`，兼容原版） |
| 客户机系统 | Ubuntu 26.04.1 LTS，arm64，Mainline 6.18 LTS（User-mode Linux） |
| 桌面环境 | LXQt（默认）/ XFCE，LightDM 登录界面切换 |
| 语言 | 中文（默认）+ 英文界面；fcitx5 拼音输入法 |
| 默认账号 | `ubuntu` / `123456`（可 sudo），`root` / `123456` |
| 内置镜像 | `ubuntu-26.04.1-arm64-kernarium.ext4` — 3.1 GB，ext4 |
| 未签名 IPA | 约 828 MB，SideStore / AltStore 自签安装 |
| 最低系统 | iOS 26.0，arm64 真机（iPhone / iPad） |
| 许可 | GPL-2.0-or-later（[`LICENSES/`](LICENSES/)） |

### 新特性：双桌面 + 中英双语版

- **双桌面**：安装并配置 `lxqt-core`、`openbox`、`xfce4`、`lightdm`、`lightdm-gtk-greeter`、Xorg 与 3× 手机缩放（Xft.dpi=96）。
- **默认中英双语**：`LANG=zh_CN.UTF-8`、`LANGUAGE=zh_CN:en_US`；已生成 `en_US.UTF-8` 与 `zh_CN.UTF-8` locale；内置 Noto Sans / Serif CJK 与 Noto Color Emoji。
- **中文输入开箱可用**：fcitx5 在 LXQt / XFCE 中自动启动，按 **Ctrl+Space** 切换拼音；构建时已刷新 GTK3 immodule 缓存并安装 Qt6 平台输入插件。
- **语言切换**：LightDM 顶部语言菜单选择 中文 / English；或命令行执行 `sudo ubuntui-language zh` / `sudo ubuntui-language en`，注销重新登录后生效。
- **密码登录修复**：彻底屏蔽 cloud-init 并关闭 `lock_passwd`，首启不会再锁死 `ubuntu` / `123456`。
- **保留 Phosh 包但隐藏入口**：Phosh 的 Wayland 会话文件已移除，LightDM 只呈现桌面会话入口。

### 快速上手

1. **安装 IPA**：用 SideStore / AltStore 自签安装（见下）。建议预留 **16 GB 以上**空间（3.1 GB 镜像 + 可写 overlay）。
2. **首次启动**：App 会把内置 Ubuntu 镜像复制到 Documents（约 3.1 GB），稍等片刻。
3. App 默认显示**真实串口启动日志**（ttyS0）。点右侧的**显示器 / 终端**悬浮按钮切到 **framebuffer**，就能看到图形化 LightDM 登录界面；键盘按钮用于呼出 / 收起软键盘。
4. **LightDM 登录**：选择用户 `ubuntu`，输入密码 `123456`。顶部栏的**语言**菜单可切换 中文 / English，**会话**菜单可选 **LXQt** 或 **XFCE**（默认 LXQt）。
5. **进入桌面**：界面已固定 `Xft.dpi=96` 并按 3× 缩放，菜单、面板与图标完整落在屏幕内，竖屏 / **横屏**都能用（横屏视野更宽敞）；如觉得图标过大或过小，终端执行 `ubuntui-scale 2|3|4` 后注销重登；按 **Ctrl+Space** 在英文键盘与中文拼音之间切换。LXQt 已预置 Openbox 与手机紧凑面板，不会再弹首次窗口管理器向导。
6. **网络**：systemd-networkd + netplan 通过 slirp 自动 DHCP；`ip a` 应能看到 `10.0.2.15` 左右的地址，外部网络开箱可用。

也可以直接在串口控制台（ttyS0）用 `ubuntu` / `123456` 或 `root` / `123456` 登录。

### 下载与安装

1. 打开 [Actions](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions)，进入最新一次成功的 `build-kernarium-ipa` 运行。
2. 下载 artifact **`Kernarium-unsigned-ipa`**，解压得到 `Kernarium-unsigned.ipa` 与 `sha256.txt`。
3. 校验：`shasum -a 256 Kernarium-unsigned.ipa`。
4. 在 iPhone / iPad 打开 [SideStore](https://sidestore.io) 或 [AltStore](https://altstore.io) → **我的 App → +** → 选择 `Kernarium-unsigned.ipa`。免费 Apple ID 即可，签名 7 天后需续签。

### 加速特性

| 方向 | 改动 | 说明 |
|---|---|---|
| CPU JIT | `JitAcceleration.swift` | 移植 Andarium / StikDebug 握手：检测调试器 → `kernarium_runtime_loader_prepare_jit` → 启动 guest 时传 `use_jit = JIT(1)`，否则回退 `GADGETS(2)` |
| 设置界面 | Acceleration 区块 | 显示 JIT 状态（off / preparing / active / needsReopen / failed / waitingForDebugger），提供 **Turn on JIT with StikDebug** 按钮；`Info.plist` 注册 `stikdebug` scheme |
| GPU 3D | Mesa 26.2 Virtio-GPU 用户态驱动 | `virtio_gpu_dri.so`（virgl：OpenGL 4.6 / GLES 3.2）+ `libvulkan_virtio.so` + `virtio_icd.json`（Vulkan 1.4 Venus）；工具：`vulkaninfo`、`eglinfo`、`es2_info`、`glmark2-es2-drm`、`glmark2-drm` |
| 启动速度 | 精简 systemd 服务 | 屏蔽 ModemManager、open-vm-tools、lxd、chrony、udisks2、rsyslog、apport、networkd-wait-online 等；journald 只写内存；`/dev/dri/renderD*` 对 `render` 组开放 |

```
guest app → Mesa virtio_gpu (virgl) ─────────┐
                                              ├→ Virtio-GPU → vhost-user → virglrenderer
guest app → Mesa Venus (libvulkan_virtio) ───┘        → Mesa Zink over KosmicKrisp → Metal → UIKit
```

### 启用 JIT（CPU 加速）

安装 [StikDebug](https://github.com/straight-tamago/StikDebug)，并给 UbuntuiOS 分配一次 `universal.js` 脚本。之后任选其一：

- 从 StikDebug 启动 UbuntuiOS；
- 或进入 **设置 → Acceleration → Turn on JIT with StikDebug**，等待附加完成（最长轮询 90 秒）。

| 状态 | 含义 |
|---|---|
| `off` | 未检测到调试器（或环境变量禁用） |
| `preparing` | 正在通过调试器准备可执行内存 |
| `active` | 已就绪，**下一次**启动 guest 时使用 JIT 引擎 |
| `needsReopen` | 已按另一组 RAM / vCPU 设置准备内存，需从 StikDebug 重新打开 App |
| `failed` | 准备失败，本次进程回退 gadget 解释器 |
| `waitingForDebugger` | 已拉起 StikDebug，等待其附加 |

环境变量：`UBUNTUIOS_JIT_DEBUGGER=0` 强制关闭 JIT；Debug 构建需设为 `=1` 才启用。

### 验证 3D 加速

登录 Ubuntu 后执行：

```bash
vulkaninfo --summary          # 应列出 Virtio / Venus 设备
eglinfo                       # 应显示 virtio_gpu / virgl
es2_info                      # GLES 版本与扩展
dmesg | grep -i virtio_gpu    # 内核侧 virtio-gpu 探测日志
ls -l /dev/dri                # 应有 card0 与 renderD128
```

屏幕 3D 实测（tty1 全屏接管，`Ctrl+C` 退出）：

```bash
sudo glmark2-es2-drm          # GLES2 / virgl 基准测试
sudo glmark2-drm              # 桌面 OpenGL / virgl 基准测试
```

### 注意事项与已知限制

- **每次启动都是全新的 Ubuntu**：内置 `.ext4` 以只读方式挂载，可写 overlay 每次启动都在临时目录重建，安装的软件与创建的文件**不会跨重启保留**。需要持久化时，可把准备好的 ext4 镜像放进 App 的 Documents，并在 **设置 → Storage → Root filesystem** 中选择。
- **镜像较大且仅支持真机**：内置镜像 3.1 GB；JIT 依赖 StikDebug 调试器附加，模拟器不支持。
- **未签名 IPA**：需使用 SideStore / AltStore 自签，免费 Apple ID 签名 7 天过期。
- **刷新率**：Linux guest 固定 60 Hz（120 Hz 仅对 Android guest 开放）。
- **验证状态**：镜像内容（locale、字体、fcitx5、LightDM 配置、桌面会话入口）已通过解包构建产物核验；不同 iOS 版本与真机上的图形显示、输入体验可能差异，欢迎反馈 Issue。
- 原版内核 / 运行时能力（Docker、Wine、额外文件系统等）取决于内核配置与内存，尚未在 iPhone 上逐一验证。

### 构建

GitHub Actions 工作流：[`.github/workflows/build-kernarium-ipa.yml`](.github/workflows/build-kernarium-ipa.yml)

| Job | Runner | 作用 |
|---|---|---|
| `boot-base` | `ubuntu-24.04-arm` | 构建 aarch64 UML boot base（`boot-base-aarch64`） |
| `ubuntu-rootfs` | `ubuntu-24.04-arm` | 跑 `tools/rootfs/ubuntu/build-ubuntu-img.sh`：下载官方 Ubuntu 26.04 arm64 cloud rootfs → 下载 arm64 的 Mesa / LXQt / XFCE / LightDM / 中文语言包 → 应用 `ubuntu-kernarium.sh` → 生成 locale 与各类缓存 → `mkfs.ext4` + `resize2fs -M`（`ubuntu-rootfs-img`） |
| `ipa` | `macos-26` | 编译内核、网络库、Apple GPU 运行时与 App；将 ext4 镜像打进 `Kernarium.app`；打包未签名 IPA 和 `sha256.txt`（`Kernarium-unsigned-ipa`） |

镜像构建脚本可在任意有 root 权限的 Linux arm64 主机运行：

```bash
sudo tools/rootfs/ubuntu/build-ubuntu-img.sh \
  --work /tmp/ubuntu-rootfs-work \
  --output /tmp/out
# 可选：--rootfs-tar /path/to/ubuntu-26.04-server-cloudimg-arm64-root.tar.xz
```

### 目录结构

```
Kernarium/                 iOS App（SwiftUI）+ 运行时（C++/CMake），Kernarium.xcodeproj
  Kernarium/               App 源码（JitAcceleration.swift、设置页、ContentView、资源）
  Runtime/                 运行时源码与头文件
GuestHost/                 主机层运行时加载器（KernariumRuntimeLoader）
kernel/mainline-6.18/      User-mode Linux 内核构建
dependencies/              第三方依赖构建脚本
tools/rootfs/ubuntu/       Ubuntu 镜像构建（软件包、LightDM、LXQt/XFCE、中英双语、Mesa 3D）
tools/rootfs/boot-ramdisk/ boot base 与校验
docs/                      架构 / 图形文档 + UBUNTUIOS.md
.github/workflows/         CI 工作流
```

### 上游与致谢

- [imxieyi/Kernarium](https://github.com/imxieyi/Kernarium)：基础运行时与 App（GPL-2.0-or-later）。
- [Andarium](https://github.com/imxieyi/Kernarium/tree/main/Andarium)：JIT 准备与 StikDebug 集成参考。
- [StikDebug](https://github.com/straight-tamago/StikDebug) 与 `universal.js`：iOS 调试器与 JIT 支持。
- [KosmicKrisp](https://docs.mesa3d.org/drivers/kosmickrisp.html)、[Zink](https://docs.mesa3d.org/drivers/zink.html)、Mesa、virglrenderer：GPU 翻译与虚拟化栈。
- Ubuntu 26.04 cloud images：guest rootfs。

> 📝 本 README 由 **DeepSeek V4.1** 编写与美化。

---

## 日本語

### UbuntuiOS とは？

> iPhone を、ポケットに入る完全な Ubuntu ワークステーションに。

UbuntuiOS は [Kernarium](https://github.com/imxieyi/Kernarium) をベースに改造した iOS アプリです。**Ubuntu 26.04.1 LTS（Resolute Raccoon, arm64）** の ext4 イメージをアプリに内蔵し、脱獄なし・PC なしで本物の Linux デスクトップを iPhone / iPad で動かせます。

- 🖥️ **2 つのデスクトップ**：LightDM のログイン画面で **LXQt** または **XFCE** を選択（既定は LXQt）。Xft.dpi=96 固定＋3× スケーリング対応。
- 🌏 **中国語 / 英語のバイリンガル**：既定は `zh_CN.UTF-8`、`en_US.UTF-8` も生成。Noto CJK フォント、LXQt / XFCE / LightDM の中国語翻訳、**fcitx5 + 拼音入力**を内蔵。ログイン画面の言語メニューまたは `sudo ubuntui-language zh|en` で切替。
- 🚀 **本物の 3D 加速**：Mesa 26.2 Virtio-GPU ユーザードライバ（virgl: OpenGL 4.6 / GLES 3.2、Venus: Vulkan 1.4）を同梱。Zink + KosmicKrisp 経由で Metal へ。
- ⚡ **StikDebug JIT**：StikDebug と連携して実行可能メモリを準備し、JIT エンジンで guest を起動。
- 📦 **すぐ使える同梱イメージ**：デスクトップ、フォント、入力メソッド、3D ドライバ、ネットワーク設定を ext4 イメージに同梱。
- 🔓 **脱獄不要**：未署名 IPA を SideStore / AltStore でインストール。

### 概要

| 項目 | 値 |
|---|---|
| アプリ名 | UbuntuiOS（Bundle ID `com.imxieyi.Kernarium`） |
| ゲスト OS | Ubuntu 26.04.1 LTS, arm64, Mainline 6.18 LTS（User-mode Linux） |
| デスクトップ | LXQt（既定）/ XFCE（LightDM のセッションメニュー） |
| 言語 | 中国語（既定）+ 英語 UI、fcitx5 拼音入力 |
| 既定アカウント | `ubuntu` / `123456`（sudo）、`root` / `123456` |
| 同梱イメージ | `ubuntu-26.04.1-arm64-kernarium.ext4` — 3.1 GB |
| 未署名 IPA | 約 828 MB |
| 対応環境 | iOS 26.0 以降、arm64 実機（iPhone / iPad） |
| ライセンス | GPL-2.0-or-later |

### クイックスタート

1. SideStore / AltStore で IPA をインストール（空き容量 16 GB 以上を推奨）。
2. 初回起動で内蔵 Ubuntu イメージ（約 3.1 GB）が Documents にコピーされます。
3. 起動直後は**シリアルログ（ttyS0）**表示。右側の**ディスプレイ / ターミナル**ボタンで framebuffer に切り替えると、LightDM のグラフィカルログイン画面が表示されます。
4. ユーザー `ubuntu`、パスワード `123456` でログイン。上部の言語メニューで 中文 / English、セッションメニューで **LXQt / XFCE** を選択できます。
5. デスクトップでは **Ctrl+Space** で英語キーボードと中国語拼音入力を切り替え。
6. ネットワークは systemd-networkd + netplan の自動 DHCP（slirp）で利用可能。

### JIT を有効化

[StikDebug](https://github.com/straight-tamago/StikDebug) をインストールし、`universal.js` を UbuntuiOS に割り当てます。StikDebug から起動するか、**設定 → Acceleration → Turn on JIT with StikDebug** を実行してください。

### 主な制限

- 起動ごとに新しい Ubuntu（overlay は再作成され、ファイルやインストールしたパッケージは再起動で消えます）。
- 実機専用、未署名 IPA（無料 Apple ID は 7 日で失効）、Linux guest は 60 Hz 固定。
- イメージ内容はビルド成果物の展開で検証済みですが、実機での表示・入力は iOS バージョンや端末により異なる場合があります。

### 謝辞

[imxieyi/Kernarium](https://github.com/imxieyi/Kernarium)、Andarium、StikDebug、Mesa / virglrenderer / Zink / KosmicKrisp、Ubuntu 26.04 cloud images に感謝します。

> 📝 この README は **DeepSeek V4.1** が作成・美化しました。

---

## 한국어

### UbuntuiOS 소개

> 주머니 속의 완전한 Ubuntu 워크스테이션으로 iPhone을 바꿔 보세요.

UbuntuiOS는 [Kernarium](https://github.com/imxieyi/Kernarium)을 기반으로 한 iOS 포트입니다. **Ubuntu 26.04.1 LTS(Resolute Raccoon, arm64)** ext4 이미지를 앱에 내장해, 탈옥이나 PC 없이도 iPhone / iPad에서 진짜 Linux 데스크톱을 사용할 수 있습니다.

- 🖥️ **듀얼 데스크톱** — LightDM 로그인 화면에서 **LXQt**(기본) 또는 **XFCE** 선택, Xft.dpi=96 고정 + 3× 스케일링 지원.
- 🌏 **중국어 / 영어 지원** — 기본 로케일 `zh_CN.UTF-8`, `en_US.UTF-8`도 생성. Noto CJK 글꼴, LXQt / XFCE / LightDM 중국어 번역, **fcitx5 + 병음 입력기** 내장. 로그인 화면 언어 메뉴 또는 `sudo ubuntui-language zh|en`으로 전환.
- 🚀 **진짜 3D 가속** — Mesa 26.2 Virtio-GPU 사용자 드라이버(virgl: OpenGL 4.6 / GLES 3.2, Venus: Vulkan 1.4)를 내장하고 Zink + KosmicKrisp를 거쳐 Metal로 변환.
- ⚡ **StikDebug JIT** — StikDebug 핸드셰이크로 실행 가능 메모리를 준비해 JIT 엔진으로 guest를 실행.
- 📦 **올인원 이미지** — 데스크톱, 글꼴, 입력기, 3D 드라이버, 네트워크 설정을 ext4 이미지에 모두 포함.
- 🔓 **탈옥 불필요** — 미서명 IPA를 SideStore / AltStore로 설치.

### 한눈에 보기

| 항목 | 값 |
|---|---|
| 앱 이름 | UbuntuiOS (Bundle ID `com.imxieyi.Kernarium`) |
| 게스트 OS | Ubuntu 26.04.1 LTS, arm64, Mainline 6.18 LTS (User-mode Linux) |
| 데스크톱 | LXQt(기본) / XFCE (LightDM 세션 메뉴) |
| 언어 | 중국어(기본) + 영어 UI, fcitx5 병음 입력기 |
| 기본 계정 | `ubuntu` / `123456` (sudo), `root` / `123456` |
| 내장 이미지 | `ubuntu-26.04.1-arm64-kernarium.ext4` — 3.1 GB |
| 미서명 IPA | 약 828 MB |
| 최소 시스템 | iOS 26.0, arm64 실기기(iPhone / iPad) |
| 라이선스 | GPL-2.0-or-later |

### 빠른 시작

1. SideStore / AltStore로 IPA 설치(여유 공간 16 GB 이상 권장).
2. 첫 실행 시 내장 Ubuntu 이미지(약 3.1 GB)가 Documents로 복사됩니다.
3. 처음에는 **시리얼 로그(ttyS0)**가 보입니다. 오른쪽 **디스플레이 / 터미널** 버튼을 눌러 framebuffer로 전환하면 LightDM 그래픽 로그인 화면이 나타납니다.
4. 사용자 `ubuntu`, 비밀번호 `123456`으로 로그인. 상단 언어 메뉴에서 中文 / English, 세션 메뉴에서 **LXQt / XFCE**를 선택합니다.
5. 데스크톱에서 **Ctrl+Space**로 영어 키보드와 중국어 병음 입력을 전환합니다.
6. 네트워크는 systemd-networkd + netplan 자동 DHCP(slirp)로 바로 사용할 수 있습니다.

### JIT 활성화

[StikDebug](https://github.com/straight-tamago/StikDebug)를 설치하고 `universal.js`를 UbuntuiOS에 한 번 할당한 뒤, StikDebug에서 실행하거나 **설정 → Acceleration → Turn on JIT with StikDebug**를 누릅니다.

### 알려진 제한

- 부팅할 때마다 새 Ubuntu가 시작됩니다(overlay가 재생성되어 설치한 패키지와 파일은 재부팅 후 유지되지 않음).
- 실기기 전용, 미서명 IPA(무료 Apple ID는 7일 후 만료), Linux guest는 60 Hz 고정.
- 이미지 내용은 빌드 산출물을 풀어 검증했으며, 실제 기기 표시와 입력은 iOS 버전 및 기기에 따라 다를 수 있습니다.

### 감사

[imxieyi/Kernarium](https://github.com/imxieyi/Kernarium), Andarium, StikDebug, Mesa / virglrenderer / Zink / KosmicKrisp, Ubuntu 26.04 cloud images에 감사드립니다.

> 📝 이 README는 **DeepSeek V4.1**이 작성하고 다듬었습니다.