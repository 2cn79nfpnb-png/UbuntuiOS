# UbuntuiOS

Ubuntu 26.04.1 LTS (arm64) 在 iPhone/iPad 上的移植版（基于 Kernarium），内置 ext4 镜像，开箱即用。

- 应用名：**UbuntuiOS**
- 默认账号：`ubuntu` / `123456`（root 密码同为 `123456`）
- 内置镜像：`ubuntu-26.04.1-arm64-kernarium.img`（首启复制到 Documents）

## 加速（本 fork 的新增）

1. **CPU：JIT 引擎（StikDebug）**
   - 设置页 → Acceleration：显示 JIT 状态，可一键「Turn on JIT with StikDebug」。
   - 也可直接用 StikDebug 以 `universal.js` 启动 UbuntuiOS；App 检测到调试器后自动调用
     `kernarium_runtime_loader_prepare_jit`，并在启动 guest 时显式传入
     `use_jit = KERNARIUM_RUNTIME_ENGINE_JIT`（无 JIT 时显式传 gadgets=2）。
   - 环境变量 `UBUNTUIOS_JIT_DEBUGGER=0` 可强制关闭（`=1` 在 Debug 构建启用）。
2. **GPU：guest 端 3D 驱动（Virtio-GPU）**
   - 镜像内已装 Mesa 26.2：`virtio_gpu_dri.so`（virgl：OpenGL 4.6 / GLES 3.2）
     与 `libvulkan_virtio.so` + `virtio_icd.json`（Vulkan 1.4 Venus）。
   - 主机侧沿用 Kernarium：vhost-user virglrenderer → Mesa Zink over KosmicKrisp → Metal。
   - 验证命令：`vulkaninfo --summary`、`eglinfo`、`es2_info`、`dmesg | grep -i virtio_gpu`。
3. **启动：精简 systemd 服务**
   - 屏蔽 ModemManager / open-vm-tools / lxd / ua / chrony / udisks2 / sysstat /
     mdmonitor / e2scrub / rsyslog / apport / networkd-wait-online 等；
     journald 改为 volatile（只写内存）。

## 构建

GitHub Actions：`.github/workflows/build-kernarium-ipa.yml`
产物：`Kernarium-unsigned-ipa`（未签名 IPA，需自签安装）。