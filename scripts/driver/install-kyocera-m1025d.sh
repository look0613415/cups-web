#!/usr/bin/env bash
# 京瓷 ECOSYS M1025d / FS-1025MFP GDI 一体机驱动（issue #58）：打印侧。
#
# ────────────────────────────────────────────────────────────────────
# 驱动来源
# ────────────────────────────────────────────────────────────────────
# 从本仓库自维护的 GitHub Releases 镜像（tag = cups-driver）下载单个 zip，
# 与 install-sharp.sh / install-konica-bizhub.sh 同一策略（厂商 CDN 在 CI 里
# 不稳定）。zip 内容：
#   Kyocera_FS-1025MFPGDI.ppd     打印 PPD（MIT，原样再分发）
#   rastertokpsl                  CUPS raster filter（京瓷官方 KPSL 转换器，x86-64）
#   qemu-x86_64-static            arm64 上跑 x86-64 filter 的模拟器
#   amd64-root/                   32 个共享库的最小 sysroot（实测依赖闭包）
# 升级版本时：① 重新打包 zip 上传到 cups-driver release；
#             ② 同步更新 DRIVER_ZIP_SHA256 与下面各文件的 MD5 常量。
#
# 为什么这台机器只能用京瓷自家的 filter：
#   M1025d 属于 GDI / host-based 家族（FS-1020MFP / FS-1025MFP / FS-1040 /
#   FS-1060DN / FS-1120MFP / FS-1125MFP / P1025 / P1025d / M1520h / M1025），
#   机器没有 PCL、也没有 PostScript。pxlmono / pcl6 / Gutenprint / foomatic /
#   IPP Everywhere / AirPrint 全部不出图，只有京瓷的 rastertokpsl 能生成 KPSL
#   数据流（输出以魔数 "LSPK" 开头）。
#
# ────────────────────────────────────────────────────────────────────
# 架构：厂商只有 x86-64 二进制，arm64 用 qemu-user 模拟
# ────────────────────────────────────────────────────────────────────
# 退出码约定（全部 install-*.sh 共同遵守）：0 = 成功；3 = 当前架构不支持；
# 其他非零 = 真正的失败。必须用 3 而不是 0 —— driver-install 对 0 会照常写
# manifest.txt，Web UI 于是显示"已安装"。
#
#   amd64  → filter 直接装到 /usr/lib/cups/filter/rastertokpsl
#   arm64  → qemu-x86_64-static + amd64 sysroot 放在 /usr/lib/cups/kyocera-m1025d，
#            rastertokpsl 变成一层 exec wrapper。已在 Ubuntu 20.04 aarch64
#            (CUPS 2.3.1) 实测：CUPS 作业输出 3692 字节、文件头 LSPK。
#   armhf  → exit 3。filter 是 64 位 x86-64 ELF，32 位 ARM 用户态跑不了
#            64 位 qemu-user，没有可行路径。
#
# ⚠️ 为什么 runtime 必须放在 /usr/lib/cups/ 下而不是 /usr/local/lib/：
#   driver-install 的文件级快照按路径前缀白名单（ALLOWED_PREFIXES）采集产物，
#   白名单含 /usr/lib/cups 但不含 /usr/local/lib。放错位置 → 20MB runtime 不进
#   manifest → 容器重建后 sysroot 消失，filter 变成找不到 loader 的破 wrapper。
#   同时 CUPS 的 filter 以 lp 用户运行，这个目录必须 chmod a+rX，否则 filter
#   立刻 status 1、error_log 只报 "Unable to open raster stream - : Broken pipe"
#   这种看着像 ghostscript 坏了的假象。
#
# ────────────────────────────────────────────────────────────────────
# 关于扫描（v1.0.0 起本驱动只含打印）
# ────────────────────────────────────────────────────────────────────
# 旧实现曾同时装京瓷官方 SANE 包做扫描。那套依赖一份不在官方 deb 里的
# libsane-kyocera.so.1.3.1 特殊构建（官方 deb 自带的那份在设备接入时
# scanimage -L 直接段错误 rc=139），而那份构建没有稳定的官方下载渠道，
# 无法在只有公开来源的前提下重建。因此当前版本只交付打印；扫描需要时用
# 旧快照或自行准备该后端。
#
# PPD 侧：`cupstestppd` 会报 8 条 `*UIConstraints` 引用了 PPD 里不存在的
# *InputSlot（厂商 PPD 缺陷，CUPS 运行时忽略无效约束，不影响打印）。PPD 文件头
# 的 MIT 条款要求"内容不得改动"，所以这里**原样安装**，不做任何修补。

set -eo pipefail

ARCH="$(dpkg --print-architecture)"
case "${ARCH}" in
    amd64|arm64) ;;
    *)
        echo "[kyocera-m1025d] SKIP: 厂商只提供 x86-64 二进制（rastertokpsl），当前架构 ${ARCH}"
        echo "[kyocera-m1025d]       arm64 走 qemu-user 模拟可用；armhf 等 32 位架构无可行路径"
        exit 3
        ;;
esac

# ────────────────────────────────────────────────────────────────────
# 配置（升级版本时同步更新这一组）
# ────────────────────────────────────────────────────────────────────
DRIVER_ZIP="kyocera-m1025d-driver.zip"
# zip 会被解压出可执行文件并以 root 运行，下载又经过第三方 GitHub 反代，所以按
# SHA256 校验（由 github_download 强制，缺哈希直接拒绝下载）。zip 内部各文件仍
# 留一份 MD5：它们参与安装流程，MD5 能直接定位"哪个文件换了"。
DRIVER_ZIP_SHA256="56274fdcfa640c690f1c6875efdbb54f9a613e768a5d55b814ce352fcbc3901c"
MIRROR_URL="https://github.com/look0613415/cups-web/releases/download/cups-driver/${DRIVER_ZIP}"

# ── GitHub 下载：镜像优先 + 上游兜底 + 强制 SHA256 ──────────────────────
_GH_LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/github-download.sh"
if [ ! -f "${_GH_LIB}" ]; then
    echo "[kyocera-m1025d] FATAL: 缺少 ${_GH_LIB}"
    exit 1
fi
# shellcheck source=scripts/driver/github-download.sh
. "${_GH_LIB}"

PPD_NAME="Kyocera_FS-1025MFPGDI.ppd"
PPD_MD5="31fac1d653fc17a7670863bedf8040c9"
FILTER_NAME="rastertokpsl"
# 与旧版 zip 里的完全相同（同一个官方二进制），说明 filter 本身没变过。
FILTER_MD5="6347a56270d8ba2d954a1fa10942ab74"
QEMU_NAME="qemu-x86_64-static"
QEMU_MD5="9792820ae96f032e85c720f38fdfcc9f"
SYSROOT_NAME="amd64-root"

# PPD 的 *cupsFilter 写的是绝对路径 /usr/lib/cups/filter/rastertokpsl，不能改。
PPD_INSTALL_DIR="/usr/share/cups/model/Kyocera"
FILTER_INSTALL_PATH="/usr/lib/cups/filter/rastertokpsl"
# arm64 runtime（qemu + sysroot + 原始 filter）。落在 ALLOWED_PREFIXES 内。
RUNTIME_DIR="/usr/lib/cups/kyocera-m1025d"

BUILD_DIR="$(mktemp -d /tmp/kyocera-m1025d.XXXXXX)"

# ────────────────────────────────────────────────────────────────────
# 失败回滚
# ────────────────────────────────────────────────────────────────────
# driver-install 在脚本非零退出时只丢弃快照数据、**不会**回滚系统里已经落地的
# 改动，所以这里自己清掉本次安装产生的东西。只删本脚本显式安装的路径。
INSTALL_OK=0

_rollback() {
    [ "${INSTALL_OK}" = "1" ] && return 0
    echo "[kyocera-m1025d] 安装未完成，回滚本次改动..."
    rm -f "${FILTER_INSTALL_PATH}" 2>/dev/null || true
    rm -f "${PPD_INSTALL_DIR}/${PPD_NAME}" 2>/dev/null || true
    rmdir "${PPD_INSTALL_DIR}" 2>/dev/null || true
    rm -rf "${RUNTIME_DIR}" 2>/dev/null || true
    return 0
}
trap '_rollback; rm -rf "${BUILD_DIR}"' EXIT

_verify_md5() {
    local file="$1" want="$2" got
    got="$(md5sum "${file}" 2>/dev/null | awk '{print $1}')"
    if [ "${got}" != "${want}" ]; then
        echo "[kyocera-m1025d] FATAL: md5 不匹配：${file}"
        echo "[kyocera-m1025d]   期望 ${want}"
        echo "[kyocera-m1025d]   实际 ${got:-<无法读取>}"
        exit 1
    fi
}

# ────────────────────────────────────────────────────────────────────
# 下载 & 解压 & 校验
# ────────────────────────────────────────────────────────────────────
echo "[kyocera-m1025d] downloading from mirror ${MIRROR_URL}"
github_download "${MIRROR_URL}" "${BUILD_DIR}/${DRIVER_ZIP}" "${DRIVER_ZIP_SHA256}"

# amd64 只装两个文件，arm64 还要整棵 sysroot，所以整包解压（-o 覆盖）。
unzip -o "${BUILD_DIR}/${DRIVER_ZIP}" -d "${BUILD_DIR}/x" >/dev/null

_verify_md5 "${BUILD_DIR}/x/${PPD_NAME}" "${PPD_MD5}"
_verify_md5 "${BUILD_DIR}/x/${FILTER_NAME}" "${FILTER_MD5}"

# ────────────────────────────────────────────────────────────────────
# 安装 PPD
# ────────────────────────────────────────────────────────────────────
mkdir -p "${PPD_INSTALL_DIR}"
install -m 0644 -o root -g root "${BUILD_DIR}/x/${PPD_NAME}" "${PPD_INSTALL_DIR}/${PPD_NAME}"
echo "[kyocera-m1025d] PPD installed: ${PPD_INSTALL_DIR}/${PPD_NAME}"

if [ "${ARCH}" = "amd64" ]; then
    # ────────────────────────────────────────────────────────────────
    # amd64：直接装官方 filter
    # ────────────────────────────────────────────────────────────────
    # CUPS 要求 filter 属主为 root 且 group/other 不可写；zip 里它是 0644，
    # 必须显式给可执行位。
    install -m 0755 -o root -g root "${BUILD_DIR}/x/${FILTER_NAME}" "${FILTER_INSTALL_PATH}"
    echo "[kyocera-m1025d] filter installed: ${FILTER_INSTALL_PATH}"
else
    # ────────────────────────────────────────────────────────────────
    # arm64：qemu-user + 最小 amd64 sysroot
    # ────────────────────────────────────────────────────────────────
    _verify_md5 "${BUILD_DIR}/x/${QEMU_NAME}" "${QEMU_MD5}"
    [ -d "${BUILD_DIR}/x/${SYSROOT_NAME}" ] || {
        echo "[kyocera-m1025d] FATAL: zip 里缺少 ${SYSROOT_NAME}/，无法在 arm64 上模拟执行"
        exit 1
    }

    rm -rf "${RUNTIME_DIR}"
    mkdir -p "${RUNTIME_DIR}"
    install -m 0755 -o root -g root "${BUILD_DIR}/x/${QEMU_NAME}" "${RUNTIME_DIR}/${QEMU_NAME}"
    # 原始 filter 留原样，由 wrapper 调 qemu 执行。
    install -m 0755 -o root -g root "${BUILD_DIR}/x/${FILTER_NAME}" "${RUNTIME_DIR}/${FILTER_NAME}-bin"
    cp -a "${BUILD_DIR}/x/${SYSROOT_NAME}" "${RUNTIME_DIR}/${SYSROOT_NAME}"

    # sysroot 的 loader 必须是可执行的实体文件：qemu 的 -L 会去 <sysroot>/lib64/
    # 找动态链接器，缺可执行位就直接 "No such file or directory"。
    chmod 0755 "${RUNTIME_DIR}/${SYSROOT_NAME}/lib64/ld-linux-x86-64.so.2" 2>/dev/null || true
    # CUPS filter 以 lp 用户运行：整个 runtime 必须全局可读可执行。
    chmod -R a+rX "${RUNTIME_DIR}"

    cat > "${FILTER_INSTALL_PATH}" <<EOF
#!/bin/sh
# 由 cups-web 的 kyocera-m1025d 驱动生成：在 arm64 上用 qemu-user 执行京瓷的
# x86-64 rastertokpsl。runtime 必须放在 /usr/lib/cups 下（驱动快照白名单内）
# 且保持 a+rX（CUPS filter 以 lp 用户运行）。
exec ${RUNTIME_DIR}/${QEMU_NAME} -L ${RUNTIME_DIR}/${SYSROOT_NAME} ${RUNTIME_DIR}/${FILTER_NAME}-bin "\$@"
EOF
    chmod 0755 "${FILTER_INSTALL_PATH}"
    echo "[kyocera-m1025d] qemu runtime installed: ${RUNTIME_DIR} ($(du -sh "${RUNTIME_DIR}" | awk '{print $1}'))"
    echo "[kyocera-m1025d] wrapper installed: ${FILTER_INSTALL_PATH}"

    # 安装后自检：以 lp 用户跑一次，应当输出 usage（说明 qemu + sysroot + libcups
    # 全部加载成功）。跑不起来说明架构/权限有问题，宁可现在就失败。
    _probe="$(su -s /bin/sh lp -c "${FILTER_INSTALL_PATH}" 2>&1 || true)"
    if printf '%s' "${_probe}" | grep -qi 'rastertop'; then
        echo "[kyocera-m1025d] self-test ok: ${_probe%%$'\n'*}"
    else
        echo "[kyocera-m1025d] FATAL: qemu 自检失败，filter 无法启动："
        printf '%s\n' "${_probe}" | sed 's/^/[kyocera-m1025d]   /'
        exit 1
    fi
fi

INSTALL_OK=1
echo "[kyocera-m1025d] installed Kyocera ECOSYS M1025d driver (print only):"
echo "[kyocera-m1025d]   PPD    ${PPD_INSTALL_DIR}/${PPD_NAME}"
echo "[kyocera-m1025d]   filter ${FILTER_INSTALL_PATH}"
echo "[kyocera-m1025d]   提示：cupstestppd 会报 8 条无效 UIConstraints，厂商 PPD 缺陷，不影响打印。"
