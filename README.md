# UbuntuiOS

把完整的 **Ubuntu 26.04.1 LTS（arm64）** 塞进 iPhone / iPad 的 iOS 移植版，基于 [Kernarium](https://github.com/imxieyi/Kernarium) 运行时改造，应用显示名 **UbuntuiOS**，内置 ext4 镜像，装好即开箱使用。

- 默认账号：`ubuntu` / `123456`（`root` 密码同为 `123456`，`ubuntu` 可 `sudo`）
- 内核：Mainline 6.18 LTS（User-mode Linux，原生 arm64 运行）
- 内置镜像：`ubuntu-26.04.1-arm64-kernarium.img`（首启自动复制到 Documents）
- 最低系统：iOS 26.0（未签名 IPA，需自签安装）

## 下载与安装

- IPA 构建产物：Actions 页面 → 最新一次 `build-kernarium-ipa` 运行的 artifact **`Kernarium-unsigned-ipa`**（含 `Kernarium-unsigned.ipa` 与 `sha256.txt`）  
  https://github.com/2cn79nfpnb-png/UbuntuiOS/actions
- 用 [SideStore](https://sidestore.io) / [AltStore](https://altstore.io) 自签安装未签名 IPA。
- 装上后打开即自动释放内置 Ubuntu 镜像；用 `ubuntu` / `123456` 登录（串口控制台或 tty1 均可）。

## 相比原版 Kernarium 的加速改动

| 方向 | 改动 | 说明 |
|---|---|---|
| CPU：JIT 引擎 | 新增 `Kernarium/Kernarium/JitAcceleration.swift` | 移植 Andarium 的 StikDebug 握手：检测已附加的调试器 → 调 `kernarium_runtime_loader_prepare_jit` → 启动 guest 时显式传 `use_jit = JIT(1)`，否则 `GADGETS(2)`。原版从未设 `use_jit`，默认一直跑慢速 gadget 解释器 |
| 设置页 | 新增「Acceleration」区块 | 显示 JIT 状态（off / preparing / active / needsReopen / failed / waitingForDebugger），带「Turn on JIT with StikDebug」按钮；`Info.plist` 已声明 `stikdebug` scheme |
| GPU：guest 3D 驱动 | 镜像内置 Mesa 26.2 的 Virtio-GPU 驱动 | `virtio_gpu_dri.so`（virgl：OpenGL 4.6 / GLES 3.2）＋ `libvulkan_virtio.so` + `virtio_icd.json`（Vulkan 1.4 Venus）＋ `mesa-utils-bin`（`eglinfo`/`es2_info`/`vkgears`）、`vulkan-tools`（`vulkaninfo`）。主机侧沿用 Kernarium：Virtio-GPU → virglrenderer → Mesa Zink over KosmicKrisp → Metal |
| 启动加速 | 精简 systemd 服务 | 屏蔽 ModemManager / open-vm-tools / lxd / ubuntu-advantage / chrony / udisks2 / sysstat / mdmonitor / e2scrub / rsyslog / apport / networkd-wait-online / multipathd / lvm2-monitor 等；journald 改 volatile 只写内存；udev 规则确保 `/dev/dri/renderD*` 对 `render` 组可访问 |

### 启用 JIT（CPU 加速）

两种方式任选其一：

1. 在 StikDebug 中给 UbuntuiOS 分配 `universal.js`，然后用 StikDebug 启动 UbuntuiOS；App 在打开 / 回到前台 / 进入设置页时自动检测并准备 JIT。
2. App 内「设置 → Acceleration → Turn on JIT with StikDebug」，等待 StikDebug 附加（最多 90 秒）。

状态显示 **active** 后下一次启动即跑 JIT 引擎。环境变量 `UBUNTUIOS_JIT_DEBUGGER=0` 可强制关闭（Debug 构建需 `=1` 才启用）。

### 验证 3D 加速

登录 Ubuntu 后执行：

```bash
vulkaninfo --summary          # 应看到 Virtio / Venus 设备
eglinfo                       # 应看到 virtio_gpu / virgl
es2_info
dmesg | grep -i virtio_gpu
```

## 构建

GitHub Actions 工作流：`.github/workflows/build-kernarium-ipa.yml`（三个 job）

- `boot-base`（`ubuntu-24.04-arm`）：aarch64 UML boot base
- `ubuntu-rootfs`（`ubuntu-24.04-arm`）：`tools/rootfs/ubuntu/build-ubuntu-img.sh` 下载官方 Ubuntu 26.04 arm64 cloud rootfs，用宿主 apt 解析下载 Mesa 等 arm64 包并解包，应用 `tools/rootfs/ubuntu/ubuntu-kernarium.sh` 引导策略（密码、网络、控制台、服务精简、3D 规则），生成 ext4 镜像作为 artifact `ubuntu-rootfs-img`
- `ipa`（`macos-26`）：编译内核 / 网络库 / Apple GPU 运行时与 App，把 Ubuntu 镜像打进 `Kernarium.app`，产出未签名 `Kernarium-unsigned.ipa`（artifact `Kernarium-unsigned-ipa`）

镜像构建细节：只从 `mesa-vulkan-drivers` 中抽取 `libvulkan_virtio.so` 与 `virtio_icd.json`，丢弃其余厂商 Vulkan 驱动（约 150 MB）。

更多说明见 [`docs/UBUNTUIOS.md`](docs/UBUNTUIOS.md)。

## 项目结构

- `Kernarium/`：iOS App（SwiftUI）+ 内核运行时（C++/CMake），应用名为 UbuntuiOS
- `tools/rootfs/ubuntu/`：Ubuntu ext4 镜像构建脚本
- `kernel/`、`GuestHost/`、`dependencies/`、`docs/`：Kernarium 运行时、内核构建与文档
- `Andarium/`：基于同款运行时的 Android 应用源码（上游保留）

## 上游与许可

本项目是 [imxieyi/Kernarium](https://github.com/imxieyi/Kernarium) 的 Ubuntu 移植 fork，使用 GPL-2.0-or-later 许可（除非文件 SPDX 头另有说明），详见 [`LICENSES/`](LICENSES/)。

Kernarium 简介：User-mode Linux 内核编译为原生 arm64 代码并链接进 iOS 运行时框架，内核原生运行不做模拟；用户态程序由 iSH 风格的多线程解释器（或 JIT）执行，支持 SMP。GPU 加速由 [KosmicKrisp](https://docs.mesa3d.org/drivers/kosmickrisp.html)（Vulkan→Metal）与 [Zink](https://docs.mesa3d.org/drivers/zink.html)（OpenGL/GLES）提供。