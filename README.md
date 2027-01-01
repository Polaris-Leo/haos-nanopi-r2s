# NanoPi R2S Lite · HAOS 19.0.rc1

[标准版](https://github.com/Polaris-Leo/haos-nanopi-r2s/releases/tag/v19.0.rc1-r2s.1) 保持独立。本分支 lite-1g 用独立目录、密钥、启动状态分区 UUID、BOARD_ID nanopi-r2s-lite 和 RAUC 兼容名 haos-nanopi-r2s-lite。不要交叉安装更新。请用新目录检出本分支，避免复用标准版输出。

针对 1 GB 的调整如下。

- 内核按 4 核配置，将连续内存池 CMA 从 384 MiB 减到 64 MiB。空闲 CMA 可复用，不能据此推断多出 320 MiB 实际可用内存。大块连续 DMA 分配需要实测。
- 保留 HAOS 的 LZ4 zswap 和默认交换文件策略。swappiness 从 1 调至 10，可能增加 microSD 写入。
- 待写回数据的后台和前台阈值设置为 16 和 64 MiB，降低突发写入期间的内存压力，持续写入可能变慢。运行时日志预算 8 MiB，单文件 2 MiB，保留持久日志设置。
- 保留所有标准版软件包和板卡驱动，不设置 Core 或 Supervisor 的硬性内存上限。

建议用两张备用卡、相同负载对照测试。主机控制台输入 login 后，检查以下项目，分别记录冷启动、空闲、相同集成、备份和更新时的读数。

```sh
grep -E 'MemAvailable|CmaTotal|CmaFree|Dirty|SwapTotal|SwapFree' /proc/meminfo
cat /proc/pressure/memory /proc/swaps /sys/module/zswap/parameters/enabled
cat /proc/sys/vm/swappiness /proc/sys/vm/dirty_background_bytes /proc/sys/vm/dirty_bytes
docker stats --no-stream
journalctl -k -b | grep -Ei 'oom|out of memory|allocation failure'
```


仅适用于原版 NanoPi R2S（RK3328、1 GB DDR4），不适用于 R2S Plus、R2C 或其他板卡。第三方实验固件，未经实机验证。1 GB 内存下首次启动、拉取容器和更新可能耗尽内存。请勿部署到现有 HA 或生产路由器上。

## 构建

更新 lite-1g 分支的 r2s-lite.yml 会触发构建，发布前需为新版选择未使用的 TAG。仅使用标准 ubuntu-24.04 运行器。或在独立的 x86_64 Linux 虚拟机中使用普通用户、rootful Docker、loop 设备和空白工作目录。构建使用特权容器，不要挂载私人文件或数据盘。

```sh
make init
make check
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
