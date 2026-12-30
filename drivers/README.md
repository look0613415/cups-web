# drivers/

第三方打印机驱动包（vendored）。这些目录与仓库其它部分（MIT）授权不同，见各目录内的 LICENSE。

## escpr-merged-multiarch-1.4.4.tar.gz

爱普生 ESC/P-R Linux CUPS 驱动整合包，来源仓库：
<https://github.com/look0613415/Epson-ESC-P-R-amd64-arm64-armhf>（tag `v1.4.4`）

- 大小 9,903,110 B ｜ SHA256 `3b446a822363d5ce5dc82ff290cbfb399621a66b5a371eed4e78febe4df1e99d`
- 内容：一代 `escpr` 1.7.8（568 PPD）+ 1.8.10（622 PPD），amd64 / arm64 / armhf 三架构二进制，
  `install.sh` / `uninstall.sh`，机型清单与合规文档。
- **不含任何二代 `escpr2` 二进制或 PPD**（爱普生 EULA 禁止再分发）。`install.sh` 只保留二代的装载逻辑：
  `--v2-deb <官方deb>` 或 `--v2-src <解包目录|源码编译树>`，由用户自行提供。
- 本目录内容以 **GPL-2.0** 授权（见压缩包内 `LICENSE`），与仓库其余 MIT 代码分开授权；
  两者聚合在同一仓库不影响各自许可，但再分发本压缩包时须保留其许可证与声明。

### 用法

```bash
# 在目标 CUPS 主机上
tar xzf drivers/escpr-merged-multiarch-1.4.4.tar.gz -C /tmp
cd /tmp/escpr-merged-multiarch-1.4.4
sudo ./install.sh -y                 # 只装一代（开箱即用）
sudo ./install.sh -y --v2-deb epson-inkjet-printer-escpr2_1.2.44_amd64.deb   # 另加二代
sudo ./uninstall.sh
```

脚本行为要点：按 `uname -m` 选架构、按 glibc 是否 ≥ 2.38 自动选一代版本、
用 `cups-config --serverbin` 定位 filter 目录（避免落在 `/usr/local/lib/cups/filter` 导致“装了不打”）。
详细说明见压缩包内 `README.md`。

### 校验

```bash
sha256sum drivers/escpr-merged-multiarch-1.4.4.tar.gz
# 3b446a822363d5ce5dc82ff290cbfb399621a66b5a371eed4e78febe4df1e99d
```
