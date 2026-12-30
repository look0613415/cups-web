# 第三方组件与许可（THIRD-PARTY NOTICES）

本文件列出 cups-web 分发物中除自有代码（MIT）之外的组件及许可。
构建产物（镜像 / 二进制）中随附本文件与 `LICENSE`、`NOTICE`。

## 1. Go 依赖（编译进 `/cups-web` 二进制）

| 模块 | 版本 | 许可证 |
|---|---|---|
| github.com/OpenPrinting/goipp | v1.2.0 | BSD-2-Clause |
| github.com/gorilla/mux | v1.8.0 | BSD-3-Clause |
| github.com/gorilla/securecookie | v1.1.1 | BSD-3-Clause |
| github.com/phpdave11/gofpdf | v1.4.2 | MIT |
| golang.org/x/crypto / x/sys / x/exp | v0.47.0 / v0.40.0 / 2025-10-23 | BSD-3-Clause |
| modernc.org/sqlite 及其子模块（libc、mathutil、memory、strutil、token、gc/v3） | 见 go.mod | BSD-3-Clause |
| rsc.io/pdf | v0.1.1 | BSD-3-Clause |
| github.com/google/uuid | v1.6.0 | BSD-3-Clause |
| github.com/dustin/go-humanize | v1.0.1 | MIT |
| github.com/mattn/go-isatty | v0.0.20 | MIT |
| github.com/ncruces/go-strftime | v1.0.0 | MIT |
| github.com/remyoudompheng/bigfft | 2023-01-29 | BSD-3-Clause |
| **github.com/hashicorp/golang-lru/v2** | v2.0.7 | **MPL-2.0** |

**MPL-2.0 说明**：`hashicorp/golang-lru/v2` 以 Mozilla Public License 2.0 授权，属文件级弱 copyleft。
本项目以未修改的形式链接使用该库，未改动其源文件，因此不触发对 cups-web 自有代码的再授权；
其源码可从 <https://github.com/hashicorp/golang-lru> 获取。若修改该库文件，须公开被修改文件的源码。

BSD/MIT 组件的完整许可文本随各自模块源码提供，可用 `go mod download -json <module>` 定位缓存目录后查阅。

## 2. 前端依赖（构建期，产物为静态资源）

| 包 | 许可证 |
|---|---|
| vue、vue-router、@vue/* | MIT |
| @nuxt/ui（Nuxt UI / Reka UI / Tailwind 相关） | MIT |
| jspdf | MIT |
| tailwindcss、@tailwindcss/postcss、postcss、autoprefixer | MIT |
| vite、@vitejs/plugin-vue、unplugin-vue-components | MIT |
| @iconify-json/lucide（图标数据） | ISC / MIT（Lucide 图标为 ISC，Iconify 集合元数据为 MIT） |

前端依赖仅在构建阶段使用，最终静态产物中保留的第三方代码以 MIT/ISC 为主，均允许再分发。

## 3. 随附字体

| 文件 | 许可证 |
|---|---|
| `cmd/server/assets/fonts/NotoSansSC.ttf` | SIL Open Font License 1.1 |
| `cmd/server/assets/fonts/NotoSansSC-OFL.txt` | OFL-1.1 全文（须随字体一并分发） |

字体被 `//go:embed` 编译进二进制，用于生成 PDF；镜像中同时把 OFL 文本放在 `/licenses/`
（见 `cmd/server/fonts.go` 与根 `Dockerfile`），满足 OFL §1 的随附要求。

## 4. 运行时镜像中的系统组件

`Dockerfile` 的 runtime 阶段基于 `debian:bookworm-slim`，通过 apt 安装：

- **LibreOffice**（`libreoffice-core / -writer / -calc / -impress`）— MPL-2.0 与 LGPL-3.0 混合
- **OpenJDK 17 JRE** — GPL-2.0 with Classpath Exception
- **fonts-dejavu-core / fonts-noto-cjk / fonts-arphic-uming / fonts-arphic-ukai / fonts-wqy-zenhei** — Debian DFSG 自由许可（Bitstream Vera、OFL、Arphic Public License 等）
- Debian 基础系统与 libc — LGPL-2.1 / GPL-2.0

上述组件均以**未修改的发行版二进制包**形式使用，属分发（非修改）：
- GPL/LGPL 组件的对应源码由 Debian 归档提供（`deb-src`，包名与版本见镜像内 `dpkg -l`），
  亦可通过 <https://sources.debian.org/> 按包名检索获取；
- MPL-2.0 组件（LibreOffice）源码见 <https://www.libreoffice.org/about-us/source-code/>。

本项目不修改这些组件，也不将其静态链接进自有代码，故不产生对 cups-web 源码的附加义务。

## 5. 不在分发范围内的组件

- **Epson ESC/P-R 2（escpr2）驱动**：受爱普生 EULA 约束，禁止再分发，仓库与镜像中均不含其二进制或 PPD。
- **Epson 专有驱动（`epson-inkjet-printer-201601w`、`epson-printer-utility`）**：默认不再下载/安装。
  `cups/Dockerfile` 仅在显式传入 `--build-arg INSTALL_EPSON_PROPRIETARY_DRIVER=1` 时才安装，且该行为由构建者自行承担 EULA 责任。

## 6. 商标

EPSON、ESC/P-R 为 Seiko Epson Corporation 商标。本项目为第三方非官方打包，与爱普生无隶属、
赞助或授权关系，不享受爱普生产品保修。CUPS 为 OpenPrinting 项目商标。
