<div align="center">

<img src="Kernarium/Kernarium/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" width="132" alt="UbuntuiOS icon">

# UbuntuiOS

**A complete Ubuntu 26.04.1 LTS GNOME desktop in your pocket — GNOME 50 on Wayland, Chinese / English UI with IBus Pinyin, Virtio-GPU 3D acceleration and StikDebug JIT, on a non-jailbroken iPhone / iPad.**

**把完整的 Ubuntu 26.04.1 LTS GNOME 桌面装进口袋：GNOME 50 / Wayland、中英双语界面与 IBus 拼音、Virtio-GPU 3D 加速和 StikDebug JIT，无需越狱，一个 IPA 开箱即用。**

[![Download latest IPA](https://img.shields.io/badge/Download%20build%205%20IPA-1.32%20GiB-2ea043?style=for-the-badge&logo=github&logoColor=white)](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/tag/v1.0.3-build5-firefox)
[![Latest Release](https://img.shields.io/badge/Release-v1.0.3--build5--firefox-0969da?logo=github)](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/tag/v1.0.3-build5-firefox)
[![License: GPL v2+](https://img.shields.io/badge/License-GPL--2.0--or--later-blue.svg)](LICENSES/)
[![Platform](https://img.shields.io/badge/Platform-iOS%2026%2B%20%7C%20arm64-000000?logo=apple&logoColor=white)](#)
[![Guest OS](https://img.shields.io/badge/Guest-Ubuntu%2026.04.1%20LTS-E95420?logo=ubuntu&logoColor=white)](#)
[![Desktop](https://img.shields.io/badge/Desktop-GNOME%2050%20%7C%20Wayland-6A5ACD)](#)
[![Languages](https://img.shields.io/badge/UI-%E4%B8%AD%E6%96%87%20%7C%20English-1F7A4D)](#)
[![README](https://img.shields.io/badge/README%20by-DeepSeek%20V4.1-6F42C1)](#)

[English](#english) · [中文](#中文) · [日本語](#日本語) · [한국어](#한국어)

<sub>📝 本 README 由 **DeepSeek V4.1** 编写与美化 · README written and polished by **DeepSeek V4.1**</sub>

</div>

---

## English

### Why UbuntuiOS?

Your iPhone is not just a client — it can be a full Ubuntu workstation in your pocket.

UbuntuiOS is built on the [Kernarium](https://github.com/imxieyi/Kernarium) runtime. It embeds a bootable **Ubuntu 26.04.1 LTS (arm64)** ext4 image inside an iOS app. **No jailbreak, no computer, no SSH client required**: install the IPA, open the app, and boot a real Linux desktop on iPhone / iPad.

- **Standard Ubuntu desktop**: **GNOME 50 on Wayland**, GDM3 login screen and Yaru theme — not a lightweight substitute.
- **Chinese / English out of the box**: `zh_CN.UTF-8` and `en_US.UTF-8` locales, Noto CJK fonts, GNOME translations and **IBus + libpinyin** Chinese input.
- **iPhone-friendly display**: GDM and the user session are locked to **1× GNOME scaling** with no animations; the app's **Retina mode** (default on) renders a 2×, **804×1556** logical desktop and lets the display scale it to fill the panel — crisp and much lighter on the virtual GPU.
- **Real 3D acceleration**: Mesa 26.2 Virtio-GPU userspace drivers — virgl for OpenGL 4.6 / GLES 3.2, and Vulkan 1.4 Venus via Zink + KosmicKrisp to Metal.
- **StikDebug JIT**: optionally prepare executable memory through StikDebug so the guest runs on the JIT engine instead of the slow gadget interpreter.
- **Built-in apps**: Firefox (Mozilla official Linux arm64 zh-CN build), LibreOffice Writer / Calc / Impress, VLC and the GNOME app suite are preinstalled in the image. The first time the app opens, a welcome alert introduces the project as an open-source repository built by AUGUS and its AI partner, with a link to the repository.
- **Self-contained image**: desktop, fonts, input method, networking, 3D drivers and test tools are all inside the bundled ext4 image; no downloads are needed on first boot.

### At a glance

| Item | Value |
|---|---|
| Platform | iPhone / iPad, arm64, **iOS / iPadOS 26.0 or newer** |
| Guest OS | Ubuntu 26.04.1 LTS arm64 |
| Desktop | **GNOME 50 (Wayland) + GDM3 + Yaru** |
| Login | user `ubuntu`, password `123456`; `root` password `123456` |
| Display | GNOME 1× scaling; **Retina mode (2×, 804×1556)** default on, toggle in Settings |
| Input | English + IBus libpinyin Chinese; software keyboard in the app |
| GPU | Virtio-GPU: virgl (OpenGL 4.6 / GLES 3.2) + Venus Vulkan 1.4 → Zink / KosmicKrisp → Metal |
| CPU | arm64 interpreter by default; JIT via StikDebug (`universal.js`) |
| Image | ext4 rootfs 3.3 GB; writable overlay is recreated on every boot |
| Latest release | **v1.0.3-build5-firefox** — complete IPA, 1.32 GiB (1,415,235,081 bytes) |

### Download & install

> **Download the complete build 5 IPA (Firefox + LibreOffice + VLC):**
> [`UbuntuiOS-1.0.3-build5-firefox.ipa`](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/download/v1.0.3-build5-firefox/UbuntuiOS-1.0.3-build5-firefox.ipa) · [Releases page](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/tag/v1.0.3-build5-firefox)

1. Download the file above (about **1.32 GiB / 1.4 GB**).
2. Verify (optional but recommended):
   ```bash
   shasum -a 256 UbuntuiOS-1.0.3-build5-firefox.ipa
   # 89183891f04ce9aab9fe1600786fd06c5aa312c2792651c0b4f97b3c5ae6fbd5
   ```
3. Open [SideStore](https://sidestore.io) or [AltStore](https://altstore.io) → **My Apps → +** → choose the IPA. A free Apple ID works; free signatures expire after 7 days.
4. Free at least **16 GB** of storage on the device. On first launch the app copies the bundled rootfs (~3.3 GB) into its Documents folder and creates an 8 GiB writable overlay.

**Do not download `v1.0.2-build3-lite` (48 MB) if you want the desktop fix** — it is an App-only update from before the GNOME fix and does not contain the repaired rootfs. Build 4 automatically replaces an older rootfs on first launch (its build token changes from `1.0.2-3` to `1.0.2-4`).

### Quick start

1. **Install** the IPA with SideStore / AltStore and open it. Wait for the first-launch rootfs copy and initialization.
2. **Switch to the graphical display**: the app provides two views — **serial console (`ttyS0`)** and **framebuffer**. Use the right-side floating **display / terminal** button to switch to the framebuffer; the **GDM3 login screen** appears there. The keyboard button toggles the soft keyboard.
3. **Sign in**: on the GDM login screen choose **`ubuntu`** and enter **`123456`**. You can also log in on the serial console as `ubuntu` / `123456` or `root` / `123456`.
4. **Desktop**: you are now in **GNOME 50 on Wayland**. Chinese is the default UI language; use the top-bar input menu for English / IBus Pinyin. For a sharper or lighter display, toggle **Settings → Retina mode (2x, 804x1556)** in the app (default: on).
5. **Network**: systemd-networkd + netplan DHCP over slirp works out of the box; `ip a` should show an address around `10.0.2.15`.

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

### What build 4 fixes

- Restores the two `update-alternatives` links that `gnome-shell-common` / `yaru-theme-gnome-shell` postinst normally create: `gdm-theme.gresource` and `gdm-icons.gresource`. Without them the GDM greeter exited during JS startup, leaving a black screen.
- Removes the invalid `monitors.xml` files (Mutter rejected them as incomplete) and locks GDM / user sessions to GNOME 1× scaling.
- Rebuilds the GDM greeter dconf database (`/var/lib/gdm3/greeter-dconf-defaults`) and pre-generates the fontconfig cache.

The repaired GDM greeter was verified with a headless `gnome-shell --mode=gdm` run in a chroot; real-device rendering and input can still vary by iOS version and device — issues and feedback are welcome.

### Notes & known limits

- **Every boot is a fresh Ubuntu**: the bundled `.ext4` is mounted read-only and the writable overlay is rebuilt on each boot, so installed packages and personal files **do not survive a restart**. For persistence, place a prepared ext4 image in the app's Documents and pick it under **Settings → Storage → Root filesystem**.
- **Large image, real device only**: the bundled rootfs is 3.3 GB; JIT requires the StikDebug debugger attach; emulators are not supported.
- **Unsigned IPA**: sideload with SideStore / AltStore; free Apple ID signatures expire after 7 days.
- **iOS 26+**: the app deployment target is iOS / iPadOS 26.0 on arm64.
- **Refresh rate**: the Linux guest runs at 60 Hz.
- **Retina mode**: default on (2×, 804×1556). Turn it off in Settings if you prefer the native-point mode or hit rendering problems.
- **KVM inside the Linux guest is not supported**: UbuntuiOS runs Ubuntu through User-Mode Linux on iOS (user space, no EL2 / `/dev/kvm`). Docker containers can run, but nested KVM acceleration cannot; QEMU inside the guest would have to use TCG software emulation and is slow.
- Upstream kernel / runtime capabilities (Docker, Wine, extra filesystems, etc.) depend on kernel configuration and memory and have not been individually verified on iPhone.

### Build

> **Source note:** the current public **GNOME 50 build 4** is distributed through [Releases](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases). `main` also carries the legacy LXQt / XFCE rootfs scripts; GNOME / GDM3 scripts and Retina-mode app changes live on the `ubuntu-desktop-gnome` branch. In December 2026 `main` was synced with upstream Kernarium `4c56c337` (newer CPU JIT / gadget and Virtio-GPU / Virgl / Venus updates), while keeping the UbuntuiOS rootfs and packaging changes; a build from this synced `main` must still be produced by CI before it is published as a Release.

GitHub Actions workflow: [`.github/workflows/build-kernarium-ipa.yml`](.github/workflows/build-kernarium-ipa.yml)

| Job | Runner | Purpose |
|---|---|---|
| `boot-base` | `ubuntu-24.04-arm` | Build the aarch64 UML boot base (`boot-base-aarch64`) |
| `ubuntu-rootfs` | `ubuntu-24.04-arm` | Run `tools/rootfs/ubuntu/build-ubuntu-img.sh` to build the Ubuntu arm64 ext4 rootfs (`ubuntu-rootfs-img`) |
| `ipa` | `macos-26` | Build kernel, network libs, Apple GPU runtime and app; bundle the ext4 image into `Kernarium.app`; package the unsigned IPA (`Kernarium-unsigned-ipa`) |

On a root-enabled Linux arm64 host:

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
tools/rootfs/ubuntu/       Ubuntu image builder (packages, GDM3 / GNOME on the GNOME branch, zh/en, Mesa 3D)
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

UbuntuiOS 基于 [Kernarium](https://github.com/imxieyi/Kernarium) 运行时改造，把一个可以直接启动的 **Ubuntu 26.04.1 LTS（arm64）** ext4 镜像内嵌进 iOS App。**无需越狱、无需电脑、无需 SSH 客户端**：装上 IPA，打开 App，就能在 iPhone / iPad 上看到真正的 Linux 桌面。

- **内置常用应用**：镜像预装 Firefox（Mozilla 官方 Linux arm64 中文版）、LibreOffice Writer / Calc / Impress、VLC 以及 GNOME 全家桶；应用首次启动会弹出欢迎提示，说明这是由 AUGUS 与它的 AI 伙伴缔造的开源仓库项目，并给 GitHub 仓库链接。
- **标准 Ubuntu 桌面**：**GNOME 50 / Wayland**、GDM3 登录界面与 Yaru 主题，不是简化桌面替代品。
- **中英双语开箱即用**：`zh_CN.UTF-8` 与 `en_US.UTF-8` locale、Noto CJK 字体、GNOME 中文翻译，以及 **IBus + libpinyin** 拼音输入法。
- **为手机屏优化**：GDM 与用户会话固定 **GNOME 1× 缩放**并关闭动画；App 的 **Retina mode**（默认开启）以 2× 渲染 **804×1556** 逻辑桌面，再由屏幕放大铺满，清晰且显著降低虚拟 GPU 负担。
- **真 3D 加速**：Mesa 26.2 Virtio-GPU 用户态驱动——virgl 提供 OpenGL 4.6 / GLES 3.2，Vulkan 1.4 Venus 经 Zink 与 KosmicKrisp 转译到 Metal。
- **StikDebug JIT**：可选通过 StikDebug 准备可执行内存，让 guest 运行在 JIT 引擎上，而不是慢速解释器。
- **开箱即用镜像**：桌面、字体、输入法、网络、3D 驱动与测试工具全部打进内置 ext4 镜像，首次启动无需联网下载。

### 一眼看懂

| 项目 | 值 |
|---|---|
| 平台 | iPhone / iPad，arm64，**iOS / iPadOS 26.0 及以上** |
| 客户机系统 | Ubuntu 26.04.1 LTS arm64 |
| 桌面 | **GNOME 50（Wayland）+ GDM3 + Yaru** |
| 登录 | 用户 `ubuntu`，密码 `123456`；`root` 密码也是 `123456` |
| 显示 | GNOME 1× 缩放；**Retina mode（2×，804×1556）默认开启**，可在 App 设置中切换 |
| 输入 | 中文 / English；IBus 拼音；App 内软键盘 |
| GPU | Virtio-GPU：virgl（OpenGL 4.6 / GLES 3.2）+ Venus Vulkan 1.4 → Zink / KosmicKrisp → Metal |
| CPU | 默认 arm64 解释器；可通过 StikDebug（`universal.js`）启用 JIT |
| 镜像 | ext4 rootfs 3.3 GB；可写 overlay 每次启动重建 |
| 当前版本 | **v1.0.2-build4-gnome-fix** 完整版，1.02 GiB（1,097,968,066 字节） |

### 下载与安装

> **直接下载 build 4 完整修复版：**
> [`UbuntuiOS-1.0.2-build4-gnome-fix.ipa`](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/download/v1.0.2-build4-gnome-fix/UbuntuiOS-1.0.2-build4-gnome-fix.ipa) · [Releases 页面](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/tag/v1.0.2-build4-gnome-fix)

1. 下载上面的 IPA（约 **1.02 GiB / 1.1 GB**）。
2. 校验（可选但推荐）：
   ```bash
   shasum -a 256 UbuntuiOS-1.0.2-build4-gnome-fix.ipa
   # b6f420d5051881e09d511ee21f8fc782b9dee17ebb0e5e63bc4e6441695e0fdf
   ```
3. 在 iPhone / iPad 打开 [SideStore](https://sidestore.io) 或 [AltStore](https://altstore.io) → **我的 App → +** → 选择该 IPA。免费 Apple ID 即可，签名 7 天后需续签。
4. 设备至少预留 **16 GB** 空间。首次启动时 App 会把内置 rootfs（约 3.3 GB）复制到 Documents，并创建 8 GiB 可写 overlay。

**如果是为了修桌面黑屏，不要下载 `v1.0.2-build3-lite`（48 MB）**：那是修复前的纯 App 更新包，不含修好的 rootfs。build 4 首次启动会自动把旧 rootfs 替换掉（版本令牌从 `1.0.2-3` 变为 `1.0.2-4`），无需手动删除旧镜像。

### 快速上手

1. **安装**：用 SideStore / AltStore 安装 IPA 并打开，等待首次复制 rootfs 和初始化完成。
2. **切到图形画面**：App 提供 **串口控制台（ttyS0）** 与 **framebuffer** 两种视图，点右侧悬浮的 **显示器 / 终端** 按钮切换到 framebuffer，即可看到 **GDM3 登录界面**；键盘按钮用于呼出 / 收起软键盘。
3. **登录**：在 GDM 界面选择 **`ubuntu`**，输入 **`123456`**；也可以在串口控制台用 `ubuntu` / `123456` 或 `root` / `123456` 登录。
4. **进入桌面**：此时已是 **GNOME 50 / Wayland**，默认中文界面；在顶部栏输入法菜单切换 English / IBus 拼音。如果觉得画面太清晰导致卡顿或相反，可在 App 设置中切换 **Settings → Retina mode (2x, 804x1556)**（默认开启）。
5. **网络**：systemd-networkd + netplan 通过 slirp 自动 DHCP；`ip a` 应能看到 `10.0.2.15` 左右的地址，外部网络开箱可用。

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

### build 4 修复了什么

- 补齐 `gnome-shell-common` / `yaru-theme-gnome-shell` 的 postinst 本应通过 `update-alternatives` 建立的两个链接：`gdm-theme.gresource` 与 `gdm-icons.gresource`。缺这两个链接时 GDM greeter 启动即因 JS 错误退出，表现就是一直黑屏。
- 删除缺少 `<mode>` 的无效 `monitors.xml`（Mutter 会判定 `Monitor config incomplete` 并忽略），把 GDM 与用户会话统一锁到 GNOME 1× 缩放。
- 重新生成 GDM greeter 的 dconf 数据库（`/var/lib/gdm3/greeter-dconf-defaults`），并预生成 fontconfig 字体缓存。

修复后的 GDM greeter 已在 chroot 的无头 `gnome-shell --mode=gdm` 测试中验证可稳定启动；真机渲染与输入仍可能因 iOS 版本、设备不同而有差异，欢迎反馈 Issue。

### 注意事项与已知限制

- **每次启动都是全新的 Ubuntu**：内置 `.ext4` 以只读方式挂载，可写 overlay 每次启动都在临时目录重建，安装的软件与创建的文件**不会跨重启保留**。需要持久化时，可把准备好的 ext4 镜像放进 App 的 Documents，并在 **设置 → Storage → Root filesystem** 中选择。
- **镜像较大且仅支持真机**：内置 rootfs 为 3.3 GB；JIT 依赖 StikDebug 调试器附加，模拟器不支持。
- **未签名 IPA**：需使用 SideStore / AltStore 自签，免费 Apple ID 签名 7 天过期。
- **仅限 iOS 26+**：App 部署目标为 iOS / iPadOS 26.0，arm64。
- **刷新率**：Linux guest 固定 60 Hz。
- **Retina mode**：默认开启（2×，804×1556）；若更喜欢原生点对点模式或遇到渲染问题，可在设置中关闭。
- **不支持在 Linux 客户机里使用 KVM**：UbuntuiOS 通过 User-Mode Linux 在 iOS 用户态运行 Ubuntu，没有 EL2 虚拟化，也没有 `/dev/kvm`。Docker 容器可以运行，但嵌套 KVM 加速不可用；客户机里的 QEMU 只能走 TCG 软件模拟，速度很慢。
- 原版内核 / 运行时能力（Docker、Wine、额外文件系统等）取决于内核配置与内存，尚未在 iPhone 上逐一验证。

### 构建

> **源码说明**：当前公开的 **GNOME 50 build 4** 通过 [Releases](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases) 分发。`main` 分支也保留旧 LXQt / XFCE rootfs 脚本；GNOME / GDM3 脚本与 Retina mode App 改动在 `ubuntu-desktop-gnome` 分支。2026 年 12 月 `main` 已同步上游 Kernarium `4c56c337`（更新的 CPU JIT / gadget 与 Virtio-GPU / Virgl / Venus 改动），同时保留 UbuntuiOS 根镜像与打包脚本；同步后 `main` 的新 IPA 仍需经过 CI 构建后才会发布为 Release。

GitHub Actions 工作流：[`.github/workflows/build-kernarium-ipa.yml`](.github/workflows/build-kernarium-ipa.yml)

| Job | Runner | 作用 |
|---|---|---|
| `boot-base` | `ubuntu-24.04-arm` | 构建 aarch64 UML boot base（`boot-base-aarch64`） |
| `ubuntu-rootfs` | `ubuntu-24.04-arm` | 跑 `tools/rootfs/ubuntu/build-ubuntu-img.sh` 生成 Ubuntu arm64 ext4 rootfs（`ubuntu-rootfs-img`） |
| `ipa` | `macos-26` | 编译内核、网络库、Apple GPU 运行时与 App；将 ext4 镜像打进 `Kernarium.app`；打包未签名 IPA（`Kernarium-unsigned-ipa`） |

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
tools/rootfs/ubuntu/       Ubuntu 镜像构建（GNOME 分支：软件包、GDM3 / GNOME、中英双语、Mesa 3D）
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

**UbuntuiOS** は、脱獄不要の iPhone / iPad で **Ubuntu 26.04.1 LTS（arm64）の標準 GNOME 50 デスクトップ（Wayland + GDM3 + Yaru）** を起動するための IPA です。中国語 / 英語 UI、IBus 中国語入力、Virtio-GPU 3D アクセラレーション、StikDebug による JIT に対応します。

- **ダウンロード（最新 build 4 完全版）**: [UbuntuiOS-1.0.2-build4-gnome-fix.ipa](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/tag/v1.0.2-build4-gnome-fix)（約 1.02 GiB / iOS / iPadOS 26.0 以上、arm64）
- **ログイン**: ユーザー `ubuntu`、パスワード `123456`（root も `123456`）
- **インストール**: SideStore / AltStore で自前署名（無料 Apple ID は 7 日で期限切れ）。空き容量 16 GB 以上を推奨。初回起動時に約 3.3 GB の rootfs をコピーします。
- **ヒント**: 右側のフローティングボタンでシリアルコンソールと framebuffer（GDM ログイン画面）を切り替えます。ディスプレイ設定は GNOME 1× スケーリング + App の Retina mode（2×、804×1556、既定で有効）。
- **注意**: `v1.0.2-build3-lite`（48 MB）は GNOME 黒画面修正前の App のみの更新なので、build 4 完全版をダウンロードしてください。詳細・ビルド方法・既知の制限は [中文](#中文) / [English](#english) を参照してください。

## 한국어

**UbuntuiOS**는 탈옥 없이 iPhone / iPad에서 **Ubuntu 26.04.1 LTS(arm64)의 표준 GNOME 50 데스크톱(Wayland + GDM3 + Yaru)** 을 실행하는 IPA입니다. 중국어 / 영어 UI, IBus 중국어 입력, Virtio-GPU 3D 가속, StikDebug JIT를 지원합니다.

- **다운로드(최신 build 4 전체 버전)**: [UbuntuiOS-1.0.2-build4-gnome-fix.ipa](https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/tag/v1.0.2-build4-gnome-fix) (약 1.02 GiB / iOS·iPadOS 26.0 이상, arm64)
- **로그인**: 사용자 `ubuntu`, 비밀번호 `123456` (root도 `123456`)
- **설치**: SideStore / AltStore로 셀프 서명(무료 Apple ID는 7일 후 만료). 기기 저장 공간 16 GB 이상 권장. 첫 실행 시 약 3.3 GB rootfs를 복사합니다.
- **팁**: 오른쪽 플로팅 버튼으로 시리얼 콘솔과 framebuffer(GDM 로그인 화면)를 전환합니다. GNOME은 1× 스케일링이며, App의 Retina mode(2×, 804×1556, 기본 켜짐)를 사용합니다.
- **주의**: `v1.0.2-build3-lite`(48 MB)는 GNOME 블랙스크린 수정 전의 App 전용 업데이트이므로 build 4 전체 버전을 다운로드하세요. 자세한 내용과 빌드 방법, 알려진 제한은 [中文](#中文) / [English](#english)를 참고하세요.
