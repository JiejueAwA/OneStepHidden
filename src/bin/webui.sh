#!/system/bin/sh
# Narrow backend for the KernelSU WebUI. Only whitelisted settings from
# okh_webui_setting_default() are readable/writable; values are validated.

MODDIR=${0%/*}
MODULE_ROOT=${MODDIR%/bin}
. "$MODDIR/common.sh"

okh_webui_manager_detect() {
    _okh_webui_pkgs=$(pm list packages 2>/dev/null)
    _okh_webui_manager=unknown
    _okh_webui_pkg=""
    for _okh_webui_spec in \
        sukisu:com.sukisu.ultra sukisu:com.sukisu.nova sukisu:com.sukisu.sukisu \
        kernelsu:me.weishu.kernelsu kernelsu_next:com.rifsxd.ksunext \
        finalsu:me.yuki.fina finalsu:me.yuki.fina.pr \
        folkpatch:me.yuki.folk apatch:me.bmax.apatch; do
        _okh_webui_key=${_okh_webui_spec%%:*}
        _okh_webui_one=${_okh_webui_spec#*:}
        if printf '%s\n' "$_okh_webui_pkgs" | grep -Fxq "package:$_okh_webui_one"; then
            _okh_webui_manager=$_okh_webui_key
            _okh_webui_pkg=$_okh_webui_one
            break
        fi
    done
}

okh_webui_manager_version() {
    _okh_webui_version=""
    [ -n "$_okh_webui_pkg" ] || return 0
    _okh_webui_dump=$(dumpsys package "$_okh_webui_pkg" 2>/dev/null)
    _okh_webui_version=$(printf '%s\n' "$_okh_webui_dump" | sed -n 's/^[[:space:]]*versionName=//p' | head -n 1 | tr -d '\r')
    [ -n "$_okh_webui_version" ] || return 0
    case "$_okh_webui_version" in
        v*|V*) ;;
        *) _okh_webui_version="v$_okh_webui_version" ;;
    esac
}

okh_webui_iohide_get() {
    _okh_iohide_conf="$MODULE_ROOT/iohide.conf"
    _okh_iohide_value=$(sed -n 's/^enabled=//p' "$_okh_iohide_conf" 2>/dev/null | tail -n 1 | tr -d '\r')
    case "$_okh_iohide_value" in
        0|1) printf '%s\n' "$_okh_iohide_value" ;;
        *) printf '1\n' ;;
    esac
}

okh_webui_iohide_set() {
    _okh_iohide_value=${1:-}
    case "$_okh_iohide_value" in
        0|1) ;;
        *) return 1 ;;
    esac
    _okh_iohide_conf="$MODULE_ROOT/iohide.conf"
    [ -f "$_okh_iohide_conf" ] || return 1
    _okh_iohide_tmp="$MODULE_ROOT/.iohide.conf.tmp.$$"
    if grep -q '^enabled=' "$_okh_iohide_conf" 2>/dev/null; then
        sed "s/^enabled=.*/enabled=$_okh_iohide_value/" "$_okh_iohide_conf" > "$_okh_iohide_tmp" || { rm -f "$_okh_iohide_tmp"; return 1; }
    else
        cat "$_okh_iohide_conf" > "$_okh_iohide_tmp" || { rm -f "$_okh_iohide_tmp"; return 1; }
        printf 'enabled=%s\n' "$_okh_iohide_value" >> "$_okh_iohide_tmp" || { rm -f "$_okh_iohide_tmp"; return 1; }
    fi
    chmod 0644 "$_okh_iohide_tmp" 2>/dev/null || true
    mv -f "$_okh_iohide_tmp" "$_okh_iohide_conf" || { rm -f "$_okh_iohide_tmp"; return 1; }
    [ "$(okh_webui_iohide_get)" = "$_okh_iohide_value" ]
}

okh_webui_status() {
    _okh_webui_module_version=$(sed -n 's/^version=//p' "$MODULE_ROOT/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
    _okh_webui_build=$(sed -n '1p' "$MODULE_ROOT/build-id" 2>/dev/null | tr -d '\r')
    _okh_webui_state=error
    if [ -f "$MODULE_ROOT/update" ]; then
        _okh_webui_state=pending
    elif [ -f "$MODULE_ROOT/module.prop" ] && [ ! -f "$MODULE_ROOT/remove" ] && [ ! -f "$MODULE_ROOT/disable" ] && [ -f "$OKH_STATE_DIR/install.complete" ]; then
        _okh_webui_state=working
    fi

    okh_webui_manager_detect
    okh_webui_manager_version

    _okh_webui_kmi=""
    _okh_webui_uname=$(uname -r 2>/dev/null | tr -d '\r')
    if [ -n "$_okh_webui_uname" ]; then
        _okh_webui_kmi=$(okh_kmi_from_uname "$_okh_webui_uname" 2>/dev/null || true)
    fi
    _okh_webui_legacy_kernel=0
    if [ "$OKH_ADB_DIR" = "/data/adb" ] && okh_kernel_is_legacy "$_okh_webui_uname"; then
        _okh_webui_legacy_kernel=1
    fi

    if [ -f "$OKH_STATE_DIR/attestation_skipped" ]; then
        printf 'fake_relock=1\n'
    else
        printf 'fake_relock=0\n'
    fi
    printf 'state=%s\n' "$_okh_webui_state"
    printf 'version=%s\n' "$_okh_webui_module_version"
    printf 'build=%s\n' "$_okh_webui_build"
    printf 'manager=%s\n' "$_okh_webui_manager"
    printf 'manager_version=%s\n' "$_okh_webui_version"
    printf 'kmi=%s\n' "$_okh_webui_kmi"
    printf 'kernel=%s\n' "$_okh_webui_uname"
    printf 'legacy_kernel=%s\n' "$_okh_webui_legacy_kernel"
    if okh_module_installed pathmask; then
        printf 'pathmask_installed=1\n'
    else
        printf 'pathmask_installed=0\n'
    fi
    if [ -f "$MODULE_ROOT/internal/tosya/state/selected_kmi" ]; then
        printf 'tosya_available=1\n'
    else
        printf 'tosya_available=0\n'
    fi
    if [ -f "$MODULE_ROOT/iohide.conf" ] && [ -f "$MODULE_ROOT/zygisk/arm64-v8a.so" ]; then
        printf 'iohide_available=1\n'
    else
        printf 'iohide_available=0\n'
    fi
    if [ -f "$MODULE_ROOT/pif/pif.prop" ]; then
        printf 'pif_available=1\n'
    else
        printf 'pif_available=0\n'
    fi
    if grep -q '^description=.*Working, module is loaded' "$MODULE_ROOT/pif/module.prop" 2>/dev/null; then
        printf 'pif_working=1\n'
    else
        printf 'pif_working=0\n'
    fi
    if [ -f "$MODULE_ROOT/ts/core/webui.sh" ] && [ -f "$MODULE_ROOT/ts/classes.dex" ]; then
        printf 'ts_available=1\n'
    else
        printf 'ts_available=0\n'
    fi
    if [ -f "$OKH_TRICKY_DIR/ksu_status" ] &&
        grep -q '^daemon=' "$OKH_TRICKY_DIR/ksu_status" 2>/dev/null &&
        grep -q '^inject=ok' "$OKH_TRICKY_DIR/ksu_status" 2>/dev/null; then
        printf 'ts_working=1\n'
    else
        printf 'ts_working=0\n'
    fi
    _okh_webui_media_pid=$(pidof com.android.providers.media.module 2>/dev/null | awk '{print $1}')
    if [ -n "$_okh_webui_media_pid" ] && grep -q 'libfusehide.so' "/proc/$_okh_webui_media_pid/maps" 2>/dev/null; then
        printf 'fusehide_working=1\n'
    else
        printf 'fusehide_working=0\n'
    fi
}

okh_webui_update_status() {
    _okh_webui_local=$(sed -n 's/^version=//p' "$MODULE_ROOT/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
    _okh_webui_json=$(okh_fetch_latest_release_json 2>/dev/null) || _okh_webui_json=""
    _okh_webui_latest=$(okh_parse_release_tag_from_json "$_okh_webui_json")
    _okh_webui_relation=unknown
    if [ -n "$_okh_webui_local" ] && [ -n "$_okh_webui_latest" ]; then
        _okh_webui_cmp=$(okh_compare_versions "$_okh_webui_local" "$_okh_webui_latest") || _okh_webui_cmp=""
        case "$_okh_webui_cmp" in
            lt) _okh_webui_relation=available ;;
            eq|gt) _okh_webui_relation=latest ;;
        esac
    fi
    printf 'relation=%s\n' "$_okh_webui_relation"
    printf 'local=%s\n' "$_okh_webui_local"
    printf 'latest=%s\n' "$_okh_webui_latest"
}

okh_webui_tosya_info() {
    _okh_tosya_prop="$MODULE_ROOT/internal/tosya/module.prop"
    _okh_tosya_version=$(sed -n 's/^version=//p' "$_okh_tosya_prop" 2>/dev/null | head -n 1 | tr -d '\r')
    _okh_tosya_kmi=$(sed -n '1p' "$MODULE_ROOT/internal/tosya/state/selected_kmi" 2>/dev/null | tr -d '\r')
    _okh_tosya_state=$(sed -n 's/^description=//p' "$_okh_tosya_prop" 2>/dev/null | head -n 1 | tr -d '\r')
    _okh_tosya_kernel_ok=0
    if [ -x "$MODULE_ROOT/internal/tosya/bin/viola" ] &&
        /system/bin/env -i PATH=/system/bin:/system/xbin \
            "$MODULE_ROOT/internal/tosya/bin/viola" ping \
            --module-dir "$MODULE_ROOT/internal/tosya" >/dev/null 2>&1; then
        _okh_tosya_kernel_ok=1
    fi
    printf 'version=%s\n' "$_okh_tosya_version"
    printf 'kmi=%s\n' "$_okh_tosya_kmi"
    printf 'state=%s\n' "${_okh_tosya_state:-未加载}"
    printf 'kernel_ok=%s\n' "$_okh_tosya_kernel_ok"
}

okh_webui_rkp() {
    _okh_rkp_action=${1:-status}
    case "$_okh_rkp_action" in
        status)
            sh "$MODULE_ROOT/bin/alingno3ctl.sh" rkp-device status
            ;;
        repair)
            sh "$MODULE_ROOT/bin/alingno3ctl.sh" rkp-device repair
            ;;
        provision)
            _okh_rkp_protocol=${2:-auto}
            _okh_rkp_fingerprint=${3:-}
            case "$_okh_rkp_protocol" in auto|v1|v2|v1-native) ;; *)
                echo "invalid protocol" >&2
                return 1
                ;;
            esac
            if [ -n "$_okh_rkp_fingerprint" ]; then
                sh "$MODULE_ROOT/bin/alingno3ctl.sh" rkp-device provision \
                    --acknowledge-limitations --protocol "$_okh_rkp_protocol" \
                    --include-fingerprint true --fingerprint "$_okh_rkp_fingerprint"
            else
                sh "$MODULE_ROOT/bin/alingno3ctl.sh" rkp-device provision \
                    --acknowledge-limitations --protocol "$_okh_rkp_protocol" \
                    --include-fingerprint false
            fi
            ;;
        *)
            echo "unknown rkp action" >&2
            return 1
            ;;
    esac
}

okh_webui_fusehide_action() {
    _okh_fh_pkg=io.github.xiaotong6666.fusehide
    _okh_fh_activity=$_okh_fh_pkg/io.github.xiaotong6666.fusehide.ui.app.MainActivity
    if ! pm path --user 0 "$_okh_fh_pkg" >/dev/null 2>&1; then
        _okh_fh_apk="$MODULE_ROOT/payload/fusehide-manager.apk"
        if [ ! -f "$_okh_fh_apk" ]; then
            echo "missing bundled FuseHide manager APK" >&2
            return 1
        fi
        _okh_fh_size=$(wc -c < "$_okh_fh_apk" 2>/dev/null | tr -d ' ')
        if [ -z "$_okh_fh_size" ] || ! cat "$_okh_fh_apk" | \
            pm install -r -d -S "$_okh_fh_size" >/dev/null 2>&1; then
            echo "FuseHide manager APK install failed" >&2
            return 1
        fi
    fi
    _okh_fh_out=$(am start --user current -n "$_okh_fh_activity" 2>&1)
    _okh_fh_rc=$?
    if [ "$_okh_fh_rc" -ne 0 ] ||
        printf '%s' "$_okh_fh_out" | grep -qiE 'Error:|Exception|unable to resolve'; then
        # Launcher aliases / newer Android may refuse the component; let the
        # package's MAIN/LAUNCHER intent resolve the exported entry itself.
        _okh_fh_out=$(am start --user current -a android.intent.action.MAIN \
            -c android.intent.category.LAUNCHER -p "$_okh_fh_pkg" 2>&1)
        _okh_fh_rc=$?
    fi
    if [ "$_okh_fh_rc" -ne 0 ] ||
        printf '%s' "$_okh_fh_out" | grep -qiE 'Error:|Exception|unable to resolve'; then
        echo "FuseHide manager launch failed" >&2
        return 1
    fi
    printf 'FuseHide manager launched\n'
}

okh_webui_soft_reboot() {
    if [ "$OKH_ADB_DIR" = "/data/adb" ] &&
        okh_kernel_is_legacy "$(uname -r 2>/dev/null | tr -d '\r')"; then
        echo "soft reboot is unavailable on kernels older than 5.10" >&2
        return 1
    fi
    _okh_sr_ksud=""
    for _okh_sr_candidate in "$OKH_ADB_DIR/ksu/bin/ksud" "$OKH_ADB_DIR/ksud"; do
        if [ -x "$_okh_sr_candidate" ]; then
            _okh_sr_ksud=$_okh_sr_candidate
            break
        fi
    done
    if [ -z "$_okh_sr_ksud" ]; then
        _okh_sr_ksud=$(command -v ksud 2>/dev/null || true)
    fi
    if [ -z "$_okh_sr_ksud" ]; then
        echo "ksud not found" >&2
        return 1
    fi
    if [ ! -x "$MODULE_ROOT/emulated-soft-reboot.sh" ] || [ ! -x "$MODULE_ROOT/bin/pid_wrap" ]; then
        chmod 0755 "$MODULE_ROOT/emulated-soft-reboot.sh" "$MODULE_ROOT/bin/pid_wrap" 2>/dev/null || true
    fi
    "$_okh_sr_ksud" soft-reboot
}

case "${1:-}" in
    get)
        if [ "${2:-}" = "iohide_enabled" ]; then
            okh_webui_iohide_get
        elif [ -f "$OKH_STATE_DIR/attestation_skipped" ] &&
            { [ "${2:-}" = "pif_enabled" ] || [ "${2:-}" = "ts_enabled" ]; }; then
            printf '0\n'
        elif [ "${2:-}" = "tosya_enabled" ] && [ "$OKH_ADB_DIR" = "/data/adb" ] &&
            okh_kernel_is_legacy "$(uname -r 2>/dev/null | tr -d '\r')"; then
            printf '0\n'
        else
            okh_webui_setting_get "${2:-}" || {
                echo "unsupported setting" >&2
                exit 2
            }
        fi
        ;;
    set)
        if [ "${2:-}" = "tosya_enabled" ] && [ "${3:-}" != "0" ] &&
            [ "$OKH_ADB_DIR" = "/data/adb" ] &&
            okh_kernel_is_legacy "$(uname -r 2>/dev/null | tr -d '\r')"; then
            echo "Tosya is unavailable on kernels older than 5.10" >&2
            exit 2
        fi
        if [ -f "$OKH_STATE_DIR/attestation_skipped" ] &&
            { [ "${2:-}" = "pif_enabled" ] || [ "${2:-}" = "ts_enabled" ]; } &&
            [ "${3:-}" != "0" ]; then
            echo "disabled permanently by fake relock protection" >&2
            exit 2
        fi
        if [ "${2:-}" = "iohide_enabled" ]; then
            okh_webui_iohide_set "${3:-}" || {
                echo "invalid setting or write failed" >&2
                exit 2
            }
        else
            okh_webui_setting_set "${2:-}" "${3:-}" || {
                echo "invalid setting or write failed" >&2
                exit 2
            }
        fi
        if [ "${2:-}" = "pif_enabled" ]; then
            okh_sync_embedded_backends
        fi
        ;;
    status)
        okh_webui_status
        ;;
    update)
        okh_webui_update_status
        ;;
    tosya-info)
        okh_webui_tosya_info
        ;;
    rkp)
        okh_webui_rkp "${2:-status}" "${3:-}" "${4:-}"
        ;;
    fusehide-action)
        okh_webui_fusehide_action
        ;;
    soft-reboot)
        okh_webui_soft_reboot
        ;;
    *)
        echo "usage: webui.sh get <key> | set <key> <value> | status | update | tosya-info | rkp <status|provision|repair> | fusehide-action | soft-reboot" >&2
        exit 2
        ;;
esac
exit 0
