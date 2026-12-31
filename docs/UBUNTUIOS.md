# UbuntuiOS 技术说明

本文记录 UbuntuiOS（Kernarium 的 Ubuntu 移植 fork）的加速实现、镜像构成、验证方法与排错。

## 1. 应用层：JIT 引擎（CPU 加速）

### 背景

Kernarium 运行时支持两种用户态执行引擎：gadget 解释器与 JIT。iOS 真机没有 `MAP_JIT`，JIT 可执行内存必须由附加的调试器（StikDebug + `universal.js`）通过 `brk #0xf00d` 握手批准，且一个进程只能按一组 `(guest_memory_mib, guest_processor_count)` 准备一次。原版 App 的 `kernarium_runtime_boot` 从未填写 `use_jit`（默认 `UNSTATED`），也不调用 `prepare_jit`，因此设备上实际一直运行 gadget 引擎。

### 实现

新增 `Kernarium/Kernarium/JitAcceleration.swift`（`@MainActor ObservableObject` 单例）：

- 环境门控：`UBUNTUIOS_JIT_DEBUGGER`。Release 默认启用（`!= "0"`），Debug 默认关闭（需 `= "1"`）；模拟器 `isAvailable == false`。
- `currentLaunch()`：读取 `EmulatorConfiguration.load()` 与 `RootfsImage.selection`，得到当前选中的 flavor（`linux = 0` / `android = 1`）与 `Shape(memoryMiB, vCPUCount)`。
- `prepareIfAttached(flavor:shape:)`：
  - `kernarium_runtime_loader_debugger_attached()` 判断是否已被调试器附加（`sysctl` 的 `P_TRACED`）；
  - 若已附加且尚未准备/失败，在 `Task.detached`（非主线程，符合 `prepare_jit` 要求）依次调用 `kernarium_runtime_loader_select(flavor)` 与 `kernarium_runtime_loader_prepare_jit(1, memoryMiB, vCPUCount)`；
  - 返回值映射：`0 READY` / `4 OTHER_SETTINGS` → 已准备；`2 NO_DEBUGGER` → 可稍后重试；其余 → 本进程失败。
- `nextStartUsesJIT(for:)`：只有当已准备且 `kernarium_runtime_loader_jit_matches_prepared(mem, vCPU) != 0` 时返回 true。
- `turnOnWithStikDebug()`：拼出 `stikdebug://enable-jit?bundle-id=<实际 bundle id>&pid=<pid>&script-name=universal.js`（bundle id 运行时读取，兼容自签重签名），调用 `UIApplication.open`，随后每 500ms 轮询调试器附加，最长 90 秒。

### 启动路径接入（`ContentView.swift`）

- `ContentView`：`.task` 与 `scenePhase == .active` 时调用 `prepareIfAttached()`。
- `EmulatorLauncher.start(view:geometry:)`：
  - 计算 `shape`，调用 `prepareIfAttached(flavor:shape:)`；
  - 若 `isPreparing(for: shape)`，置 `waitingForJIT` 并记录 `pendingStart`，等 `waitForPreparation()` 完成后自动重新进入 `start`，避免用户在准备期间点启动而退回 gadget；
  - 通过 `nextStartUsesJIT(for: shape)` 决定引擎，`runGuest` 中显式写 `request.use_jit = JIT(1)` 或 `GADGETS(2)`。
- 设置页（`EmulatorSettingsView.swift`）：「Acceleration」区块展示状态文字与「Turn on JIT with StikDebug」按钮；`Info.plist` 新增 `LSApplicationQueriesSchemes: stikdebug`。

### 状态机

| 状态 | 触发条件 |
|---|---|
| `off` | 未附加调试器 / 未启用 / 模拟器 |
| `preparing` | 准备任务进行中 |
| `active` | 已准备且 `jit_matches_prepared` 为真 |
| `needsReopen` | 已准备但 shape 与当前配置不符（改了 RAM/vCPU） |
| `failed` | 准备失败（本进程不再重试） |
| `waitingForDebugger` | 已调用 StikDebug，等待附加 |

## 2. 客户机 3D 驱动（GPU 加速）

主机侧原版 Kernarium 已具备完整路径：Virtio-GPU → vhost-user → virglrenderer → Mesa Zink over KosmicKrisp → MTLTexture → UIKit，Vulkan 1.4（Venus）与 OpenGL 4.6 / GLES 3.2 由主机提供。原内置 Ubuntu 镜像缺少 guest 用户态驱动（无 `dri/`、无 Vulkan ICD、无 libGL/libEGL/libvulkan），故 3D 实际不可用。

`tools/rootfs/ubuntu/build-ubuntu-img.sh` 现在会：

1. 以 rootfs 为 `Dir` 使用宿主 `apt-get`（`APT::Architecture=arm64`）更新索引并 `--download-only` 下载：
   `libgl1-mesa-dri mesa-vulkan-drivers libegl1 libgles2 libgl1 libgbm1 libvulkan1 mesa-utils vulkan-tools glmark2-es2-drm glmark2-drm`（含升级 `libdrm2` 等依赖）。
2. 解包：
   - `mesa-vulkan-drivers` **只抽取** `usr/lib/aarch64-linux-gnu/libvulkan_virtio.so` 与 `usr/share/vulkan/icd.d/virtio_icd.json`，丢弃其余厂商驱动（解包约 150 MB）；
   - 其余包（含 `mesa-utils` 的 `eglinfo` / `es2_info` / `glxinfo` / `glxgears` / `vkgears` 等 symlink，以及 `glmark2-es2-drm` / `glmark2-drm` / `glmark2-data`）`dpkg-deb -x` 完整解包。
3. `ldconfig -r "$WORK/rootfs"` 刷新 guest `ld.so.cache`。
4. 交给 `ubuntu-kernarium.sh` 做引导策略与清理。

最终镜像内关键文件（CI 产物已验证）：

| 文件 | 说明 |
|---|---|
| `/usr/lib/aarch64-linux-gnu/dri/virtio_gpu_dri.so` → `libdril_dri.so` (133 KB) | Mesa virgl DRI 驱动（OpenGL 4.6 / GLES 3.2） |
| `/usr/lib/aarch64-linux-gnu/libgallium-26.2.4-...so` (52 MB) | Mesa Gallium（依赖 `libLLVM.so.22.1` 139 MB 等） |
| `/usr/lib/aarch64-linux-gnu/libvulkan_virtio.so` (1.7 MB) | Vulkan Venus ICD |
| `/usr/share/vulkan/icd.d/virtio_icd.json` | Vulkan ICD 描述（api_version 1.4.354） |
| `/usr/bin/vulkaninfo`、`eglinfo`→`eglinfo.aarch64-linux-gnu`、`es2_info`→`es2_info.aarch64-linux-gnu`、`glxinfo`、`vkgears` 等 | 验证工具（`mesa-utils` 提供无后缀 symlink） |
| `/usr/bin/glmark2-es2-drm`、`/usr/bin/glmark2-drm`、`/usr/share/glmark2/` | DRM/GBM 全屏 3D 基准，直接走 virgl，无需 X/Wayland |

内核侧已确认内置：`CONFIG_DRM=y`、`CONFIG_DRM_VIRTIO_GPU=y`、`CONFIG_DRM_VIRTIO_GPU_KMS=y`、`CONFIG_DEVTMPFS=y`。

## 3. 启动加速（镜像策略 `ubuntu-kernarium.sh`）

- 关闭：cloud-init、snapd 全套单元、在线自动更新（apt-daily / unattended-upgrades / motd-news 等计时器）。
- 屏蔽：`ModemManager`、`open-vm-tools`、`vgauth`、`lxd-installer.socket`、`ubuntu-advantage`、`ua-reboot-cmds`、`networkd-dispatcher`、`chrony/chronyd`、`secureboot-db`、`udisks2`、`sysstat`、`mdmonitor` 系列、`e2scrub_reap`、`iscsi/iscsid`、`dm-event`、`uuidd.socket`、`apport` 系列、`rsyslog`、`dmesg.service`、`systemd-networkd-wait-online`、`multipathd`、`lvm2-monitor`。
- `systemd-journald`：`Storage=volatile`、`RuntimeMaxUse=16M`（日志只写内存）。
- udev 规则 `/etc/udev/rules.d/99-kernarium-gpu.rules`：`renderD*` → `GROUP="render" MODE="0666"`，`card*` → `GROUP="video" MODE="0660"`；`ubuntu` 已在 `render` / `video` 组（同时加入 `sudo` / `input` / `audio` / `plugdev` / `adm`）。
- 保留：`serial-getty@ttyS0`、`serial-getty@hvc0`、`getty@tty1`；`systemd-networkd` + netplan DHCP（`en*` / `eth*`）。
- 账户与网络：`ubuntu` 与 `root` 密码均为 `123456`（SHA-512 crypt）；时区 `Asia/Shanghai`；`/etc/resolv.conf` 指向 `10.0.2.3` 与 `1.1.1.1`。

## 4. 验证与排错

### 本地校验镜像（无需启动）

```bash
IMG=ubuntu-26.04.1-arm64-kernarium.ext4
sudo debugfs -R "ls -l /usr/lib/aarch64-linux-gnu/dri" "$IMG"
sudo debugfs -R "stat /usr/lib/aarch64-linux-gnu/libvulkan_virtio.so" "$IMG"
sudo debugfs -R "cat /usr/share/vulkan/icd.d/virtio_icd.json" "$IMG"
sudo debugfs -R "cat /etc/shadow" "$IMG"
sudo debugfs -R "cat /etc/systemd/journald.conf.d/50-kernarium.conf" "$IMG"
```

x86_64 主机上还可用 `qemu-aarch64-static -L rootfs` 运行 `vulkaninfo` / `eglinfo` 验证动态链接（`VK_ICD_FILENAMES` 指向解包后的 `virtio_icd.json` 可验证 `libvulkan_virtio.so` 依赖完整）。

### 客户机内验证

```bash
ls -l /dev/dri                           # card0 + renderD128
dmesg | grep -i virtio_gpu               # 驱动探测与 features
vulkaninfo --summary                     # Vulkan 设备：Virtio / Venus
eglinfo                                  # GBM / Wayland / X11 平台驱动：virtio_gpu
es2_info                                 # GLES 版本与扩展
sudo glmark2-es2-drm                     # tty1 全屏 3D 基准（GLES2/virgl），Ctrl+C 退出
sudo glmark2-drm                         # tty1 全屏 3D 基准（OpenGL/virgl）
cat /etc/systemd/system/ModemManager.service   # -> /dev/null（已屏蔽）
```

### 常见现象

| 现象 | 原因 / 处理 |
|---|---|
| `eglinfo` / `es2_info`: command not found | 旧镜像缺少 `mesa-utils` 的 symlink（已修复），可用带架构后缀的 `eglinfo.aarch64-linux-gnu` 或换新 IPA |
| `vulkaninfo` 报 `Found no drivers!` | ICD 未加载：确认 `/usr/share/vulkan/icd.d/virtio_icd.json` 存在且 `libvulkan_virtio.so` 可读 |
| `glmark2-es2-drm` 打不开 DRM | 需在 tty1 用 `sudo` 运行（需要 DRM master；串口/非控制台会话下无法直接拿显示） |
| 只看到 `llvmpipe` / `swrast` | 未走 virtio-gpu：确认 `/dev/dri/renderD128` 存在、`ubuntu` 在 `render` 组、udev 规则生效 |
| JIT 一直是 `off` | 未安装 StikDebug、未从 StikDebug 启动、或 Release 下设置了 `UBUNTUIOS_JIT_DEBUGGER=0` |
| JIT `needsReopen` | 修改了 guest RAM / vCPU 数，从 StikDebug 重新打开 App |
| 登录失败 | 确认小写 `ubuntu` / `123456`；新版会自动删除 Documents 里旧版残留的 `.img` 并安装 `.ext4` |
| 改动重启后丢失 | 内置镜像按只读 + 每次重建的临时 overlay 启动，属 Kernarium 现有行为；持久化请使用自定义镜像放入 Documents 并在设置中选择 |

## 5. 构建产物

### 当前公开 Release（build 5，内置 Firefox 完整版）

| 文件 | 内容 |
|---|---|
| `UbuntuiOS-1.0.3-build5-firefox.ipa` | 完整安装包，1,415,235,081 字节（约 1.32 GiB），sha256 `89183891f04ce9aab9fe1600786fd06c5aa312c2792651c0b4f97b3c5ae6fbd5` |
| App 版本 | 1.0.3（`CFBundleVersion` 5）；首次启动弹出 AUGUS 与 AI 伙伴开源仓库提示 |
| 内置应用 | Firefox 中文版（/opt/firefox）、LibreOffice Writer / Calc / Impress + 中文语言包、VLC、GNOME 应用套件 |
| 下载页 | <https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/tag/v1.0.3-build5-firefox> |

### 旧公开 Release（build 4，GNOME 50 修复完整版）

| 文件 | 内容 |
|---|---|
| `UbuntuiOS-1.0.2-build4-gnome-fix.ipa` | 完整安装包，1,097,968,066 字节（约 1.02 GiB），sha256 `b6f420d5051881e09d511ee21f8fc782b9dee17ebb0e5e63bc4e6441695e0fdf` |
| 内置 rootfs | `ubuntu-26.04.1-arm64-kernarium.ext4`，3,529,502,720 字节，sha256 `b74d7657b9b7762187e3ecb22bc7a0b82f9c02586b22059a6e46533d2619ce0b` |
| App 版本 | 1.0.2（`CFBundleVersion` 4，bundle id `com.imxieyi.Kernarium`）；首启检测到旧 `1.0.2-3` rootfs 后会自动替换 |
| 下载页 | <https://github.com/2cn79nfpnb-png/UbuntuiOS/releases/tag/v1.0.2-build4-gnome-fix> |

build 4 的 rootfs 修复包括：补齐 GDM 的 `gdm-theme.gresource` / `gdm-icons.gresource` alternatives 链接，删除缺少 `<mode>` 的无效 `monitors.xml`，为 GDM greeter 补 `scaling-factor=uint32 1` 并重新生成 `greeter-dconf-defaults`，以及预生成 fontconfig 字体缓存。

### GitHub Actions 通用 artifacts（源码构建）

| Artifact | 内容 |
|---|---|
| `boot-base-aarch64` | `uml-boot-base-aarch64.cpio.gz` |
| `ubuntu-rootfs-img` | `ubuntu-26.04.1-arm64-kernarium.ext4`（按对应 workflow run 生成；`main` 分支仍是旧 LXQt / XFCE 构建，GNOME 50 见 `ubuntu-desktop-gnome` 分支） |
| `Kernarium-unsigned-ipa` | `Kernarium-unsigned.ipa` + `sha256.txt`（按 workflow run 生成，不等同于 build 4 Release 完整包） |

`ipa` job 通过 `fileSystemSynchronizedGroups` 自动收录新增的 `JitAcceleration.swift` 与内置 `.ext4`，无需手改 `project.pbxproj`。

## 6. 上游同步与 KVM 限制

2026-12-30：`main` 已合并上游 Kernarium `4c56c337`（基线为 2026-12-01 的 `66be6aed`），合并时保留 UbuntuiOS 的 Ubuntu 根镜像脚本、Info.plist、JIT 加速、GNOME 打包与文档改动，并继续适配 iOS 26.5 SDK（音频会话、手柄设置、JIT display link 中的 iOS 27 API 走兼容分支）。

- 上游带来的 CPU / GPU 加速更新位于 `darwin/cpu/`、`darwin/device/gpu/`、`dependencies/`、`kernel/` 等目录；本次仅完成代码同步，仍需通过 macOS CI 重新构建并验证 IPA。
- **KVM 不可用**：UbuntuiOS 的 Linux 是 User-Mode Linux 客户机，运行在 iOS 应用用户态（EL0），没有 `/dev/kvm`，也无法访问 arm64 EL2 虚拟化；因此容器里不能使用 KVM 加速。Docker 可以运行，但其中的 QEMU/KVM 只能退化为 QEMU TCG 软件模拟。

## 7. 内置应用与首次启动提示（build 5）

- 根镜像脚本 `tools/rootfs/ubuntu/install-firefox.sh` 从 Mozilla 官方下载 Firefox Linux arm64 简体中文 `tar.xz`，解压到 `/opt/firefox`，创建 `/usr/local/bin/firefox`、桌面入口和 hicolor 图标；Ubuntu 26.04 的 `firefox` deb 只是 snap 过渡包，因此不使用 apt 的 `firefox`。
- `build-ubuntu-img.sh` 另外预装 `libreoffice-writer`、`libreoffice-calc`、`libreoffice-impress`、`libreoffice-l10n-zh-cn`、`vlc` 以及 Firefox 需要的 GTK3/X11/ALSA 运行库。
- App 在 `ContentView.swift` 中用 `@AppStorage("ubuntuiOS.welcomeShown")` 记录首次启动；第一次打开时弹出“欢迎使用 UbuntuiOS”，文案说明此应用为 AUGUS 与它的 AI 伙伴缔造的开源仓库项目，地址 <https://github.com/2cn79nfpnb-png/UbuntuiOS>，提供“打开开源仓库”和“开始使用”两个按钮。
- 同时带回 `ubuntu-desktop-gnome` 分支的 GDM 修复（Yaru gresource alternatives 链接、删除无效 `monitors.xml`、GDM `scaling-factor=uint32 1`、重建 `greeter-dconf-defaults`、预生成 fontconfig 缓存）和 Retina mode 2×（804×1556，GPU 像素约为原来的 44%）。
- 构建工作流改用 `deps-sources-v2-${{ hashFiles('dependencies/**') }}` 缓存键，避免旧 zlib base commit 导致 `Prepare sources` 失败；并删除了与 `package-ios-frameworks.sh --sdk device` 重复的 Linux/Android runtime 构建步骤。
