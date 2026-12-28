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
OKH_WEBUI_CONFIG=${OKH_WEBUI_CONFIG:-$OKH_STATE_DIR/webui.conf}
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
OKH_MT_APP_DATA_ROOT=${OKH_MT_APP_DATA_ROOT:-/data/user/0}
OKH_MT_SDCARD_ROOT=${OKH_MT_SDCARD_ROOT:-/sdcard}
OKH_MT_DOWNLOAD_URL=${OKH_MT_DOWNLOAD_URL:-https://pan.mt2.cn/apk/26122081}
OKH_MT_APK_SHA256=44eb58584727b27161c502b9ced19166121877225ef3e8718904271ffa271058
OKH_MT_BUNDLED_VERSION_CODE=26122081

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

# The copyright notice delay must default to 2 seconds even when
# OKH_COPYRIGHT_DELAY is unset (the common case on a real device).
okh_copyright_delay_seconds() {
    _okh_delay=${OKH_COPYRIGHT_DELAY:-2}
    case "$_okh_delay" in
        ''|*[!0-9]*) _okh_delay=2 ;;
    esac
    printf '%s\n' "$_okh_delay"
}

# Zygisk Next v1.5.x reads both flags from /data/adb/zygisksu. The enforce
# strategy is 0/1/2 (disabled/enabled/just_umount); denylist_policy is a
# separate 0/1 toggle for treating non-root apps as the denylist. Force both
# off and verify the persisted files, in fresh and update modes alike.
okh_force_zygisk_denylist_off() {
    mkdir -p "$OKH_ZYGISK_DIR" || return 1
    printf '0\n' > "$OKH_ZYGISK_DIR/denylist_enforce" || return 1
    printf '0\n' > "$OKH_ZYGISK_DIR/denylist_policy" || return 1
    [ "$(cat "$OKH_ZYGISK_DIR/denylist_enforce" 2>/dev/null)" = "0" ] || return 1
    [ "$(cat "$OKH_ZYGISK_DIR/denylist_policy" 2>/dev/null)" = "0" ] || return 1
    return 0
}

# WebUI settings are stored in OneStepHidden's own state directory. Unknown
# keys are rejected; get returns the documented default when the file/key is
# absent, and set preserves unrelated lines while replacing one key atomically.
okh_webui_setting_default() {
    case "$1" in
        pathmask_auto_reload) printf '1\n' ;;
        tosya_enabled) printf '1\n' ;;
        pif_enabled) printf '1\n' ;;
        ts_enabled) printf '1\n' ;;
        theme_mode) printf 'system\n' ;;
        language) printf 'system\n' ;;
        *) return 1 ;;
    esac
}

okh_webui_setting_valid() {
    case "$1:$2" in
        pathmask_auto_reload:0|pathmask_auto_reload:1) return 0 ;;
        tosya_enabled:0|tosya_enabled:1) return 0 ;;
        pif_enabled:0|pif_enabled:1) return 0 ;;
        ts_enabled:0|ts_enabled:1) return 0 ;;
        theme_mode:system|theme_mode:light|theme_mode:dark) return 0 ;;
        language:system|language:zh-CN|language:zh-HK|language:en) return 0 ;;
        *) return 1 ;;
    esac
}

okh_webui_setting_get() {
    _okh_webui_key=$1
    _okh_webui_default=$(okh_webui_setting_default "$_okh_webui_key") || return 1
    if [ -r "$OKH_WEBUI_CONFIG" ]; then
        _okh_webui_line=$(grep -E "^${_okh_webui_key}=" "$OKH_WEBUI_CONFIG" 2>/dev/null | tail -n 1)
        _okh_webui_value=${_okh_webui_line#*=}
        if okh_webui_setting_valid "$_okh_webui_key" "$_okh_webui_value"; then
            printf '%s\n' "$_okh_webui_value"
            return 0
        fi
    fi
    printf '%s\n' "$_okh_webui_default"
}

okh_webui_setting_set() {
    _okh_webui_key=$1
    _okh_webui_value=$2
    okh_webui_setting_default "$_okh_webui_key" >/dev/null || return 1
    okh_webui_setting_valid "$_okh_webui_key" "$_okh_webui_value" || return 1
    _okh_webui_dir=${OKH_WEBUI_CONFIG%/*}
    mkdir -p "$_okh_webui_dir" || return 1
    _okh_webui_tmp="${OKH_WEBUI_CONFIG}.okh.tmp.$$"
    if [ -f "$OKH_WEBUI_CONFIG" ]; then
        grep -v "^${_okh_webui_key}=" "$OKH_WEBUI_CONFIG" > "$_okh_webui_tmp" 2>/dev/null
        _okh_webui_grep_rc=$?
        if [ "$_okh_webui_grep_rc" -gt 1 ]; then
            rm -f "$_okh_webui_tmp"
            return 1
        fi
    else
        : > "$_okh_webui_tmp" || return 1
    fi
    printf '%s=%s\n' "$_okh_webui_key" "$_okh_webui_value" >> "$_okh_webui_tmp" || {
        rm -f "$_okh_webui_tmp"
        return 1
    }
    chmod 0600 "$_okh_webui_tmp" 2>/dev/null || true
    mv -f "$_okh_webui_tmp" "$OKH_WEBUI_CONFIG" || {
        rm -f "$_okh_webui_tmp"
        return 1
    }
    [ "$(okh_webui_setting_get "$_okh_webui_key")" = "$_okh_webui_value" ]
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
    # GitHub Release tags may carry the 8-character build ID as a suffix,
    # e.g. v1.0.7-Wp8JRgRQ. It identifies the build, not a different version.
    printf '%s' "$1" | tr -d '\r' | sed -n 's/^[vV]*\([0-9][0-9]*\)\.\([0-9][0-9]*\)\.\([0-9][0-9]*\)\(fix[0-9]*\)\{0,1\}\(-[A-Za-z0-9]\{8\}\)\{0,1\}$/\1 \2 \3 \4/p' \
        | awk '{ rank=0; if (NF >= 4 && $4 != "") { rank=substr($4,4); if (rank == "") rank=1; else rank=rank+1 } print $1, $2, $3, rank }'
}

# Print lt / eq / gt for two vX.Y.Z or vX.Y.ZfixN versions; return 1 if either
# is not a supported version. A plain official number sorts before its fix.
okh_compare_versions() {
    _okh_va=$(okh_version_triplet "$1")
    _okh_vb=$(okh_version_triplet "$2")
    [ -n "$_okh_va" ] || return 1
    [ -n "$_okh_vb" ] || return 1

    set -- $_okh_va $_okh_vb
    _okh_amaj=$1
    _okh_amin=$2
    _okh_apat=$3
    _okh_arank=$4
    _okh_bmaj=$5
    _okh_bmin=$6
    _okh_bpat=$7
    _okh_brank=$8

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
    elif [ "$_okh_arank" -gt "$_okh_brank" ]; then
        printf 'gt\n'
    elif [ "$_okh_arank" -lt "$_okh_brank" ]; then
        printf 'lt\n'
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

# HMA-OSS has its own "Zygisk framework found" gate. Mirror its directory
# scan so we can skip HMA instead of letting it abort when a UAPI<7 manager
# forced Zygisk Next to be skipped.
okh_has_active_zygisk_framework() {
    for _okh_zdir in "$OKH_MODULES_DIR"/* "$OKH_MODULES_UPDATE_DIR"/*; do
        [ -d "$_okh_zdir" ] || continue
        [ ! -e "$_okh_zdir/disable" ] && [ ! -e "$_okh_zdir/remove" ] || continue
        [ -n "$(find "$_okh_zdir" -type f -name 'zygiskd*' -print -quit 2>/dev/null)" ] && return 0
    done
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

# Friendly labels shown by the installer's manual KMI fallback menu.
okh_manual_kmi_labels() {
    printf '%s\n' "4.xx" "5.10a12" "5.10a13" "5.15a13" "5.15a14" "6.1a14" "6.6a15" "6.12a16" "6.18a17"
}

# Convert a manual menu label to the exact PathMask/NoMount KMI payload name.
# 4.xx is not a KMI: it selects the 4-series kernel route (Hybrid Mount).
okh_manual_kmi_to_id() {
    case "$1" in
        5.10a12|android12-5.10) printf 'android12-5.10\n' ;;
        5.10a13|android13-5.10) printf 'android13-5.10\n' ;;
        5.15a13|android13-5.15) printf 'android13-5.15\n' ;;
        5.15a14|android14-5.15) printf 'android14-5.15\n' ;;
        6.1a14|android14-6.1) printf 'android14-6.1\n' ;;
        6.6a15|android15-6.6) printf 'android15-6.6\n' ;;
        6.12a16|android16-6.12) printf 'android16-6.12\n' ;;
        6.18a17|android17-6.18) printf 'android17-6.18\n' ;;
        *) return 1 ;;
    esac
}

# Show the 9 user-facing KMI payload choices plus "skip". Volume Up confirms;
# Volume Down moves to the next item; timeout/unavailable skips. The result is
# returned in OKH_MANUAL_KMI_LABEL, never on stdout (so prompts stay visible).
okh_prompt_manual_kmi() {
    OKH_MANUAL_KMI_LABEL=""
    if [ -n "${OKH_KMI_CHOICE_TEST:-}" ]; then
        case "$OKH_KMI_CHOICE_TEST" in
            4.xx|5.10a12|5.10a13|5.15a13|5.15a14|6.1a14|6.6a15|6.12a16|6.18a17)
                OKH_MANUAL_KMI_LABEL=$OKH_KMI_CHOICE_TEST
                return 0
                ;;
            *) return 1 ;;
        esac
    fi

    _okh_mki_count=0
    for _okh_mki_label in $(okh_manual_kmi_labels); do
        _okh_mki_count=$((_okh_mki_count + 1))
    done
    _okh_mki_sel=0
    _okh_mki_presses=0
    okh_emit ""
    okh_emit "无法自动识别本机 KMI。请用音量键选择本次要使用的 KMI 载荷："
    _okh_mki_i=0
    for _okh_mki_label in $(okh_manual_kmi_labels); do
        _okh_mki_i=$((_okh_mki_i + 1))
        okh_emit "  [$_okh_mki_i] $_okh_mki_label"
    done
    okh_emit "  [0] 跳过（不手动指定）"

    while :; do
        if [ "$_okh_mki_sel" = "0" ]; then
            _okh_mki_label="跳过"
        else
            _okh_mki_i=0
            for _okh_mki_label in $(okh_manual_kmi_labels); do
                _okh_mki_i=$((_okh_mki_i + 1))
                [ "$_okh_mki_i" = "$_okh_mki_sel" ] && break
            done
        fi
        okh_emit "- 当前选择：[$_okh_mki_sel] $_okh_mki_label（音量加=确认，音量减=下一项）"
        _okh_mki_key=$(okh_volume_key_choice "${OKH_VOLUME_TIMEOUT:-30}")
        case "$_okh_mki_key" in
            up)
                if [ "$_okh_mki_sel" = "0" ]; then
                    okh_emit "- 已跳过手动 KMI 选择"
                    return 1
                fi
                OKH_MANUAL_KMI_LABEL=$_okh_mki_label
                okh_emit "- 已手动选择 KMI 载荷：$OKH_MANUAL_KMI_LABEL"
                return 0
                ;;
            down)
                _okh_mki_sel=$(( (_okh_mki_sel + 1) % (_okh_mki_count + 1) ))
                _okh_mki_presses=$((_okh_mki_presses + 1))
                if [ "$_okh_mki_presses" -gt "$_okh_mki_count" ]; then
                    okh_emit "- 已轮询所有选项且未确认，跳过手动 KMI"
                    return 1
                fi
                ;;
            *)
                okh_emit "- 未收到有效音量键选择，跳过手动 KMI"
                return 1
                ;;
        esac
    done
}

# Tosya's installer selects a KMI from the kernel uname. Reproduce its
# unambiguous selection here so OneKeyHidden never launches Tosya's interactive
# 120-second volume-key chooser from a module install. Kernels that Tosya would
# only let the user choose between (for example 5.10 vendor kernels without an
# androidNN branch, or android17 6.18 kg5/kg6 ambiguity) are skipped instead.
okh_tosya_kmi_from_uname() {
    _okh_tosya_release=$(printf '%s' "$1" | tr -d '\r')
    _okh_tosya_branch=$(printf '%s\n' "$_okh_tosya_release" | grep -oE 'android[0-9]+' | tail -n 1)
    _okh_tosya_ver=$(printf '%s\n' "$_okh_tosya_release" | grep -oE '^[0-9]+\.[0-9]+' | head -n 1)
    [ -n "$_okh_tosya_ver" ] || return 1
    if [ -n "$_okh_tosya_branch" ]; then
        _okh_tosya_kmi="${_okh_tosya_branch}-${_okh_tosya_ver}"
        if [ "$_okh_tosya_kmi" = "android17-6.18" ]; then
            _okh_tosya_after=${_okh_tosya_release##*"$_okh_tosya_branch"}
            _okh_tosya_gen=""
            case "$_okh_tosya_after" in
                -*) _okh_tosya_gen=${_okh_tosya_after#-}; _okh_tosya_gen=${_okh_tosya_gen%%-*} ;;
            esac
            case "$_okh_tosya_gen" in
                ''|*[!0-9]*) _okh_tosya_kmi="android17-6.18-kg6" ;;
                *) if [ "$_okh_tosya_gen" -lt 6 ]; then _okh_tosya_kmi="android17-6.18-kg5"; else _okh_tosya_kmi="android17-6.18-kg6"; fi ;;
            esac
        fi
        printf '%s\n' "$_okh_tosya_kmi"
        return 0
    fi
    # No androidNN token: only versions with a single unambiguous bundled KMI.
    case "$_okh_tosya_ver" in
        6.1) printf 'android14-6.1\n'; return 0 ;;
        6.6) printf 'android15-6.6\n'; return 0 ;;
        6.12) printf 'android16-6.12\n'; return 0 ;;
        *) return 1 ;;
    esac
}

okh_tosya_supported_kmi() {
    case "$1" in
        android12-5.10|android13-5.10|android13-5.15|android14-5.15|android14-6.1|android15-6.6|android16-6.12|android17-6.18-kg5|android17-6.18-kg6) return 0 ;;
        *) return 1 ;;
    esac
}

okh_kernel_major_minor() {
    printf '%s' "$1" | tr -d '\r' | sed -n 's/^\([0-9][0-9]*\)\.\([0-9][0-9]*\).*/\1 \2/p' | head -n 1
}

# True when the supplied uname is older than Linux 5.10. Unknown formats are
# treated as not blocked so a missing/odd test host never locks the UI.
okh_kernel_is_legacy() {
    _okh_legacy_mm=$(okh_kernel_major_minor "${1:-}")
    [ -n "$_okh_legacy_mm" ] || return 1
    _okh_legacy_maj=${_okh_legacy_mm%% *}
    _okh_legacy_min=${_okh_legacy_mm#* }
    if [ "$_okh_legacy_maj" -lt 5 ] ||
        { [ "$_okh_legacy_maj" -eq 5 ] && [ "$_okh_legacy_min" -lt 10 ]; }; then
        return 0
    fi
    return 1
}

# Viola's module-loading path rejects a world- or group-writable modules dir
# (open_directory(enforce_ownership=1)). Some root environments ship
# /data/adb/modules as 0777; Tosya then fails with load: Permission denied
# (-13), exit 4 even though its signature verification passed. Repair only the
# known root-owned directory and leave all other permissions alone.
okh_fix_modules_dir_permissions() {
    [ "$OKH_ADB_DIR" = "/data/adb" ] || return 0
    [ -d "$OKH_MODULES_DIR" ] || return 0
    _okh_fixmod_owner=$(stat -c '%u' "$OKH_MODULES_DIR" 2>/dev/null) || return 0
    [ "$_okh_fixmod_owner" = "0" ] || return 0
    _okh_fixmod_mode=$(stat -c '%a' "$OKH_MODULES_DIR" 2>/dev/null) || return 0
    case "$_okh_fixmod_mode" in ''|*[!0-7]*) return 0 ;; esac
    if [ $((0$_okh_fixmod_mode & 0022)) -ne 0 ]; then
        if chmod go-w "$OKH_MODULES_DIR" 2>/dev/null; then
            _okh_fixmod_new=$(stat -c '%a' "$OKH_MODULES_DIR" 2>/dev/null)
            okh_emit "- 修复 /data/adb/modules 权限：${_okh_fixmod_mode} -> ${_okh_fixmod_new:-755}（Tosya / Viola 必需）"
            okh_log "fixed /data/adb/modules permissions $_okh_fixmod_mode -> ${_okh_fixmod_new:-755} for Viola"
        else
            okh_emit "! 无法修复 /data/adb/modules 权限；Tosya 可能无法加载"
            okh_log "failed to repair /data/adb/modules permissions"
        fi
    fi
    return 0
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
    if [ "$_okh_id" = "playintegrityfix" ] && [ -f "$OKH_HOME/pif/$_okh_rel" ]; then
        printf '%s\n' "$OKH_HOME/pif/$_okh_rel"
        return 0
    fi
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

# TEESimulator "certificate auto-update -> update on boot" lives in
# keybox_update.conf. Its upstream default is enabled=1, so explicitly write
# enabled=0 while preserving every other existing key. Missing files get a
# minimal safe default; the module fills its other defaults at read time.
okh_disable_teesim_keybox_autoupdate() {
    _okh_dir=${1:-$OKH_TRICKY_DIR}
    _okh_conf="$_okh_dir/keybox_update.conf"
    _okh_tmp="$_okh_conf.okh.tmp.$$"

    mkdir -p "$_okh_dir" || return 1
    if [ -f "$_okh_conf" ]; then
        awk '
            BEGIN { found = 0 }
            {
                key = $0
                sub(/^[[:space:]]+/, "", key)
                eq = index(key, "=")
                if (eq > 0) {
                    name = substr(key, 1, eq - 1)
                    gsub(/[[:space:]]/, "", name)
                    if (tolower(name) == "enabled") {
                        if (!found) { print "enabled=0"; found = 1 }
                        next
                    }
                }
                print
            }
            END { if (!found) print "enabled=0" }
        ' "$_okh_conf" > "$_okh_tmp" || {
            rm -f "$_okh_tmp"
            return 1
        }
    else
        printf '%s\n' \
            '# OneStepHidden safety default: disable TEESimulator boot keybox auto-update' \
            'enabled=0' > "$_okh_tmp" || {
            rm -f "$_okh_tmp"
            return 1
        }
    fi

    chmod 0600 "$_okh_tmp" 2>/dev/null || {
        rm -f "$_okh_tmp"
        return 1
    }
    mv -f "$_okh_tmp" "$_okh_conf" || {
        rm -f "$_okh_tmp"
        return 1
    }
    grep -Eq '^enabled=0[[:space:]]*$' "$_okh_conf"
}

# ---------------------------------------------------------------------------
# MT Manager (bin.mt.plus): optional install and custom MT2 directory.
# ---------------------------------------------------------------------------

okh_detect_mt_manager() {
    for _okh_pkg in bin.mt.plus bin.mt.plus.canary; do
        if pm list packages 2>/dev/null | grep -Fxq "package:$_okh_pkg"; then
            printf '%s\n' "$_okh_pkg"
            return 0
        fi
    done
    return 1
}

# Read the installed package's versionCode so an older MT Manager can be
# upgraded by the bundled/manual/downloaded 2.26.13 APK. Unknown versions are
# treated as "do not try an update" (keep the old reconfigure-only behavior).
okh_mt_installed_version_code() {
    _okh_mt_pkg=$1
    _okh_mt_dump=""
    if command -v dumpsys >/dev/null 2>&1; then
        _okh_mt_dump=$(dumpsys package "$_okh_mt_pkg" 2>/dev/null)
    elif [ -x /system/bin/dumpsys ]; then
        _okh_mt_dump=$(/system/bin/dumpsys package "$_okh_mt_pkg" 2>/dev/null)
    fi
    _okh_mt_vc=$(printf '%s\n' "$_okh_mt_dump" | sed -n 's/^[[:space:]]*versionCode=\([0-9][0-9]*\).*/\1/p' | head -n 1)
    case "$_okh_mt_vc" in
        ''|*[!0-9]*) return 1 ;;
    esac
    printf '%s\n' "$_okh_mt_vc"
}

# Print up / down / timeout / unavailable. Volume Up means yes, Volume Down no.
# OKH_VOLUME_TEST_KEY is only a test seam (tests set down by default).
okh_timeout_run() {
    _okh_secs=$1
    shift
    if command -v timeout >/dev/null 2>&1; then
        timeout "$_okh_secs" "$@"
        return $?
    fi
    for _okh_bb in /data/adb/ksu/bin/busybox /data/adb/magisk/busybox /system/bin/busybox; do
        if [ -x "$_okh_bb" ] && "$_okh_bb" --list 2>/dev/null | grep -qx timeout; then
            "$_okh_bb" timeout "$_okh_secs" "$@"
            return $?
        fi
    done
    for _okh_to in /data/adb/ksu/bin/timeout /data/adb/magisk/timeout /system/bin/timeout; do
        if [ -x "$_okh_to" ]; then
            "$_okh_to" "$_okh_secs" "$@"
            return $?
        fi
    done
    return 127
}

okh_volume_key_choice() {
    _okh_secs=${1:-30}
    if [ -n "${OKH_VOLUME_TEST_KEY:-}" ]; then
        printf '%s\n' "$OKH_VOLUME_TEST_KEY"
        return 0
    fi
    if ! command -v getevent >/dev/null 2>&1; then
        printf 'unavailable\n'
        return 0
    fi
    _okh_deadline=$(( $(date +%s) + _okh_secs ))
    while [ "$(date +%s)" -lt "$_okh_deadline" ]; do
        _okh_key=$(okh_timeout_run 5 getevent -lc 1 2>/dev/null)
        _okh_timeout_rc=$?
        if [ "$_okh_timeout_rc" -eq 127 ]; then
            printf 'unavailable\n'
            return 0
        fi
        _okh_key=$(printf '%s' "$_okh_key" | tr '\n' ' ')
        case "$_okh_key" in
            *KEY_VOLUMEUP*)
                printf 'up\n'
                return 0
                ;;
            *KEY_VOLUMEDOWN*)
                printf 'down\n'
                return 0
                ;;
        esac
        sleep 1
    done
    printf 'timeout\n'
    return 0
}

okh_mt_current_path() {
    _okh_mt_path_pkg=$1
    _okh_mt_path_prefs="$OKH_MT_APP_DATA_ROOT/$_okh_mt_path_pkg/shared_prefs/${_okh_mt_path_pkg}_preferences.xml"
    [ -f "$_okh_mt_path_prefs" ] || return 0
    sed -n 's#.*<string name="mt2_path">\(.*\)</string>.*#\1#p' "$_okh_mt_path_prefs" 2>/dev/null | head -n 1
}

# Ask after the release-version gate but before touching any module state.
# Sets MT_MANAGER_BEFORE (0/1), MT_MANAGER_PACKAGE, MT_MANAGER_ACTION and
# MT_MANAGER_CHOICE. Actual install/configuration happens later at the end.
okh_prompt_mt_manager() {
    MT_MANAGER_BEFORE=0
    MT_MANAGER_PACKAGE=""
    MT_MANAGER_ACTION=skip
    MT_MANAGER_CHOICE=no
    MT_MANAGER_NEEDS_UPDATE=0
    MT_MANAGER_INSTALLED_VERSION_CODE=""
    MT_MANAGER_DECISION_NEW=""
    if MT_MANAGER_PACKAGE=$(okh_detect_mt_manager); then
        MT_MANAGER_BEFORE=1
        MT_MANAGER_INSTALLED_VERSION_CODE=$(okh_mt_installed_version_code "$MT_MANAGER_PACKAGE") || MT_MANAGER_INSTALLED_VERSION_CODE=""
        if [ "$MT_MANAGER_PACKAGE" = "bin.mt.plus" ] && [ -n "$MT_MANAGER_INSTALLED_VERSION_CODE" ] \
            && [ "$MT_MANAGER_INSTALLED_VERSION_CODE" -lt "$OKH_MT_BUNDLED_VERSION_CODE" ]; then
            MT_MANAGER_NEEDS_UPDATE=1
        fi
    else
        MT_MANAGER_PACKAGE=""
    fi

    if [ "$MT_MANAGER_BEFORE" = "1" ]; then
        _okh_mt_path=$(okh_mt_current_path "$MT_MANAGER_PACKAGE")
        if [ -n "$_okh_mt_path" ] && [ "$_okh_mt_path" != "/sdcard/MT2" ]; then
            okh_emit "- MT 管理器已使用自定义 MT2 目录（$_okh_mt_path），跳过询问"
            return 0
        fi
    fi
    if [ -f "$OKH_STATE_DIR/mt_manager_choice" ]; then
        _okh_mt_remembered=$(sed -n '1p' "$OKH_STATE_DIR/mt_manager_choice" 2>/dev/null | tr -d '\r')
        if [ -n "$_okh_mt_remembered" ]; then
            okh_emit "- 已记住上次 MT 管理器选择（$_okh_mt_remembered），跳过询问"
            return 0
        fi
    fi

    okh_emit ""
    okh_emit "== MT 管理器设置 =="
    if [ "$MT_MANAGER_BEFORE" = "1" ]; then
        if [ "$MT_MANAGER_NEEDS_UPDATE" = "1" ]; then
            okh_emit "- 检测到已安装 MT 管理器：$MT_MANAGER_PACKAGE（versionCode $MT_MANAGER_INSTALLED_VERSION_CODE，低于本包 2.26.13 / $OKH_MT_BUNDLED_VERSION_CODE）"
            okh_emit "- 是否更新 MT 管理器并重新配置 MT2 目录到新的 /sdcard/<随机字符>-MT？"
            okh_emit "  音量加 = 是（更新 MT 管理器并配置）"
            okh_emit "  音量减 = 否（不更新、保留现有目录）"
            okh_emit "  withMT 内置版使用包内 APK；默认版从 MT 官网下载并校验 SHA-256"
        else
            okh_emit "- 检测到已安装 MT 管理器：$MT_MANAGER_PACKAGE"
            okh_emit "- 是否重新配置 MT2 目录到新的 /sdcard/<随机字符>-MT？"
            okh_emit "  音量加 = 是（只改路径，不重装 MT 管理器）"
            okh_emit "  音量减 = 否（保留现有目录）"
        fi
    else
        okh_emit "- 未检测到 MT 管理器"
        okh_emit "- 是否自动安装 MT 管理器并配置 MT2 目录到 /sdcard/<随机字符>-MT？"
        okh_emit "  音量加 = 是（自动安装并配置）"
        okh_emit "  音量减 = 否（不安装、不配置）"
        okh_emit "  withMT 内置版使用包内 APK；默认版从 MT 官网下载并校验 SHA-256"
    fi

    _okh_pick=$(okh_volume_key_choice "${OKH_VOLUME_TIMEOUT:-30}")
    case "$_okh_pick" in
        up)
            MT_MANAGER_CHOICE=yes
            if [ "$MT_MANAGER_BEFORE" = "1" ]; then
                if [ "$MT_MANAGER_NEEDS_UPDATE" = "1" ]; then
                    MT_MANAGER_ACTION=update-configure
                else
                    MT_MANAGER_ACTION=configure
                fi
            else
                MT_MANAGER_ACTION=install-configure
            fi
            okh_emit "- 音量键选择：是"
            ;;
        down)
            MT_MANAGER_CHOICE=no
            okh_emit "- 音量键选择：否"
            ;;
        timeout)
            MT_MANAGER_CHOICE=timeout
            okh_emit "! 等待音量键超时，按否处理"
            ;;
        *)
            MT_MANAGER_CHOICE=unavailable
            okh_emit "! 当前安装环境无法读取音量键，按否处理（可先装好 MT 管理器再重刷）"
            ;;
    esac
    if [ "$MT_MANAGER_CHOICE" != "yes" ]; then
        MT_MANAGER_DECISION_NEW=$MT_MANAGER_CHOICE
    fi
}

okh_generate_mt2_path() {
    _okh_rand=""
    if [ -r /proc/sys/kernel/random/uuid ]; then
        _okh_rand=$(tr -d '\n-' < /proc/sys/kernel/random/uuid 2>/dev/null | cut -c1-8)
    fi
    if ! printf '%s' "$_okh_rand" | grep -Eq '^[0-9a-f]{8}$'; then
        _okh_rand=$(od -An -N4 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n' | tr 'A-F' 'a-f')
    fi
    if ! printf '%s' "$_okh_rand" | grep -Eq '^[0-9a-f]{8}$'; then
        _okh_rand=$( (date +%s; printf '%s' "$$") | sha256sum 2>/dev/null | cut -c1-8 )
    fi
    if ! printf '%s' "$_okh_rand" | grep -Eq '^[0-9a-f]{8}$'; then
        _okh_rand="mt2path1"
    fi
    printf '/sdcard/%s-MT\n' "$_okh_rand"
}

okh_download_mt_manager() {
    _okh_dest=$1
    _okh_url=$OKH_MT_DOWNLOAD_URL
    mkdir -p "${_okh_dest%/*}" 2>/dev/null
    rm -f "$_okh_dest" 2>/dev/null
    if command -v curl >/dev/null 2>&1; then
        if curl -fL --connect-timeout 15 --max-time 300 -sS -o "$_okh_dest" "$_okh_url" >/dev/null 2>&1 && [ -s "$_okh_dest" ]; then
            return 0
        fi
    fi
    if command -v busybox >/dev/null 2>&1; then
        if busybox wget -T 60 -q -O "$_okh_dest" "$_okh_url" >/dev/null 2>&1 && [ -s "$_okh_dest" ]; then
            return 0
        fi
    fi
    if command -v wget >/dev/null 2>&1; then
        if wget -T 60 -q -O "$_okh_dest" "$_okh_url" >/dev/null 2>&1 && [ -s "$_okh_dest" ]; then
            return 0
        fi
    fi
    rm -f "$_okh_dest" 2>/dev/null
    return 1
}

# Write mt2_path into bin.mt.plus's default SharedPreferences, preserving all
# other preferences. This is the same key/XML used by MT's own setting screen.
okh_configure_mt_manager_path() {
    _okh_pkg=$1
    _okh_path=$2
    case "$_okh_pkg" in ''|*[!A-Za-z0-9._-]*) return 1 ;; esac
    case "$_okh_path" in /sdcard/*) ;; *) return 1 ;; esac

    _okh_app="$OKH_MT_APP_DATA_ROOT/$_okh_pkg"
    _okh_prefs_dir="$_okh_app/shared_prefs"
    _okh_prefs="$_okh_prefs_dir/${_okh_pkg}_preferences.xml"
    [ -d "$_okh_app" ] || return 1
    _okh_uid=$(stat -c %u "$_okh_app" 2>/dev/null)
    case "$_okh_uid" in ''|*[!0-9]*) return 1 ;; esac

    if command -v am >/dev/null 2>&1; then
        am force-stop "$_okh_pkg" >/dev/null 2>&1 || true
    fi
    if [ ! -d "$_okh_prefs_dir" ]; then
        mkdir -p "$_okh_prefs_dir" || return 1
        chown "$_okh_uid:$_okh_uid" "$_okh_prefs_dir" 2>/dev/null || true
        chmod 0700 "$_okh_prefs_dir" 2>/dev/null || true
        if command -v chcon >/dev/null 2>&1; then
            chcon --reference="$_okh_app" "$_okh_prefs_dir" 2>/dev/null || true
        fi
    fi

    _okh_tmp="$_okh_prefs.okh.tmp.$$"
    rm -f "$_okh_tmp" 2>/dev/null
    if [ -f "$_okh_prefs" ]; then
        awk -v val="$_okh_path" '
            BEGIN { done = 0 }
            {
                if ($0 ~ /<string name="mt2_path">/) {
                    match($0, /^[[:space:]]*/)
                    indent = substr($0, RSTART, RLENGTH)
                    print indent "<string name=\"mt2_path\">" val "</string>"
                    done = 1
                    next
                }
                if ($0 ~ /<string name="mt2_path"[[:space:]]*\/>/) {
                    match($0, /^[[:space:]]*/)
                    indent = substr($0, RSTART, RLENGTH)
                    print indent "<string name=\"mt2_path\">" val "</string>"
                    done = 1
                    next
                }
                if ($0 ~ /<\/map>/ && !done) {
                    print "    <string name=\"mt2_path\">" val "</string>"
                    done = 1
                }
                print
            }
            END { if (!done) exit 42 }
        ' "$_okh_prefs" > "$_okh_tmp" || {
            rm -f "$_okh_tmp"
            return 1
        }
    else
        printf '%s\n' \
            "<?xml version='1.0' encoding='utf-8' standalone='yes' ?>" \
            '<map>' \
            "    <string name=\"mt2_path\">$_okh_path</string>" \
            '</map>' > "$_okh_tmp" || {
            rm -f "$_okh_tmp"
            return 1
        }
    fi

    chown "$_okh_uid:$_okh_uid" "$_okh_tmp" 2>/dev/null || {
        rm -f "$_okh_tmp"
        return 1
    }
    chmod 0600 "$_okh_tmp" 2>/dev/null || {
        rm -f "$_okh_tmp"
        return 1
    }
    if command -v chcon >/dev/null 2>&1; then
        chcon --reference="$_okh_app" "$_okh_tmp" 2>/dev/null || true
    fi
    mv -f "$_okh_tmp" "$_okh_prefs" || {
        rm -f "$_okh_tmp"
        return 1
    }
    grep -Fq "<string name=\"mt2_path\">$_okh_path</string>" "$_okh_prefs" || return 1

    _okh_dir=$_okh_path
    if [ -n "$OKH_MT_SDCARD_ROOT" ] && [ "$OKH_MT_SDCARD_ROOT" != "/sdcard" ]; then
        _okh_dir="${OKH_MT_SDCARD_ROOT%/}/${_okh_path#/sdcard/}"
    fi
    mkdir -p "$_okh_dir" 2>/dev/null || true
    return 0
}

# Perform the action chosen at the start. Optional failures only warn and never
# stop the main OneStepHidden installation.
okh_apply_mt_manager_choice() {
    MT_MANAGER_RESULT=skipped
    MT2_PATH_SELECTED=""
    if [ "$MT_MANAGER_CHOICE" != "yes" ]; then
        okh_log "MT manager action skipped choice=$MT_MANAGER_CHOICE"
        return 0
    fi

    _okh_pkg=$MT_MANAGER_PACKAGE
    _okh_download=""
    if [ "$MT_MANAGER_ACTION" = "install-configure" ] || [ "$MT_MANAGER_ACTION" = "update-configure" ]; then
        okh_emit ""
        if [ "$MT_MANAGER_ACTION" = "update-configure" ]; then
            okh_emit "== MT 管理器：更新（$MT_MANAGER_INSTALLED_VERSION_CODE -> $OKH_MT_BUNDLED_VERSION_CODE）并配置 =="
        else
            okh_emit "== MT 管理器：自动安装并配置 =="
        fi
        _okh_apk=""
    if [ -f "$OKH_HOME/mt/MT2.26.13.apk" ]; then
        _okh_apk="$OKH_HOME/mt/MT2.26.13.apk"
            okh_emit "- 使用 withMT 内置版 APK"
        elif [ -n "${OKH_MT_APK_FILE:-}" ] && [ -f "$OKH_MT_APK_FILE" ]; then
            _okh_apk=$OKH_MT_APK_FILE
            okh_emit "- 使用手动指定的本地 MT 管理器 APK"
        else
        _okh_apk="$OKH_STATE_DIR/MT2.26.13.download.apk"
            _okh_download=$_okh_apk
            okh_emit "- 默认版未内置 APK，正在从 MT 官网下载（需要联网）..."
            if ! okh_download_mt_manager "$_okh_apk"; then
                okh_emit "! MT 管理器 APK 下载失败，跳过 MT，继续完成 OneStepHidden 安装"
                okh_log "MT manager download failed url=$OKH_MT_DOWNLOAD_URL"
                MT_MANAGER_RESULT=download-failed
                return 0
            fi
        fi

        _okh_actual=$(okh_sha256_file "$_okh_apk")
        if [ "$_okh_actual" != "$OKH_MT_APK_SHA256" ]; then
            okh_emit "! MT 管理器 APK 的 SHA-256 不匹配，拒绝安装，继续完成 OneStepHidden"
            okh_log "MT manager APK hash mismatch actual=$_okh_actual expected=$OKH_MT_APK_SHA256"
            [ -n "$_okh_download" ] && rm -f "$_okh_download" 2>/dev/null
            MT_MANAGER_RESULT=bad-sha256
            return 0
        fi

        _okh_pm_bin=""
        if command -v pm >/dev/null 2>&1; then
            _okh_pm_bin=$(command -v pm)
        elif [ -x /system/bin/pm ]; then
            _okh_pm_bin=/system/bin/pm
        fi
        _okh_pm_out=""
        _okh_pm_rc=127
        if [ -n "$_okh_pm_bin" ]; then
            _okh_pm_out=$("$_okh_pm_bin" install -r --user 0 "$_okh_apk" 2>&1)
            _okh_pm_rc=$?
        fi
        if [ "$_okh_pm_rc" -ne 0 ]; then
            okh_emit "! MT 管理器安装失败（pm 返回码 $_okh_pm_rc），跳过 MT2 配置，继续完成 OneStepHidden 安装"
            okh_log "MT manager pm install failed rc=$_okh_pm_rc output=$(printf '%s' "$_okh_pm_out" | tr '\n' ' ' | cut -c1-400)"
            [ -n "$_okh_download" ] && rm -f "$_okh_download" 2>/dev/null
            MT_MANAGER_RESULT=install-failed
            return 0
        fi
        okh_log "MT manager pm install command succeeded output=$(printf '%s' "$_okh_pm_out" | tr '\n' ' ' | cut -c1-300)"
        [ -n "$_okh_download" ] && rm -f "$_okh_download" 2>/dev/null
        _okh_pkg=$(okh_detect_mt_manager) || _okh_pkg=""
        if [ -z "$_okh_pkg" ]; then
            okh_emit "! pm install 返回成功但未检测到 MT 管理器包，跳过 MT2 配置"
            okh_log "MT manager package missing after pm install output=$(printf '%s' "$_okh_pm_out" | tr '\n' ' ' | cut -c1-400)"
            MT_MANAGER_RESULT=install-not-detected
            return 0
        fi
        MT_MANAGER_PACKAGE=$_okh_pkg
        if [ "$MT_MANAGER_ACTION" = "update-configure" ]; then
            okh_emit "- MT 管理器更新成功：$_okh_pkg"
        else
            okh_emit "- MT 管理器安装成功：$_okh_pkg"
        fi
    else
        okh_emit ""
        okh_emit "== MT 管理器：重新配置 MT2 目录（不重装） =="
    fi

    _okh_path=$(okh_generate_mt2_path)
    if ! okh_configure_mt_manager_path "$_okh_pkg" "$_okh_path"; then
        okh_emit "! 写入 MT 管理器 MT2 路径失败；未修改其他设置，继续完成 OneStepHidden 安装"
        okh_log "MT2 path configuration failed package=$_okh_pkg path=$_okh_path"
        MT_MANAGER_RESULT=configure-failed
        return 0
    fi
    MT2_PATH_SELECTED=$_okh_path
    MT_MANAGER_RESULT=configured
    printf 'yes\n' > "$OKH_STATE_DIR/mt_manager_choice" 2>/dev/null || true
    okh_emit "- MT2 目录已设置：$_okh_path"
    okh_emit "- 请重新打开 MT 管理器查看新的默认文件目录（原目录旧文件不会自动搬移）"
    okh_log "MT2 path configured package=$_okh_pkg path=$_okh_path"
    return 0
}

# The PIF and FuseHide Zygisk entries cannot coexist inside the main
# onekeyhidden/zygisk/arm64-v8a.so slot (I/O Hide already occupies it).
# Zygisk Next scans every top-level modules directory for zygisk/<abi>.so,
# regardless of whether module.prop exists. These dot-prefixed, metadata-less
# helper directories are therefore loaded by Zygisk Next but ignored by
# KernelSU's module list (verified against ksud module list).
okh_sync_embedded_backends() {
    if [ -d "$OKH_MODULES_DIR/.okh-pif-zygisk" ]; then
        if [ -f "$OKH_STATE_DIR/attestation_skipped" ] ||
            [ "$(okh_webui_setting_get pif_enabled 2>/dev/null)" = "0" ]; then
            : > "$OKH_MODULES_DIR/.okh-pif-zygisk/disable" 2>/dev/null || true
        else
            rm -f "$OKH_MODULES_DIR/.okh-pif-zygisk/disable" 2>/dev/null || true
        fi
    fi
    return 0
}

okh_install_embedded_backends() {
    _okh_pif_helper="$OKH_MODULES_DIR/.okh-pif-zygisk"
    _okh_fuse_helper="$OKH_MODULES_DIR/.okh-fusehide-zygisk"
    rm -rf "$_okh_pif_helper" "$_okh_fuse_helper" 2>/dev/null || true
    mkdir -p "$_okh_pif_helper/zygisk" \
        "$_okh_fuse_helper/zygisk" "$_okh_fuse_helper/lib/arm64-v8a" "$_okh_fuse_helper/dex" || return 1

    if [ -f "$OKH_HOME/pif/zygisk/arm64-v8a.so" ]; then
        cp -f "$OKH_HOME/pif/zygisk/arm64-v8a.so" "$_okh_pif_helper/zygisk/arm64-v8a.so" || return 1
        chmod 0644 "$_okh_pif_helper/zygisk/arm64-v8a.so" 2>/dev/null || true
    fi
    if [ -f "$OKH_HOME/fusehide/zygisk/arm64-v8a.so" ]; then
        cp -f "$OKH_HOME/fusehide/zygisk/arm64-v8a.so" "$_okh_fuse_helper/zygisk/arm64-v8a.so" || return 1
        cp -f "$OKH_HOME/fusehide/lib/arm64-v8a/libfusehide.so" "$_okh_fuse_helper/lib/arm64-v8a/libfusehide.so" || return 1
        cp -f "$OKH_HOME/fusehide/dex/injected.dex" "$_okh_fuse_helper/dex/injected.dex" || return 1
        chmod 0644 "$_okh_fuse_helper/zygisk/arm64-v8a.so" \
            "$_okh_fuse_helper/lib/arm64-v8a/libfusehide.so" \
            "$_okh_fuse_helper/dex/injected.dex" 2>/dev/null || true
    fi
    if [ -d "$OKH_HOME/ts" ]; then
        for _okh_ts_exec in service.sh hide_bootloader.sh daemon inject supervisor \
            resetprop core/webui.sh core/compat.sh; do
            chmod 0755 "$OKH_HOME/ts/$_okh_ts_exec" 2>/dev/null || true
        done
    fi
    chmod 0755 "$OKH_HOME/emulated-soft-reboot.sh" "$OKH_HOME/bin/pid_wrap" 2>/dev/null || true
    okh_sync_embedded_backends
    # KernelSU only relabels real modules (directories with module.prop).
    # Zygote cannot open the helper's dex/lib from the inherited adb_data_file
    # context, so give these metadata-less Zygisk entries the same context a
    # normal module directory receives.
    if command -v chcon >/dev/null 2>&1; then
        chcon -R u:object_r:system_file:s0 "$_okh_pif_helper" "$_okh_fuse_helper" 2>/dev/null || true
    fi
    return 0
}

# Retire the standalone modules once their backends have been embedded.
# Gated to the real /data/adb tree so the install tests can keep exercising
# the legacy payload flow with a disposable fake root.
okh_retire_embedded_source_modules() {
    [ "$OKH_ADB_DIR" = "/data/adb" ] || return 0
    for _okh_retired_id in playintegrityfix zygisk_fusehide tricky_store; do
        for _okh_retired_root in "$OKH_MODULES_DIR" "$OKH_MODULES_UPDATE_DIR" "$OKH_ADB_DIR/ksu/modules"; do
            _okh_retired_dir="$_okh_retired_root/$_okh_retired_id"
            if [ -e "$_okh_retired_dir" ]; then
                : > "$_okh_retired_dir/remove" 2>/dev/null || true
                rm -rf -- "$_okh_retired_dir" 2>/dev/null || true
            fi
        done
    done
    return 0
}
