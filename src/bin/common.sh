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

# True when the active modules directory contains this module and it is not
# pending removal. Disabled modules still count as installed; update mode
# preserves their disable marker after replacing files.
okh_module_installed() {
    [ -n "${1:-}" ] || return 1
    [ -f "$OKH_MODULES_DIR/$1/module.prop" ] || return 1
    [ ! -e "$OKH_MODULES_DIR/$1/remove" ] || return 1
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
