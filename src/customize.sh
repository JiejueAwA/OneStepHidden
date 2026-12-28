#!/system/bin/sh
# OneKeyHidden installer. KernelSU sources this file while installing the module
# from the manager, with BOOTMODE=true and the active modules_update directory
# available. Child modules are installed in the requested order via ksud.

OKH_HOME=${MODPATH:-}
if [ -z "$OKH_HOME" ] || [ ! -f "$OKH_HOME/module.prop" ]; then
    echo "! OneStepHidden: MODPATH is not available" >&2
    exit 1
fi

. "$OKH_HOME/bin/common.sh"
. "$OKH_HOME/bin/fusehide.sh"

# Refuse to install an older package once a newer GitHub Release exists. This
# runs before any state cleanup or child-module action so a rejected install
# leaves the current installation untouched.
okh_enforce_latest_release

# Volume-key choice: Volume Up = yes, Volume Down = no. If MT Manager is
# already installed we ask only to reconfigure mt2_path, never reinstall it.
# The actual install/configuration runs near the end of this installer.
okh_prompt_mt_manager

# Detect the LSPosed/libxposed FuseHide backend before changing any state. The
# Zygisk backend normally disables itself when LSPosed has FuseHide enabled, so
# migrate those installs to the Zygisk backend and remove that arbitration flag.
FUSEHIDE_LSP_DETECTED=0
if okh_lsposed_fusehide_enabled; then
    FUSEHIDE_LSP_DETECTED=1
fi
FUSEHIDE_LSP_DISABLED=0
FUSEHIDE_RECONFIGURED=0
FUSEHIDE_INSTALL_REQUESTED=0
GUARD_UNNEEDED_MODULES=""
GUARD_UNNEEDED_REMOVE=0

# Update mode is decided from the modules that were active before this install
# started. Printx_Rubbish is the legacy marker; an installed onekeyhidden is
# the persistent marker now that Printx, Tosya and I/O Hide are embedded.
UPDATE_MODE=0
if okh_module_installed Printx_Rubbish || okh_module_installed onekeyhidden; then
    UPDATE_MODE=1
fi

# Old split modules (Printx_Rubbish, tosya, zygisk_iohide) are migrated into
# this module. Their directories and old config data are removed once, but
# only when at least one legacy module was actually present before installing.
LEGACY_SPLIT_MODULES_PRESENT=0
for _okh_legacy_split_id in tosya zygisk_iohide Printx_Rubbish; do
    if okh_module_installed "$_okh_legacy_split_id"; then
        LEGACY_SPLIT_MODULES_PRESENT=1
        break
    fi
done

if [ -n "${OKH_STATE_DIR:-}" ] && [ "$OKH_STATE_DIR" != "/" ]; then
    mkdir -p "$OKH_STATE_DIR" || {
        ui_print "! OneStepHidden: 无法创建状态目录 $OKH_STATE_DIR"
        abort "! 无法创建状态目录"
    }
    if [ -f "$OKH_STATE_DIR/install.log" ]; then
        mv -f "$OKH_STATE_DIR/install.log" "$OKH_STATE_DIR/install.log.prev" 2>/dev/null
    fi
    rm -f "$OKH_STATE_DIR/.stage.out" 2>/dev/null
    if [ "$UPDATE_MODE" = "0" ]; then
        rm -f "$OKH_STATE_DIR/install.complete" "$OKH_STATE_DIR/selection.env" \
            "$OKH_STATE_DIR/fusehide_configured" "$OKH_STATE_DIR/pif_configured" \
            "$OKH_STATE_DIR/pif.failed" "$OKH_STATE_DIR/attestation_skipped" \
            "$OKH_STATE_DIR/fusehide_reconfigure" \
            "$OKH_STATE_DIR/update_only" 2>/dev/null
    fi
    : > "$OKH_STATE_DIR/install.log"
fi

if [ -n "${MT_MANAGER_DECISION_NEW:-}" ] && [ -n "${OKH_STATE_DIR:-}" ]; then
    printf '%s\n' "$MT_MANAGER_DECISION_NEW" > "$OKH_STATE_DIR/mt_manager_choice" 2>/dev/null || true
fi

_okh_display_version=$(sed -n 's/^version=//p' "$OKH_HOME/module.prop" | head -n 1 | tr -d '\r')
okh_emit "=================================================="
okh_emit " d3Ck's OneStepHidden ${_okh_display_version:-unknown}"
okh_emit " KernelSU/SukiSU one-click install & configuration"
okh_emit "=================================================="
okh_emit "! 不可贩卖：仅作者可以商用，其他人不可商业使用或贩卖。"
okh_emit "! 本人名号仅限：解决鸭子、解决不了鸭子、d3Ck、鸭子二号铺；如非以上名号均非本人。"
okh_log "不可贩卖：仅作者可以商用，其他人不可商业使用或贩卖。本人名号仅限解决鸭子、解决不了鸭子、d3Ck、鸭子二号铺；如非以上名号均非本人。"
_okh_copyright_delay=$(okh_copyright_delay_seconds)
sleep "$_okh_copyright_delay"

# ---------------------------------------------------------------------------
# Preflight: check the environment and select every payload before changing
# any existing module. Unsupported devices fail here, not half-way through.
# ---------------------------------------------------------------------------
[ "${KSU:-}" = "true" ] || okh_fatal "仅支持 KernelSU / SukiSU（未检测到 KSU 环境）"
[ "${ARCH:-}" = "arm64" ] || okh_fatal "仅支持 arm64（当前 ARCH=${ARCH:-unknown}，TEESimulator 包只有 arm64）"
[ "${BOOTMODE:-false}" = "true" ] || okh_fatal "请从 KernelSU / SukiSU 管理器安装，不支持 recovery"

case "${API:-}" in
    ''|*[!0-9]*) okh_fatal "无法读取 Android API 版本" ;;
esac
[ "$API" -ge 31 ] || okh_fatal "需要 Android 12+（API 31+），当前 API=$API（FuseHide 的最低要求）"

case "${KSU_KERNEL_VER_CODE:-}" in
    ''|*[!0-9]*) okh_fatal "无法读取 KernelSU 内核版本号" ;;
esac
case "${KSU_VER_CODE:-}" in
    ''|*[!0-9]*) okh_fatal "无法读取 KernelSU 管理器版本号" ;;
esac
[ "$KSU_KERNEL_VER_CODE" -ge 10940 ] || okh_fatal "KernelSU 内核版本过旧（需要 >= 10940，当前 $KSU_KERNEL_VER_CODE）"
[ "$KSU_VER_CODE" -ge 11575 ] || okh_fatal "KernelSU 管理器版本过旧（需要 >= 11575，当前 $KSU_VER_CODE）"

# Zygisk Next requires KernelSU UAPI 7+. On older managers its installer
# aborts the whole OneStepHidden installation. Skip only that child module
# and keep installing the other embedded runtimes/mount/PathMask.
SKIP_ZYGISK_NEXT=0
SKIP_HMAOSS_NO_ZYGISK=0
case "${KSU_UAPI_VER:-}" in
    ''|*[!0-9]*) ;;
    *) if [ "$KSU_UAPI_VER" -lt 7 ]; then SKIP_ZYGISK_NEXT=1; fi ;;
esac
[ "$(okh_getprop sys.boot_completed)" = "1" ] || okh_fatal "Android 尚未完成开机，无法安全调用 ksud 安装子模块"

for _okh_tool in getprop uname awk sed grep head tr mkdir cp mv chmod unzip; do
    command -v "$_okh_tool" >/dev/null 2>&1 || okh_fatal "缺少系统工具: $_okh_tool"
done
if ! command -v sha256sum >/dev/null 2>&1 && ! command -v busybox >/dev/null 2>&1; then
    okh_fatal "缺少 SHA-256 校验工具（sha256sum 或 busybox）"
fi

okh_emit ""
okh_emit "- 校验内置载荷（SHA-256）..."
okh_verify_all_payloads || okh_fatal "内置载荷校验失败；请重新复制完整的 OneStepHidden ZIP 后再安装"
okh_emit "- 内置载荷校验通过"
okh_fix_modules_dir_permissions

KSUD=${KSUD_BIN:-}
if [ -z "$KSUD" ] || [ ! -x "$KSUD" ]; then
    KSUD=""
    for _okh_candidate in "$OKH_ADB_DIR/ksud" "$OKH_ADB_DIR/ksu/bin/ksud"; do
        if [ -x "$_okh_candidate" ]; then
            KSUD="$_okh_candidate"
            break
        fi
    done
fi
if [ -z "$KSUD" ]; then
    KSUD=$(command -v ksud 2>/dev/null || true)
fi
[ -n "$KSUD" ] || okh_fatal "找不到 ksud，可用 KSUD_BIN 在 /data/adb/onekeyhidden.conf 中指定"
okh_emit "- ksud: $KSUD"

_okh_uname=$(uname -r | tr -d '\r')
_okh_kernel_mm=$(okh_kernel_major_minor "$_okh_uname")
[ -n "$_okh_kernel_mm" ] || okh_fatal "无法解析内核版本: $_okh_uname"
TOSYA_KMI=$(okh_tosya_kmi_from_uname "$_okh_uname") || TOSYA_KMI=""
TOSYA_SUPPORTED=0
if [ -n "$TOSYA_KMI" ] && okh_tosya_supported_kmi "$TOSYA_KMI"; then
    TOSYA_SUPPORTED=1
fi

_okh_manuf=$(okh_getprop ro.product.manufacturer)
_okh_brand=$(okh_getprop ro.product.brand)
_okh_android_release=$(okh_getprop ro.build.version.release)
[ -n "$_okh_manuf" ] || _okh_manuf=$(okh_getprop ro.product.vendor.manufacturer)
[ -n "$_okh_brand" ] || _okh_brand=$(okh_getprop ro.product.vendor.brand)

if okh_is_xiaomi_redmi_device; then IS_XIAOMI_REDMI=1; else IS_XIAOMI_REDMI=0; fi
if okh_is_mediatek_device; then IS_MEDIATEK=1; else IS_MEDIATEK=0; fi
if okh_should_install_pathmask; then VENDOR_ELIGIBLE=1; else VENDOR_ELIGIBLE=0; fi

# Temporary-root and fake-relock setups report a locked bootloader while
# KernelSU is active and no dedicated BL-hiding module is enabled. Raw boot
# state (bootconfig/cmdline) is preferred over ro.boot props so PIF's prop
# spoofing on a normal unlocked device is not misclassified.
BL_STATE=$(okh_bootloader_state)
BL_HIDING_MODULE=$(okh_find_bl_hiding_module) || BL_HIDING_MODULE=""
[ -n "$BL_HIDING_MODULE" ] || BL_HIDING_MODULE="none"
if [ "$BL_STATE" = "locked" ] && [ "$BL_HIDING_MODULE" = "none" ]; then
    SKIP_ATTESTATION=1
else
    SKIP_ATTESTATION=0
fi

if [ "$SKIP_ATTESTATION" = "1" ]; then
    PIF_GATE=0
    TEESIM_GATE=0
    PATHMASK_GATE=0
    SOTER_ENABLED=0
else
    PIF_GATE=1
    TEESIM_GATE=1
    PATHMASK_GATE=$VENDOR_ELIGIBLE
    SOTER_ENABLED=$VENDOR_ELIGIBLE
fi

if [ "$SKIP_ATTESTATION" = "1" ]; then
    for _okh_guard_id in playintegrityfix tricky_store pathmask; do
        if okh_module_installed "$_okh_guard_id"; then
            GUARD_UNNEEDED_MODULES="${GUARD_UNNEEDED_MODULES:+$GUARD_UNNEEDED_MODULES }$_okh_guard_id"
        fi
    done
    if [ -n "$GUARD_UNNEEDED_MODULES" ]; then
        okh_emit ""
        okh_emit "检测到您错误的安装到了伪回锁不需要的模块，是否清除？"
        okh_emit "  已安装：$GUARD_UNNEEDED_MODULES"
        okh_emit "  音量加 = 是（标记卸载这些模块）"
        okh_emit "  音量减 = 否（保留现有模块）"
        if [ -n "${OKH_GUARD_REMOVE_TEST_KEY:-}" ]; then
            _okh_guard_pick=$OKH_GUARD_REMOVE_TEST_KEY
        else
            _okh_guard_pick=$(okh_volume_key_choice "${OKH_VOLUME_TIMEOUT:-30}")
        fi
        case "$_okh_guard_pick" in
            up)
                GUARD_UNNEEDED_REMOVE=1
                okh_emit "- 音量键选择：是（将标记卸载上述模块）"
                ;;
            down)
                okh_emit "- 音量键选择：否（保留上述模块）"
                ;;
            *)
                okh_emit "- 未收到有效音量键选择，按否保留上述模块"
                ;;
        esac
    fi
fi

# Action flags. In update mode a module normally needs to be already installed
# and present in this package. FuseHide is special: LSPosed FuseHide triggers a
# migration to the bundled Zygisk build, while an already-installed Zygisk build
# is updated normally; without either backend it is not added in update mode.
UPDATE_ZYGISKSU=0
UPDATE_HMAOSS=0
UPDATE_FUSEHIDE=0
UPDATE_MOUNT=0
if [ "$UPDATE_MODE" = "1" ]; then
    PIF_REQUIRED=0
    TEESIM_REQUIRED=0
    PATHMASK_REQUIRED=0
    if okh_module_installed zygisksu && [ -f "$OKH_HOME/payload/01-zygisksu.zip" ]; then UPDATE_ZYGISKSU=1; fi
    if okh_module_installed hma_oss_zygisk && [ -f "$OKH_HOME/payload/02-hma_oss_zygisk.zip" ]; then UPDATE_HMAOSS=1; fi
    # PIF, TEE Simulator and FuseHide are embedded runtimes; their payload
    # ZIPs no longer exist and they are never installed as child modules.
    UPDATE_FUSEHIDE=0
    PIF_REQUIRED=0
    TEESIM_REQUIRED=0
    FUSEHIDE_LSP_DETECTED=0
    FUSEHIDE_INSTALL_REQUESTED=0
    if [ "$PATHMASK_GATE" = "1" ] && okh_module_installed pathmask; then PATHMASK_REQUIRED=1; fi
else
    UPDATE_ZYGISKSU=1
    UPDATE_HMAOSS=1
    UPDATE_FUSEHIDE=1
    PIF_REQUIRED=$PIF_GATE
    TEESIM_REQUIRED=$TEESIM_GATE
    PATHMASK_REQUIRED=$PATHMASK_GATE
fi

UPDATE_FUSEHIDE=0
PIF_REQUIRED=0
TEESIM_REQUIRED=0
FUSEHIDE_LSP_DETECTED=0
FUSEHIDE_INSTALL_REQUESTED=0

if [ "$SKIP_ZYGISK_NEXT" = "1" ]; then
    UPDATE_ZYGISKSU=0
    if [ "$UPDATE_HMAOSS" = "1" ] && ! okh_has_active_zygisk_framework; then
        UPDATE_HMAOSS=0
        SKIP_HMAOSS_NO_ZYGISK=1
    fi
fi

OKH_MANUAL_KMI_LABEL=""
OKH_MANUAL_KMI_4XX=0
if ! okh_detect_kmi >/dev/null 2>&1; then
    if okh_prompt_manual_kmi; then
        if [ "$OKH_MANUAL_KMI_LABEL" = "4.xx" ]; then
            OKH_MANUAL_KMI_4XX=1
            PATHMASK_REQUIRED=0
            okh_emit "- 已选择 4.xx：PathMask 没有 4.x 载荷，改用 4 系内核的 Hybrid Mount 方法"
            okh_log "manual KMI selection: 4.xx route (Hybrid Mount)"
        else
            _okh_manual_kmi_id=$(okh_manual_kmi_to_id "$OKH_MANUAL_KMI_LABEL") || _okh_manual_kmi_id=""
            if [ -n "$_okh_manual_kmi_id" ]; then
                PATHMASK_KMI_OVERRIDE=$_okh_manual_kmi_id
                export PATHMASK_KMI_OVERRIDE
                okh_log "manual KMI selection: $OKH_MANUAL_KMI_LABEL -> $_okh_manual_kmi_id"
            fi
        fi
    fi
fi

printf '%s\n' "$NOMOUNT_MIN_KERNEL" | grep -Eq '^[0-9]+\.[0-9]+$' \
    || okh_fatal "NOMOUNT_MIN_KERNEL 格式应为 主版本.次版本（当前 $NOMOUNT_MIN_KERNEL）"
_okh_mount=$(okh_mount_for_kernel "$_okh_uname" "$NOMOUNT_MIN_KERNEL") \
    || okh_fatal "无法比较内核版本 $_okh_uname 与分界 $NOMOUNT_MIN_KERNEL"
if [ "$OKH_MANUAL_KMI_4XX" = "1" ]; then
    _okh_mount=hybrid_mount
fi
MOUNT_ID=""
MOUNT_REL=""
MOUNT_LABEL=""
MOUNT_KMI=""
MOUNT_SKIP_REASON=""
if [ "$UPDATE_MODE" = "1" ]; then
    # Keep whichever mount metamodule is already installed; never switch the
    # provider or add the alternative in update mode.
    if [ "$_okh_mount" = "nomount" ] && okh_module_installed nomount && [ -f "$OKH_HOME/payload/08-nomount.zip" ]; then
        MOUNT_ID=nomount
        MOUNT_REL=payload/08-nomount.zip
        MOUNT_LABEL="NoMount"
    elif [ "$_okh_mount" = "hybrid_mount" ] && okh_module_installed hybrid_mount && [ -f "$OKH_HOME/payload/09-hybrid_mount.zip" ]; then
        MOUNT_ID=hybrid_mount
        MOUNT_REL=payload/09-hybrid_mount.zip
        MOUNT_LABEL="Hybrid Mount"
    elif okh_module_installed nomount && [ -f "$OKH_HOME/payload/08-nomount.zip" ]; then
        MOUNT_ID=nomount
        MOUNT_REL=payload/08-nomount.zip
        MOUNT_LABEL="NoMount"
    elif okh_module_installed hybrid_mount && [ -f "$OKH_HOME/payload/09-hybrid_mount.zip" ]; then
        MOUNT_ID=hybrid_mount
        MOUNT_REL=payload/09-hybrid_mount.zip
        MOUNT_LABEL="Hybrid Mount"
    fi
    if [ -n "$MOUNT_ID" ]; then UPDATE_MOUNT=1; fi
else
    if [ "$_okh_mount" = "nomount" ]; then
        MOUNT_ID=nomount
        MOUNT_REL=payload/08-nomount.zip
        MOUNT_LABEL="NoMount"
    else
        MOUNT_ID=hybrid_mount
        MOUNT_REL=payload/09-hybrid_mount.zip
        MOUNT_LABEL="Hybrid Mount"
    fi
    UPDATE_MOUNT=1
fi

# NoMount is a pure LKM provider. If the bundled archive has no .ko for this
# kernel, upstream's installer would abort the whole module installation.
# Skip NoMount instead and let the remaining modules continue.
if [ -n "$MOUNT_ID" ] && [ "$MOUNT_ID" = "nomount" ]; then
    MOUNT_KMI=$(okh_detect_kmi) || MOUNT_KMI=""
    _okh_nomount_payload_ok=0
    if [ -n "$MOUNT_KMI" ]; then
        _okh_nomount_listing=$(unzip -l "$OKH_HOME/$MOUNT_REL" 2>/dev/null) || _okh_nomount_listing=""
        case "$_okh_nomount_listing" in
            *"nomount-${MOUNT_KMI}.ko"*|*"nomount-${MOUNT_KMI}-kg"*) _okh_nomount_payload_ok=1 ;;
        esac
    fi
    if [ "$_okh_nomount_payload_ok" != "1" ]; then
        okh_emit "! 内置 NoMount 没有匹配 KMI ${MOUNT_KMI:-unknown} 的内核模块，跳过挂载元模块；其余模块继续"
        okh_log "no bundled NoMount kernel module for KMI ${MOUNT_KMI:-unknown}; skip mount module and continue"
        UPDATE_MOUNT=0
        MOUNT_SKIP_REASON=unsupported-kmi
        MOUNT_ID=""
        MOUNT_REL=""
    fi
fi

PATHMASK_KMI=""
PATHMASK_REL=""
PATHMASK_SKIP_REASON=""
PATHMASK_ROLLBACK=0
PATHMASK_CLEAR_DATA=0
PATHMASK_INSTALLED_VERSION=""
PATHMASK_PAYLOAD_VERSION=""
if [ "$PATHMASK_REQUIRED" = "1" ]; then
    _okh_kmi_candidate=$(okh_detect_kmi) || _okh_kmi_candidate=""
    _okh_kmi_rel=""
    if [ -n "$_okh_kmi_candidate" ]; then
        _okh_kmi_rel="payload/pathmask/${_okh_kmi_candidate}_pathmask-ksu.zip"
    fi
    if [ -n "$_okh_kmi_candidate" ] && [ -f "$OKH_HOME/$_okh_kmi_rel" ]; then
        PATHMASK_KMI=$_okh_kmi_candidate
        PATHMASK_REL=$_okh_kmi_rel
    elif [ "$UPDATE_MODE" = "1" ]; then
        # A newer package may ship a different KMI matrix. An update must not
        # fail the whole subset just because this one payload cannot be matched.
        okh_emit "! 当前更新包不含本机匹配 KMI 的 PathMask 载荷，保持原已安装版本不变"
        okh_log "update mode: no matching PathMask KMI payload; keeping installed version"
        PATHMASK_REQUIRED=0
        PATHMASK_SKIP_REASON=unsupported-kmi
    elif [ -z "$_okh_kmi_candidate" ]; then
        okh_emit "! 无法识别本机 KMI（uname=$(uname -r)，Android=$_okh_android_release），跳过 PathMask；其余模块继续"
        okh_log "no recognizable PathMask KMI; skip PathMask and continue installation"
        PATHMASK_REQUIRED=0
        PATHMASK_SKIP_REASON=unknown-kmi
    else
        _okh_available=$(ls "$OKH_HOME/payload/pathmask" 2>/dev/null | sed -n 's/_pathmask-ksu\.zip$//p' | tr '\n' ' ')
        okh_emit "! 内置 PathMask 没有匹配 KMI ${_okh_kmi_candidate} 的版本（支持: $_okh_available），跳过 PathMask；其余模块继续"
        okh_log "no bundled PathMask payload for KMI ${_okh_kmi_candidate}; skip PathMask and continue installation"
        PATHMASK_REQUIRED=0
        PATHMASK_SKIP_REASON=unsupported-kmi
    fi
    if [ "$UPDATE_MODE" = "1" ] && [ -n "$PATHMASK_REL" ]; then
        PATHMASK_INSTALLED_VERSION=$(sed -n 's/^version=//p' "$OKH_MODULES_DIR/pathmask/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
        PATHMASK_PAYLOAD_VERSION=$(unzip -p "$OKH_HOME/$PATHMASK_REL" module.prop 2>/dev/null | sed -n 's/^version=//p' | head -n 1 | tr -d '\r')
        _okh_pathmask_cmp=""
        if [ -n "$PATHMASK_INSTALLED_VERSION" ] && [ -n "$PATHMASK_PAYLOAD_VERSION" ]; then
            _okh_pathmask_cmp=$(okh_compare_versions "$PATHMASK_INSTALLED_VERSION" "$PATHMASK_PAYLOAD_VERSION") || _okh_pathmask_cmp=""
        fi
        if [ "$_okh_pathmask_cmp" = "gt" ]; then
            okh_emit ""
            okh_emit "检测到已安装 PathMask ${PATHMASK_INSTALLED_VERSION}，本包为 ${PATHMASK_PAYLOAD_VERSION}，是否回退？"
            okh_emit "  音量加 = 是（回退 PathMask）"
            okh_emit "  音量减 = 否（跳过 PathMask）"
            if [ -n "${OKH_PATHMASK_ROLLBACK_TEST_KEY:-}" ]; then
                _okh_pathmask_pick=$OKH_PATHMASK_ROLLBACK_TEST_KEY
            else
                _okh_pathmask_pick=$(okh_volume_key_choice "${OKH_VOLUME_TIMEOUT:-30}")
            fi
            case "$_okh_pathmask_pick" in
                up)
                    PATHMASK_ROLLBACK=1
                    okh_emit "- 音量键选择：是，将回退 PathMask"
                    okh_emit ""
                    okh_emit "是否清除 PathMask 数据后回退？"
                    okh_emit "  音量加 = 是（清除 /data/adb/pathmask 后回退）"
                    okh_emit "  音量减 = 否（保留 PathMask 数据后回退）"
                    if [ -n "${OKH_PATHMASK_CLEAR_DATA_TEST_KEY:-}" ]; then
                        _okh_pathmask_clear_pick=$OKH_PATHMASK_CLEAR_DATA_TEST_KEY
                    else
                        _okh_pathmask_clear_pick=$(okh_volume_key_choice "${OKH_VOLUME_TIMEOUT:-30}")
                    fi
                    case "$_okh_pathmask_clear_pick" in
                        up)
                            PATHMASK_CLEAR_DATA=1
                            okh_emit "- 音量键选择：是，回退前清除 PathMask 数据"
                            okh_log "PathMask rollback confirmed; clear data before rollback"
                            ;;
                        down)
                            okh_emit "- 音量键选择：否，保留 PathMask 数据后回退"
                            okh_log "PathMask rollback confirmed; keep data"
                            ;;
                        *)
                            okh_emit "- 未收到有效音量键选择，按保留 PathMask 数据后回退"
                            okh_log "PathMask rollback: no valid data-clear choice; keep data"
                            ;;
                    esac
                    ;;
                down)
                    PATHMASK_REQUIRED=0
                    okh_emit "- 音量键选择：否，跳过 PathMask 回退"
                    okh_log "PathMask rollback declined; skip PathMask"
                    ;;
                *)
                    PATHMASK_REQUIRED=0
                    okh_emit "- 未收到有效音量键选择，默认跳过 PathMask 回退"
                    okh_log "PathMask rollback: no valid choice; skip PathMask"
                    ;;
            esac
        fi
    fi
fi

# Embedded runtimes (formerly the separate Tosya, I/O Hide and Printx modules).
# The old integrated config is kept across future updates; a one-time migration
# from the old split modules deletes their data later, after staging succeeds.
_okh_tosya_root="$OKH_HOME/internal/tosya"
if [ -d "$_okh_tosya_root" ]; then
    if [ "$TOSYA_SUPPORTED" = "1" ]; then
        _okh_old_tosya_state="$OKH_MODULES_DIR/onekeyhidden/internal/tosya/state"
        _okh_new_tosya_state="$_okh_tosya_root/state"
        if [ -d "$_okh_old_tosya_state" ] && [ "$_okh_old_tosya_state" != "$_okh_new_tosya_state" ]; then
            mkdir -p "$_okh_new_tosya_state"
            cp -a "$_okh_old_tosya_state/." "$_okh_new_tosya_state/" 2>/dev/null || true
        fi
        mkdir -p "$_okh_new_tosya_state"
        printf '%s\n' "$TOSYA_KMI" > "$_okh_new_tosya_state/selected_kmi"
        printf '%s\n' "$_okh_uname" > "$_okh_new_tosya_state/selected_release"
        for _okh_tosya_ko in "$_okh_tosya_root"/ko/*_arm64_tosya.ko; do
            [ -f "$_okh_tosya_ko" ] || continue
            [ "$_okh_tosya_ko" = "$_okh_tosya_root/ko/${TOSYA_KMI}_arm64_tosya.ko" ] || rm -f "$_okh_tosya_ko"
        done
        # Viola rejects executable .sha256 sidecars. Only the two binaries
        # in bin/ may be executable; keep every manifest checksum at 0644.
        chmod 0755 "$_okh_tosya_root"/*.sh "$_okh_tosya_root"/bin/viola "$_okh_tosya_root"/bin/tosya-sync 2>/dev/null || true
        chmod 0644 "$_okh_tosya_root"/*.sha256 "$_okh_tosya_root"/bin/*.sha256 "$_okh_tosya_root"/ko/* 2>/dev/null || true
        chmod 0644 "$_okh_tosya_root/module.prop" 2>/dev/null || true
        # Viola authenticates module.prop.orig and accepts runtime description
        # changes (loading / ready / error) only when this initial copy exists.
        cp -f "$_okh_tosya_root/module.prop" "$_okh_tosya_root/module.prop.orig" 2>/dev/null || true
        chmod 0644 "$_okh_tosya_root/module.prop.orig" 2>/dev/null || true
        okh_emit "- Tosya: 内置内核模块（KMI $TOSYA_KMI）"
        okh_log "embedded Tosya prepared for KMI $TOSYA_KMI"
    else
        rm -rf "$_okh_tosya_root/state" 2>/dev/null || true
        okh_emit "- Tosya: 跳过（当前内核 ${_okh_uname} 的 KMI ${TOSYA_KMI:-unknown} 没有匹配的内核模块）"
        okh_log "embedded Tosya disabled: no matching KMI for $_okh_uname"
    fi
fi
if [ -f "$OKH_MODULES_DIR/onekeyhidden/iohide.conf" ] &&
    [ "$OKH_MODULES_DIR/onekeyhidden/iohide.conf" != "$OKH_HOME/iohide.conf" ]; then
    cp -f "$OKH_MODULES_DIR/onekeyhidden/iohide.conf" "$OKH_HOME/iohide.conf" 2>/dev/null || true
fi
if [ -f "$OKH_HOME/iohide.conf" ] && [ -f "$OKH_HOME/zygisk/arm64-v8a.so" ]; then
    okh_emit "- I/O Hide: 已内置（zygisk 库 + iohide.conf）"
    okh_log "embedded I/O Hide staged"
fi
if [ -f "$OKH_HOME/internal/printx/PrintX.sh" ]; then
    chmod 0755 "$OKH_HOME/internal/printx/PrintX.sh" "$OKH_HOME/internal/printx/service.sh" 2>/dev/null || true
    mkdir -p "$OKH_HOME/internal/printx/cron.d"
    okh_emit "- Printx_Rubbish: 已内置路径清理"
    okh_log "embedded Printx_Rubbish staged"
fi

okh_emit ""
if [ "$UPDATE_MODE" = "1" ]; then
    okh_emit "- 模式: 更新模式（检测到 Printx_Rubbish 或 OneKeyHidden 已安装）"
    okh_emit "- 策略: 只更新当前已安装且新包包含的模块；不新增缺失模块；除已说明的明确例外外不改写配置"
else
    okh_emit "- 模式: 全新安装/补装"
fi
okh_emit "- 内核: $_okh_uname (KMI=${PATHMASK_KMI:-不执行 PathMask 更新/安装})"
okh_emit "- 厂商/品牌: ${_okh_manuf:-unknown} / ${_okh_brand:-unknown}"
okh_emit "- 小米/红米=$IS_XIAOMI_REDMI  联发科=$IS_MEDIATEK"
okh_emit "- BL 状态=$BL_STATE  BL 隐藏类模块=$BL_HIDING_MODULE"
if [ "$SKIP_ATTESTATION" = "1" ]; then
    okh_emit "! BL 显示回锁且没有已启用的 BL 隐藏类模块：按临时 Root / 伪回锁处理"
    okh_emit "! 跳过 TEESimulator、Play Integrity Fix、PathMask 的安装/更新以及它们的全部配置"
elif [ "$UPDATE_MODE" = "1" ]; then
    if [ "$PATHMASK_REQUIRED" = "1" ]; then
        okh_emit "- PathMask: 更新 $PATHMASK_KMI（原已安装）"
    elif [ -n "$PATHMASK_SKIP_REASON" ]; then
        okh_emit "- PathMask: 跳过（本机 KMI 无匹配载荷）"
    else
        okh_emit "- PathMask: 跳过（未安装或厂商条件不满足）"
    fi
    okh_emit "- TEESimulator / PIF: 仅更新已安装的模块包；不改写 keybox、Soter 或 pif.prop"
else
    if [ "$PATHMASK_REQUIRED" = "1" ]; then
        okh_emit "- PathMask: 安装 $PATHMASK_KMI"
    elif [ -n "$PATHMASK_SKIP_REASON" ]; then
        okh_emit "- PathMask: 跳过（本机 KMI 无匹配载荷）"
    else
        okh_emit "- PathMask: 跳过（厂商条件不满足）"
    fi
    okh_emit "- TEESimulator Soter 兼容/证书链: $([ "$SOTER_ENABLED" = "1" ] && printf '开启' || printf '关闭（厂商条件不满足）')"
fi
if [ -n "$MOUNT_SKIP_REASON" ]; then
    okh_emit "- 挂载元模块: 跳过（本机 KMI 无匹配载荷）"
elif [ "$UPDATE_MODE" = "1" ]; then
    if [ "$UPDATE_MOUNT" = "1" ]; then
        okh_emit "- 挂载元模块: 更新原已安装的 $MOUNT_LABEL（不切换到另一套元模块）"
    else
        okh_emit "- 挂载元模块: 跳过（未检测到已安装的 NoMount / Hybrid Mount；更新模式不新增）"
    fi
else
    okh_emit "- 挂载元模块: $MOUNT_LABEL（内核 >= $NOMOUNT_MIN_KERNEL 用 NoMount，否则 Hybrid Mount）"
fi
if [ "$FUSEHIDE_LSP_DETECTED" = "1" ]; then
    okh_emit "- FuseHide: 检测到 LSPosed 版；将覆盖安装 Zygisk 版、在 LSPosed 中关闭它并重新配置"
elif [ "$UPDATE_FUSEHIDE" = "1" ]; then
    okh_emit "- FuseHide: 已安装 Zygisk 版；按正常规则更新模块包，保留现有配置"
elif [ "$UPDATE_MODE" = "1" ]; then
    okh_emit "- FuseHide: 未检测到 Zygisk 版或启用的 LSPosed 版；更新模式不新增"
fi

{
    printf 'INSTALL_MODE=%s\n' "$([ "$UPDATE_MODE" = "1" ] && printf 'update' || printf 'fresh')"
    printf 'UPDATE_MODE=%s\n' "$UPDATE_MODE"
    printf 'KERNEL_RELEASE=%s\n' "$_okh_uname"
    printf 'KERNEL_MAJOR_MINOR=%s\n' "$_okh_kernel_mm"
    printf 'ANDROID_RELEASE=%s\n' "$_okh_android_release"
    printf 'MANUFACTURER=%s\n' "$_okh_manuf"
    printf 'BRAND=%s\n' "$_okh_brand"
    printf 'IS_XIAOMI_REDMI=%s\n' "$IS_XIAOMI_REDMI"
    printf 'IS_MEDIATEK=%s\n' "$IS_MEDIATEK"
    printf 'VENDOR_ELIGIBLE=%s\n' "$VENDOR_ELIGIBLE"
    printf 'BL_STATE=%s\n' "$BL_STATE"
    printf 'BL_HIDING_MODULE=%s\n' "$BL_HIDING_MODULE"
    printf 'SKIP_ATTESTATION=%s\n' "$SKIP_ATTESTATION"
    printf 'GUARD_UNNEEDED_MODULES=%s\n' "${GUARD_UNNEEDED_MODULES:-none}"
    printf 'GUARD_UNNEEDED_REMOVE=%s\n' "$GUARD_UNNEEDED_REMOVE"
    printf 'PIF_GATE=%s\n' "$PIF_GATE"
    printf 'TEESIM_GATE=%s\n' "$TEESIM_GATE"
    printf 'PATHMASK_GATE=%s\n' "$PATHMASK_GATE"
    printf 'UPDATE_ZYGISKSU=%s\n' "$UPDATE_ZYGISKSU"
    printf 'UPDATE_HMAOSS=%s\n' "$UPDATE_HMAOSS"
    printf 'EMBEDDED_TOSYA=%s\n' "$TOSYA_SUPPORTED"
    printf 'EMBEDDED_IOHIDE=1\n'
    printf 'EMBEDDED_PRINTX=1\n'
    printf 'LEGACY_SPLIT_MODULES_PRESENT=%s\n' "$LEGACY_SPLIT_MODULES_PRESENT"
    printf 'TOSYA_KMI=%s\n' "${TOSYA_KMI:-none}"
    printf 'TOSYA_SUPPORTED=%s\n' "$TOSYA_SUPPORTED"
    printf 'UPDATE_FUSEHIDE=%s\n' "$UPDATE_FUSEHIDE"
    printf 'FUSEHIDE_LSP_DETECTED=%s\n' "$FUSEHIDE_LSP_DETECTED"
    printf 'FUSEHIDE_INSTALL_REQUESTED=%s\n' "$FUSEHIDE_INSTALL_REQUESTED"
    printf 'MT_MANAGER_FOUND=%s\n' "$MT_MANAGER_BEFORE"
    printf 'MT_MANAGER_PACKAGE=%s\n' "${MT_MANAGER_PACKAGE:-none}"
    printf 'MT_MANAGER_INSTALLED_VERSION_CODE=%s\n' "${MT_MANAGER_INSTALLED_VERSION_CODE:-unknown}"
    printf 'MT_MANAGER_BUNDLED_VERSION_CODE=%s\n' "$OKH_MT_BUNDLED_VERSION_CODE"
    printf 'MT_MANAGER_NEEDS_UPDATE=%s\n' "$MT_MANAGER_NEEDS_UPDATE"
    printf 'MT_MANAGER_CHOICE=%s\n' "$MT_MANAGER_CHOICE"
    printf 'MT_MANAGER_ACTION=%s\n' "$MT_MANAGER_ACTION"
    printf 'UPDATE_MOUNT=%s\n' "$UPDATE_MOUNT"
    printf 'TEESIM_REQUIRED=%s\n' "$TEESIM_REQUIRED"
    printf 'PIF_REQUIRED=%s\n' "$PIF_REQUIRED"
    printf 'PATHMASK_REQUIRED=%s\n' "$PATHMASK_REQUIRED"
    printf 'PATHMASK_KMI=%s\n' "$PATHMASK_KMI"
    printf 'KMI_MANUAL_LABEL=%s\n' "$OKH_MANUAL_KMI_LABEL"
    printf 'KMI_MANUAL_4XX=%s\n' "$OKH_MANUAL_KMI_4XX"
    printf 'SKIP_ZYGISK_NEXT=%s\n' "$SKIP_ZYGISK_NEXT"
    printf 'SKIP_HMAOSS_NO_ZYGISK=%s\n' "$SKIP_HMAOSS_NO_ZYGISK"
    printf 'PATHMASK_INSTALLED_VERSION=%s\n' "${PATHMASK_INSTALLED_VERSION:-none}"
    printf 'PATHMASK_PAYLOAD_VERSION=%s\n' "${PATHMASK_PAYLOAD_VERSION:-none}"
    printf 'PATHMASK_ROLLBACK=%s\n' "$PATHMASK_ROLLBACK"
    printf 'PATHMASK_CLEAR_DATA=%s\n' "$PATHMASK_CLEAR_DATA"
    printf 'SOTER_ENABLED=%s\n' "$SOTER_ENABLED"
    printf 'NOMOUNT_MIN_KERNEL=%s\n' "$NOMOUNT_MIN_KERNEL"
    printf 'MOUNT_DEFAULT_SELECTION=%s\n' "$_okh_mount"
    printf 'MOUNT_SELECTION=%s\n' "${MOUNT_ID:-none}"
    printf 'KSU_VER_CODE=%s\n' "$KSU_VER_CODE"
    printf 'KSU_KERNEL_VER_CODE=%s\n' "$KSU_KERNEL_VER_CODE"
} > "$OKH_STATE_DIR/selection.env" 2>/dev/null || okh_log "could not write selection.env"

if [ "$SKIP_ATTESTATION" = "1" ]; then
    printf 'reason=no-active-bl-hiding-module-and-locked-state\nbl_state=%s\n' "$BL_STATE" > "$OKH_STATE_DIR/attestation_skipped"
else
    rm -f "$OKH_STATE_DIR/attestation_skipped" 2>/dev/null
fi

if [ "$UPDATE_MODE" = "1" ]; then
    printf 'mode=update\nreason=printx-rubbish-installed\n' > "$OKH_STATE_DIR/update_only"
else
    rm -f "$OKH_STATE_DIR/update_only" 2>/dev/null
fi
# Count exactly the ksud installs performed below. PIF/TEE Simulator/FuseHide
# are embedded (no ksud install).
# Keep this derived from the final action flags so fresh/update and skipped
# Zygisk Next / HMA-OSS / PathMask / mount all stay in sync.
OKH_TOTAL_STEPS=$((UPDATE_ZYGISKSU + UPDATE_HMAOSS + PATHMASK_REQUIRED + UPDATE_MOUNT))

if [ "$UPDATE_MODE" = "1" ] && [ "$FUSEHIDE_LSP_DETECTED" != "1" ] && [ "$FUSEHIDE_INSTALL_REQUESTED" != "1" ]; then
    rm -f "$OKH_STATE_DIR/fusehide_reconfigure" 2>/dev/null
fi

# If the user answered "yes" to the fake-relock cleanup prompt, mark exactly
# those installed guard-unneeded modules for KernelSU removal. No config/keybox
# files are deleted here; the marker is the KernelSU uninstall mechanism.
if [ "$GUARD_UNNEEDED_REMOVE" = "1" ]; then
    for _okh_guard_id in $GUARD_UNNEEDED_MODULES; do
        if [ -d "$OKH_MODULES_DIR/$_okh_guard_id" ]; then
            if : > "$OKH_MODULES_DIR/$_okh_guard_id/remove" 2>/dev/null; then
                okh_emit "- 已按要求标记卸载伪回锁不需要的模块：$_okh_guard_id"
                okh_log "user requested removal of guard-unneeded module: $_okh_guard_id"
            else
                okh_emit "! 无法为 $_okh_guard_id 写入 remove 卸载标记"
                okh_log "failed to write remove marker for guard-unneeded module: $_okh_guard_id"
            fi
        fi
    done
fi

# The old HMA UID Fake module is replaced by Tosya + I/O Hide.
# Always mark the old module for KernelSU removal at the first module-action
# step, in both fresh/update mode and on every vendor/kernel; never ask.
_okh_old_hma_uidfake_marked=0
if [ -d "$OKH_MODULES_DIR/hma-uidfake" ]; then
    if : > "$OKH_MODULES_DIR/hma-uidfake/remove" 2>/dev/null; then
        _okh_old_hma_uidfake_marked=1
        okh_emit "- 检测到旧 HMA UID Fake（hma-uidfake），已自动标记卸载（无需确认，改由 Tosya + I/O Hide 替代）"
        okh_log "marked obsolete hma-uidfake for KernelSU removal (replaced by tosya + zygisk_iohide)"
    else
        okh_emit "! 无法为旧 HMA UID Fake（hma-uidfake）写入卸载标记"
        okh_log "failed to mark obsolete hma-uidfake for removal"
    fi
fi
if [ -d "$OKH_MODULES_UPDATE_DIR/hma-uidfake" ] && [ ! -e "$OKH_MODULES_UPDATE_DIR/hma-uidfake/remove" ]; then
    : > "$OKH_MODULES_UPDATE_DIR/hma-uidfake/remove" 2>/dev/null || true
fi
printf 'LEGACY_HMA_UIDFAKE_MARKED=%s\n' "$_okh_old_hma_uidfake_marked" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true

# fgetpriority is replaced by Tosya. Retire the old LKM module without asking;
# Tosya is installed later in this run when a unique KMI match is available.
_okh_old_fgetpriority_marked=0
if [ -d "$OKH_MODULES_DIR/fgetpriority" ]; then
    if : > "$OKH_MODULES_DIR/fgetpriority/remove" 2>/dev/null; then
        _okh_old_fgetpriority_marked=1
        okh_emit "- 检测到旧 fgetpriority，已自动标记卸载（无需确认，改由 Tosya 替代）"
        okh_log "marked obsolete fgetpriority for KernelSU removal (replaced by tosya)"
    else
        okh_emit "! 无法为旧 fgetpriority 写入卸载标记"
        okh_log "failed to mark obsolete fgetpriority for removal"
    fi
fi
if [ -d "$OKH_MODULES_UPDATE_DIR/fgetpriority" ] && [ ! -e "$OKH_MODULES_UPDATE_DIR/fgetpriority/remove" ]; then
    : > "$OKH_MODULES_UPDATE_DIR/fgetpriority/remove" 2>/dev/null || true
fi
printf 'LEGACY_FGETPRIORITY_MARKED=%s\n' "$_okh_old_fgetpriority_marked" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true

# JingMatrix TEESimulator (module id teesim) conflicts with the bundled
# TEESimulator-RS. Remove its legacy data directory directly, then mark the
# installed teesim module for KernelSU removal. Other TEE data is untouched.
_okh_legacy_teesim_data=0
_okh_legacy_teesim_module=0
_okh_legacy_uidseccomp_data=0
_okh_legacy_uidseccomp_module=0
if [ -e "$OKH_ADB_DIR/teesim" ]; then
    if rm -rf -- "$OKH_ADB_DIR/teesim" 2>/dev/null && [ ! -e "$OKH_ADB_DIR/teesim" ]; then
        _okh_legacy_teesim_data=1
        okh_emit "- 检测到旧 /data/adb/teesim，已直接删除"
        okh_log "removed legacy /data/adb/teesim directory"
    else
        okh_emit "! 检测到 /data/adb/teesim，但删除失败"
        okh_log "failed to remove legacy /data/adb/teesim directory"
    fi
fi
if [ -e "$OKH_ADB_DIR/fuckgetpriority" ]; then
    if rm -rf -- "$OKH_ADB_DIR/fuckgetpriority" 2>/dev/null && [ ! -e "$OKH_ADB_DIR/fuckgetpriority" ]; then
        _okh_legacy_uidseccomp_data=1
        okh_emit "- 检测到 Kill UID Seccomp 数据目录 /data/adb/fuckgetpriority，已直接删除"
        okh_log "removed Kill UID Seccomp data directory /data/adb/fuckgetpriority"
    else
        okh_emit "! 检测到 /data/adb/fuckgetpriority，但删除失败"
        okh_log "failed to remove Kill UID Seccomp data directory /data/adb/fuckgetpriority"
    fi
fi
for _okh_dir in "$OKH_MODULES_DIR"/*; do
    [ -d "$_okh_dir" ] || continue
    [ -r "$_okh_dir/module.prop" ] || continue
    _okh_legacy_id=$(sed -n 's/^id=//p' "$_okh_dir/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
    if [ "$_okh_legacy_id" = "teesim" ]; then
        if : > "$_okh_dir/remove" 2>/dev/null; then
            _okh_legacy_teesim_module=1
            okh_emit "- 检测到 JingMatrix TEESimulator（teesim），已标记卸载"
            okh_log "marked JingMatrix teesim module for removal: ${_okh_dir##*/}"
        else
            okh_emit "! 检测到 JingMatrix TEESimulator（teesim），但无法写入 remove 标记"
            okh_log "failed to mark JingMatrix teesim module for removal: ${_okh_dir##*/}"
        fi
    elif [ "$_okh_legacy_id" = "fuckgetpriority" ]; then
        if : > "$_okh_dir/remove" 2>/dev/null; then
            _okh_legacy_uidseccomp_module=1
            okh_emit "- 检测到 Kill UID Seccomp（fuckgetpriority），已标记卸载"
            okh_log "marked Kill UID Seccomp module for removal: ${_okh_dir##*/}"
        else
            okh_emit "! 检测到 Kill UID Seccomp（fuckgetpriority），但无法写入 remove 标记"
            okh_log "failed to mark Kill UID Seccomp module for removal: ${_okh_dir##*/}"
        fi
    fi
done
if [ -d "$OKH_MODULES_UPDATE_DIR/teesim" ] && [ ! -e "$OKH_MODULES_UPDATE_DIR/teesim/remove" ]; then
    : > "$OKH_MODULES_UPDATE_DIR/teesim/remove" 2>/dev/null || true
fi
if [ -d "$OKH_MODULES_UPDATE_DIR/fuckgetpriority" ] && [ ! -e "$OKH_MODULES_UPDATE_DIR/fuckgetpriority/remove" ]; then
    : > "$OKH_MODULES_UPDATE_DIR/fuckgetpriority/remove" 2>/dev/null || true
fi
printf 'LEGACY_TEESIM_DATA_REMOVED=%s\n' "$_okh_legacy_teesim_data" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true
printf 'LEGACY_TEESIM_MODULE_MARKED=%s\n' "$_okh_legacy_teesim_module" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true
printf 'LEGACY_UID_SECCOMP_DATA_REMOVED=%s\n' "$_okh_legacy_uidseccomp_data" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true
printf 'LEGACY_UID_SECCOMP_MODULE_MARKED=%s\n' "$_okh_legacy_uidseccomp_module" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true

# Before installing Zygisk Next, mark NyaZygisk / ReZygisk for KernelSU removal
# and keep going. NyaZygisk shares id zygisksu with Zygisk Next; the following
# ksud install of Zygisk Next replaces that slot. ReZygisk (id rezygisk) keeps
# its remove marker and is pruned on the next boot.
if [ "$SKIP_ZYGISK_NEXT" = "0" ]; then
    if ! okh_mark_conflicting_zygisk_modules; then
        okh_fatal "无法标记卸载冲突的 Zygisk 模块，已取消安装"
    fi
else
    CONFLICT_ZYGISK_MARKED=""
fi
printf 'CONFLICT_ZYGISK_MODULES=%s\n' "${CONFLICT_ZYGISK_MARKED:-none}" >> "$OKH_STATE_DIR/selection.env"

OKH_STEP=0

okh_begin_step() {
    OKH_STEP=$((OKH_STEP + 1))
    okh_emit ""
    okh_emit "-> [$OKH_STEP/$OKH_TOTAL_STEPS] $1"
}

okh_install_one() {
    _okh_id=$1
    _okh_rel=$2
    _okh_label=$3
    _okh_zip="$OKH_HOME/$_okh_rel"
    [ -f "$_okh_zip" ] || okh_fatal "缺少安装包: $_okh_rel"

    _okh_was_disabled=0
    if [ "$UPDATE_MODE" = "1" ] && [ -e "$OKH_MODULES_DIR/$_okh_id/disable" ]; then
        _okh_was_disabled=1
    fi

    _okh_out="$OKH_STATE_DIR/.stage.out"
    : > "$_okh_out" 2>/dev/null || okh_fatal "无法写入安装日志 $_okh_out"
    "$KSUD" module install "$_okh_zip" > "$_okh_out" 2>&1
    _okh_rc=$?

    while IFS= read -r _okh_line || [ -n "$_okh_line" ]; do
        okh_emit "   $_okh_line"
    done < "$_okh_out"
    rm -f "$_okh_out"

    [ "$_okh_rc" -eq 0 ] || okh_fatal "$_okh_label $_okh_action失败（ksud 返回码 $_okh_rc）；已安装的模块不会被自动卸载，请保留日志排查"
    if [ ! -f "$OKH_MODULES_UPDATE_DIR/$_okh_id/module.prop" ] && [ ! -f "$OKH_MODULES_DIR/$_okh_id/module.prop" ]; then
        okh_fatal "$_okh_label $_okh_action后未找到模块目录 $_okh_id"
    fi
    # ksud removes the active disable marker while updating; restore it so an
    # update does not silently re-enable a module the user had disabled.
    if [ "$_okh_was_disabled" = "1" ] && [ -d "$OKH_MODULES_DIR/$_okh_id" ]; then
        : > "$OKH_MODULES_DIR/$_okh_id/disable"
        okh_emit "  保持 $_okh_id 原有的禁用状态"
    fi
    okh_emit "- $_okh_label ($_okh_id) $_okh_action成功"
    if [ "$UPDATE_MODE" = "1" ]; then
        okh_log "updated $_okh_id from $_okh_rel"
    else
        okh_log "installed $_okh_id from $_okh_rel"
    fi
}

okh_ensure_hma_manager_app() {
    _okh_hma_pkg=org.frknkrc44.hma_oss
    if pm list packages --user 0 "$_okh_hma_pkg" 2>/dev/null | grep -q '^package:'; then
        okh_emit "- HMA-OSS 管理器已安装"
        return 0
    fi
    _okh_hma_zip="$OKH_HOME/payload/02-hma_oss_zygisk.zip"
    if [ ! -f "$_okh_hma_zip" ]; then
        okh_emit "! HMA-OSS 管理器自动安装跳过：找不到 $_okh_hma_zip"
        return 0
    fi
    _okh_hma_tmp="/data/local/tmp/okh-hma-manager.$$.apk"
    if unzip -p "$_okh_hma_zip" manager.apk > "$_okh_hma_tmp" 2>/dev/null &&
        [ -s "$_okh_hma_tmp" ]; then
        chmod 0644 "$_okh_hma_tmp" 2>/dev/null || true
        # HMA's installer uses a plain `pm install` (no -r / accessible tmp).
        # Re-try here after the module step so fresh install and updates both
        # install or upgrade the manager for user 0.
        if pm install -r -d --user 0 "$_okh_hma_tmp" >/dev/null 2>&1 &&
            pm list packages --user 0 "$_okh_hma_pkg" 2>/dev/null | grep -q '^package:'; then
            okh_emit "- HMA-OSS 管理器 APK 已自动安装（user 0）"
            okh_log "installed HMA-OSS manager APK from embedded payload"
        else
            okh_emit "! HMA-OSS 管理器 APK 自动安装失败，请在模块安装后手动安装管理端"
            okh_log "HMA-OSS manager APK install failed"
        fi
        rm -f "$_okh_hma_tmp" 2>/dev/null || true
    else
        rm -f "$_okh_hma_tmp" 2>/dev/null || true
        okh_emit "! HMA-OSS 管理器自动安装跳过：无法提取 manager.apk"
        okh_log "could not extract HMA-OSS manager.apk"
    fi
}

# ---------------------------------------------------------------------------
# Fresh install: fixed order requested by the user. Update mode: same order,
# but only already-installed modules are updated; FuseHide is never updated.
# ---------------------------------------------------------------------------
if [ "$UPDATE_MODE" = "1" ]; then _okh_action="更新"; else _okh_action="安装"; fi

if [ "$SKIP_ZYGISK_NEXT" = "1" ]; then
    okh_emit "- 跳过 Zygisk Next（KernelSU UAPI ${KSU_UAPI_VER:-unknown} < 7，无法安装）"
    okh_log "skipped Zygisk Next: KernelSU UAPI ${KSU_UAPI_VER:-unknown} < 7"
elif [ "$UPDATE_MODE" = "0" ] || [ "$UPDATE_ZYGISKSU" = "1" ]; then
    okh_begin_step "$_okh_action Zygisk Next"
    okh_install_one zygisksu payload/01-zygisksu.zip "Zygisk Next"
else
    okh_emit "- 跳过更新 Zygisk Next（当前未安装）"
fi

if [ "$SKIP_HMAOSS_NO_ZYGISK" = "1" ]; then
    okh_emit "- 跳过 HMA-OSS Zygisk（Zygisk Next 已因 UAPI < 7 跳过，且没有其他可用 Zygisk 框架）"
    okh_log "skipped HMA-OSS: no active Zygisk framework after skipping Zygisk Next"
elif [ "$UPDATE_MODE" = "0" ] || [ "$UPDATE_HMAOSS" = "1" ]; then
    okh_begin_step "$_okh_action HMA-OSS Zygisk"
    okh_install_one hma_oss_zygisk payload/02-hma_oss_zygisk.zip "HMA-OSS Zygisk"
    okh_ensure_hma_manager_app
else
    okh_emit "- 跳过更新 HMA-OSS Zygisk（当前未安装）"
fi

# Embedded PIF / TEE Simulator / FuseHide need no child-module installation.
# Their runtimes are staged inside this module by okh_install_embedded_backends().
okh_emit "- Play Integrity Fix、TEE Simulator、FuseHide 为内置运行时，不安装独立模块"

if [ "$PATHMASK_REQUIRED" = "1" ]; then
    if [ "$PATHMASK_CLEAR_DATA" = "1" ]; then
        if [ -e "$OKH_ADB_DIR/pathmask" ]; then
            if rm -rf -- "$OKH_ADB_DIR/pathmask" 2>/dev/null && [ ! -e "$OKH_ADB_DIR/pathmask" ]; then
                okh_emit "- 已按选择清除 PathMask 数据目录 /data/adb/pathmask，随后回退到 ${PATHMASK_PAYLOAD_VERSION}"
                okh_log "cleared /data/adb/pathmask before rolling back to ${PATHMASK_PAYLOAD_VERSION}"
            else
                okh_fatal "无法清除 PathMask 数据目录 /data/adb/pathmask；已停止回退"
            fi
        else
            okh_emit "- 未发现现存 /data/adb/pathmask 数据目录，无需清除"
        fi
    fi
    okh_begin_step "$_okh_action PathMask ($PATHMASK_KMI)"
    okh_install_one pathmask "$PATHMASK_REL" "PathMask"
elif [ -n "$PATHMASK_SKIP_REASON" ]; then
    okh_emit "- 已跳过 PathMask（本机 KMI 无匹配载荷）"
    okh_log "skipped PathMask due to unsupported KMI"
elif [ "$UPDATE_MODE" = "1" ]; then
    okh_emit "- 跳过更新 PathMask（未安装、厂商条件不满足、未同意回退或 BL 回锁保护）"
    okh_log "skipped PathMask update"
elif [ "$SKIP_ATTESTATION" = "1" ]; then
    okh_emit "- 跳过 PathMask（BL 回锁保护）"
    okh_log "skipped pathmask due to BL relock guard"
fi

# FuseHide is embedded (hidden Zygisk helper); old payload install block removed.

if [ "$UPDATE_MOUNT" = "1" ]; then
    okh_begin_step "$_okh_action 挂载元模块：$MOUNT_LABEL"
    okh_install_one "$MOUNT_ID" "$MOUNT_REL" "$MOUNT_LABEL"
elif [ -n "$MOUNT_SKIP_REASON" ]; then
    okh_emit "- 已跳过挂载元模块（本机 KMI 无匹配载荷）"
    okh_log "skipped mount module due to unsupported KMI"
else
    okh_emit "- 跳过挂载元模块（未检测到已安装的 NoMount / Hybrid Mount；更新模式不新增）"
fi

if [ "$OKH_STEP" -ne "$OKH_TOTAL_STEPS" ]; then
    okh_fatal "安装步骤计数异常（实际 $OKH_STEP，应为 $OKH_TOTAL_STEPS）"
fi

# Safety setting for every path that installs or updates TEESimulator (including
# update mode): turn off "Certificate auto-update -> Update on boot" so the
# injected keybox.xml cannot be replaced by the upstream background updater.
if [ "$TEESIM_REQUIRED" = "1" ]; then
    if ! okh_disable_teesim_keybox_autoupdate; then
        okh_fatal "无法关闭 TEESimulator 的启动自动更新（写入 keybox_update.conf 失败）"
    fi
    okh_emit "- TEESimulator: 证书自动更新 → 启动自动更新 已默认关闭（keybox_update.conf enabled=0）"
    okh_log "disabled TEESimulator keybox boot auto-update (keybox_update.conf enabled=0)"
    printf 'TEESIM_KEYBOX_AUTOUPDATE=disabled\n' >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true
fi

# LSPosed FuseHide → Zygisk FuseHide migration, or a user-confirmed fresh
# FuseHide install in update mode, must write the FuseHide snapshot even though
# this is update mode. If the immediate write has no usable MediaProvider
# target, leave a marker so post-fs-data retries before boot.
if [ "$UPDATE_MODE" = "1" ] && { [ "$FUSEHIDE_LSP_DETECTED" = "1" ] || [ "$FUSEHIDE_INSTALL_REQUESTED" = "1" ]; }; then
    okh_emit ""
    if [ "$FUSEHIDE_LSP_DETECTED" = "1" ]; then
        okh_emit "== FuseHide 重新配置（LSPosed → Zygisk 迁移） =="
    else
        okh_emit "== FuseHide 初始配置（更新模式手动确认安装） =="
    fi
    if okh_configure_fusehide; then
        FUSEHIDE_RECONFIGURED=1
        printf 'configured=%s\n' "$(okh_now)" > "$OKH_STATE_DIR/fusehide_configured"
        rm -f "$OKH_STATE_DIR/fusehide_reconfigure" 2>/dev/null
        okh_emit "- FuseHide 快照与配置已重新写入"
        okh_log "FuseHide configuration rewritten (LSPosed migration or manual update-mode install)"
    else
        FUSEHIDE_RECONFIGURED=0
        printf 'pending=%s\n' "$(okh_now)" > "$OKH_STATE_DIR/fusehide_reconfigure"
        okh_emit "! 安装阶段无法写入 FuseHide 快照；已标记首次开机 post-fs-data 再重试"
        okh_log "FuseHide update-mode reconfigure pending; post-fs-data will retry"
    fi
fi
printf 'FUSEHIDE_LSP_DISABLED=%s\n' "$FUSEHIDE_LSP_DISABLED" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true
printf 'FUSEHIDE_RECONFIGURED=%s\n' "$FUSEHIDE_RECONFIGURED" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true

# ---------------------------------------------------------------------------
# Configuration. Values and file names follow the bundled releases' own code.
# ---------------------------------------------------------------------------
if [ "$UPDATE_MODE" = "1" ]; then
    okh_emit ""
    okh_emit "== 更新模式：只替换模块包（LSPosed→Zygisk 的 FuseHide 迁移/手动安装除外） =="
    okh_emit "- 保留现有 Zygisk Next、TEESimulator、PIF 配置与原状态"
    okh_emit "- keybox_update.conf 的 enabled 已强制设为 0；不写入 keybox、不重设 Soter、不改 pif.prop"
    if [ "$FUSEHIDE_LSP_DETECTED" = "1" ] || [ "$FUSEHIDE_INSTALL_REQUESTED" = "1" ]; then
        okh_emit "- 已重新写入 FuseHide 快照（迁移或更新模式手动安装）；普通 Zygisk FuseHide 更新不改写快照"
        okh_emit "- 不启动 PIF autopif；FuseHide 已在本次安装时配置"
    else
        okh_emit "- 普通更新不重写 FuseHide 快照"
        okh_emit "- 不启动 PIF autopif，也不重新写入 FuseHide 首启配置"
    fi
    okh_log "update mode: skipped ordinary module configuration writes"
else
okh_emit ""
okh_emit "== 配置模块 =="

# Zygisk Next: memory_type=1 means anonymous memory. The denylist strategy is
# forced OFF after this block in both fresh and update modes.
mkdir -p "$OKH_ZYGISK_DIR" || okh_fatal "无法创建 $OKH_ZYGISK_DIR"
chmod 0700 "$OKH_ZYGISK_DIR" 2>/dev/null || true
printf '1\n' > "$OKH_ZYGISK_DIR/memory_type" || okh_fatal "无法写入 Zygisk Next memory_type"
[ "$(cat "$OKH_ZYGISK_DIR/memory_type" 2>/dev/null)" = "1" ] || okh_fatal "Zygisk Next memory_type 写入校验失败"
okh_emit "- Zygisk Next: memory_type=1（内存隐藏/匿名内存）"
okh_log "configured zygisksu memory_type=1"

# TEESimulator-RS: keybox and the Soter switches. In the BL-relock guard case
# neither the module nor any of its files are touched.
if [ "$TEESIM_REQUIRED" = "1" ]; then
    mkdir -p "$OKH_TRICKY_DIR" || okh_fatal "无法创建 $OKH_TRICKY_DIR"
    chmod 0700 "$OKH_TRICKY_DIR" 2>/dev/null || true
    _okh_keybox_tmp="$OKH_TRICKY_DIR/.keybox.xml.okh.$$"
    cat "$OKH_HOME/payload/keybox.xml" > "$_okh_keybox_tmp" || {
        rm -f "$_okh_keybox_tmp"
        okh_fatal "无法写入临时 keybox.xml"
    }
    chmod 0600 "$_okh_keybox_tmp" || { rm -f "$_okh_keybox_tmp"; okh_fatal "无法设置 keybox.xml 权限"; }
    mv -f "$_okh_keybox_tmp" "$OKH_TRICKY_DIR/keybox.xml" || { rm -f "$_okh_keybox_tmp"; okh_fatal "无法替换 keybox.xml"; }
    cmp -s "$OKH_HOME/payload/keybox.xml" "$OKH_TRICKY_DIR/keybox.xml" || okh_fatal "keybox.xml 复制校验失败"
    okh_emit "- TEESimulator: keybox.xml -> $OKH_TRICKY_DIR/keybox.xml"

    if [ "$SOTER_ENABLED" = "1" ]; then
        printf '1\n' > "$OKH_TRICKY_DIR/soter_forge" || okh_fatal "无法打开 TEESimulator Soter 兼容性"
        rm -f "$OKH_TRICKY_DIR/soter_forge_disabled" 2>/dev/null
        printf '1\n' > "$OKH_TRICKY_DIR/soter_forge_toggle" || okh_fatal "无法写入 soter_forge_toggle"
        printf 'on\n' > "$OKH_TRICKY_DIR/soter_certs" || okh_fatal "无法打开 TEESimulator Soter 证书链"
        okh_emit "- TEESimulator: Soter 兼容性=开，Soter 证书链=开"
        okh_log "configured tricky_store soter_forge=1 soter_certs=on"
    else
        # TEESimulator's Soter compatibility is ON by default when the disable marker
        # is absent. Write the explicit OFF state on Xiaomi/Redmi/MediaTek so the
        # user's condition is respected for both switches.
        rm -f "$OKH_TRICKY_DIR/soter_forge" 2>/dev/null
        printf '1\n' > "$OKH_TRICKY_DIR/soter_forge_disabled" || okh_fatal "无法写入 soter_forge_disabled"
        printf '0\n' > "$OKH_TRICKY_DIR/soter_forge_toggle" || okh_fatal "无法写入 soter_forge_toggle"
        printf 'off\n' > "$OKH_TRICKY_DIR/soter_certs" || okh_fatal "无法写入 soter_certs=off"
        okh_emit "- TEESimulator: Soter 兼容性=关，Soter 证书链=关（小米/红米或联发科）"
        okh_log "configured tricky_store soter_forge=0 soter_certs=off"
    fi
else
    okh_emit "- TEESimulator: 已跳过安装；不修改 keybox.xml、Soter 开关或原有 TEESimulator 配置"
    okh_log "skipped TEESimulator configuration due to BL relock guard"
fi

# PIF: seed /data/adb/pif.prop (its documented override) if there is no saved
# one yet, then turn on spoofVendingSdk. autopif runs after first boot and
# preserves this flag while replacing the fingerprint/model with the latest
# random Canary template.
if [ "$PIF_REQUIRED" = "1" ]; then
    if [ ! -s "$OKH_PIF_PROP" ]; then
        _okh_pif_template=$(okh_find_module_file playintegrityfix pif.prop) || _okh_pif_template=""
        [ -n "$_okh_pif_template" ] || okh_fatal "找不到 PIF 的 pif.prop 模板"
        cp "$_okh_pif_template" "$OKH_PIF_PROP.okh.tmp.$$" || okh_fatal "无法创建 pif.prop"
        chmod 0600 "$OKH_PIF_PROP.okh.tmp.$$" 2>/dev/null || true
        mv -f "$OKH_PIF_PROP.okh.tmp.$$" "$OKH_PIF_PROP" || okh_fatal "无法写入 $OKH_PIF_PROP"
    fi
    chmod 0600 "$OKH_PIF_PROP" 2>/dev/null || true
    okh_set_prop_value "$OKH_PIF_PROP" spoofVendingSdk true || okh_fatal "无法设置 spoofVendingSdk=true"
    grep -qx 'spoofVendingSdk=true' "$OKH_PIF_PROP" || okh_fatal "spoofVendingSdk 写入校验失败"
    # PIF's zygisk.cpp uses `else if`: with spoofVendingBuild enabled it never
    # calls doSpoofVending(), so Spoof Sdk would be a no-op. Turn the Build toggle
    # off so the requested Spoof Sdk path is actually the one that runs.
    okh_set_prop_value "$OKH_PIF_PROP" spoofVendingBuild false || okh_fatal "无法设置 spoofVendingBuild=false"
    grep -qx 'spoofVendingBuild=false' "$OKH_PIF_PROP" || okh_fatal "spoofVendingBuild 写入校验失败"
    okh_emit "- PIF: spoofVendingSdk=true，spoofVendingBuild=false（否则 Spoof Sdk 不生效）"
    okh_log "configured pif.prop spoofVendingSdk=true spoofVendingBuild=false; latest template fetch pending first boot"
else
    okh_emit "- PIF: 已跳过安装；不修改 pif.prop，首次开机也不会启动 autopif"
    okh_log "skipped PIF configuration due to BL relock guard"
fi

# FuseHide: pre-write where readable now; post-fs-data performs the authoritative
# first-boot write before MediaProvider starts. The marker is intentionally not
# written here.
okh_emit "- FuseHide: 写入隐藏所有一级目录 + 隐藏公共存储卷根目录条目 的配置快照"
if okh_configure_fusehide; then
    okh_emit "  FuseHide 配置预写入成功；首次开机 post-fs-data 将再次确认"
else
    okh_log "FuseHide install-time prewrite had no usable target; first boot post-fs-data will retry"
    okh_emit "  FuseHide 安装阶段未找到可用配置目标；首次开机 post-fs-data 会自动重试"
fi
fi

# Zygisk Next's exclusion-list settings are a device-wide policy. Force all of
# them OFF for both fresh and update mode, including under the BL guard; this
# is an explicit v1.0.5 configuration-write exception.
if okh_force_zygisk_denylist_off; then
    okh_emit "- Zygisk Next：排除列表策略已强制关闭（denylist_enforce=0 disabled，denylist_policy=0）"
    okh_log "forced zygisksu denylist off: denylist_enforce=0 denylist_policy=0"
    printf 'ZYGISK_DENYLIST_FORCE=disabled\n' >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true
else
    okh_fatal "无法强制关闭 Zygisk Next 排除列表策略（denylist_enforce/denylist_policy）"
fi

# Optional MT Manager install / MT2-path configuration, decided by volume keys
# at the start. It runs after the main install and only warns on failure.
okh_apply_mt_manager_choice
printf 'MT_MANAGER_RESULT=%s\n' "$MT_MANAGER_RESULT" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true
printf 'MT2_PATH=%s\n' "${MT2_PATH_SELECTED:-none}" >> "$OKH_STATE_DIR/selection.env" 2>/dev/null || true

# One-time migration from the old standalone Tosya / I/O Hide / Printx modules:
# remove their module directories and config data now that the embedded copies
# are staged. Future updates no longer see the standalone modules, so user
# config for the embedded copies is preserved.
if [ "$LEGACY_SPLIT_MODULES_PRESENT" = "1" ]; then
    for _okh_legacy_split_id in tosya zygisk_iohide Printx_Rubbish; do
        for _okh_legacy_root in "$OKH_MODULES_DIR" "$OKH_MODULES_UPDATE_DIR" "$OKH_ADB_DIR/ksu/modules"; do
            _okh_legacy_dir="$_okh_legacy_root/$_okh_legacy_split_id"
            if [ -e "$_okh_legacy_dir" ]; then
                : > "$_okh_legacy_dir/remove" 2>/dev/null || true
                rm -rf -- "$_okh_legacy_dir" 2>/dev/null || true
            fi
        done
    done
    rm -f "$OKH_ADB_DIR/service.d/.tosyacleanup.sh" 2>/dev/null || true
    rm -rf -- "$OKH_USER_ROOT/media/0/Android/PrintX" 2>/dev/null || true
    okh_emit "- 已清理旧的独立 Tosya / I/O Hide / Printx_Rubbish 模块与旧配置数据"
    okh_log "removed legacy split modules and old config data after embedding them"
fi

# Stage the metadata-less Zygisk helper directories for PIF and FuseHide.
# They are loaded by Zygisk Next's top-level scan but stay invisible in
# KernelSU's module list. The standalone source modules are retired below.
if okh_install_embedded_backends; then
    okh_emit "- PIF / FuseHide Zygisk 后端已内置（隐藏辅助入口）"
    okh_log "staged embedded PIF and FuseHide Zygisk helper directories"
else
    okh_emit "! PIF / FuseHide 内置 Zygisk 入口暂存失败"
    okh_log "failed to stage embedded PIF/FuseHide Zygisk helper directories"
fi
okh_retire_embedded_source_modules

printf 'completed=%s\n' "$(okh_now)" > "$OKH_STATE_DIR/install.complete"
okh_emit ""
okh_emit "=================================================="
if [ "$UPDATE_MODE" = "1" ]; then
    okh_emit " 模块更新完成，请重启设备。"
    okh_emit " 已自动卸载旧 HMA UID Fake；Tosya、I/O Hide、Printx_Rubbish 已内置到 OneKeyHidden；仅在更新模式手动确认时新装 FuseHide。"
    okh_emit " 除 TEESimulator 安全项、Zygisk Next 排除列表强制关闭、HMA UID Fake 迁移、FuseHide 迁移/手动安装和用户选择的 MT 配置外，不重写其他配置。"
    if [ "$FUSEHIDE_LSP_DETECTED" = "1" ]; then
        okh_emit " FuseHide 已覆盖安装 Zygisk 版并重新配置；请在重启后确认 LSPosed 中已关闭 FuseHide。"
    elif [ "$FUSEHIDE_INSTALL_REQUESTED" = "1" ]; then
        okh_emit " FuseHide 已按音量键确认安装 Zygisk 版并完成初始配置。"
    elif [ "$UPDATE_FUSEHIDE" = "1" ]; then
        okh_emit " Zygisk FuseHide 已正常更新模块包，现有隐藏配置保留。"
    else
        okh_emit " 未检测到 FuseHide，且本次已按音量键选择跳过安装。"
    fi
    okh_emit " PIF autopif 不会重新执行。"
    if [ "$SKIP_ATTESTATION" = "1" ]; then
        okh_emit " ! BL 回锁保护：即使已安装，也未更新 TEESimulator、PIF、PathMask"
    fi
else
    okh_emit " 安装和初始配置完成，请重启设备。"
    if [ "$SKIP_ATTESTATION" = "1" ]; then
        okh_emit " ! BL 回锁保护：TEESimulator、PIF、PathMask 已全部跳过"
    fi
    okh_emit " 首次开机会自动："
    okh_emit "   1) post-fs-data 写入 FuseHide 注入快照"
    if [ "$PIF_REQUIRED" = "1" ]; then
        okh_emit "   2) service 在联网后运行 PIF autopif，获取最新随机机型模板"
    else
        okh_emit "   2) 不启动 PIF autopif（BL 回锁保护已跳过 PIF）"
    fi
fi
okh_emit " 日志目录：/data/adb/onekeyhidden/"
okh_emit "=================================================="
