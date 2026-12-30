# drivers/

第三方打印机驱动包（vendored）。本目录以 **GPL-2.0** 授权，与仓库其余部分（MIT）分开，
详见根目录 [`NOTICE`](../NOTICE) 与各目录内的 LICENSE。

## escpr-merged-multiarch-1.4.5.tar.gz

爱普生 ESC/P-R Linux CUPS 驱动整合包，来源仓库：
<https://github.com/look0613415/Epson-ESC-P-R-amd64-arm64-armhf>（tag `v1.4.5`）

- 大小 19,712,637 B ｜ SHA256 `bc62fc1b71541d25f5e5cd7c1f611006de652f2f3ca1e8a406dce20fe24ceb1c`
- 内容：一代 `escpr` 1.7.8（568 PPD）+ 1.8.10（622 PPD），amd64 / arm64 / armhf 三架构二进制，
  `install.sh` / `uninstall.sh`，机型清单、合规文档，以及 **`sources/` 内的完整对应源代码**。
- **不含任何二代 `escpr2` 二进制或 PPD**（爱普生 EULA 禁止再分发）。`install.sh` 只保留二代的装载逻辑：
  `--v2-deb <官方deb>` 或 `--v2-src <解包目录|源码编译树>`，由用户自行提供。

### GPL-2.0 源码可得性

包内 `sources/` 附有一代 1.7.8 与 1.8.10 的**完整对应源代码**
（`epson-inkjet-printer-escpr_{1.7.8,1.8.10}.orig.tar.gz`，取自 Debian 归档的同名上游包，未改动），
满足 GPLv2 §3(a)：以目标代码分发时随附对应源码，因此本仓库再分发该压缩包**不需要**额外的书面报价或链接承诺。
源码内 PPD 与包内 PPD 已逐一比对（568 / 622，文件名差异 0），可自行重建校验。

### 用法

```bash
# 在目标 CUPS 主机上
tar xzf drivers/escpr-merged-multiarch-1.4.5.tar.gz -C /tmp
cd /tmp/escpr-merged-multiarch-1.4.5
sudo ./install.sh -y                 # 只装一代（开箱即用）
sudo ./install.sh -y --v2-deb epson-inkjet-printer-escpr2_1.2.44_amd64.deb   # 另加二代
sudo ./uninstall.sh
```

脚本行为要点：按 `uname -m` 选架构、按 glibc 是否 ≥ 2.38 自动选一代版本、
用 `cups-config --serverbin` 定位 filter 目录（避免落在 `/usr/local/lib/cups/filter` 导致“装了不打”）。
详细说明见压缩包内 `README.md`。

### 校验

```bash
sha256sum drivers/escpr-merged-multiarch-1.4.5.tar.gz
# bc62fc1b71541d25f5e5cd7c1f611006de652f2f3ca1e8a406dce20fe24ceb1c
```
