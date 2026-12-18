#!/system/bin/sh
# OneKeyHidden shared helpers. This file is sourced by install and boot scripts.
# Paths can be redirected by tests; on a device the defaults are used.

OKH_ADB_DIR=${OKH_ADB_DIR:-/data/adb}
OKH_USER_ROOT=${OKH_USER_ROOT:-/data}
OKH_CONFIG_FILE=${OKH_CONFIG_FILE:-$OKH_ADB_DIR/onekeyhidden.conf}
if [ -r "$OKH_CONFIG_FILE" ]; then
    # shellcheck source=/dev/null
    . "$OKH_CONFIG_FILE"
fi

OKH_STATE_DIR=${OKH_STATE_DIR:-$OKH_ADB_DIR/onekeyhidden}
OKH_MODULES_DIR=${OKH_MODULES_DIR:-$OKH_ADB_DIR/modules}
OKH_MODULES_UPDATE_DIR=${OKH_MODULES_UPDATE_DIR:-$OKH_ADB_DIR/modules_update}
OKH_ZYGISK_DIR=${OKH_ZYGISK_DIR:-$OKH_ADB_DIR/zygisksu}
OKH_TRICKY_DIR=${OKH_TRICKY_DIR:-$OKH_ADB_DIR/tricky_store}
OKH_PIF_PROP=${OKH_PIF_PROP:-$OKH_ADB_DIR/pif.prop}
OKH_BOOTCONFIG_PATH=${OKH_BOOTCONFIG_PATH:-/proc/bootconfig}
OKH_CMDLINE_PATH=${OKH_CMDLINE_PATH:-/proc/cmdline}
OKH_LATEST_RELEASE_API=${OKH_LATEST_RELEASE_API:-https://api.github.com/repos/JiejueAwA/OneStepHidden/releases/latest}
OKH_LATEST_RELEASE_URL=${OKH_LATEST_RELEASE_URL:-https://github.com/JiejueAwA/OneStepHidden/releases/latest}
# Tests can point this at a local JSON file; empty means query the API above.
OKH_LATEST_RELEASE_FILE=${OKH_LATEST_RELEASE_FILE:-}

# NoMount v2.3.1 contains GKI LKMs for 5.10 and newer only. Hybrid Mount also
# carries an android-4.14 backend, so it is the fallback below this boundary.
NOMOUNT_MIN_KERNEL=${NOMOUNT_MIN_KERNEL:-5.10}
PATHMASK_KMI_OVERRIDE=${PATHMASK_KMI_OVERRIDE:-}
PIF_RETRIES=${PIF_RETRIES:-5}
PIF_RETRY_DELAY=${PIF_RETRY_DELAY:-20}
PIF_WAIT_SECONDS=${PIF_WAIT_SECONDS:-180}
PIF_NETWORK_WAIT_SECONDS=${PIF_NETWORK_WAIT_SECONDS:-300}

okh_now() {
    date '+%Y-%m-%d %H:%M:%S'
}

okh_log() {
    [ -d "$OKH_STATE_DIR" ] || mkdir -p "$OKH_STATE_DIR" 2>/dev/null
    printf '%s %s\n' "$(okh_now)" "$*" >> "$OKH_STATE_DIR/install.log" 2>/dev/null || true
}

okh_say() {
    if command -v ui_print >/dev/null 2>&1; then
        ui_print "$*"
    else
        printf '%s\n' "$*"
    fi
}

okh_emit() {
    okh_say "$*"
    okh_log "$*"
}

okh_fatal() {
    okh_emit "! $*"
    if command -v abort >/dev/null 2>&1; then
        abort "! OneStepHidden: $*"
    else
        exit 1
    fi
}

okh_getprop() {
    getprop "$1" 2>/dev/null | head -n 1 | tr -d '\r'
}

okh_version_triplet() {
    printf '%s' "$1" | tr -d '\r' | sed -n 's/^[vV]*\([0-9][0-9]*\)\.\([0-9][0-9]*\)\.\([0-9][0-9]*\)$/\1 \2 \3/p'
}

# Print lt / eq / gt for two vX.Y.Z (or X.Y.Z) versions; return 1 if either is
# not a three-part numeric version.
okh_compare_versions() {
    _okh_va=$(okh_version_triplet "$1")
    _okh_vb=$(okh_version_triplet "$2")
    [ -n "$_okh_va" ] || return 1
    [ -n "$_okh_vb" ] || return 1

    _okh_amaj=${_okh_va%% *}
    _okh_arest=${_okh_va#* }
    _okh_amin=${_okh_arest%% *}
    _okh_apat=${_okh_arest#* }
    _okh_bmaj=${_okh_vb%% *}
    _okh_brest=${_okh_vb#* }
    _okh_bmin=${_okh_brest%% *}
    _okh_bpat=${_okh_brest#* }

    if [ "$_okh_amaj" -lt "$_okh_bmaj" ]; then
        printf 'lt\n'
    elif [ "$_okh_amaj" -gt "$_okh_bmaj" ]; then
        printf 'gt\n'
    elif [ "$_okh_amin" -lt "$_okh_bmin" ]; then
        printf 'lt\n'
    elif [ "$_okh_amin" -gt "$_okh_bmin" ]; then
        printf 'gt\n'
    elif [ "$_okh_apat" -lt "$_okh_bpat" ]; then
        printf 'lt\n'
    elif [ "$_okh_apat" -gt "$_okh_bpat" ]; then
        printf 'gt\n'
    else
        printf 'eq\n'
    fi
}

okh_fetch_latest_release_json() {
    if [ -n "$OKH_LATEST_RELEASE_FILE" ]; then
        [ -r "$OKH_LATEST_RELEASE_FILE" ] && cat "$OKH_LATEST_RELEASE_FILE" 2>/dev/null
        return 0
    fi

    _okh_json=""
    if command -v curl >/dev/null 2>&1; then
        _okh_json=$(curl -fsSL --connect-timeout 8 --max-time 20 \
            -H 'Accept: application/vnd.github+json' \
            -H 'User-Agent: OneStepHidden' \
            "$OKH_LATEST_RELEASE_API" 2>/dev/null)
    fi
    if [ -z "$_okh_json" ] && command -v busybox >/dev/null 2>&1; then
        _okh_json=$(busybox wget -T 15 -qO - \
            --header='Accept: application/vnd.github+json' \
            --header='User-Agent: OneStepHidden' \
            "$OKH_LATEST_RELEASE_API" 2>/dev/null)
    fi
    if [ -z "$_okh_json" ] && command -v wget >/dev/null 2>&1; then
        _okh_json=$(wget -T 15 -qO - \
            --header='Accept: application/vnd.github+json' \
            --header='User-Agent: OneStepHidden' \
            "$OKH_LATEST_RELEASE_API" 2>/dev/null)
    fi
    printf '%s\n' "$_okh_json"
}

okh_parse_release_tag_from_json() {
    printf '%s\n' "$1" | tr '\r\n' '  ' | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1
}

# Installation version gate: if this package is older than the latest GitHub
# Release, open the latest-release page in a browser and refuse to install.
# A failed / invalid online lookup only warns; the offline package still works.
okh_enforce_latest_release() {
    _okh_local_version=$(sed -n 's/^version=//p' "$OKH_HOME/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
    [ -n "$_okh_local_version" ] || return 0

    _okh_json=$(okh_fetch_latest_release_json)
    _okh_latest_tag=$(okh_parse_release_tag_from_json "$_okh_json")
    if [ -z "$_okh_latest_tag" ]; then
        okh_emit "! 无法获取 GitHub 最新 Release 版本，跳过版本门禁并继续安装（当前包 $_okh_local_version）"
        okh_log "release gate skipped: latest release lookup failed or had no tag_name"
        return 0
    fi

    _okh_cmp=$(okh_compare_versions "$_okh_local_version" "$_okh_latest_tag") || _okh_cmp=""
    if [ -z "$_okh_cmp" ]; then
        okh_emit "! 无法比较当前包 $_okh_local_version 与 GitHub 最新 Release $_okh_latest_tag，跳过版本门禁并继续安装"
        okh_log "release gate skipped: unparseable version local=$_okh_local_version latest=$_okh_latest_tag"
        return 0
    fi

    if [ "$_okh_cmp" = "lt" ]; then
        okh_emit "! 当前安装包 $_okh_local_version 低于 GitHub 最新 Release $_okh_latest_tag"
        okh_emit "! 将打开最新 Release 页面并拒绝安装：$OKH_LATEST_RELEASE_URL"
        okh_log "release gate rejected local=$_okh_local_version latest=$_okh_latest_tag"
        if command -v am >/dev/null 2>&1; then
            am start -a android.intent.action.VIEW -d "$OKH_LATEST_RELEASE_URL" >/dev/null 2>&1 || true
        fi
        okh_fatal "安装已拒绝：请从 GitHub 最新 Release 页面下载 $_okh_latest_tag 或更新版本后再安装"
    fi

    okh_emit "- GitHub 最新 Release: $_okh_latest_tag；当前包 $_okh_local_version，版本门禁通过"
    return 0
}

# True when the active modules directory contains this module and it is not
# pending removal. Disabled modules still count as installed; update mode
# preserves their disable marker after replacing files.
okh_module_installed() {
    [ -n "${1:-}" ] || return 1
    [ -f "$OKH_MODULES_DIR/$1/module.prop" ] || return 1
    [ ! -e "$OKH_MODULES_DIR/$1/remove" ] || return 1
    return 0
}

# NyaZygisk deliberately uses module id zygisksu, so name/id together are needed.
# ReZygisk uses id rezygisk. These conflict with the Zygisk Next we install.
okh_is_conflicting_zygisk_module() {
    _okh_text=$(printf '%s %s' "$1" "$2" | tr '[:upper:]' '[:lower:]' | tr -d '\r _-')
    case "$_okh_text" in
        *nyazygisk*|*rezygisk*) return 0 ;;
    esac
    return 1
}

# Mark every active NyaZygisk/ReZygisk module for removal by KernelSU, then
# return 0 so the caller can continue installing Zygisk Next. Sets
# CONFLICT_ZYGISK_MARKED to a comma-separated list of module directory names.
okh_mark_conflicting_zygisk_modules() {
    CONFLICT_ZYGISK_MARKED=""
    for _okh_dir in "$OKH_MODULES_DIR"/*; do
        [ -d "$_okh_dir" ] || continue
        _okh_prop="$_okh_dir/module.prop"
        [ -r "$_okh_prop" ] || continue
        _okh_id=$(sed -n 's/^id=//p' "$_okh_prop" 2>/dev/null | head -n 1 | tr -d '\r')
        _okh_name=$(sed -n 's/^name=//p' "$_okh_prop" 2>/dev/null | head -n 1 | tr -d '\r')
        [ -n "$_okh_id" ] || _okh_id=${_okh_dir##*/}
        if okh_is_conflicting_zygisk_module "$_okh_id" "$_okh_name"; then
            _okh_slot=${_okh_dir##*/}
            if [ ! -e "$_okh_dir/remove" ]; then
                if ! : > "$_okh_dir/remove" 2>/dev/null; then
                    okh_emit "! 无法为冲突 Zygisk 模块 $_okh_name（目录 $_okh_slot）写入卸载标记"
                    okh_log "failed to mark conflicting zygisk module slot=$_okh_slot id=$_okh_id name=$_okh_name"
                    return 1
                fi
            fi
            okh_emit "- 检测到冲突 Zygisk 模块：$_okh_name（目录 $_okh_slot），已标记卸载，继续安装 Zygisk Next"
            okh_log "marked conflicting zygisk module for removal slot=$_okh_slot id=$_okh_id name=$_okh_name"
            if [ -n "$CONFLICT_ZYGISK_MARKED" ]; then
                CONFLICT_ZYGISK_MARKED="$CONFLICT_ZYGISK_MARKED,$_okh_slot"
            else
                CONFLICT_ZYGISK_MARKED=$_okh_slot
            fi
        fi
    done
    return 0
}

okh_is_xiaomi_redmi() {
    _okh_lower=$(printf '%s' "$*" | tr '[:upper:]' '[:lower:]')
    case "$_okh_lower" in
        *xiaomi*|*redmi*|*小米*|*红米*) return 0 ;;
    esac
    return 1
}

okh_is_mtk_value() {
    _okh_lower=$(printf '%s' "$*" | tr '[:upper:]' '[:lower:]' | tr -d '\r')
    case "$_okh_lower" in
        *mediatek*|*mtk*|mt[0-9][0-9][0-9][0-9]*) return 0 ;;
    esac
    return 1
}

okh_is_mtk_board() {
    _okh_lower=$(printf '%s' "$*" | tr '[:upper:]' '[:lower:]' | tr -d '\r')
    case "$_okh_lower" in
        k[0-9][0-9][0-9][0-9]*) return 0 ;;
    esac
    return 1
}

okh_is_xiaomi_redmi_device() {
    for _okh_prop in \
        ro.product.manufacturer ro.product.vendor.manufacturer \
        ro.product.system.manufacturer ro.product.odm.manufacturer \
        ro.product.brand ro.product.vendor.brand ro.product.system.brand \
        ro.product.odm.brand
    do
        _okh_value=$(okh_getprop "$_okh_prop")
        if [ -n "$_okh_value" ] && okh_is_xiaomi_redmi "$_okh_value"; then
            return 0
        fi
    done
    return 1
}

okh_is_mediatek_device() {
    for _okh_prop in \
        ro.soc.manufacturer ro.soc.model ro.board.platform ro.hardware \
        ro.hardware.chipname ro.mediatek.platform ro.boot.hardware \
        ro.boot.hardware.platform
    do
        _okh_value=$(okh_getprop "$_okh_prop")
        if [ -n "$_okh_value" ] && okh_is_mtk_value "$_okh_value"; then
            return 0
        fi
    done

    _okh_value=$(okh_getprop ro.product.board)
    if [ -n "$_okh_value" ] && { okh_is_mtk_value "$_okh_value" || okh_is_mtk_board "$_okh_value"; }; then
        return 0
    fi

    if [ -r /proc/device-tree/compatible ]; then
        _okh_value=$(tr '\0' '\n' < /proc/device-tree/compatible 2>/dev/null | tr '[:upper:]' '[:lower:]')
        case "$_okh_value" in
            *mediatek*|*mtk*|*mt[0-9][0-9][0-9][0-9]*) return 0 ;;
        esac
    fi
    return 1
}

# Returns 0 when PathMask and the Soter switches should be enabled.
okh_should_install_pathmask() {
    if okh_is_xiaomi_redmi_device; then
        return 1
    fi
    if okh_is_mediatek_device; then
        return 1
    fi
    return 0
}

# Returns "unlocked", "locked" or "unknown" from the three standard bootloader
# properties. An explicit unlocked signal wins if a ROM exposes mixed values.
okh_bootloader_state_from_values() {
    _okh_flash=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -d '\r')
    _okh_vbmeta=$(printf '%s' "$2" | tr '[:upper:]' '[:lower:]' | tr -d '\r')
    _okh_verified=$(printf '%s' "$3" | tr '[:upper:]' '[:lower:]' | tr -d '\r')

    if [ "$_okh_flash" = "0" ] || [ "$_okh_vbmeta" = "unlocked" ] || [ "$_okh_verified" = "orange" ] || [ "$_okh_verified" = "red" ]; then
        printf 'unlocked\n'
    elif [ "$_okh_flash" = "1" ] || [ "$_okh_vbmeta" = "locked" ] || [ "$_okh_verified" = "green" ] || [ "$_okh_verified" = "yellow" ]; then
        printf 'locked\n'
    else
        printf 'unknown\n'
    fi
}

okh_raw_boot_value() {
    _okh_key=$1
    _okh_value=""
    if [ -r "$OKH_BOOTCONFIG_PATH" ]; then
        _okh_value=$(tr -d '\r"' < "$OKH_BOOTCONFIG_PATH" 2>/dev/null | sed -n "s/^[[:space:]]*${_okh_key}[[:space:]]*=[[:space:]]*//p" | head -n 1 | sed 's/[[:space:]]*$//')
    fi
    if [ -z "$_okh_value" ] && [ -r "$OKH_CMDLINE_PATH" ]; then
        _okh_value=$(tr ' \r' '\n\n' < "$OKH_CMDLINE_PATH" 2>/dev/null | sed -n "s/^${_okh_key}=//p" | head -n 1)
    fi
    printf '%s\n' "$_okh_value"
}

# The kernel's raw bootconfig/cmdline values cannot be changed by PIF's
# resetprop. Prefer them so a normal unlocked device whose ro.boot.* values are
# spoofed by PIF is not mistaken for a temporary-root/fake-relock device.
okh_bootloader_raw_state() {
    _okh_raw_flash=$(okh_raw_boot_value androidboot.flash.locked)
    _okh_raw_vbmeta=$(okh_raw_boot_value androidboot.vbmeta.device_state)
    _okh_raw_verified=$(okh_raw_boot_value androidboot.verifiedbootstate)
    if [ -z "$_okh_raw_flash" ] && [ -z "$_okh_raw_vbmeta" ] && [ -z "$_okh_raw_verified" ]; then
        return 1
    fi
    okh_bootloader_state_from_values "$_okh_raw_flash" "$_okh_raw_vbmeta" "$_okh_raw_verified"
}

okh_bootloader_state() {
    _okh_raw_state=$(okh_bootloader_raw_state) || _okh_raw_state=""
    if [ -n "$_okh_raw_state" ]; then
        printf '%s\n' "$_okh_raw_state"
        return 0
    fi
    okh_bootloader_state_from_values \
        "$(okh_getprop ro.boot.flash.locked)" \
        "$(okh_getprop ro.boot.vbmeta.device_state)" \
        "$(okh_getprop ro.boot.verifiedbootstate)"
}

# Dedicated bootloader-hiding modules only. PIF/TEESimulator are attestation
# and prop-spoofing modules, not BL hiders: update mode must still recognize a
# fake-relock device even when those two are already installed.
okh_is_bl_hiding_module() {
    _okh_id=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -d '\r')
    _okh_name=$(printf '%s' "$2" | tr '[:upper:]' '[:lower:]' | tr -d '\r')

    case "$_okh_id" in
        nohello|no_hello|zygisk_shamiko|shamiko|zygisk-assistant|zygisk_assistant|zygiskassistant|susfs|susfs4ksu|ksu_susfs|bootloaderspoofer|bootloader_spoofer|bootloader-hide|hidebl|blhider|bl_hide|blhide)
            return 0
            ;;
    esac
    case "$_okh_id" in
        *nohello*|*shamiko*|*susfs*|*bootloaderspoofer*|*bootloader*spoof*|*bootloader*hide*|*bl_hide*|*blhide*|*hide_bl*)
            return 0
            ;;
    esac
    case "$_okh_name" in
        *nohello*|*shamiko*|*susfs*|*zygisk*assistant*|*bootloader*spoof*|*bootloader*hide*|*hide*bootloader*|*bl*hide*|*hide*bl*|*隐藏*bl*|*bl*隐藏*|*回锁*)
            return 0
            ;;
    esac
    return 1
}

# Print the first enabled BL-hiding module id; return 1 when none is active.
okh_find_bl_hiding_module() {
    for _okh_dir in "$OKH_MODULES_DIR"/*; do
        [ -d "$_okh_dir" ] || continue
        [ -e "$_okh_dir/disable" ] && continue
        [ -e "$_okh_dir/remove" ] && continue
        _okh_prop="$_okh_dir/module.prop"
        [ -r "$_okh_prop" ] || continue
        _okh_id=$(sed -n 's/^id=//p' "$_okh_prop" 2>/dev/null | head -n 1 | tr -d '\r')
        _okh_name=$(sed -n 's/^name=//p' "$_okh_prop" 2>/dev/null | head -n 1 | tr -d '\r')
        [ -n "$_okh_id" ] || _okh_id=${_okh_dir##*/}
        if okh_is_bl_hiding_module "$_okh_id" "$_okh_name"; then
            printf '%s\n' "$_okh_id"
            return 0
        fi
    done

    # Kernel-level helpers may not have a KSU module directory; their runtime
    # config directories are the only persistent install marker available.
    for _okh_dir in "$OKH_ADB_DIR/nohello" "$OKH_ADB_DIR/susfs4ksu" "$OKH_ADB_DIR/susfs"; do
        if [ -d "$_okh_dir" ]; then
            printf '%s\n' "${_okh_dir##*/}"
            return 0
        fi
    done
    return 1
}

okh_kmi_from_uname() {
    _okh_release=$(printf '%s' "$1" | tr -d '\r')
    _okh_branch=$(printf '%s\n' "$_okh_release" | grep -oE 'android[0-9]+' | head -n 1)
    _okh_kver=$(printf '%s\n' "$_okh_release" | grep -oE '^[0-9]+\.[0-9]+' | head -n 1)
    [ -n "$_okh_branch" ] || return 1
    [ -n "$_okh_kver" ] || return 1
    printf '%s-%s\n' "$_okh_branch" "$_okh_kver"
}

okh_kmi_from_values() {
    _okh_kmi=$(okh_kmi_from_uname "$1") || _okh_kmi=
    if [ -n "$_okh_kmi" ]; then
        printf '%s\n' "$_okh_kmi"
        return 0
    fi

    # Some vendor kernels omit the androidNN branch. Fall back to the public
    # Android release and kernel major.minor; the caller still requires an
    # exact payload match and never substitutes another KMI.
    _okh_android=$(printf '%s' "$2" | sed -n 's/^\([0-9][0-9]*\).*/\1/p')
    _okh_kver=$(printf '%s\n' "$1" | tr -d '\r' | grep -oE '^[0-9]+\.[0-9]+' | head -n 1)
    [ -n "$_okh_android" ] || return 1
    [ -n "$_okh_kver" ] || return 1
    printf 'android%s-%s\n' "$_okh_android" "$_okh_kver"
}

okh_detect_kmi() {
    if [ -n "$PATHMASK_KMI_OVERRIDE" ]; then
        _okh_kmi=$PATHMASK_KMI_OVERRIDE
    else
        _okh_kmi=$(okh_kmi_from_values "$(uname -r)" "$(okh_getprop ro.build.version.release)") || return 1
    fi
    printf '%s\n' "$_okh_kmi" | grep -Eq '^android[0-9]+-[0-9]+\.[0-9]+$' || return 1
    printf '%s\n' "$_okh_kmi"
}

okh_kernel_major_minor() {
    printf '%s' "$1" | tr -d '\r' | sed -n 's/^\([0-9][0-9]*\)\.\([0-9][0-9]*\).*/\1 \2/p' | head -n 1
}

okh_mount_for_kernel() {
    _okh_kernel=$(okh_kernel_major_minor "$1")
    _okh_threshold=$(okh_kernel_major_minor "$2")
    [ -n "$_okh_kernel" ] || return 1
    [ -n "$_okh_threshold" ] || return 1

    _okh_kmaj=${_okh_kernel%% *}
    _okh_kmin=${_okh_kernel#* }
    _okh_tmaj=${_okh_threshold%% *}
    _okh_tmin=${_okh_threshold#* }

    if [ "$_okh_kmaj" -gt "$_okh_tmaj" ] || { [ "$_okh_kmaj" -eq "$_okh_tmaj" ] && [ "$_okh_kmin" -ge "$_okh_tmin" ]; }; then
        printf 'nomount\n'
    else
        printf 'hybrid_mount\n'
    fi
}

okh_sha256_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" 2>/dev/null | awk 'NR == 1 { print tolower($1) }'
    elif command -v busybox >/dev/null 2>&1; then
        busybox sha256sum "$1" 2>/dev/null | awk 'NR == 1 { print tolower($1) }'
    else
        return 1
    fi
}

okh_verify_all_payloads() {
    _okh_manifest="$OKH_HOME/payload/SHA256SUMS"
    [ -r "$_okh_manifest" ] || {
        okh_emit "! 缺少载荷校验清单: $_okh_manifest"
        return 1
    }

    while read -r _okh_expected _okh_rel; do
        [ -n "$_okh_expected" ] || continue
        [ -n "$_okh_rel" ] || {
            okh_emit "! 校验清单格式错误"
            return 1
        }
        _okh_file="$OKH_HOME/payload/$_okh_rel"
        [ -f "$_okh_file" ] || {
            okh_emit "! 缺少内置载荷: $_okh_rel"
            return 1
        }
        _okh_actual=$(okh_sha256_file "$_okh_file") || {
            okh_emit "! 无法计算 SHA-256（缺少 sha256sum/busybox）"
            return 1
        }
        [ "$_okh_actual" = "$_okh_expected" ] || {
            okh_emit "! 载荷校验失败: $_okh_rel"
            okh_log "expected=$_okh_expected actual=$_okh_actual file=$_okh_rel"
            return 1
        }
    done < "$_okh_manifest"
    return 0
}

okh_find_module_file() {
    _okh_id=$1
    _okh_rel=$2
    for _okh_base in "$OKH_MODULES_UPDATE_DIR" "$OKH_MODULES_DIR"; do
        if [ -f "$_okh_base/$_okh_id/$_okh_rel" ]; then
            printf '%s\n' "$_okh_base/$_okh_id/$_okh_rel"
            return 0
        fi
    done
    return 1
}

okh_set_prop_value() {
    _okh_file=$1
    _okh_key=$2
    _okh_value=$3
    [ -f "$_okh_file" ] || return 1
    _okh_tmp="$_okh_file.okh.tmp.$$"
    awk -v key="$_okh_key" -v value="$_okh_value" '
        BEGIN { prefix = key "="; found = 0 }
        index($0, prefix) == 1 { print key "=" value; found = 1; next }
        { print }
        END { if (!found) print key "=" value }
    ' "$_okh_file" > "$_okh_tmp" || {
        rm -f "$_okh_tmp"
        return 1
    }
    mv -f "$_okh_tmp" "$_okh_file"
}
