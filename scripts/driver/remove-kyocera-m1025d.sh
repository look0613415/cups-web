#!/usr/bin/env bash
# kyocera-m1025d 的卸载兜底钩子：driver-remove 在按 manifest 逐条 rm、按
# packages/ 逐包 dpkg -r 之后调用（见 driver-remove.sh 的钩子段落）。
#
# 驱动分两侧：
#   · 打印（PPD + rastertokpsl，arm64 还有 qemu runtime）落在 driver-install 的
#     路径白名单内，manifest 已经把文件删干净，这里只做幂等兜底。
#   · 扫描（kyocera-sane deb）是包级归档，配置与私有库在白名单外，靠下面这段
#     兜底 purge。
#
# ────────────────────────────────────────────────────────────────────
# 为什么还要清 postinst 在 multiarch 目录写的那批库
# ────────────────────────────────────────────────────────────────────
# 京瓷 deb 的 postinst 会往 multiarch 目录 ln/cp 一批库（libssl.so.1.1、
# libtiff.so.5、libkm*.so …），这些文件**不归 dpkg 管**（不在 dpkg -L 里），
# 只靠 driver-install 的文件级快照捕获。老快照被手工改坏、跨镜像版本迁移、
# 或存量快照漏了条目时，卸载后会在 multiarch 目录留下悬空符号链接（指向已被
# purge 的 /usr/local/kyocera/scanner），干扰 ldconfig 与后续驱动安装。所以这段
# 保留，作为任何历史版本的兜底。
#
# 安全边界：只删"能确认是本驱动创建"的东西。名字清单与旧版
# install-kyocera-m1025d.sh 的 _postinst_targets 一致（20 项），但**不无条件
# rm**：符号链接只在指向 /usr/local/kyocera/ 或 libkmip.so.1.0.705 时才删，
# 普通文件只删 libkm*.so* 与 libtiff.so.5.3.0 这类厂商私有命名。
#
# 退出码：始终 0 —— 钩子失败绝不能让 driver-remove 变成"卸载失败"。

set -o pipefail

POSTINST_TARGETS=(
    libcrypto.so.1.1
    libfreeimage.so.3
    libHalf.so.12
    libIex-2_2.so.12
    libIlmImf-2_2.so.22
    libIlmThread-2_2.so.12
    libjpeg.so.8
    libjpegxr.so.0
    libjxrglue.so.0
    libkmadrwapi.so
    libkmcmnapi2.so
    libkmencapi.so
    libkmip.so.1
    libkmip.so.1.0.705
    libkmscnapi.so
    libraw.so.16
    libssl.so.1.1
    libtiff.so.5
    libtiff.so.5.3.0
    libwebp.so.6
)

# /lib/x86_64-linux-gnu 在 usrmerge 下与 /usr/lib/x86_64-linux-gnu 是同一个目录
# （-ef 判等），只过一遍：非 usrmerge 的镜像上它们才是两份真实文件。
MULTIARCH_DIRS=(/usr/lib/x86_64-linux-gnu)
if [ -d /lib/x86_64-linux-gnu ] && ! [ /lib/x86_64-linux-gnu -ef /usr/lib/x86_64-linux-gnu ]; then
    MULTIARCH_DIRS+=(/lib/x86_64-linux-gnu)
fi

PPD_INSTALL_DIR="/usr/share/cups/model/Kyocera"
PPD_NAME="Kyocera_FS-1025MFPGDI.ppd"
FILTER_PATH="/usr/lib/cups/filter/rastertokpsl"
# arm64 的 qemu + sysroot runtime（旧版没有这个目录）。
RUNTIME_DIR="/usr/lib/cups/kyocera-m1025d"

removed=0
skipped=0

for dir in "${MULTIARCH_DIRS[@]}"; do
    [ -d "${dir}" ] || continue
    for name in "${POSTINST_TARGETS[@]}"; do
        path="${dir}/${name}"
        if [ -L "${path}" ]; then
            target="$(readlink "${path}" 2>/dev/null || true)"
            case "${target}" in
                /usr/local/kyocera/*|*libkmip.so.1.0.705)
                    if rm -f "${path}"; then
                        removed=$((removed + 1))
                    fi
                    ;;
                *)
                    skipped=$((skipped + 1))
                    ;;
            esac
        elif [ -f "${path}" ]; then
            case "${name}" in
                libkm*.so*|libtiff.so.5.3.0)
                    if rm -f "${path}"; then
                        removed=$((removed + 1))
                    fi
                    ;;
                *)
                    skipped=$((skipped + 1))
                    ;;
            esac
        fi
    done
done

# 打印侧产物（manifest 已删过，这里幂等兜底）。
for path in "${FILTER_PATH}" "${PPD_INSTALL_DIR}/${PPD_NAME}"; do
    if [ -e "${path}" ] || [ -L "${path}" ]; then
        if rm -f "${path}"; then
            removed=$((removed + 1))
        fi
    fi
done
rmdir "${PPD_INSTALL_DIR}" 2>/dev/null || true

# arm64 runtime：qemu + sysroot + 原始 filter，共 20MB 左右。
if [ -d "${RUNTIME_DIR}" ]; then
    if rm -rf "${RUNTIME_DIR}"; then
        removed=$((removed + 1))
    fi
fi

# 扫描侧：kyocera-sane 是包级归档的（driver-remove 会按 packages/ 里的记录
# 先 dpkg -r，这里兜底 purge 掉配置与私有库，保证 /usr/local/kyocera/scanner
# 与 /etc/sane.d/dll.d/kyocera 不会残留）。查不到这个包说明本来就只装了打印，
# 静默跳过。
if dpkg-query -W -f '${Status}' kyocera-sane 2>/dev/null | grep -qE 'installed|config-files'; then
    if DEBIAN_FRONTEND=noninteractive dpkg --purge --force-depends kyocera-sane >/dev/null 2>&1; then
        removed=$((removed + 1))
    else
        skipped=$((skipped + 1))
    fi
fi

ldconfig 2>/dev/null || true

echo "[remove-kyocera-m1025d] 兜底清理完成：删除 ${removed} 项，跳过 ${skipped} 项（不属于本驱动）"
exit 0
