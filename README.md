# NanoPi R2S Lite 3 · HAOS 19.0.rc1

仅供原版 RK3328 R2S 1 GB 备用卡测试。保留 [Lite 2](https://github.com/Polaris-Leo/haos-nanopi-r2s/releases/tag/v19.0.rc1-r2s-lite.2)、[Lite 1](https://github.com/Polaris-Leo/haos-nanopi-r2s/releases/tag/v19.0.rc1-r2s-lite.1) 和标准版。Lite 3 发布文件带有 -lite3 后缀。请先把完整备份与恢复密钥保存到板外，关机后换备用卡。不要覆盖原卡。两张克隆了相同配置的卡不要同时联网。

## 相比 Lite 2 的调整

| 调整 | 目标与取舍 |
|---|---|
| Linux 使用 -Os 编译 | 减少常驻内核代码体积，保留驱动及调试能力。部分操作可能变慢 |
| Docker 镜像层并发下载数从默认 3 调到 1 | 减少 Core、Supervisor 和应用更新时的并行工作量。更新可能更慢，不限制同时发起的更新任务数，也不限制 RAUC |
| Docker、containerd 的服务环境设 GOGC=65 | 提前回收 Go 堆，可能多用 CPU。不对容器设硬性内存上限 |
| 脏页后台回写和写入限速阈值从 16 / 64 调至 8 / 32 MiB | 减少等待写回的数据量，可能增加小批量写入。阈值不等于整机内存上限 |
| ext4 数据分区增加 lazytime | 合并仅涉及时间戳的写入，保留原有 commit=30、日志和 fsync。异常掉电后最近的时间戳可能过期 |
| journald 压缩阈值从 512 降至 256 字节，持久日志预算从 500 降至 128 MiB，单文件 16 MiB | 尝试压缩更多日志并控制占用，可能缩短日志留存。预算不等于每日写入量。保留持久日志和 Home Assistant Recorder |

目标是降低压力，实际差异尚未实机测量。首次启动仍需创建交换文件、下载并解压容器。保留 4 核、64 MiB CMA、LZ4 zswap、swappiness=10、运行时日志 8 MiB、完整软件包和 Lite 2 的指示灯与串口。空闲 CMA 可复用。

## 指示灯

| SYS 红灯 | 观察到的阶段 |
|---|---|
| 常亮或不亮 | 不能判断启动阶段，请看串口 |
| 心跳双闪，随负载变化 | Linux 已控制 LED，用户空间指示服务尚未接管 |
| 等间隔快闪，每秒 4 次 | 服务已运行，未检测到板载网口同时具有链路和全局作用域 IPv4 |
| 每秒 1 次，亮灭各半秒 | 至少一个板载网口已有链路和 IPv4，未检测到本机 8123 监听 |
| 每 2 秒短闪 1 次 | 已有链路和 IPv4，检测到 TCP 8123 监听，可能仍在准备页面 |

每 5 秒采样。监测默认网络命名空间的两个物理接口，不覆盖自定义 VLAN、桥接或纯 IPv6。端口监听不能证明 Core、Supervisor、DHCP、DNS 或外网都正常。用户空间退出后 timer 可能保持最后状态。WAN 绿灯对应板载 GMAC，LAN 对应板载 USB RTL8153。链路建立时亮，收发时闪。灯态不改变端口的网络角色，不提供路由器功能。

## 采集串口

断电后核对 [V1.1 原理图第 10 页](https://wiki.friendlyelec.com/wiki/images/0/0f/NanoPi-R2S-V1.1-2009-Schematic.pdf#page=10) 和板上 DBG_UART 丝印。针 1 GND 接地，针 2 TX 接转换器 RX。初次仅监听，不接针 3 RX 和任何供电脚。使用支持 1500000 波特的 3.3 V TTL 转接器，8N1，无流控，先开日志再给板供电。

保留 U-Boot 5 秒中断窗口。首次让它自动启动，不发送数据。记录 R2S 00 到 06 的最后阶段、R2S STOP 编号及其前后输出。出现 HAOS> 是引导程序，出现 ha > 是系统命令行。启动失败会消耗尝试次数，避免反复断电。无输出时核对接线、波特率和供电。不要执行 saveenv、mmc write 或手动清空状态。提交日志前隐去令牌、地址等隐私信息。

## NanoPi R2S Lite · HAOS 19.0.rc1

[标准版](https://github.com/Polaris-Leo/haos-nanopi-r2s/releases/tag/v19.0.rc1-r2s.1) 保持独立。本分支 lite-1g 用独立目录、密钥、启动状态分区 UUID、BOARD_ID nanopi-r2s-lite 和 RAUC 兼容名 haos-nanopi-r2s-lite。不要交叉安装更新。请用新目录检出本分支，避免复用标准版输出。

## 对照测试

在设置 → 设备与服务中添加 System Monitor，启用可用内存、CPU、交换空间和可用的内存压力实体。先记录冷启动完成后 30 分钟和 24 小时空闲基线，再比较相同版本的容器更新。无串口也可用界面做初筛。采样间隔较长会漏掉短时峰值。

建议用两张备用卡、相同负载对照测试。主机控制台输入 login 后，检查以下项目，分别记录冷启动、空闲、相同集成、备份和更新时的读数。

```sh
grep -E 'MemAvailable|CmaTotal|CmaFree|Dirty|SwapTotal|SwapFree' /proc/meminfo
cat /proc/pressure/memory /proc/swaps /sys/module/zswap/parameters/enabled
cat /proc/sys/vm/swappiness /proc/sys/vm/dirty_background_bytes /proc/sys/vm/dirty_bytes
systemctl show docker containerd -p Environment
cat /etc/docker/daemon.json
grep ' /mnt/data ' /proc/mounts
awk '{print "SD sectors written", $7}' /sys/block/mmcblk0/stat
docker stats --no-stream
journalctl -k -b | grep -Ei 'oom|out of memory|allocation failure'
```

在同样的测试时长内，记录更新前后第 7 列写扇区计数的差值，除以 2048 得到主机写入 MiB。不能跨重启相减，也不能由此推断闪存内部写放大。更新中每 2 秒采样 MemAvailable 的最低值，并检查 PSI、交换占用、容器重启与更新耗时。避免把采样结果持续写回测试卡。若出现 OOM、更新失败或持续卡顿，请正常关机并换回原卡。

仅适用于原版 NanoPi R2S（RK3328、1 GB DDR4），不适用于 R2S Plus、R2C 或其他板卡。第三方实验固件，未经实机验证。1 GB 内存下首次启动、拉取容器和更新可能耗尽内存。请勿部署到现有 HA 或生产路由器上。

## 构建

更新 lite-1g 分支的 r2s-lite.yml 会触发构建，发布前需为新版选择未使用的 TAG。仅使用标准 ubuntu-24.04 运行器。或在独立的 x86_64 Linux 虚拟机中使用普通用户、rootful Docker、loop 设备和空白工作目录。构建使用特权容器，不要挂载私人文件或数据盘。

```sh
make init
make check
bash tests/preflight.sh
bash tests/leds.sh
bash tests/boot.sh
bash tests/metadata.sh
make container
(cd output/images && sha256sum -c SHA256SUMS)
```

基于 [R5S 下游树](https://github.com/Polaris-Leo/haos-nanopi-r5s)，用 BR2_EXTERNAL_EXTRA 加载本板配置。固定 HAOS 19.0.rc1、Linux 6.18.70、U-Boot 2026.04 nanopi-r2s-rk3328、原生 TPL 和 TF-A v2.12 rk3328。Linux 设备树 rk3328-nanopi-r2s，板载 GMAC 和 USB 3.0 RTL8153 双千兆，检查 r8152 驱动及固件。Core 使用 qemuarm-64 的 AArch64 容器，原生运行。保留 Supervisor、GenericAarch64 OS Agent 和 RAUC A/B。每次 Actions 构建使用一次性开发签名密钥，不提供官方 OTA 或跨次构建更新。可重复执行构建流程，密钥等因素会改变镜像摘要。

## 备用卡实机验收

1. 下载同一预发布的两个文件，执行 sha256sum -c *.img.xz.sha256 和 xz -t *.img.xz。仅将解压后的整盘镜像写入已确认可清空的备用 microSD。拔除原卡和所有 USB 存储，不使用 eFlasher。备妥稳定的 5 V / 2 A 电源，核实板卡插口和串口针序。断电连接 3.3 V TTL，交叉 TX/RX、共地、不接 VCC，1500000 8N1。
2. 先观察串口，5 秒内中断 U-Boot。用 mmc list、mmc dev 1、mmc info、part list mmc 1 和 printenv bootcmd 核实卡和分区。仅在确认正确后 run bootcmd。脚本检查控制树、系统树、SD 路径、分区 UUID、起点和长度。第 7 分区起始 0x128000，长 0x4000 扇区，仅前 32 KiB 用于引导状态。Linux 下核对 /dev/r2s-bootstate 指向 mmcblk0p7。异常立即停机，勿执行 saveenv。
3. 确认内核进入 HAOS 后，分别单接两个网口至隔离的 DHCP 网络，核对链路、地址、路由、DNS 和 ghcr.io 的 HTTPS 可达性。检查 ha supervisor info、ha core info、ha os info、ha core logs，浏览器访问 http://设备IP:8123 。关注内存和 OOM 日志，重启确认配置持久化。
4. 检查 rauc status 和 fw_printenv。仅在独立环境中保留同一套 keys，构建两版兼容包，在备用卡上验证更新到另一个槽、成功标记及未标记成功时重试耗尽回退。预发布只提供整盘测试镜像。恢复时断电换回原卡。
