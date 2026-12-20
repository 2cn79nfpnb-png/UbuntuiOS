# UbuntuiOS

[![build-kernarium-ipa](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions/workflows/build-kernarium-ipa.yml/badge.svg)](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions)

把完整的 **Ubuntu 26.04.1 LTS（Resolute Raccoon，arm64）** 塞进 iPhone / iPad 的 iOS 移植版。基于 [Kernarium](https://github.com/imxieyi/Kernarium) 运行时改造，应用显示名 **UbuntuiOS**，Ubuntu ext4 镜像直接内嵌在 App 里，装上即开箱使用；并针对 CPU 与 GPU 做了加速（StikDebug JIT + Virtio-GPU 3D 驱动）。

| 项目 | 值 |
|---|---|
| 应用名 | UbuntuiOS（Bundle ID `com.imxieyi.Kernarium`，兼容原版） |
| 客户机系统 | Ubuntu 26.04.1 LTS，arm64，内核 Mainline 6.18 LTS（User-mode Linux） |
| 默认账号 | `ubuntu` / `123456`（可 `sudo`）；`root` / `123456` |
| 内置镜像 | `ubuntu-26.04.1-arm64-kernarium.ext4`（2.1 GB，含 Mesa 3D 驱动） |
| 最低系统 | iOS 26.0，arm64 真机（iPhone / iPad） |
| 安装包 | 未签名 IPA（约 480 MB），用 SideStore / AltStore 自签安装 |
| 许可 | GPL-2.0-or-later（见 [`LICENSES/`](LICENSES/)） |

## 目录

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

## 下载与安装

**从 GitHub Actions 获取 IPA**

1. 打开 [Actions](https://github.com/2cn79nfpnb-png/UbuntuiOS/actions)，进入最新一次成功的 `build-kernarium-ipa` 运行。
2. 下载 artifact **`Kernarium-unsigned-ipa`**，解压得到 `Kernarium-unsigned.ipa` 与 `sha256.txt`。
3. 校验：`shasum -a 256 Kernarium-unsigned.ipa`。

**自签安装**

1. 在 iPhone / iPad 上打开 [SideStore](https://sidestore.io) 或 [AltStore](https://altstore.io)。
2. 我的 App → `+` → 选择 `Kernarium-unsigned.ipa`（免费 Apple ID 可用，7 天后需续签）。
3. 建议预留 **10 GB 以上**可用空间（2.1 GB 镜像 + 默认 8 GiB overlay 盘）。

**自己构建**：见[构建](#构建)。

## 快速上手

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

## 加速特性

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

## 启用 JIT（CPU 加速）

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

## 验证 3D 加速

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

## 注意事项与已知限制

- **每次启动都是全新的 Ubuntu**：内置 `.ext4` 以只读方式挂载，可写层（overlay）每次启动都会在临时目录重建，因此在 guest 里安装的软件、创建的文件**不会跨重启保留**。需要持久化时，请把修改好的 ext4 镜像放进 App 的 Documents 并在「设置 → Storage → Root filesystem」中选择它（`.ext4` 镜像同样可启动）；或关注后续对持久 overlay 的支持。
- **无预装桌面环境**：镜像默认是多用户命令行（tty1 framebuffer 控制台 + ttyS0 串口），没有安装 GNOME / Xorg / Wayland 合成器；3D 驱动、EGL/GLES/Vulkan 运行时和 Mesa 测试工具已经就绪，可直接用 `vulkaninfo` / `eglinfo` 验证或自行 `apt install` 桌面组件（注意上面的不持久限制）。
- **镜像较大**：内置镜像 2.1 GB，首次启动复制需要一些时间；请保证设备有 10 GB 以上空间。
- **仅真机**：JIT 依赖 StikDebug 调试器附加，模拟器不支持；App 在模拟器上会回退 gadget 且不显示 JIT 功能。
- **未签名 IPA**：需要使用 SideStore / AltStore 等自签工具；免费 Apple ID 签名 7 天过期。
- **刷新率**：Linux guest 固定 60 Hz 模式（120 Hz 仅对 Android guest 开放）。
- 原版内核 / 运行时能力（Docker、Wine、多种文件系统等）取决于内核配置与内存，未在 iPhone 上逐一验证。

## 常见问题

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

## 构建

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

## 目录结构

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

## 上游与致谢

- [imxieyi/Kernarium](https://github.com/imxieyi/Kernarium)：本项目的基础运行时与 App（GPL-2.0-or-later）。
- [Andarium](https://github.com/imxieyi/Kernarium/tree/main/Andarium)：JIT 准备与 StikDebug 集成方案参考。
- [StikDebug](https://github.com/straight-tamago/StikDebug) 与 `universal.js`：iOS 上的调试器与 JIT 支持。
- [KosmicKrisp](https://docs.mesa3d.org/drivers/kosmickrisp.html)、[Zink](https://docs.mesa3d.org/drivers/zink.html)、Mesa、virglrenderer：GPU 翻译与虚拟化栈。
- Ubuntu 26.04 cloud images：guest rootfs。

Kernarium 架构简述：User-mode Linux 内核编译为原生 arm64 代码并链接进 iOS 运行时框架，内核原生运行不做模拟；用户态程序由 iSH 风格的多线程解释器（或 JIT 引擎）执行，支持 SMP。GPU 加速由 KosmicKrisp（Vulkan→Metal）与 Zink（OpenGL/GLES over Vulkan）提供。使用 GPL-2.0-or-later 许可（除非文件 SPDX 头另有说明），详见 [`LICENSES/`](LICENSES/)。