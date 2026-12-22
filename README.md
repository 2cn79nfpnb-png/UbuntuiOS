<div align="center">

# UbuntuiOS

**A full Ubuntu 26.04.1 LTS (arm64) running on iPhone / iPad, built on the Kernarium runtime. The Ubuntu ext4 image is bundled in the app — ready to use out of the box, with StikDebug JIT and Virtio-GPU 3D acceleration.**

**把完整的 Ubuntu 26.04.1 LTS（Resolute Raccoon，arm64）塞进 iPhone / iPad 的 iOS 移植版。基于 Kernarium 运行时改造，Ubuntu ext4 镜像直接内嵌在 App 里，装上即开箱使用；并针对 CPU 与 GPU 做了加速（StikDebug JIT + Virtio-GPU 3D 驱动）。**

[English](#english) · [中文](#中文) · [日本語](#日本語) · [한국어](#한국어)

[![build-kernarium-ipa](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions/workflows/build-kernarium-ipa.yml/badge.svg)](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions)
[![License: GPL v2+](https://img.shields.io/badge/License-GPL--2.0--or--later-blue.svg)](LICENSES/)

</div>

---

## English

### Overview

UbuntuiOS runs the complete **Ubuntu 26.04.1 LTS (Resolute Raccoon, arm64)** on a non-jailbroken iPhone / iPad. It forks the [Kernarium](https://github.com/imxieyi/Kernarium) runtime; the app displays as **UbuntuiOS**, and an Ubuntu ext4 image is bundled inside the IPA. CPU acceleration comes from a StikDebug JIT handshake; GPU acceleration uses the bundled Mesa 26.2 Virtio-GPU userspace driver (virgl + Venus Vulkan).

| Item | Value |
|---|---|
| App name | UbuntuiOS (Bundle ID `com.imxieyi.Kernarium`, compatible with upstream) |
| Guest OS | Ubuntu 26.04.1 LTS, arm64, kernel Mainline 6.18 LTS (User-mode Linux) |
| Default account | `ubuntu` / `123456` (sudo); `root` / `123456` |
| Bundled image | `ubuntu-26.04.1-arm64-kernarium.ext4` (2.1 GB, includes Mesa 3D drivers) |
| Minimum system | iOS 26.0, arm64 real device (iPhone / iPad) |
| Package | Unsigned IPA (~480 MB), sideload with SideStore / AltStore |
| License | GPL-2.0-or-later (see [`LICENSES/`](LICENSES/)) |

### Download & install

**Get the IPA from GitHub Actions**

1. Open [Actions](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions), enter the latest successful `build-kernarium-ipa` run.
2. Download the artifact **`Kernarium-unsigned-ipa`**, extract `Kernarium-unsigned.ipa` and `sha256.txt`.
3. Verify: `shasum -a 256 Kernarium-unsigned.ipa`.

**Sideload**

1. Open [SideStore](https://sidestore.io) or [AltStore](https://altstore.io) on the iPhone / iPad.
2. My Apps → `+` → pick `Kernarium-unsigned.ipa` (a free Apple ID works, expires after 7 days).
3. Keep at least **10 GB** free (2.1 GB image + default 8 GiB overlay disk).

### Quick start

1. First launch: the app copies the bundled Ubuntu image to its Documents (~2.1 GB, wait a moment).
2. At the `ubuntu-ios login:` framebuffer console, sign in with `ubuntu` / `123456` (`root` / `123456` also works).
3. Right-side floating buttons:
   - **Display / terminal icon**: switch between framebuffer console (tty1) and serial console (ttyS0 log / login).
   - **Keyboard icon**: show / hide the soft keyboard.
   - **Left arrow**: expand special keys (Power, Volume Up, Volume Down, Escape, Tab, Home).
   - **Gear**: emulator settings (Retina, auto resolution, vCPU, memory, overlay size, Microphone, root filesystem, background mode, Acceleration).
4. Network: systemd-networkd + netplan auto DHCP (slirp); `ip a` should show an address around `10.0.2.15`; external network works out of the box.
5. Common CLI: `sudo apt update`, `uname -a`, `free -h`, `nproc`.

### Acceleration

Compared to upstream Kernarium, this fork adds four speedups:

| Area | Change | Detail |
|---|---|---|
| CPU JIT engine | New `Kernarium/Kernarium/JitAcceleration.swift` | Ports the Andarium StikDebug handshake: detect attached debugger → `kernarium_runtime_loader_prepare_jit` → pass `use_jit = JIT(1)` when launching the guest, otherwise `GADGETS(2)`. Upstream never sets `use_jit` and always runs the slow gadget interpreter |
| Settings page | New "Acceleration" section | Shows JIT state (off / preparing / active / needsReopen / failed / waitingForDebugger), offers a "Turn on JIT with StikDebug" button; `Info.plist` declares the `stikdebug` scheme; `ContentView` prepares JIT on open / foreground / before launch |
| GPU guest 3D driver | Bundles Mesa 26.2 Virtio-GPU userspace driver | `virtio_gpu_dri.so` (virgl: OpenGL 4.6 / GLES 3.2) + `libvulkan_virtio.so` + `virtio_icd.json` (Vulkan 1.4 Venus); tools: `mesa-utils`, `mesa-utils-bin`, `vulkan-tools`, `glmark2-es2-drm`, `glmark2-drm`; runtime libs: `libegl1` / `libgles2` / `libgl1` / `libgbm1` / `libvulkan1` |
| Boot speed | Trimmed systemd services | Disabled ModemManager, open-vm-tools, lxd, ubuntu-advantage, chrony, udisks2, sysstat, mdmonitor, e2scrub, rsyslog, apport, networkd-wait-online, multipathd, lvm2-monitor, etc.; journald volatile; udev rules expose `/dev/dri/renderD*` to the `render` group |

GPU render chain (host side follows Kernarium; this fork completes the guest side):

```
guest app → Mesa virtio_gpu (virgl) ─┐
                                     ├→ Virtio-GPU → vhost-user → virglrenderer
guest app → Mesa Venus (libvulkan_virtio) ─┘         → Mesa Zink over KosmicKrisp → Metal → UIKit
```

### Enable JIT (CPU acceleration)

JIT needs [StikDebug](https://github.com/straight-tamago/StikDebug) installed and the `universal.js` script assigned to UbuntuiOS (pick it once in StikDebug). Then either:

1. **Launch from StikDebug**: the app detects the debugger and prepares JIT on open / foreground / settings page.
2. **In-app trigger**: Settings → Acceleration → **Turn on JIT with StikDebug**, wait for StikDebug to attach (polled up to 90 s).

| State | Meaning |
|---|---|
| `off` | No debugger detected (or StikDebug missing / env disabled) |
| `preparing` | Preparing executable memory through the debugger |
| `active` | Ready; the **next** guest launch runs on the JIT engine |
| `needsReopen` | Memory was prepared for a different guest RAM / vCPU count; reopen the app from StikDebug |
| `failed` | Debugger did not finish or memory is non-executable; this process falls back to gadget engine |
| `waitingForDebugger` | StikDebug launched, waiting for attach |

Env: `UBUNTUIOS_JIT_DEBUGGER=0` forces JIT off; debug builds disable it by default, set `=1` to enable.

### Verify 3D acceleration

After signing in to Ubuntu:

```bash
vulkaninfo --summary          # Should list Virtio / Venus devices
eglinfo                       # Should show virtio_gpu / virgl driver
es2_info                      # GLES version and extensions
dmesg | grep -i virtio_gpu    # Kernel-side virtio-gpu probe log
ls -l /dev/dri                # Should have card0 and renderD128
```

**On-screen 3D benchmark (run in tty1 console; it takes over the full screen, `Ctrl+C` to exit)**:

```bash
sudo glmark2-es2-drm          # GLES2 / virgl benchmark, rotated scene with fps and score
sudo glmark2-drm             # Desktop OpenGL / virgl benchmark
```

### Notes & known limits

- **Every launch is a fresh Ubuntu**: the bundled `.ext4` mounts read-only; the writable overlay layer is rebuilt in a temp directory each boot, so installed software and created files **do not persist across restarts**. To persist, place a prepared ext4 image in the app's Documents and select it under Settings → Storage → Root filesystem; or wait for persistent-overlay support.
- **No desktop environment**: the image defaults to a multi-user CLI (tty1 framebuffer + ttyS0 serial), no GNOME / Xorg / Wayland compositor. 3D drivers, EGL/GLES/Vulkan runtimes and Mesa test tools are ready; verify with `vulkaninfo` / `eglinfo` or `apt install` desktop components (subject to the no-persistence limit above).
- **Large image**: bundled image is 2.1 GB; first copy takes a while; keep 10 GB+ free.
- **Real device only**: JIT relies on the StikDebug debugger attach; emulators are unsupported. The app falls back to gadget on emulator and hides JIT features.
- **Unsigned IPA**: sideload via SideStore / AltStore; free Apple ID signs expire after 7 days.
- **Refresh rate**: Linux guest is fixed at 60 Hz (120 Hz is for Android guests only).
- Upstream kernel / runtime capabilities (Docker, Wine, multiple filesystems, etc.) depend on kernel config and memory; not individually verified on iPhone.

### Build

GitHub Actions workflow: [`.github/workflows/build-kernarium-ipa.yml`](.github/workflows/build-kernarium-ipa.yml), three jobs:

| Job | Runner | Purpose |
|---|---|---|
| `boot-base` | `ubuntu-24.04-arm` | Build aarch64 UML boot base (artifact `boot-base-aarch64`) |
| `ubuntu-rootfs` | `ubuntu-24.04-arm` | Run `tools/rootfs/ubuntu/build-ubuntu-img.sh`: download official Ubuntu 26.04 arm64 cloud rootfs → resolve and download Mesa arm64 packages via host apt → unpack into rootfs → apply `ubuntu-kernarium.sh` policy → `mkfs.ext4` + `resize2fs -M` (artifact `ubuntu-rootfs-img`) |
| `ipa` | `macos-26` | Compile kernel, network libs, Apple GPU runtime and app; bundle the Ubuntu image into `Kernarium.app`; package unsigned IPA (artifact `Kernarium-unsigned-ipa`, includes `sha256.txt`) |

The image build script runs on any Linux host (no chroot / qemu needed):

```bash
sudo tools/rootfs/ubuntu/build-ubuntu-img.sh \
  --work /tmp/ubuntu-rootfs-work \
  --output /tmp/out
# Optional: --rootfs-tar /path/to/ubuntu-26.04-server-cloudimg-arm64-root.tar.xz
```

### Repository layout

```
Kernarium/                 iOS App (SwiftUI) + runtime (C++/CMake, Xcode Kernarium.xcodeproj)
  Kernarium/               App source (new JitAcceleration.swift; EmulatorSettingsView / ContentView changes)
  Runtime/                 Runtime source and headers (KernariumRuntime.mm etc.)
  Info.plist               App Info.plist (new LSApplicationQueriesSchemes: stikdebug)
GuestHost/                 Host-side runtime loader (KernariumRuntimeLoader)
kernel/mainline-6.18/      UML kernel build
dependencies/              Third-party dependency build scripts (network, Apple GPU, etc.)
tools/rootfs/ubuntu/       Ubuntu image build script
tools/rootfs/boot-ramdisk/ boot base and checks
docs/                      Kernarium architecture / graphics docs + UBUNTUIOS.md
Andarium/                  Upstream Android app source (kept)
.github/workflows/         CI workflows
```

### Upstream & credits

- [imxieyi/Kernarium](https://github.com/imxieyi/Kernarium): base runtime and app (GPL-2.0-or-later).
- [Andarium](https://github.com/imxieyi/Kernarium/tree/main/Andarium): JIT preparation and StikDebug integration reference.
- [StikDebug](https://github.com/straight-tamago/StikDebug) and `universal.js`: iOS debugger and JIT support.
- [KosmicKrisp](https://docs.mesa3d.org/drivers/kosmickrisp.html), [Zink](https://docs.mesa3d.org/drivers/zink.html), Mesa, virglrenderer: GPU translation and virtualization stack.
- Ubuntu 26.04 cloud images: guest rootfs.

---

## 中文

> 把完整的 **Ubuntu 26.04.1 LTS（Resolute Raccoon，arm64）** 塞进 iPhone / iPad 的 iOS 移植版。基于 [Kernarium](https://github.com/imxieyi/Kernarium) 运行时改造，应用显示名 **UbuntuiOS**，Ubuntu ext4 镜像直接内嵌在 App 里，装上即开箱使用；并针对 CPU 与 GPU 做了加速（StikDebug JIT + Virtio-GPU 3D 驱动）。

| 项目 | 值 |
|---|---|
| 应用名 | UbuntuiOS（Bundle ID `com.imxieyi.Kernarium`，兼容原版） |
| 客户机系统 | Ubuntu 26.04.1 LTS，arm64，内核 Mainline 6.18 LTS（User-mode Linux） |
| 默认账号 | `ubuntu` / `123456`（可 `sudo`）；`root` / `123456` |
| 内置镜像 | `ubuntu-26.04.1-arm64-kernarium.ext4`（2.1 GB，含 Mesa 3D 驱动） |
| 最低系统 | iOS 26.0，arm64 真机（iPhone / iPad） |
| 安装包 | 未签名 IPA（约 480 MB），用 SideStore / AltStore 自签安装 |
| 许可 | GPL-2.0-or-later（见 [`LICENSES/`](LICENSES/)） |

### 目录

- [下载与安装](#下载与安装)
- [快速上手](#快速上手)
- [加速特性](#加速特性)
- [启用 JIT（CPU 加速）](#启用-jitcpu-加速)
- [验证 3D 加速](#验证-3d-加速)
- [注意事项与已知限制](#注意事项与已知限制)
- [常见问题](#常见问题)
- [构建](#构建)
- [目录结构](#目录结构)
- [上游与致谢](#上游与致谢)

### 下载与安装

**从 GitHub Actions 获取 IPA**

1. 打开 [Actions](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions)，进入最新一次成功的 `build-kernarium-ipa` 运行。
2. 下载 artifact **`Kernarium-unsigned-ipa`**，解压得到 `Kernarium-unsigned.ipa` 与 `sha256.txt`。
3. 校验：`shasum -a 256 Kernarium-unsigned.ipa`。

**自签安装**

1. 在 iPhone / iPad 上打开 [SideStore](https://sidestore.io) 或 [AltStore](https://altstore.io)。
2. 我的 App → `+` → 选择 `Kernarium-unsigned.ipa`（免费 Apple ID 可用，7 天后需续签）。
3. 建议预留 **10 GB 以上**可用空间（2.1 GB 镜像 + 默认 8 GiB overlay 盘）。

**自己构建**：见[构建](#构建)。

### 快速上手

1. 首次打开 UbuntuiOS：App 会把内置 Ubuntu 镜像复制到 App 的 Documents（约 2.1 GB，稍等片刻）。
2. 启动后进入 framebuffer 控制台的 `ubuntu-ios login:`，输入 `ubuntu` / `123456` 登录（`root` / `123456` 也可）。
3. 右侧悬浮按钮：
   - **显示器 / 终端图标**：在 framebuffer 控制台（tty1 画面）与串口控制台（ttyS0 文本日志/登录）之间切换；
   - **键盘图标**：呼出 / 收起软键盘；
   - **左箭头**：展开特殊按键（Power、Volume Up、Volume Down、Escape、Tab、Home）；
   - **齿轮图标**：模拟器设置（Retina、自动调整分辨率、vCPU、内存、Overlay 大小、Microphone、Root filesystem、后台模式、Acceleration）。
4. 网络：systemd-networkd + netplan 自动 DHCP（slirp），`ip a` 应看到 `10.0.2.15` 左右地址，外部网络直接可用。
5. CLI 常用：`sudo apt update`、`uname -a`、`free -h`、`nproc`。

**界面**：Ubuntu 橙新 App 图标（含深色 / 着色变体）、深紫启动页、设置页顶部品牌卡片（3D GPU / CPU JIT / ext4 徽标）＋分节图标＋JIT 状态指示灯、玻璃卡片式提示与暂停面板；guest 终端登录带彩色 `UbuntuiOS` 横幅与彩色 MOTD（已关闭 Ubuntu 云镜像的新闻/广告类 motd 脚本）。

### 加速特性

相比原版 Kernarium，本 fork 做了四类提速：

| 方向 | 改动 | 说明 |
|---|---|---|
| CPU：JIT 引擎 | 新增 `Kernarium/Kernarium/JitAcceleration.swift` | 移植 Andarium 的 StikDebug 握手：检测已附加调试器 → `kernarium_runtime_loader_prepare_jit` → 启动 guest 时显式传 `use_jit = JIT(1)`，否则 `GADGETS(2)`。原版从未设 `use_jit`，默认一直跑慢速 gadget 解释器 |
| 设置页 | 新增「Acceleration」区块 | 显示 JIT 状态（off / preparing / active / needsReopen / failed / waitingForDebugger），提供「Turn on JIT with StikDebug」按钮；`Info.plist` 声明 `stikdebug` scheme；`ContentView` 在打开 / 回到前台 / 启动前自动准备 JIT，准备中点击启动会等它完成而不是退回 gadget |
| GPU：guest 3D 驱动 | 镜像内置 Mesa 26.2 的 Virtio-GPU 用户态驱动 | `virtio_gpu_dri.so`（virgl：OpenGL 4.6 / GLES 3.2）＋ `libvulkan_virtio.so` + `virtio_icd.json`（Vulkan 1.4 Venus）；工具：`mesa-utils` + `mesa-utils-bin`（`eglinfo` / `es2_info` / `glxinfo` / `vkgears` 等）、`vulkan-tools`（`vulkaninfo`）、`glmark2-es2-drm` / `glmark2-drm`（DRM 全屏 3D 基准演示）；运行库：`libegl1` / `libgles2` / `libgl1` / `libgbm1` / `libvulkan1` |
| 启动加速 | 精简 systemd 服务 | 屏蔽 ModemManager、open-vm-tools、lxd、ubuntu-advantage、chrony、udisks2、sysstat、mdmonitor、e2scrub、rsyslog、apport、networkd-wait-online、multipathd、lvm2-monitor 等；journald 改 volatile 只写内存；udev 规则确保 `/dev/dri/renderD*` 对 `render` 组（`ubuntu` 已加入 `render` / `video` / `sudo` / `input` / `audio` 等组）可访问 |

GPU 渲染链路（主机侧沿用 Kernarium，本次补齐 guest 侧）：

```
guest app → Mesa virtio_gpu (virgl) ─┐
                                     ├→ Virtio-GPU → vhost-user → virglrenderer
guest app → Mesa Venus (libvulkan_virtio) ─┘         → Mesa Zink over KosmicKrisp → Metal → UIKit
```

### 启用 JIT（CPU 加速）

JIT 需要已安装 [StikDebug](https://github.com/straight-tamago/StikDebug) 并给 UbuntuiOS 分配 `universal.js` 脚本（首次在 StikDebug 里选一次）。之后任选其一：

1. **从 StikDebug 启动** UbuntuiOS：App 打开 / 回到前台 / 进设置页时自动检测调试器并准备 JIT。
2. **App 内触发**：设置 → Acceleration → **Turn on JIT with StikDebug**，等待 StikDebug 附加（最长 90 秒轮询）。

状态说明：

| 状态 | 含义 |
|---|---|
| `off` | 没有检测到调试器（或未安装 StikDebug / 环境变量禁用） |
| `preparing` | 正在通过调试器准备可执行内存 |
| `active` | 已准备好，**下一次启动** guest 即运行在 JIT 引擎上 |
| `needsReopen` | 内存已按另一组 guest RAM / vCPU 数准备好；从 StikDebug 重新打开 App 即可 |
| `failed` | 调试器未完成准备或内存不可执行，本次进程回退 gadget 引擎 |
| `waitingForDebugger` | 已拉起 StikDebug，等待其附加 |

环境变量：`UBUNTUIOS_JIT_DEBUGGER=0` 强制关闭 JIT；Debug 构建默认不启用，需 `=1`。

### 验证 3D 加速

登录 Ubuntu 后执行：

```bash
vulkaninfo --summary          # 应看到 Virtio / Venus 设备
eglinfo                       # 应看到 virtio_gpu / virgl 驱动
es2_info                      # GLES 版本与扩展
dmesg | grep -i virtio_gpu    # 内核侧 virtio-gpu 探测日志
ls -l /dev/dri                # 应有 card0 与 renderD128
```

**屏幕 3D 实测（在 tty1 控制台运行，会接管全屏显示，`Ctrl+C` 退出）**：

```bash
sudo glmark2-es2-drm          # GLES2 / virgl 基准测试，屏幕显示旋转场景并输出 fps 与 score
sudo glmark2-drm              # 桌面 OpenGL / virgl 基准测试
```

### 注意事项与已知限制

- **每次启动都是全新的 Ubuntu**：内置 `.ext4` 以只读方式挂载，可写层（overlay）每次启动都会在临时目录重建，因此在 guest 里安装的软件、创建的文件**不会跨重启保留**。需要持久化时，请把修改好的 ext4 镜像放进 App 的 Documents 并在「设置 → Storage → Root filesystem」中选择它（`.ext4` 镜像同样可启动）；或关注后续对持久 overlay 的支持。
- **无预装桌面环境**：镜像默认是多用户命令行（tty1 framebuffer 控制台 + ttyS0 串口），没有安装 GNOME / Xorg / Wayland 合成器；3D 驱动、EGL/GLES/Vulkan 运行时和 Mesa 测试工具已经就绪，可直接用 `vulkaninfo` / `eglinfo` 验证或自行 `apt install` 桌面组件（注意上面的不持久限制）。
- **镜像较大**：内置镜像 2.1 GB，首次启动复制需要一些时间；请保证设备有 10 GB 以上空间。
- **仅真机**：JIT 依赖 StikDebug 调试器附加，模拟器不支持；App 在模拟器上会回退 gadget 且不显示 JIT 功能。
- **未签名 IPA**：需要使用 SideStore / AltStore 等自签工具；免费 Apple ID 签名 7 天过期。
- **刷新率**：Linux guest 固定 60 Hz 模式（120 Hz 仅对 Android guest 开放）。
- 原版内核 / 运行时能力（Docker、Wine、多种文件系统等）取决于内核配置与内存，未在 iPhone 上逐一验证。

### 常见问题

**Q：登录提示 Login incorrect？**  
A：确认用小写 `ubuntu`，密码 `123456`；若从历史镜像升级，请用新 IPA 内置的镜像（首启只会复制一次，新版会自动清理 Documents 中旧版残留的 `.img` 并重新复制 `.ext4`）。

**Q：设置页没有「Turn on JIT with StikDebug」按钮？**  
A：按钮仅在 StikDebug 可被打开（已安装并配置 scheme）且状态为 `off` 时显示；未安装 StikDebug 时可用「从 StikDebug 启动」的方式。App 是未签名自签包时，`bundle-id` 为重新签名后的实际 ID，App 运行时自动读取，无需手动配置。

**Q：JIT 显示 `needsReopen`？**  
A：JIT 可执行内存一个进程只能按一组（guest RAM、vCPU 数）准备一次；改了这两个设置后需从 StikDebug 重新打开 App 重新准备。

**Q：3D 测试看不到 GPU？**  
A：先在设置里确认 App 已正常启动 guest（`/dev/dri/renderD128` 存在）；`vulkaninfo --summary` 应列出 `Virtio` 相关设备，`eglinfo` 的 GBM 平台应显示 `virtio_gpu`，`sudo glmark2-es2-drm` 在 tty1 上应能全屏跑出分数。若只看到 `llvmpipe` / `swrast` 说明用到了软件回退，检查 `dmesg | grep -i virtio_gpu`。

**Q：Actions 构建很慢？**  
A：完整流水线约 1.5 小时（内核、Apple GPU 运行时、运行时库、Xcode 构建）。仅修改 `README.md` / `docs/` 不会触发构建。

### 构建

GitHub Actions 工作流：[`.github/workflows/build-kernarium-ipa.yml`](.github/workflows/build-kernarium-ipa.yml)，共三个 job：

| Job | Runner | 作用 |
|---|---|---|
| `boot-base` | `ubuntu-24.04-arm` | 构建 aarch64 UML boot base（artifact `boot-base-aarch64`） |
| `ubuntu-rootfs` | `ubuntu-24.04-arm` | 跑 `tools/rootfs/ubuntu/build-ubuntu-img.sh`：下载官方 Ubuntu 26.04 arm64 cloud rootfs → 用宿主 apt 解析并下载 Mesa 等 arm64 包 → 解包进 rootfs → 应用 `ubuntu-kernarium.sh` 引导策略 → `mkfs.ext4` + `resize2fs -M`（artifact `ubuntu-rootfs-img`） |
| `ipa` | `macos-26` | 编译内核、网络库、Apple GPU 运行时与 App，将 Ubuntu 镜像打入 `Kernarium.app`，打包未签名 IPA（artifact `Kernarium-unsigned-ipa`，含 `sha256.txt`） |

镜像构建脚本可在任意 Linux 主机直接运行（不需要 chroot / qemu）：

```bash
sudo tools/rootfs/ubuntu/build-ubuntu-img.sh \
  --work /tmp/ubuntu-rootfs-work \
  --output /tmp/out
# 可选：--rootfs-tar /path/to/ubuntu-26.04-server-cloudimg-arm64-root.tar.xz
```

脚本要点：

- 从 `mesa-vulkan-drivers` 中**只抽取** `libvulkan_virtio.so` 与 `virtio_icd.json`，丢弃其余厂商 Vulkan 驱动（约 150 MB）；
- 完整解包 `mesa-utils`（提供 `eglinfo` / `es2_info` / `glxinfo` / `glxgears` / `vkgears` 等无后缀命令的 symlink）与 `mesa-utils-bin`、`vulkan-tools`、`glmark2-es2-drm`、`glmark2-drm`；
- `ldconfig -r` 刷新 guest 的 `ld.so.cache`；
- `ubuntu-kernarium.sh` 负责：主机名/时区（Asia/Shanghai）、`ubuntu` 用户与 `123456` 密码、关闭 cloud-init 与 snapd、systemd-networkd DHCP、串口 + tty1 getty、屏蔽慢服务、journald volatile、`/dev/dri` udev 规则、清理镜像身份与 apt 缓存。

### 目录结构

```
Kernarium/                 iOS App（SwiftUI）+ 运行时（C++/CMake，Xcode 工程 Kernarium.xcodeproj）
  Kernarium/               App 源码（新增 JitAcceleration.swift；EmulatorSettingsView / ContentView 改动）
  Runtime/                 运行时源码与头文件（KernariumRuntime.mm 等）
  Info.plist               应用 Info.plist（新增 LSApplicationQueriesSchemes: stikdebug）
GuestHost/                 主机层运行时加载器（KernariumRuntimeLoader）
kernel/mainline-6.18/      UML 内核构建
dependencies/              第三方依赖构建脚本（网络、Apple GPU 等）
tools/rootfs/ubuntu/       Ubuntu 镜像构建脚本
tools/rootfs/boot-ramdisk/ boot base 与校验
docs/                      Kernarium 架构/图形文档 + UBUNTUIOS.md
Andarium/                  上游 Android 应用源码（保留）
.github/workflows/         CI 工作流
```

### 上游与致谢

- [imxieyi/Kernarium](https://github.com/imxieyi/Kernarium)：本项目的基础运行时与 App（GPL-2.0-or-later）。
- [Andarium](https://github.com/imxieyi/Kernarium/tree/main/Andarium)：JIT 准备与 StikDebug 集成方案参考。
- [StikDebug](https://github.com/straight-tamago/StikDebug) 与 `universal.js`：iOS 上的调试器与 JIT 支持。
- [KosmicKrisp](https://docs.mesa3d.org/drivers/kosmickrisp.html)、[Zink](https://docs.mesa3d.org/drivers/zink.html)、Mesa、virglrenderer：GPU 翻译与虚拟化栈。
- Ubuntu 26.04 cloud images：guest rootfs。

Kernarium 架构简述：User-mode Linux 内核编译为原生 arm64 代码并链接进 iOS 运行时框架，内核原生运行不做模拟；用户态程序由 iSH 风格的多线程解释器（或 JIT 引擎）执行，支持 SMP。GPU 加速由 KosmicKrisp（Vulkan→Metal）与 Zink（OpenGL/GLES over Vulkan）提供。使用 GPL-2.0-or-later 许可（除非文件 SPDX 头另有说明），详见 [`LICENSES/`](LICENSES/)。

---

## 日本語

### UbuntuiOS について

iPhone / iPad で完全な **Ubuntu 26.04.1 LTS（arm64）** を動かす iOS 移植版。Kernarium ランタイムをベースに改造し、Ubuntu ext4 イメージを App に内蔵。StikDebug JIT と Virtio-GPU 3D ドライブで CPU / GPU を加速します。

| 項目 | 値 |
|---|---|
| アプリ名 | UbuntuiOS（Bundle ID `com.imxieyi.Kernarium`） |
| ゲスト OS | Ubuntu 26.04.1 LTS, arm64, カーネル Mainline 6.18 LTS（User-mode Linux） |
| 既定アカウント | `ubuntu` / `123456`（sudo）；`root` / `123456` |
| 内蔵イメージ | `ubuntu-26.04.1-arm64-kernarium.ext4`（2.1 GB, Mesa 3D ドライブ含む） |
| 最低システム | iOS 26.0, arm64 実機（iPhone / iPad） |
| パッケージ | 未署名 IPA（約 480 MB）、SideStore / AltStore でサイドロード |
| ライセンス | GPL-2.0-or-later |

### ダウンロードとインストール

1. [Actions](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions) の最新成功ビルド `build-kernarium-ipa` を開く。
2. artifact **`Kernarium-unsigned-ipa`** をダウンロードし、`Kernarium-unsigned.ipa` を展開。
3. SideStore / AltStore の「My Apps → `+`」で IPA を選ぶ（無料 Apple ID 可、7 日で失効）。10 GB 以上の空き容量を推奨。

### クイックスタート

1. 初回起動で内蔵 Ubuntu イメージを Documents にコピー（約 2.1 GB）。
2. `ubuntu-ios login:` で `ubuntu` / `123456` でログイン。
3. 右側フローティングボタン：表示切替・ソフトキーボード・特殊キー・設定（Retina / vCPU / メモリ / Overlay / Acceleration）。
4. ネットワークは systemd-networkd + netplan 自動 DHCP（slirp）、外部ネットワークはそのまま利用可。

### 加速の特長

- **CPU JIT**：Andarium の StikDebug 握手を移植。デバッガ検出 → JIT 準備 → guest 起動時 `use_jit = JIT(1)`。
- **GPU**：Mesa 26.2 Virtio-GPU ユーザードライブ内蔵（virgl OpenGL 4.6 / GLES 3.2、Vulkan 1.4 Venus）。
- **起動高速化**：不要な systemd サービスを無効化、journald volatile、`/dev/dri` udev ルール。

### JIT を有効化

[StikDebug](https://github.com/straight-tamago/StikDebug) をインストールし `universal.js` を割り当て。StikDebug から起動するか、設定 → Acceleration → **Turn on JIT with StikDebug**。

状態：`off` / `preparing` / `active`（次回起動で JIT）/ `needsReopen`（再オープン必要）/ `failed` / `waitingForDebugger`。

### 3D 加速の確認

```bash
vulkaninfo --summary          # Virtio / Venus デバイス
eglinfo                       # virtio_gpu / virgl ドライブ
sudo glmark2-es2-drm          # GLES2 ベンチ（tty1 全画面, Ctrl+C で終了）
```

### 既知の制限

- 起動ごとに Ubuntu は初期化。インストールしたソフト・ファイルは再起動で保持されない。永続化には ext4 イメージを Documents に配置し設定で選択。
- デスクトップ環境なし（CLI のみ）。3D ドライブ・EGL/GLES/Vulkan ランタイムは準備済み。
- 実機のみ。JIT はデバッガ添付依存でエミュレータ非対応。
- 未署名 IPA。無料 Apple ID は 7 日失効。

### ビルド

GitHub Actions：`boot-base`（UML boot base）→ `ubuntu-rootfs`（rootfs イメージ）→ `ipa`（macos-26 で IPA 打包）。イメージスクリプトは任意の Linux ホストで実行可（chroot / qemu 不要）。

> 詳細なパラメータ・手順は「中文」セクションを参照してください。

---

## 한국어

### UbuntuiOS 소개

iPhone / iPad에서 완전한 **Ubuntu 26.04.1 LTS(arm64)** 를 실행하는 iOS 포팅 버전입니다. Kernarium 런타임을 기반으로 개조했으며 Ubuntu ext4 이미지를 앱에 내장하고, StikDebug JIT와 Virtio-GPU 3D 드라이버로 CPU/GPU를 가속합니다.

| 항목 | 값 |
|---|---|
| 앱 이름 | UbuntuiOS(Bundle ID `com.imxieyi.Kernarium`) |
| 게스트 OS | Ubuntu 26.04.1 LTS, arm64, 커널 Mainline 6.18 LTS(User-mode Linux) |
| 기본 계정 | `ubuntu` / `123456`(sudo); `root` / `123456` |
| 내장 이미지 | `ubuntu-26.04.1-arm64-kernarium.ext4`(2.1 GB, Mesa 3D 드라이버 포함) |
| 최소 시스템 | iOS 26.0, arm64 실기기(iPhone / iPad) |
| 패키지 | 서명되지 않은 IPA(약 480 MB), SideStore / AltStore로 사이드로드 |
| 라이선스 | GPL-2.0-or-later |

### 다운로드 및 설치

1. [Actions](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions)에서 최신 성공 빌드 `build-kernarium-ipa` 열기.
2. artifact **`Kernarium-unsigned-ipa`** 다운로드 후 `Kernarium-unsigned.ipa` 추출.
3. SideStore / AltStore에서 My Apps → `+`로 IPA 선택(무료 Apple ID 가능, 7일 만료). 10 GB 이상 여유 공간 권장.

### 빠른 시작

1. 첫 실행 시 내장 Ubuntu 이미지를 Documents에 복사(약 2.1 GB).
2. `ubuntu-ios login:` 에서 `ubuntu` / `123456` 로 로그인.
3. 오른쪽 플로팅 버튼: 화면 전환 · 소프트 키보드 · 특수 키 · 설정(Retina / vCPU / 메모리 / Overlay / Acceleration).
4. 네트워크는 systemd-networkd + netplan 자동 DHCP(slirp), 외부 네트워크 바로 사용 가능.

### 가속 특징

- **CPU JIT**: Andarium의 StikDebug 핸드셰이크 이식. 디버거 감지 → JIT 준비 → 게스트 실행 시 `use_jit = JIT(1)`.
- **GPU**: Mesa 26.2 Virtio-GPU 사용자 드라이버 내장(virgl OpenGL 4.6 / GLES 3.2, Vulkan 1.4 Venus).
- **부팅 가속**: 불필요한 systemd 서비스 비활성화, journald volatile, `/dev/dri` udev 규칙.

### JIT 활성화

[StikDebug](https://github.com/straight-tamago/StikDebug) 설치 후 `universal.js` 할당. StikDebug에서 실행하거나 설정 → Acceleration → **Turn on JIT with StikDebug**.

상태: `off` / `preparing` / `active`(다음 시작 시 JIT) / `needsReopen`(재오픈 필요) / `failed` / `waitingForDebugger`.

### 3D 가속 확인

```bash
vulkaninfo --summary          # Virtio / Venus 장치
eglinfo                       # virtio_gpu / virgl 드라이버
sudo glmark2-es2-drm          # GLES2 벤치(tty1 전체 화면, Ctrl+C 종료)
```

### 알려진 제한

- 시작할 때마다 Ubuntu가 초기화됩니다. 설치한 앱·파일은 재부팅 시 보존되지 않습니다. 영속화하려면 ext4 이미지를 Documents에 넣고 설정에서 선택하세요.
- 데스크톱 환경 없음(CLI 전용). 3D 드라이버·EGL/GLES/Vulkan 런타임은 준비됨.
- 실기기만 지원. JIT는 디버거 첨부 의존, 에뮬레이터 미지원.
- 서명되지 않은 IPA. 무료 Apple ID는 7일 만료.

### 빌드

GitHub Actions: `boot-base`(UML boot base) → `ubuntu-rootfs`(rootfs 이미지) → `ipa`(macos-26에서 IPA 패키징). 이미지 스크립트는 어떤 Linux 호스트에서나 실행 가능(chroot / qemu 불필요).

> 전체 파라미터와 절차는 「中文」섹션을 참고하세요.
