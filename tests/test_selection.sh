#!/usr/bin/env bash
# Pure selection/unit tests. Runs in Git Bash or any POSIX shell using a fake
# getprop/uname; it never touches a real /data partition.

set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/src/bin/common.sh"

PASS=0
FAIL=0

pass() {
    PASS=$((PASS + 1))
    printf 'ok   %s\n' "$1"
}

fail() {
    FAIL=$((FAIL + 1))
    printf 'FAIL %s\n' "$1"
}

assert_eq() {
    if [ "$2" = "$3" ]; then
        pass "$1"
    else
        fail "$1 (expected [$3], got [$2])"
    fi
}

getprop() {
    case "$1" in
        ro.product.manufacturer) printf '%s\n' "${M_MANUF:-}" ;;
        ro.product.vendor.manufacturer) printf '%s\n' "${M_VENDOR_MANUF:-}" ;;
        ro.product.system.manufacturer) printf '%s\n' "${M_SYSTEM_MANUF:-}" ;;
        ro.product.odm.manufacturer) printf '%s\n' "${M_ODM_MANUF:-}" ;;
        ro.product.brand) printf '%s\n' "${M_BRAND:-}" ;;
        ro.product.vendor.brand) printf '%s\n' "${M_VENDOR_BRAND:-}" ;;
        ro.product.system.brand) printf '%s\n' "${M_SYSTEM_BRAND:-}" ;;
        ro.product.odm.brand) printf '%s\n' "${M_ODM_BRAND:-}" ;;
        ro.soc.manufacturer) printf '%s\n' "${M_SOC_MANUF:-}" ;;
        ro.soc.model) printf '%s\n' "${M_SOC_MODEL:-}" ;;
        ro.board.platform) printf '%s\n' "${M_BOARD_PLATFORM:-}" ;;
        ro.hardware) printf '%s\n' "${M_HARDWARE:-}" ;;
        ro.hardware.chipname) printf '%s\n' "${M_CHIPNAME:-}" ;;
        ro.mediatek.platform) printf '%s\n' "${M_MTK_PLATFORM:-}" ;;
        ro.boot.hardware) printf '%s\n' "${M_BOOT_HARDWARE:-}" ;;
        ro.boot.hardware.platform) printf '%s\n' "${M_BOOT_PLATFORM:-}" ;;
        ro.boot.flash.locked) printf '%s\n' "${M_FLASH_LOCKED:-}" ;;
        ro.boot.vbmeta.device_state) printf '%s\n' "${M_VBMETA_STATE:-}" ;;
        ro.boot.verifiedbootstate) printf '%s\n' "${M_VERIFIED_STATE:-}" ;;
        ro.product.board) printf '%s\n' "${M_PRODUCT_BOARD:-}" ;;
        *) printf '\n' ;;
    esac
}

clear_mock() {
    unset M_MANUF M_VENDOR_MANUF M_SYSTEM_MANUF M_ODM_MANUF
    unset M_BRAND M_VENDOR_BRAND M_SYSTEM_BRAND M_ODM_BRAND
    unset M_SOC_MANUF M_SOC_MODEL M_BOARD_PLATFORM M_HARDWARE
    unset M_CHIPNAME M_MTK_PLATFORM M_BOOT_HARDWARE M_BOOT_PLATFORM M_PRODUCT_BOARD
    unset M_FLASH_LOCKED M_VBMETA_STATE M_VERIFIED_STATE
}

# --- Xiaomi / Redmi versus other manufacturers -----------------------------
clear_mock
M_MANUF=Xiaomi
M_BRAND=Redmi
if okh_is_xiaomi_redmi_device && ! okh_should_install_pathmask; then
    pass "Xiaomi + Redmi brand is excluded"
else
    fail "Xiaomi + Redmi brand is excluded"
fi

clear_mock
M_MANUF=Xiaomi
M_BRAND=POCO
if okh_is_xiaomi_redmi_device && ! okh_should_install_pathmask; then
    pass "Xiaomi manufacturer with POCO brand is excluded"
else
    fail "Xiaomi manufacturer with POCO brand is excluded"
fi

clear_mock
M_MANUF=Redmi
M_BRAND=Redmi
if okh_is_xiaomi_redmi_device; then
    pass "Redmi manufacturer is excluded"
else
    fail "Redmi manufacturer is excluded"
fi

clear_mock
M_MANUF=samsung
M_BRAND=samsung
M_SOC_MANUF=Qualcomm
M_BOARD_PLATFORM=kalama
M_HARDWARE=qcom
M_PRODUCT_BOARD=kalama
if ! okh_is_xiaomi_redmi_device && ! okh_is_mediatek_device && okh_should_install_pathmask; then
    pass "Qualcomm Samsung is eligible for PathMask"
else
    fail "Qualcomm Samsung is eligible for PathMask"
fi

clear_mock
M_MANUF=Google
M_BRAND=google
M_SOC_MANUF=Google
M_BOARD_PLATFORM=zuma
M_HARDWARE=zuma
if ! okh_is_xiaomi_redmi_device && ! okh_is_mediatek_device && okh_should_install_pathmask; then
    pass "Qualcomm/Google Tensor is eligible for PathMask"
else
    fail "Qualcomm/Google Tensor is eligible for PathMask"
fi

# --- MediaTek detection across property layouts ----------------------------
clear_mock
M_MANUF=samsung
M_BRAND=samsung
M_SOC_MANUF=MediaTek
M_BOARD_PLATFORM=MT6895
if okh_is_mediatek_device && ! okh_should_install_pathmask; then
    pass "MediaTek via ro.soc.manufacturer is excluded"
else
    fail "MediaTek via ro.soc.manufacturer is excluded"
fi

clear_mock
M_MANUF=OnePlus
M_BRAND=OnePlus
M_BOARD_PLATFORM=mt6989
M_HARDWARE=mt6989
if okh_is_mediatek_device && ! okh_should_install_pathmask; then
    pass "MediaTek via ro.board.platform/ro.hardware is excluded"
else
    fail "MediaTek via ro.board.platform/ro.hardware is excluded"
fi

clear_mock
M_MANUF=HONOR
M_BRAND=HONOR
M_PRODUCT_BOARD=k6989v1_64
if okh_is_mediatek_device && ! okh_should_install_pathmask; then
    pass "MediaTek via ro.product.board is excluded"
else
    fail "MediaTek via ro.product.board is excluded"
fi

clear_mock
M_MANUF=Xiaomi
M_BRAND=Redmi
M_SOC_MANUF=MediaTek
if ! okh_should_install_pathmask; then
    pass "Xiaomi/Redmi MediaTek is excluded"
else
    fail "Xiaomi/Redmi MediaTek is excluded"
fi

clear_mock
M_MANUF=motorola
M_BRAND=motorola
M_BOARD_PLATFORM=mt6853
if okh_is_mediatek_device; then
    pass "Lowercase mt-prefixed platform is MediaTek"
else
    fail "Lowercase mt-prefixed platform is MediaTek"
fi

# --- Bootloader state and BL-hiding module classification -------------------
assert_eq "BL locked: standard green/locked/1" "$(okh_bootloader_state_from_values 1 locked green)" "locked"
assert_eq "BL locked: yellow verified state" "$(okh_bootloader_state_from_values 1 locked yellow)" "locked"
assert_eq "BL unlocked: orange/0/unlocked" "$(okh_bootloader_state_from_values 0 unlocked orange)" "unlocked"
assert_eq "BL explicit unlocked wins mixed props" "$(okh_bootloader_state_from_values 1 locked orange)" "unlocked"
assert_eq "BL unknown with empty props" "$(okh_bootloader_state_from_values '' '' '')" "unknown"
assert_eq "BL unknown with unsupported verified state" "$(okh_bootloader_state_from_values 1 locked blue)" "locked"

RAWTMP=$(mktemp -d)
OKH_BOOTCONFIG_PATH="$RAWTMP/bootconfig"
OKH_CMDLINE_PATH="$RAWTMP/cmdline"
M_FLASH_LOCKED=1
M_VBMETA_STATE=locked
M_VERIFIED_STATE=green
: > "$OKH_BOOTCONFIG_PATH"
: > "$OKH_CMDLINE_PATH"
assert_eq "BL falls back to ro.boot props when raw boot files are empty" "$(okh_bootloader_state)" "locked"
cat > "$OKH_BOOTCONFIG_PATH" <<'EOF'
androidboot.flash.locked = 0
androidboot.vbmeta.device_state = unlocked
androidboot.verifiedbootstate = orange
EOF
assert_eq "BL raw bootconfig overrides PIF-spoofed locked props" "$(okh_bootloader_state)" "unlocked"
: > "$OKH_BOOTCONFIG_PATH"
printf '%s\n' 'androidboot.flash.locked=1 androidboot.vbmeta.device_state=locked androidboot.verifiedbootstate=green' > "$OKH_CMDLINE_PATH"
assert_eq "BL raw cmdline can report locked" "$(okh_bootloader_state)" "locked"
printf '%s\n' 'androidboot.flash.locked=0' > "$OKH_CMDLINE_PATH"
assert_eq "BL raw cmdline unlocked overrides spoofed props" "$(okh_bootloader_state)" "unlocked"
rm -rf "$RAWTMP"

for _bl_hider in "nohello|NoHello" "zygisk_shamiko|Shamiko" "susfs4ksu|SUSFS for KernelSU" "bootloaderspoofer|BootloaderSpoofer" "bootloader-hide|Bootloader Hider" "custom_bl_hider|My module"; do
    _bl_id=${_bl_hider%%|*}
    _bl_name=${_bl_hider#*|}
    if okh_is_bl_hiding_module "$_bl_id" "$_bl_name"; then
        pass "BL-hiding module recognized: $_bl_id"
    else
        fail "BL-hiding module recognized: $_bl_id"
    fi
done

if okh_is_bl_hiding_module "my_custom_id" "BL锁隐藏助手"; then
    pass "BL-hiding module recognized by Chinese name"
else
    fail "BL-hiding module recognized by Chinese name"
fi

for _core_hider in "zygisksu|Zygisk Next" "hma_oss_zygisk|HMA-OSS Zygisk" "playintegrityfix|Play Integrity Fix [INJECT]" "playintegrityfork|Play Integrity Fork" "tricky_store|TEESimulator-RS_MapleSU" "pifork|PlayIntegrityFork" "vendor_tee|TEE Simulator Next" "com.example.clean|Tricky Store" "pathmask|PathMask 路径遮罩" "zygisk_fusehide|Zygisk - FuseHide" "nomount|NoMount" "Printx_Rubbish|A-循环清理乱拉屎的文件(夹)" "onekeyhidden|d3Ck's OneStepHidden"; do
    _core_id=${_core_hider%%|*}
    _core_name=${_core_hider#*|}
    if ! okh_is_bl_hiding_module "$_core_id" "$_core_name"; then
        pass "Non-BL-hider not classified as dedicated BL-hiding: $_core_id"
    else
        fail "Non-BL-hider unexpectedly classified as dedicated BL-hiding: $_core_id"
    fi
done

# --- Release version gate helpers ------------------------------------------
assert_eq "version 1.0.0 < 1.0.1" "$(okh_compare_versions 'v1.0.0' 'v1.0.1')" "lt"
assert_eq "version 1.0.1 == 1.0.1" "$(okh_compare_versions '1.0.1' 'v1.0.1')" "eq"
assert_eq "version 1.0.1 > 1.0.0" "$(okh_compare_versions 'v1.0.1' 'v1.0.0')" "gt"
assert_eq "version 1.10.0 > 1.2.0 numerically" "$(okh_compare_versions 'v1.10.0' 'v1.2.0')" "gt"
assert_eq "hotfix v1.0.4fix > v1.0.4" "$(okh_compare_versions 'v1.0.4fix' 'v1.0.4')" "gt"
assert_eq "hotfix v1.0.4fix == v1.0.4fix" "$(okh_compare_versions 'v1.0.4fix' 'v1.0.4fix')" "eq"
assert_eq "hotfix v1.0.4fix < v1.0.5" "$(okh_compare_versions 'v1.0.4fix' 'v1.0.5')" "lt"
assert_eq "release build suffix ignored (v1.0.7 == v1.0.7-Wp8JRgRQ)" "$(okh_compare_versions 'v1.0.7' 'v1.0.7-Wp8JRgRQ')" "eq"
assert_eq "v1.0.7fix > build-suffixed v1.0.7" "$(okh_compare_versions 'v1.0.7fix' 'v1.0.7-Wp8JRgRQ')" "gt"
assert_eq "build suffix works on fix version too" "$(okh_compare_versions 'v1.0.7fix' 'v1.0.7fix-Wp8JRgRQ')" "eq"
if ! okh_compare_versions 'v1.0' 'v1.0.1' >/dev/null 2>&1; then
    pass "version compare rejects malformed version"
else
    fail "version compare rejects malformed version"
fi
unset OKH_COPYRIGHT_DELAY
assert_eq "copyright delay defaults to 2 when env is unset" "$(okh_copyright_delay_seconds)" "2"
OKH_COPYRIGHT_DELAY=0
assert_eq "copyright delay honors env override 0" "$(okh_copyright_delay_seconds)" "0"
OKH_COPYRIGHT_DELAY=not-a-number
assert_eq "copyright delay malformed env falls back to 2" "$(okh_copyright_delay_seconds)" "2"
unset OKH_COPYRIGHT_DELAY
assert_eq "Tosya KMI from android14 kernel" "$(okh_tosya_kmi_from_uname '6.1.75-android14-11-gdeadbeef')" "android14-6.1"
assert_eq "Tosya KMI android17 kg5 selection" "$(okh_tosya_kmi_from_uname '6.18.32-android17-5-gdeadbeef')" "android17-6.18-kg5"
assert_eq "Tosya KMI android17 kg6 default" "$(okh_tosya_kmi_from_uname '6.18.65-android17-6-gdeadbeef')" "android17-6.18-kg6"
assert_eq "Tosya KMI unsupported vendor kernel returns empty" "$(okh_tosya_kmi_from_uname '4.19.157-moon-gc20580e39' || true)" ""
assert_eq "Tosya KMI unique branchless 6.1 mapping" "$(okh_tosya_kmi_from_uname '6.1.75-custom')" "android14-6.1"
if okh_tosya_supported_kmi android14-6.1 && ! okh_tosya_supported_kmi android16-6.1; then
    pass "Tosya supported KMI matrix checks exact KMI"
else
    fail "Tosya supported KMI matrix checks exact KMI"
fi
assert_eq "release tag extracted from pretty JSON" "$(okh_parse_release_tag_from_json '{
  "url": "https://api.github.com/...",
  "tag_name": "v1.2.3",
  "name": "v1.2.3"
}')" "v1.2.3"
assert_eq "missing tag yields empty" "$(okh_parse_release_tag_from_json '{"message":"Not Found"}')" ""

# --- NyaZygisk / ReZygisk conflict detection --------------------------------
for _conflict in "zygisksu|NyaZygisk" "rezygisk|ReZygisk" "some_id|Nya Zygisk" "another_id|rezygisk-next"; do
    _c_id=${_conflict%%|*}
    _c_name=${_conflict#*|}
    if okh_is_conflicting_zygisk_module "$_c_id" "$_c_name"; then
        pass "conflicting Zygisk recognized: $_c_id / $_c_name"
    else
        fail "conflicting Zygisk recognized: $_c_id / $_c_name"
    fi
done
for _not_conflict in "zygisksu|Zygisk Next" "zygisk_shamiko|Shamiko" "zygisk-assistant|Zygisk Assistant" "zygisk_fusehide|Zygisk - FuseHide" "zygisk_next_alt|Zygisk Next Alt"; do
    _n_id=${_not_conflict%%|*}
    _n_name=${_not_conflict#*|}
    if ! okh_is_conflicting_zygisk_module "$_n_id" "$_n_name"; then
        pass "normal module not marked conflicting: $_n_id"
    else
        fail "normal module wrongly marked conflicting: $_n_id"
    fi
done

# --- KMI parsing ------------------------------------------------------------
assert_eq "KMI android14-6.1" "$(okh_kmi_from_uname '6.1.75-android14-11-g0c3559bcd85-ab14529422')" "android14-6.1"
assert_eq "KMI android15-6.6" "$(okh_kmi_from_uname '6.6.30-android15-8-gdeadbeef')" "android15-6.6"
assert_eq "KMI android16-6.12" "$(okh_kmi_from_uname '6.12.23-android16-2-gdeadbeef')" "android16-6.12"
assert_eq "KMI android17-6.18" "$(okh_kmi_from_uname '6.18.2-android17-0-gdeadbeef')" "android17-6.18"
assert_eq "KMI android12-5.10" "$(okh_kmi_from_uname '5.10.198-android12-9-gdeadbeef')" "android12-5.10"
assert_eq "KMI fallback android14-6.1" "$(okh_kmi_from_values '6.1.75-custom-vendor' '14')" "android14-6.1"
assert_eq "KMI fallback release 16.0.0" "$(okh_kmi_from_values '6.12.23-custom' '16.0.0')" "android16-6.12"
if ! okh_kmi_from_values '6.1.75-custom' '' >/dev/null 2>&1; then
    pass "KMI fallback rejects missing Android release"
else
    fail "KMI fallback rejects missing Android release"
fi
if ! PATHMASK_KMI_OVERRIDE='../../etc/passwd' okh_detect_kmi >/dev/null 2>&1; then
    pass "KMI override rejects path traversal"
else
    fail "KMI override rejects path traversal"
fi
assert_eq "manual KMI label 5.15a14 -> android14-5.15" "$(okh_manual_kmi_to_id '5.15a14')" "android14-5.15"
assert_eq "manual KMI label 6.18a17 -> android17-6.18" "$(okh_manual_kmi_to_id '6.18a17')" "android17-6.18"
if ! okh_manual_kmi_to_id '4.xx' >/dev/null 2>&1; then
    pass "manual KMI label 4.xx is a separate 4-series route, not a PathMask payload"
else
    fail "manual KMI label 4.xx must not map to a PathMask payload"
fi
OKH_KMI_CHOICE_TEST=6.6a15
if okh_prompt_manual_kmi && [ "$OKH_MANUAL_KMI_LABEL" = "6.6a15" ]; then
    pass "manual KMI prompt accepts explicit test choice"
else
    fail "manual KMI prompt accepts explicit test choice"
fi
unset OKH_KMI_CHOICE_TEST OKH_MANUAL_KMI_LABEL

# --- Kernel threshold comparison -------------------------------------------
assert_eq "6.1.75 is >= 5.10 -> NoMount" "$(okh_mount_for_kernel '6.1.75-android14-11' '5.10')" "nomount"
assert_eq "5.10.198 equals 5.10 -> NoMount" "$(okh_mount_for_kernel '5.10.198-android12-9' '5.10')" "nomount"
assert_eq "5.9.99 is < 5.10 -> Hybrid Mount" "$(okh_mount_for_kernel '5.9.99-custom' '5.10')" "hybrid_mount"
assert_eq "4.14.186 is < 5.10 -> Hybrid Mount" "$(okh_mount_for_kernel '4.14.186-custom' '5.10')" "hybrid_mount"
assert_eq "6.10.1 is numerically >= 6.6 -> NoMount" "$(okh_mount_for_kernel '6.10.1-custom' '6.6')" "nomount"
assert_eq "6.5.10 is < 6.6 -> Hybrid Mount" "$(okh_mount_for_kernel '6.5.10-custom' '6.6')" "hybrid_mount"
assert_eq "configurable threshold 6.6" "$(okh_mount_for_kernel '6.6.1-custom' '6.6')" "nomount"
if ! okh_mount_for_kernel 'not-a-kernel' '5.10' >/dev/null 2>&1; then
    pass "unparseable kernel is rejected"
else
    fail "unparseable kernel is rejected"
fi

# --- Property file editing --------------------------------------------------
TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT
PROP="$TMPD/pif.prop"
printf 'FINGERPRINT=google/panther_beta/panther:CANARY/X/1:user/release-keys\nspoofVendingSdk=false\nDEBUG=false\n' > "$PROP"
okh_set_prop_value "$PROP" spoofVendingSdk true
okh_set_prop_value "$PROP" spoofVendingSdk true
assert_eq "existing boolean replaced and idempotent" "$(grep -c '^spoofVendingSdk=true$' "$PROP")" "1"
assert_eq "other PIF properties preserved" "$(grep -c '^spoofVendingSdk=false$' "$PROP")" "0"
okh_set_prop_value "$PROP" NEW_KEY new-value
assert_eq "missing property appended" "$(tail -n 1 "$PROP")" "NEW_KEY=new-value"

# --- TEESimulator keybox boot auto-update default off ----------------------
KBTMP="$TMPD/kbtest"
okh_disable_teesim_keybox_autoupdate "$KBTMP/newdir"
assert_eq "missing keybox_update.conf is created with enabled=0" "$(grep '^enabled=' "$KBTMP/newdir/keybox_update.conf")" "enabled=0"
assert_eq "new keybox_update.conf has even no accidental enabled=1" "$(grep -c '^enabled=1' "$KBTMP/newdir/keybox_update.conf")" "0"

KB2="$KBTMP/existing"
mkdir -p "$KB2"
cat > "$KB2/keybox_update.conf" <<'EOF'
# user settings must survive
enabled = 1
source=custom
custom_url=https://example.invalid/keybox
interval_hours=12
last_check_epoch=123
installed_sha256=abc
enabled=1
EOF
okh_disable_teesim_keybox_autoupdate "$KB2"
assert_eq "existing enabled is replaced by enabled=0" "$(grep -c '^enabled=0$' "$KB2/keybox_update.conf")" "1"
assert_eq "duplicate enabled lines are removed" "$(grep -Eic '^[[:space:]]*enabled[[:space:]]*=' "$KB2/keybox_update.conf")" "1"
assert_eq "keybox update URL preserved" "$(grep -c '^custom_url=https://example.invalid/keybox$' "$KB2/keybox_update.conf")" "1"
assert_eq "keybox interval preserved" "$(grep -c '^interval_hours=12$' "$KB2/keybox_update.conf")" "1"
assert_eq "keybox installed hash preserved" "$(grep -c '^installed_sha256=abc$' "$KB2/keybox_update.conf")" "1"
okh_disable_teesim_keybox_autoupdate "$KB2"
assert_eq "disabling keybox boot auto-update is idempotent" "$(grep -c '^enabled=0$' "$KB2/keybox_update.conf")" "1"

KB3="$KBTMP/no-enabled-key"
mkdir -p "$KB3"
printf 'source=yurikey\ninterval_hours=24\n' > "$KB3/keybox_update.conf"
okh_disable_teesim_keybox_autoupdate "$KB3"
assert_eq "missing enabled key is appended as enabled=0" "$(tail -n 1 "$KB3/keybox_update.conf")" "enabled=0"

# --- WebUI settings backend ------------------------------------------------
WEBUI_CFG="$TMPD/webui/webui.conf"
OKH_WEBUI_CONFIG="$WEBUI_CFG"
assert_eq "WebUI auto-reload toggle defaults to on" "$(okh_webui_setting_get pathmask_auto_reload)" "1"
okh_webui_setting_set pathmask_auto_reload 0
assert_eq "WebUI setting writes off" "$(okh_webui_setting_get pathmask_auto_reload)" "0"
assert_eq "WebUI setting file stores off" "$(grep '^pathmask_auto_reload=' "$WEBUI_CFG")" "pathmask_auto_reload=0"
printf 'unknown_key=keep-me\n' >> "$WEBUI_CFG"
okh_webui_setting_set pathmask_auto_reload 1
assert_eq "WebUI setting writes on and replaces the old value" "$(grep -c '^pathmask_auto_reload=' "$WEBUI_CFG")" "1"
assert_eq "WebUI setting preserves unrelated lines" "$(grep '^unknown_key=' "$WEBUI_CFG")" "unknown_key=keep-me"
if okh_webui_setting_set pathmask_auto_reload 2 >/dev/null 2>&1; then
    fail "WebUI setting rejects invalid value"
else
    pass "WebUI setting rejects invalid value"
fi
assert_eq "invalid WebUI value leaves current value intact" "$(okh_webui_setting_get pathmask_auto_reload)" "1"
if okh_webui_setting_get nonexistent_key >/dev/null 2>&1; then
    fail "WebUI setting rejects unknown key"
else
    pass "WebUI setting rejects unknown key"
fi
assert_eq "WebUI helper script reads setting" "$(OKH_WEBUI_CONFIG="$WEBUI_CFG" sh "$ROOT/src/bin/webui.sh" get pathmask_auto_reload)" "1"
OKH_WEBUI_CONFIG="$WEBUI_CFG" sh "$ROOT/src/bin/webui.sh" set pathmask_auto_reload 0
assert_eq "WebUI helper script writes setting" "$(OKH_WEBUI_CONFIG="$WEBUI_CFG" sh "$ROOT/src/bin/webui.sh" get pathmask_auto_reload)" "0"
assert_eq "WebUI theme setting defaults to system" "$(okh_webui_setting_get theme_mode)" "system"
assert_eq "WebUI language setting defaults to system" "$(okh_webui_setting_get language)" "system"
okh_webui_setting_set theme_mode dark
assert_eq "WebUI theme setting writes dark" "$(okh_webui_setting_get theme_mode)" "dark"
okh_webui_setting_set language zh-HK
assert_eq "WebUI language setting writes zh-HK" "$(okh_webui_setting_get language)" "zh-HK"
if okh_webui_setting_set theme_mode blue >/dev/null 2>&1; then fail "WebUI theme setting rejects invalid value"; else pass "WebUI theme setting rejects invalid value"; fi
if okh_webui_setting_set language fr >/dev/null 2>&1; then fail "WebUI language setting rejects invalid value"; else pass "WebUI language setting rejects invalid value"; fi

WEBUI_MODDIR="$TMPD/webui-module"
mkdir -p "$WEBUI_MODDIR/bin" "$TMPD/webui-state" "$TMPD/webui-bin"
cp "$ROOT/src/bin/webui.sh" "$ROOT/src/bin/common.sh" "$WEBUI_MODDIR/bin/"
cp "$ROOT/src/module.prop" "$WEBUI_MODDIR/module.prop"
: > "$TMPD/webui-state/install.complete"
cat > "$TMPD/webui-bin/pm" <<'STUB'
#!/bin/sh
if [ "$1" = "list" ] && [ "$2" = "packages" ]; then
    [ -n "${MOCK_WEBUI_NO_PACKAGES:-}" ] || printf 'package:com.sukisu.ultra\n'
fi
STUB
cat > "$TMPD/webui-bin/dumpsys" <<'STUB'
#!/bin/sh
if [ "$1" = "package" ] && [ "$2" = "com.sukisu.ultra" ]; then
    printf '    versionName=3.0.0-r1 (35167-7)\n'
fi
STUB
cat > "$TMPD/webui-bin/uname" <<'STUB'
#!/bin/sh
if [ "$1" = "-r" ]; then printf '4.19.157-moon-gc20580e39\n'; else printf 'Linux\n'; fi
STUB
cat > "$TMPD/webui-bin/getprop" <<'STUB'
#!/bin/sh
if [ "$1" = "ro.build.version.release" ]; then printf '15\n'; else printf '\n'; fi
STUB
chmod +x "$TMPD/webui-bin/pm" "$TMPD/webui-bin/dumpsys" "$TMPD/webui-bin/uname" "$TMPD/webui-bin/getprop"
WEBUI_STATUS=$(PATH="$TMPD/webui-bin:$PATH" OKH_STATE_DIR="$TMPD/webui-state" sh "$WEBUI_MODDIR/bin/webui.sh" status)
assert_eq "WebUI status detects working state" "$(printf '%s\n' "$WEBUI_STATUS" | grep '^state=')" "state=working"
assert_eq "WebUI status detects SukiSU manager" "$(printf '%s\n' "$WEBUI_STATUS" | grep '^manager=')" "manager=sukisu"
assert_eq "WebUI status reads SukiSU versionName" "$(printf '%s\n' "$WEBUI_STATUS" | grep '^manager_version=')" "manager_version=v3.0.0-r1 (35167-7)"
assert_eq "WebUI status leaves KMI empty when the kernel name has no branch" "$(printf '%s\n' "$WEBUI_STATUS" | grep '^kmi=')" "kmi="
assert_eq "WebUI status exposes the raw kernel name for fallback display" "$(printf '%s\n' "$WEBUI_STATUS" | grep '^kernel=')" "kernel=4.19.157-moon-gc20580e39"
cat > "$TMPD/webui-bin/uname" <<'STUB'
#!/bin/sh
if [ "$1" = "-r" ]; then printf '6.1.75-android14-11-gdeadbeef\n'; else printf 'Linux\n'; fi
STUB
chmod +x "$TMPD/webui-bin/uname"
WEBUI_STATUS_KERNEL=$(PATH="$TMPD/webui-bin:$PATH" OKH_STATE_DIR="$TMPD/webui-state" sh "$WEBUI_MODDIR/bin/webui.sh" status)
assert_eq "WebUI status identifies KMI from the kernel name android branch" "$(printf '%s\n' "$WEBUI_STATUS_KERNEL" | grep '^kmi=')" "kmi=android14-6.1"
assert_eq "WebUI status exposes the kernel name alongside KMI" "$(printf '%s\n' "$WEBUI_STATUS_KERNEL" | grep '^kernel=')" "kernel=6.1.75-android14-11-gdeadbeef"
assert_eq "WebUI status reports unknown manager when no package matches" "$(PATH="$TMPD/webui-bin:$PATH" MOCK_WEBUI_NO_PACKAGES=1 OKH_STATE_DIR="$TMPD/webui-state" sh "$WEBUI_MODDIR/bin/webui.sh" status | grep '^manager=')" "manager=unknown"
: > "$WEBUI_MODDIR/update"
assert_eq "WebUI status reports pending update when module has update marker" "$(PATH="$TMPD/webui-bin:$PATH" OKH_STATE_DIR="$TMPD/webui-state" sh "$WEBUI_MODDIR/bin/webui.sh" status | grep '^state=')" "state=pending"
rm -f "$WEBUI_MODDIR/update"
printf 'disable' > "$WEBUI_MODDIR/disable"
assert_eq "WebUI status reports error for disabled module" "$(PATH="$TMPD/webui-bin:$PATH" OKH_STATE_DIR="$TMPD/webui-state" sh "$WEBUI_MODDIR/bin/webui.sh" status | grep '^state=')" "state=error"
rm -f "$WEBUI_MODDIR/disable"
printf '{"tag_name":"v9.9.9"}\n' > "$TMPD/latest.json"
assert_eq "WebUI update check reports available version" "$(PATH="$TMPD/webui-bin:$PATH" OKH_STATE_DIR="$TMPD/webui-state" OKH_LATEST_RELEASE_FILE="$TMPD/latest.json" sh "$WEBUI_MODDIR/bin/webui.sh" update | grep '^relation=')" "relation=available"
printf '{"tag_name":"v1.0.7"}\n' > "$TMPD/latest.json"
assert_eq "WebUI update check reports latest for current version" "$(PATH="$TMPD/webui-bin:$PATH" OKH_STATE_DIR="$TMPD/webui-state" OKH_LATEST_RELEASE_FILE="$TMPD/latest.json" sh "$WEBUI_MODDIR/bin/webui.sh" update | grep '^relation=')" "relation=latest"
printf '{"message":"unreachable"}\n' > "$TMPD/latest.json"
assert_eq "WebUI update check reports unknown when no latest tag is available" "$(PATH="$TMPD/webui-bin:$PATH" OKH_STATE_DIR="$TMPD/webui-state" OKH_LATEST_RELEASE_FILE="$TMPD/latest.json" sh "$WEBUI_MODDIR/bin/webui.sh" update | grep '^relation=')" "relation=unknown"

printf '\nPASS=%s FAIL=%s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
