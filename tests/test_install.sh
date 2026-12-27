#!/usr/bin/env bash
# End-to-end orchestration tests on a fake /data. Git Bash/MSYS is required.
# Stubs replace ksud, getprop, uname and ownership/SELinux commands. The real
# module payload ZIPs are read, so checksum verification and config extraction
# operate on the actual packaged files.

set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/okh-test.XXXXXX")
STAGE="$TMP/stage"
MOCK_BIN="$TMP/bin"
MOCK_LOG="$TMP/mock.log"
MOCK_PROPS="$TMP/props"
MOCK_UNAME="$TMP/uname"
export MOCK_LOG MOCK_PROPS MOCK_UNAME STAGE

cleanup() {
    rm -rf "$TMP"
}
trap cleanup EXIT

mkdir -p "$STAGE" "$MOCK_BIN"
cp -a "$ROOT/src/." "$STAGE/"
cp -a "$ROOT/payload" "$STAGE/payload"
CURRENT_VERSION=$(sed -n 's/^version=//p' "$STAGE/module.prop" | head -n 1 | tr -d '\r')

cat > "$MOCK_BIN/getprop" <<'STUB'
#!/usr/bin/env bash
if [ ! -r "$MOCK_PROPS" ]; then exit 0; fi
awk -F= -v k="$1" '
    $1 == k { print substr($0, index($0, "=") + 1); found = 1; exit }
    END { if (!found) print "" }
' "$MOCK_PROPS"
STUB

cat > "$MOCK_BIN/uname" <<'STUB'
#!/usr/bin/env bash
if [ "${1:-}" = "-r" ]; then
    cat "$MOCK_UNAME"
else
    /usr/bin/uname "$@"
fi
STUB

cat > "$MOCK_BIN/chown" <<'STUB'
#!/usr/bin/env bash
printf 'chown %s\n' "$*" >> "$MOCK_LOG"
exit 0
STUB

cat > "$MOCK_BIN/chcon" <<'STUB'
#!/usr/bin/env bash
printf 'chcon %s\n' "$*" >> "$MOCK_LOG"
exit 0
STUB

cat > "$MOCK_BIN/restorecon" <<'STUB'
#!/usr/bin/env bash
printf 'restorecon %s\n' "$*" >> "$MOCK_LOG"
exit 0
STUB

cat > "$MOCK_BIN/ksud" <<'STUB'
#!/usr/bin/env bash
if [ "${1:-}" != "module" ] || [ "${2:-}" != "install" ]; then
    echo "unexpected ksud invocation: $*" >&2
    exit 2
fi
zip="$3"
base=${zip##*/}
printf 'ksud install %s\n' "$base" >> "$MOCK_LOG"
if [ "${MOCK_FAIL_BASE:-}" = "$base" ]; then
    echo "- simulated failure for $base"
    exit 17
fi
case "$base" in
    01-zygisksu.zip) id=zygisksu ;;
    02-hma_oss_zygisk.zip) id=hma_oss_zygisk ;;
    03-tosya.zip) id=tosya ;;
    11-zygisk_iohide.zip) id=zygisk_iohide ;;
    04-playintegrityfix.zip) id=playintegrityfix ;;
    05-tricky_store.zip) id=tricky_store ;;
    06-printx_rubbish.zip) id=Printx_Rubbish ;;
    *_pathmask-ksu.zip) id=pathmask ;;
    07-zygisk_fusehide.zip) id=zygisk_fusehide ;;
    10-tee_auto_toolbox.zip) id=TEE_Auto-ToolBox ;;
    08-nomount.zip) id=nomount ;;
    09-hybrid_mount.zip) id=hybrid_mount ;;
    *) echo "unknown payload basename: $base" >&2; exit 3 ;;
esac
target="$OKH_ADB_DIR/modules_update/$id"
rm -rf "$target"
mkdir -p "$target"
/usr/bin/unzip -oq "$zip" -d "$target" || exit 1
if [ -e "$OKH_ADB_DIR/modules/$id/remove" ]; then
    printf 'ksud saw remove marker for %s\n' "$id" >> "$MOCK_LOG"
fi
if [ -f "$OKH_ADB_DIR/modules/$id/module.prop" ]; then
    # Emulate KernelSU's active-module metadata update, including the fact that
    # the installer removes an active disable/remove marker on update.
    cp "$target/module.prop" "$OKH_ADB_DIR/modules/$id/module.prop"
    : > "$OKH_ADB_DIR/modules/$id/update"
    rm -f "$OKH_ADB_DIR/modules/$id/disable" "$OKH_ADB_DIR/modules/$id/remove"
fi
printf '%s\n' "- simulated installed $id"
STUB

cat > "$MOCK_BIN/am" <<'STUB'
#!/usr/bin/env bash
printf 'am %s\n' "$*" >> "$MOCK_LOG"
exit 0
STUB

cat > "$MOCK_BIN/pm" <<'STUB'
#!/usr/bin/env bash
if [ "${1:-}" = "list" ] && [ "${2:-}" = "packages" ]; then
    if [ -f "$MOCK_MT_PACKAGES" ]; then
        sed 's/^/package:/' "$MOCK_MT_PACKAGES"
    fi
    exit 0
fi
if [ "${1:-}" = "install" ]; then
    printf 'pm %s\n' "$*" >> "$MOCK_LOG"
    if [ "${MOCK_PM_FAIL:-0}" = "1" ]; then
        echo "Failure [simulated]"
        exit 1
    fi
    grep -qx 'bin.mt.plus' "$MOCK_MT_PACKAGES" 2>/dev/null || printf 'bin.mt.plus\n' >> "$MOCK_MT_PACKAGES"
    mkdir -p "$OKH_MT_APP_DATA_ROOT/bin.mt.plus"
    printf 'Success\n'
    exit 0
fi
printf 'unexpected pm invocation: %s\n' "$*" >> "$MOCK_LOG"
exit 0
STUB

cat > "$MOCK_BIN/dumpsys" <<'STUB'
#!/usr/bin/env bash
if [ "${1:-}" = "package" ] && [ "${2:-}" = "bin.mt.plus" ] && grep -qx 'bin.mt.plus' "$MOCK_MT_PACKAGES" 2>/dev/null; then
    printf '    versionCode=%s minSdk=21 targetSdk=30\n' "${MOCK_MT_VERSION_CODE:-26122081}"
fi
exit 0
STUB

cat > "$MOCK_BIN/curl" <<'STUB'
#!/usr/bin/env bash
out=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        -o) shift; out=${1:-} ;;
    esac
    shift
done
printf 'curl -o %s\n' "$out" >> "$MOCK_LOG"
if [ -n "${MOCK_MT_DOWNLOAD_SOURCE:-}" ] && [ -f "$MOCK_MT_DOWNLOAD_SOURCE" ]; then
    cp "$MOCK_MT_DOWNLOAD_SOURCE" "$out"
    exit $?
fi
echo "mock curl: simulated download failure" >&2
exit 22
STUB

cat > "$MOCK_BIN/sqlite3" <<'STUB'
#!/usr/bin/env bash
sql=${2:-}
case "$sql" in
    *"UPDATE modules SET enabled=0"*)
        printf 'sqlite3 lsp_disable modules\n' >> "$MOCK_LOG"
        : > "$MOCK_LSP_DISABLED_FILE"
        exit 0
        ;;
    *"UPDATE modules_state SET enabled=0"*)
        printf 'sqlite3 lsp_disable modules_state\n' >> "$MOCK_LOG"
        exit 0
        ;;
    *"SELECT COALESCE(MAX(enabled),0) FROM modules WHERE module_pkg_name"*)
        if [ -f "$MOCK_LSP_DISABLED_FILE" ]; then echo 0
        elif [ "${MOCK_LSP_ENABLED:-0}" = "1" ]; then echo 1
        else echo 0; fi
        exit 0
        ;;
    *"SELECT COALESCE(MAX(enabled),0) FROM modules_state WHERE module_pkg_name"*)
        if [ -f "$MOCK_LSP_DISABLED_FILE" ]; then echo 0
        elif [ "${MOCK_LSP_ENABLED:-0}" = "1" ]; then echo 1
        else echo 0; fi
        exit 0
        ;;
    *"SELECT 1 FROM modules_state"*)
        if [ "${MOCK_LSP_ENABLED:-0}" = "1" ] && [ ! -f "$MOCK_LSP_DISABLED_FILE" ]; then echo 1; fi
        exit 0
        ;;
    *"SELECT 1 FROM modules"*)
        if [ "${MOCK_LSP_ENABLED:-0}" = "1" ] && [ ! -f "$MOCK_LSP_DISABLED_FILE" ]; then echo 1; fi
        exit 0
        ;;
esac
exit 0
STUB

chmod +x "$MOCK_BIN/getprop" "$MOCK_BIN/uname" "$MOCK_BIN/chown" \
    "$MOCK_BIN/chcon" "$MOCK_BIN/restorecon" "$MOCK_BIN/ksud" "$MOCK_BIN/am" \
    "$MOCK_BIN/pm" "$MOCK_BIN/dumpsys" "$MOCK_BIN/curl" "$MOCK_BIN/sqlite3"
export PATH="$MOCK_BIN:$PATH"
export KSU=true ARCH=arm64 API=35 BOOTMODE=true
export KSU_KERNEL_VER_CODE=12000 KSU_VER_CODE=12000
export OKH_ADB_DIR="$TMP/data/adb"
export OKH_USER_ROOT="$TMP/data"
export OKH_BOOTCONFIG_PATH="$TMP/bootconfig"
export OKH_CMDLINE_PATH="$TMP/cmdline"
export OKH_LATEST_RELEASE_FILE="$TMP/latest-release.json"
export OKH_MT_APP_DATA_ROOT="$TMP/mt-appdata"
export OKH_MT_SDCARD_ROOT="$TMP/sdcard"
export MOCK_MT_PACKAGES="$TMP/installed-mt-packages"
export MOCK_MT_DOWNLOAD_SOURCE="$ROOT/mt/MT2.26.13.apk"
export MOCK_MT_VERSION_CODE=26122081
export OKH_VOLUME_TEST_KEY=down
export OKH_COPYRIGHT_DELAY=0
export OKH_GUARD_REMOVE_TEST_KEY=down
export OKH_FUSEHIDE_INSTALL_TEST_KEY=down
export OKH_PATHMASK_ROLLBACK_TEST_KEY=down
export OKH_PATHMASK_CLEAR_DATA_TEST_KEY=down
export OKH_LSPOSED_DB="$TMP/lsposed/modules_config.db"
export MOCK_LSP_DISABLED_FILE="$TMP/lsp-disabled-marker"

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); printf 'ok   %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL %s\n' "$1"; }

expect_file() {
    if [ -f "$2" ]; then pass "$1"; else fail "$1 (missing $2)"; fi
}
expect_no_file() {
    if [ ! -e "$2" ]; then pass "$1"; else fail "$1 (unexpected $2)"; fi
}
expect_value() {
    local actual=""
    [ -f "$2" ] && actual=$(cat "$2")
    if [ "$actual" = "$3" ]; then pass "$1"; else fail "$1 (expected [$3], got [$actual])"; fi
}
expect_grep() {
    if [ -f "$2" ] && grep -q -- "$3" "$2"; then pass "$1"; else fail "$1 (pattern [$3] not in $2)"; fi
}
expect_no_grep() {
    if [ ! -f "$2" ] || ! grep -q -- "$3" "$2"; then pass "$1"; else fail "$1 (unexpected [$3] in $2)"; fi
}

write_props() {
    local manuf=$1 brand=$2 rel=$3 soc=${4:-Qualcomm} platform=${5:-kalama} product_board=${6:-kalama} bl=${7:-unlocked} raw_bl=${8:-${7:-unlocked}}
    local flash=0 vbmeta=unlocked verified=orange
    if [ "$bl" = "locked" ]; then
        flash=1 vbmeta=locked verified=green
    elif [ "$bl" = "unknown" ]; then
        flash="" vbmeta="" verified=""
    fi
    cat > "$MOCK_PROPS" <<EOF
ro.product.manufacturer=$manuf
ro.product.brand=$brand
ro.build.version.release=$rel
ro.build.version.sdk=35
ro.soc.manufacturer=$soc
ro.board.platform=$platform
ro.hardware=$platform
ro.product.board=$product_board
ro.boot.flash.locked=$flash
ro.boot.vbmeta.device_state=$vbmeta
ro.boot.verifiedbootstate=$verified
sys.boot_completed=1
EOF
    : > "$OKH_BOOTCONFIG_PATH"
    : > "$OKH_CMDLINE_PATH"
    if [ "$raw_bl" = "locked" ]; then
        printf '%s\n' 'androidboot.flash.locked = 1' 'androidboot.vbmeta.device_state = locked' 'androidboot.verifiedbootstate = green' > "$OKH_BOOTCONFIG_PATH"
        printf '%s\n' 'androidboot.flash.locked=1 androidboot.vbmeta.device_state=locked androidboot.verifiedbootstate=green' > "$OKH_CMDLINE_PATH"
    elif [ "$raw_bl" = "unlocked" ]; then
        printf '%s\n' 'androidboot.flash.locked = 0' 'androidboot.vbmeta.device_state = unlocked' 'androidboot.verifiedbootstate = orange' > "$OKH_BOOTCONFIG_PATH"
        printf '%s\n' 'androidboot.flash.locked=0 androidboot.vbmeta.device_state=unlocked androidboot.verifiedbootstate=orange' > "$OKH_CMDLINE_PATH"
    fi
}

reset_fixture() {
    local manuf=$1 brand=$2 rel=$3 kernel=$4 soc=${5:-Qualcomm} platform=${6:-kalama} product_board=${7:-kalama} bl=${8:-unlocked} raw_bl=${9:-${8:-unlocked}}
    rm -rf "$TMP/data"
    rm -rf "$OKH_MT_APP_DATA_ROOT" "$OKH_MT_SDCARD_ROOT"
    : > "$MOCK_MT_PACKAGES"
    rm -rf "$TMP/lsposed"
    mkdir -p "$TMP/lsposed"
    : > "$OKH_LSPOSED_DB"
    rm -f "$MOCK_LSP_DISABLED_FILE"
    export MOCK_LSP_ENABLED=0
    unset OKH_CONFIG_FILE OKH_STATE_DIR NOMOUNT_MIN_KERNEL PATHMASK_KMI_OVERRIDE OKH_PIF_PROP KSUD_BIN MOCK_FAIL_BASE OKH_MT_APK_FILE MOCK_PM_FAIL
    export OKH_VOLUME_TEST_KEY=down
    export OKH_GUARD_REMOVE_TEST_KEY=down
    export OKH_FUSEHIDE_INSTALL_TEST_KEY=down
    export OKH_PATHMASK_ROLLBACK_TEST_KEY=down
    export OKH_PATHMASK_CLEAR_DATA_TEST_KEY=down
    export MOCK_MT_VERSION_CODE=26122081
    export OKH_ADB_DIR="$TMP/data/adb"
    export OKH_USER_ROOT="$TMP/data"
    mkdir -p "$OKH_ADB_DIR/modules" "$OKH_ADB_DIR/modules_update"
    mkdir -p "$OKH_USER_ROOT/user/0/com.android.providers.media.module"
    mkdir -p "$OKH_USER_ROOT/user_de/0/com.android.providers.media.module/shared_prefs"
    mkdir -p "$OKH_USER_ROOT/user/0/io.github.xiaotong6666.fusehide"
    mkdir -p "$OKH_USER_ROOT/user_de/0/io.github.xiaotong6666.fusehide"
    : > "$MOCK_LOG"
    printf '%s\n' "$kernel" > "$MOCK_UNAME"
    write_props "$manuf" "$brand" "$rel" "$soc" "$platform" "$product_board" "$bl" "$raw_bl"
    set_latest_release "$CURRENT_VERSION"
}

add_active_module() {
    local id=$1 name=$2
    mkdir -p "$OKH_ADB_DIR/modules/$id"
    printf 'id=%s\nname=%s\nversion=v1.0.0\nversionCode=1\nauthor=test\ndescription=test fixture\n' "$id" "$name" \
        > "$OKH_ADB_DIR/modules/$id/module.prop"
}

set_latest_release() {
    printf '{"url":"https://api.github.com/repos/JiejueAwA/OneStepHidden/releases/latest","tag_name":"%s","name":"%s"}\n' "$1" "$1" > "$OKH_LATEST_RELEASE_FILE"
}

install_baseline_active() {
    add_active_module zygisksu "Zygisk Next"
    add_active_module hma_oss_zygisk "HMA-OSS Zygisk"
    add_active_module hma-uidfake "HMA UID Fake"
    add_active_module fgetpriority "fgetpriority"
}

run_install() {
    MODPATH="$STAGE" bash -c '. "$MODPATH/customize.sh"' > "$TMP/install.out" 2>&1
    INSTALL_RC=$?
}

ksud_sequence() {
    sed -n 's/^ksud install //p' "$MOCK_LOG" | tr '\n' ' '
}

simulate_reboot_move() {
    for d in "$OKH_ADB_DIR"/modules_update/*; do
        [ -d "$d" ] || continue
        local id=${d##*/}
        rm -rf "$OKH_ADB_DIR/modules/$id"
        mv "$d" "$OKH_ADB_DIR/modules/$id"
    done
}

echo "== Scenario A: Qualcomm Samsung, android14-6.1, Nomount =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-g0c3559bcd85-ab14529422'
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "installer exits 0"; else fail "installer exits 0 (rc=$INSTALL_RC)"; tail -n 30 "$TMP/install.out"; fi
EXPECTED_A="01-zygisksu.zip 02-hma_oss_zygisk.zip 04-playintegrityfix.zip 05-tricky_store.zip android14-6.1_pathmask-ksu.zip 07-zygisk_fusehide.zip 10-tee_auto_toolbox.zip 08-nomount.zip "
if [ "$(ksud_sequence)" = "$EXPECTED_A" ]; then pass "A installs the remaining child payloads in the requested order"; else fail "A order: $(ksud_sequence)"; fi
expect_grep "A install output carries non-sale author-only commercial notice" "$TMP/install.out" '不可贩卖：仅作者可以商用，其他人不可商业使用或贩卖'
expect_grep "A install output lists all four author aliases" "$TMP/install.out" '本人名号仅限：解决鸭子、解决不了鸭子、d3Ck、鸭子二号铺'
expect_grep "A install.log carries non-sale license notice" "$OKH_ADB_DIR/onekeyhidden/install.log" '不可贩卖：仅作者可以商用，其他人不可商业使用或贩卖'
expect_grep "A install.log lists all four author aliases" "$OKH_ADB_DIR/onekeyhidden/install.log" '本人名号仅限解决鸭子、解决不了鸭子、d3Ck、鸭子二号铺'
expect_value "A embedded Tosya selected KMI" "$STAGE/internal/tosya/state/selected_kmi" "android14-6.1"
expect_file "A Tosya matched kernel module kept" "$STAGE/internal/tosya/ko/android14-6.1_arm64_tosya.ko"
expect_no_file "A Tosya unmatched kernel modules pruned" "$STAGE/internal/tosya/ko/android15-6.6_arm64_tosya.ko"
expect_file "A Tosya lifecycle script embedded" "$STAGE/internal/tosya/post-fs-data.sh"
expect_file "A Tosya initial module.prop copy for Viola" "$STAGE/internal/tosya/module.prop.orig"
if cmp -s "$STAGE/internal/tosya/module.prop" "$STAGE/internal/tosya/module.prop.orig"; then
    pass "A Tosya module.prop.orig matches the signed initial metadata"
else
    fail "A Tosya module.prop.orig differs from module.prop"
fi
expect_grep "A Tosya post-fs-data runs embedded script directly" "$STAGE/post-fs-data.sh" 'internal/tosya/post-fs-data.sh'
expect_grep "A Tosya service runs embedded script directly" "$STAGE/service.sh" 'internal/tosya/service.sh'
expect_file "A I/O Hide Zygisk library embedded at module root" "$STAGE/zygisk/arm64-v8a.so"
expect_file "A I/O Hide config embedded at module root" "$STAGE/iohide.conf"
expect_grep "A I/O Hide WebUI merged into main config page" "$STAGE/webroot/index.html" 'id="iohideApp"'
expect_no_file "A no separate I/O Hide WebUI page" "$STAGE/webroot/iohide.html"
expect_file "A Printx runtime embedded" "$STAGE/internal/printx/PrintX.sh"
expect_grep "A embedded Printx is v22" "$STAGE/internal/printx/module.prop" '^versionCode=22$'
expect_no_file "A no separate Printx_Rubbish module staged" "$OKH_ADB_DIR/modules_update/Printx_Rubbish"
expect_grep "A selection unlocked BL" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^BL_STATE=unlocked$'
expect_grep "A selection no BL hider" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^BL_HIDING_MODULE=none$'
expect_grep "A selection no BL skip" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^SKIP_ATTESTATION=0$'
expect_grep "A selection PIF required" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PIF_REQUIRED=1$'
expect_grep "A selection TEESim required" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEESIM_REQUIRED=1$'
expect_file "A TEE_Auto-ToolBox installed from new payload" "$OKH_ADB_DIR/modules_update/TEE_Auto-ToolBox/module.prop"
expect_grep "A TEE_Auto-ToolBox package identity" "$OKH_ADB_DIR/modules_update/TEE_Auto-ToolBox/module.prop" '^id=TEE_Auto-ToolBox$'
expect_grep "A selection marks ToolBox for install" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_TOOLBOX=1$'
expect_grep "A selection records no OneStepHidden ToolBox config writes" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEE_TOOLBOX_CONFIG_WRITES=0$'
expect_no_file "A OneStepHidden does not create ToolBox config directory" "$OKH_ADB_DIR/TEE_Auto-ToolBox/var/tricky-store.toml"
expect_grep "A default volume-down skips MT Manager prompt by asking it" "$TMP/install.out" '^== MT 管理器设置 ==$'
expect_grep "A selection MT manager not found" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_FOUND=0$'
expect_grep "A selection MT choice is no" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_CHOICE=no$'
expect_grep "A selection MT action skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_ACTION=skip$'
expect_grep "A selection MT result skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_RESULT=skipped$'
expect_grep "A selection MT2 path none" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT2_PATH=none$'
expect_no_grep "A volume-down never installs MT Manager" "$MOCK_LOG" '^pm install '
expect_no_file "A attestation_skipped marker absent" "$OKH_ADB_DIR/onekeyhidden/attestation_skipped"
expect_value "A Zygisk Next memory_type=1" "$OKH_ADB_DIR/zygisksu/memory_type" "1"
expect_value "A Zygisk Next denylist_enforce=0" "$OKH_ADB_DIR/zygisksu/denylist_enforce" "0"
expect_value "A Zygisk Next denylist_policy=0" "$OKH_ADB_DIR/zygisksu/denylist_policy" "0"
expect_grep "A selection records forced denylist off" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^ZYGISK_DENYLIST_FORCE=disabled$'
if cmp -s "$STAGE/payload/keybox.xml" "$OKH_ADB_DIR/tricky_store/keybox.xml"; then pass "A keybox copied to tricky_store"; else fail "A keybox mismatch"; fi
expect_file "A TEESimulator keybox_update.conf created" "$OKH_ADB_DIR/tricky_store/keybox_update.conf"
expect_grep "A TEESimulator boot keybox auto-update default OFF" "$OKH_ADB_DIR/tricky_store/keybox_update.conf" '^enabled=0$'
expect_grep "A selection records keybox autoupdate disabled" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEESIM_KEYBOX_AUTOUPDATE=disabled$'
expect_value "A Soter compatibility on" "$OKH_ADB_DIR/tricky_store/soter_forge" "1"
expect_no_file "A soter_forge_disabled removed" "$OKH_ADB_DIR/tricky_store/soter_forge_disabled"
expect_value "A soter_forge_toggle=1" "$OKH_ADB_DIR/tricky_store/soter_forge_toggle" "1"
expect_value "A Soter certificates on" "$OKH_ADB_DIR/tricky_store/soter_certs" "on"
expect_grep "A PIF spoof Vending SDK on" "$OKH_ADB_DIR/pif.prop" '^spoofVendingSdk=true$'
expect_grep "A PIF spoof Vending Build off so SDK takes effect" "$OKH_ADB_DIR/pif.prop" '^spoofVendingBuild=false$'
expect_no_grep "A PIF template not duplicated" "$OKH_ADB_DIR/pif.prop" '^FINGERPRINT=.*\nFINGERPRINT='
MEDIADE="$OKH_USER_ROOT/user_de/0/com.android.providers.media.module/shared_prefs/hide_config_snapshot.xml"
APPPREFS="$OKH_USER_ROOT/user/0/io.github.xiaotong6666.fusehide/shared_prefs/hide_config.xml"
expect_file "A FuseHide injected snapshot created" "$MEDIADE"
expect_grep "A FuseHide hide-all-root snapshot on" "$MEDIADE" 'name="enable_hide_all_root_entries" value="true"'
expect_grep "A FuseHide hide-all-public snapshot on" "$MEDIADE" 'name="enable_hide_all_public_root_entries" value="true"'
expect_file "A FuseHide app prefs created" "$APPPREFS"
expect_grep "A FuseHide app switch on" "$APPPREFS" 'name="enable_hide_all_root_entries" value="true"'
expect_grep "A selection KMI" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_KMI=android14-6.1$'
expect_grep "A selection NoMount" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MOUNT_SELECTION=nomount$'
expect_file "A install.complete marker" "$OKH_ADB_DIR/onekeyhidden/install.complete"
expect_no_file "A PIF waits for first boot" "$OKH_ADB_DIR/onekeyhidden/pif_configured"
expect_no_file "A FuseHide waits for post-fs-data" "$OKH_ADB_DIR/onekeyhidden/fusehide_configured"

echo "== post-fs-data: first-boot FuseHide write and one-shot marker =="
rm -f "$MEDIADE" "$APPPREFS" "$OKH_ADB_DIR/onekeyhidden/fusehide_configured"
bash "$STAGE/post-fs-data.sh" >> "$TMP/install.out" 2>&1
expect_file "post-fs-data writes MediaProvider snapshot" "$MEDIADE"
expect_grep "post-fs-data enables public-root switch" "$MEDIADE" 'name="enable_hide_all_public_root_entries" value="true"'
expect_file "post-fs-data writes FuseHide app prefs" "$APPPREFS"
expect_file "post-fs-data sets one-shot marker" "$OKH_ADB_DIR/onekeyhidden/fusehide_configured"
printf 'SENTINEL\n' > "$MEDIADE"
bash "$STAGE/post-fs-data.sh" >> "$TMP/install.out" 2>&1
expect_value "post-fs-data does not overwrite later user edits" "$MEDIADE" "SENTINEL"

echo "== PIF worker: success, retry, and failure paths =="
simulate_reboot_move
PIF_ACTIVE="$OKH_ADB_DIR/modules/playintegrityfix"
cat > "$PIF_ACTIVE/autopif.sh" <<'FAKE'
#!/bin/sh
p="$OKH_ADB_DIR/pif.prop"
grep -qx 'spoofVendingSdk=true' "$p" || exit 7
grep -qx 'spoofVendingBuild=false' "$p" || exit 8
if [ -n "${FAKE_AUTOPIF_COUNTER:-}" ]; then
    n=0
    [ -f "$FAKE_AUTOPIF_COUNTER" ] && n=$(cat "$FAKE_AUTOPIF_COUNTER")
    n=$((n + 1))
    printf '%s\n' "$n" > "$FAKE_AUTOPIF_COUNTER"
    [ "$n" -lt "${FAKE_AUTOPIF_NEED:-1}" ] && exit 9
fi
sed -i 's|^FINGERPRINT=.*|FINGERPRINT=google/fake_canary/fake:CANARY/FAKE.260101.001/12345678:user/release-keys|; s|^MODEL=.*|MODEL=Pixel 99 Pro|; s|^SECURITY_PATCH=.*|SECURITY_PATCH=2026-12-05|' "$p"
exit 0
FAKE
export FAKE_AUTOPIF_COUNTER="$TMP/autopif_counter"
export FAKE_AUTOPIF_NEED=1
export PIF_RETRIES=2 PIF_RETRY_DELAY=0 PIF_WAIT_SECONDS=5 PIF_NETWORK_WAIT_SECONDS=0
rm -f "$OKH_ADB_DIR/onekeyhidden/pif_configured" "$OKH_ADB_DIR/onekeyhidden/pif.failed" "$FAKE_AUTOPIF_COUNTER"
bash "$STAGE/bin/pif-setup.sh" >/dev/null 2>&1
PIF_RC=$?
if [ "$PIF_RC" -eq 0 ]; then pass "PIF worker success exits 0"; else fail "PIF worker success rc=$PIF_RC"; fi
expect_grep "PIF worker applied fake latest template" "$OKH_ADB_DIR/pif.prop" '^MODEL=Pixel 99 Pro$'
expect_grep "PIF worker kept spoofVendingSdk=true" "$OKH_ADB_DIR/pif.prop" '^spoofVendingSdk=true$'
expect_grep "PIF worker kept spoofVendingBuild=false" "$OKH_ADB_DIR/pif.prop" '^spoofVendingBuild=false$'
expect_file "PIF worker creates success marker" "$OKH_ADB_DIR/onekeyhidden/pif_configured"
expect_no_file "PIF worker clears failed marker" "$OKH_ADB_DIR/onekeyhidden/pif.failed"

rm -f "$OKH_ADB_DIR/onekeyhidden/pif_configured" "$OKH_ADB_DIR/onekeyhidden/pif.failed" "$FAKE_AUTOPIF_COUNTER"
export FAKE_AUTOPIF_NEED=3
export PIF_RETRIES=3
bash "$STAGE/bin/pif-setup.sh" >/dev/null 2>&1
PIF_RC=$?
if [ "$PIF_RC" -eq 0 ]; then pass "PIF worker retries then exits 0"; else fail "PIF worker retry rc=$PIF_RC"; fi
expect_value "PIF worker used 3 attempts" "$FAKE_AUTOPIF_COUNTER" "3"
expect_grep "PIF log records third attempt" "$OKH_ADB_DIR/onekeyhidden/pif.log" 'PIF template fetch attempt 3/3'

rm -f "$OKH_ADB_DIR/onekeyhidden/pif_configured" "$OKH_ADB_DIR/onekeyhidden/pif.failed" "$FAKE_AUTOPIF_COUNTER"
export FAKE_AUTOPIF_NEED=999
export PIF_RETRIES=2
bash "$STAGE/bin/pif-setup.sh" >/dev/null 2>&1
PIF_RC=$?
if [ "$PIF_RC" -ne 0 ]; then pass "PIF worker failure exits nonzero"; else fail "PIF worker failure unexpectedly returned 0"; fi
expect_no_file "PIF failure does not set success marker" "$OKH_ADB_DIR/onekeyhidden/pif_configured"
expect_file "PIF failure leaves diagnostic marker" "$OKH_ADB_DIR/onekeyhidden/pif.failed"
expect_grep "PIF failure still has spoofVendingSdk=true staged" "$OKH_ADB_DIR/pif.prop" '^spoofVendingSdk=true$'
expect_grep "PIF failure still has spoofVendingBuild=false staged" "$OKH_ADB_DIR/pif.prop" '^spoofVendingBuild=false$'

echo "== PIF worker: connectivity-probe timeout must not skip autopif =="
NETBIN="$TMP/netbin"
mkdir -p "$NETBIN"
printf '#!/bin/sh\nexit 0\n' > "$NETBIN/sleep"
printf '#!/bin/sh\nexit 0\n' > "$NETBIN/dumpsys"
printf '#!/bin/sh\nexit 1\n' > "$NETBIN/ping"
chmod +x "$NETBIN/sleep" "$NETBIN/dumpsys" "$NETBIN/ping"
rm -f "$OKH_ADB_DIR/onekeyhidden/pif_configured" "$OKH_ADB_DIR/onekeyhidden/pif.failed" "$FAKE_AUTOPIF_COUNTER"
export FAKE_AUTOPIF_NEED=1 PIF_RETRIES=1 PIF_NETWORK_WAIT_SECONDS=1
PATH="$NETBIN:$PATH" bash "$STAGE/bin/pif-setup.sh" >/dev/null 2>&1
PIF_RC=$?
if [ "$PIF_RC" -eq 0 ]; then pass "PIF worker still succeeds after network probe timeout"; else fail "PIF worker probe-timeout rc=$PIF_RC"; fi
expect_grep "PIF log records network probe timeout" "$OKH_ADB_DIR/onekeyhidden/pif.log" 'network probe timed out'
expect_file "PIF worker marks success after probe timeout plus successful autopif" "$OKH_ADB_DIR/onekeyhidden/pif_configured"

echo "== service.sh: background launch reaches the PIF worker =="
rm -f "$OKH_ADB_DIR/onekeyhidden/pif_configured" "$OKH_ADB_DIR/onekeyhidden/pif.failed" "$FAKE_AUTOPIF_COUNTER"
export FAKE_AUTOPIF_NEED=1 PIF_RETRIES=1 PIF_NETWORK_WAIT_SECONDS=0
bash "$STAGE/service.sh" >/dev/null 2>&1
SERVICE_RC=$?
if [ "$SERVICE_RC" -eq 0 ]; then pass "service.sh returns immediately with exit 0"; else fail "service.sh rc=$SERVICE_RC"; fi
for _wait_i in $(seq 1 80); do
    [ -f "$OKH_ADB_DIR/onekeyhidden/pif_configured" ] && break
    sleep 0.25
done
expect_file "service.sh background worker creates pif_configured" "$OKH_ADB_DIR/onekeyhidden/pif_configured"
expect_grep "service.sh worker applied the template" "$OKH_ADB_DIR/pif.prop" '^MODEL=Pixel 99 Pro$'

echo "== uninstall.sh: remove only OneKeyHidden state =="
bash "$STAGE/uninstall.sh" >/dev/null 2>&1
expect_no_file "uninstall removes OneKeyHidden state" "$OKH_ADB_DIR/onekeyhidden"
expect_file "uninstall leaves child module installed" "$OKH_ADB_DIR/modules/playintegrityfix/module.prop"
expect_file "uninstall leaves keybox in place" "$OKH_ADB_DIR/tricky_store/keybox.xml"

echo "== Scenario B: Xiaomi/Redmi Snapdragon below 5.10 -> retire old HMA UID Fake, install I/O Hide, skip fgetpriority =="
unset FAKE_AUTOPIF_COUNTER FAKE_AUTOPIF_NEED PIF_RETRIES PIF_RETRY_DELAY PIF_WAIT_SECONDS PIF_NETWORK_WAIT_SECONDS
reset_fixture Xiaomi Redmi 12 '5.9.99-custom' Qualcomm kalama kalama
add_active_module hma-uidfake "HMA UID Fake"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "B installer exits 0"; else fail "B installer exits 0 (rc=$INSTALL_RC)"; tail -n 25 "$TMP/install.out"; fi
EXPECTED_B="01-zygisksu.zip 02-hma_oss_zygisk.zip 04-playintegrityfix.zip 05-tricky_store.zip 07-zygisk_fusehide.zip 10-tee_auto_toolbox.zip 09-hybrid_mount.zip "
if [ "$(ksud_sequence)" = "$EXPECTED_B" ]; then pass "B retires old HMA UID Fake, skips PathMask/Tosya, and uses Hybrid Mount"; else fail "B order: $(ksud_sequence)"; fi
expect_file "B existing HMA UID Fake is automatically marked for removal without asking" "$OKH_ADB_DIR/modules/hma-uidfake/remove"
expect_no_file "B HMA UID Fake not installed/updated at runtime" "$OKH_ADB_DIR/modules_update/hma-uidfake"
expect_grep "B selection records old HMA UID Fake removal" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_HMA_UIDFAKE_MARKED=1$'
expect_grep "B selection marks fgetpriority unsupported for this KMI" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TOSYA_SUPPORTED=0$'
expect_grep "B embedded Tosya marks unsupported KMI" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^EMBEDDED_TOSYA=0$'
expect_no_file "B unmatched embedded Tosya has no selected KMI" "$STAGE/internal/tosya/state/selected_kmi"
expect_file "B I/O Hide stays embedded" "$STAGE/zygisk/arm64-v8a.so"
expect_grep "B output explains embedded Tosya KMI skip" "$TMP/install.out" 'Tosya.*没有匹配的内核模块'
expect_no_grep "B no stale HMA FakeUID low-KMI warning" "$TMP/install.out" '当前内核KMI过低'
expect_no_file "B Soter compatibility removed" "$OKH_ADB_DIR/tricky_store/soter_forge"
expect_value "B Soter disabled marker" "$OKH_ADB_DIR/tricky_store/soter_forge_disabled" "1"
expect_value "B Soter toggle 0" "$OKH_ADB_DIR/tricky_store/soter_forge_toggle" "0"
expect_value "B Soter certs off" "$OKH_ADB_DIR/tricky_store/soter_certs" "off"
expect_grep "B selection Xiaomi/Redmi" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^IS_XIAOMI_REDMI=1$'
expect_grep "B selection pathmask off" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_REQUIRED=0$'
expect_grep "B selection Hybrid Mount" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MOUNT_SELECTION=hybrid_mount$'
expect_file "B FuseHide snapshot still written" "$OKH_USER_ROOT/user_de/0/com.android.providers.media.module/shared_prefs/hide_config_snapshot.xml"

echo "== Scenario C: MediaTek Samsung on android15-6.6 =="
reset_fixture samsung samsung 15 '6.6.30-android15-8-gdeadbeef' MediaTek MT6989 mt6989
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "C installer exits 0"; else fail "C installer exits 0 (rc=$INSTALL_RC)"; tail -n 25 "$TMP/install.out"; fi
EXPECTED_C="01-zygisksu.zip 02-hma_oss_zygisk.zip 04-playintegrityfix.zip 05-tricky_store.zip 07-zygisk_fusehide.zip 10-tee_auto_toolbox.zip 08-nomount.zip "
if [ "$(ksud_sequence)" = "$EXPECTED_C" ]; then pass "C skips PathMask and 6.6 selects NoMount"; else fail "C order: $(ksud_sequence)"; fi
expect_value "C Soter compatibility off by disable marker" "$OKH_ADB_DIR/tricky_store/soter_forge_disabled" "1"
expect_value "C Soter certs off" "$OKH_ADB_DIR/tricky_store/soter_certs" "off"
expect_grep "C selection MediaTek" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^IS_MEDIATEK=1$'
expect_grep "C selection NoMount" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MOUNT_SELECTION=nomount$'

echo "== Scenario D: unmatched PathMask/NoMount KMI -> skip those modules and continue =="
reset_fixture samsung samsung 16 '6.1.75-android16-2-gdeadbeef'
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "D unsupported KMI still completes the rest of the installation"; else fail "D rc=$INSTALL_RC"; tail -n 30 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "01-zygisksu.zip 02-hma_oss_zygisk.zip 04-playintegrityfix.zip 05-tricky_store.zip 07-zygisk_fusehide.zip 10-tee_auto_toolbox.zip " ]; then pass "D skips unsupported PathMask/Tosya/NoMount and installs the remaining modules"; else fail "D order: $(ksud_sequence)"; fi
expect_grep "D explains unsupported KMI" "$TMP/install.out" '没有匹配 KMI android16-6.1'
expect_grep "D explains skipped NoMount KMI" "$TMP/install.out" '内置 NoMount 没有匹配 KMI android16-6.1 的内核模块，跳过挂载元模块'
expect_grep "D PathMask action marked skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_REQUIRED=0$'
expect_grep "D PathMask KMI left empty" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_KMI=$'
expect_grep "D mount selection cleared" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MOUNT_SELECTION=none$'
expect_file "D install.complete written" "$OKH_ADB_DIR/onekeyhidden/install.complete"

echo "== Scenario E: NOMOUNT_MIN_KERNEL override =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
printf 'NOMOUNT_MIN_KERNEL=6.6\n' > "$OKH_ADB_DIR/onekeyhidden.conf"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "E installer exits 0 with threshold override"; else fail "E rc=$INSTALL_RC"; tail -n 25 "$TMP/install.out"; fi
expect_grep "E 6.1 is below overridden 6.6 threshold" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MOUNT_SELECTION=hybrid_mount$'
if [[ "$(ksud_sequence)" == *"09-hybrid_mount.zip "* ]]; then pass "E installs Hybrid Mount under override"; else fail "E order: $(ksud_sequence)"; fi
unset OKH_CONFIG_FILE

echo "== Scenario F: a child installer failure stops configuration and is logged =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
export MOCK_FAIL_BASE=04-playintegrityfix.zip
run_install
unset MOCK_FAIL_BASE
if [ "$INSTALL_RC" -ne 0 ]; then pass "F child failure returns nonzero"; else fail "F child failure unexpectedly returned 0"; fi
expect_grep "F names failing PIF installer" "$TMP/install.out" 'Play Integrity Fix 安装失败'
expect_no_file "F stops before post-install config marker" "$OKH_ADB_DIR/onekeyhidden/install.complete"
expect_no_file "F does not write ZN config after child failure" "$OKH_ADB_DIR/zygisksu/memory_type"

echo "== Scenario G: BL reads locked, no active BL-hiding module -> skip TEESim/PIF/PathMask =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef' Qualcomm kalama kalama locked
add_active_module zygisk_shamiko "Shamiko"
: > "$OKH_ADB_DIR/modules/zygisk_shamiko/disable"
mkdir -p "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp"
: > "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign"
: > "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.pending"
: > "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign_keybox.xml"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "G installer exits 0 under BL-relock guard"; else fail "G rc=$INSTALL_RC"; tail -n 35 "$TMP/install.out"; fi
EXPECTED_G="01-zygisksu.zip 02-hma_oss_zygisk.zip 07-zygisk_fusehide.zip 08-nomount.zip "
if [ "$(ksud_sequence)" = "$EXPECTED_G" ]; then pass "G installs ZN/HMA/FuseHide/mount only (ToolBox protected)"; else fail "G order: $(ksud_sequence)"; fi
expect_no_file "G TEESimulator not installed" "$OKH_ADB_DIR/modules_update/tricky_store"
expect_no_file "G PIF not installed" "$OKH_ADB_DIR/modules_update/playintegrityfix"
expect_no_file "G PathMask not installed" "$OKH_ADB_DIR/modules_update/pathmask"
expect_no_file "G TEE_Auto-ToolBox not installed under BL guard" "$OKH_ADB_DIR/modules_update/TEE_Auto-ToolBox"
expect_grep "G selection skips TEE_Auto-ToolBox under BL guard" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_TOOLBOX=0$'
expect_no_file "G TEE Auto auto_sign live flag disabled" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign"
expect_no_file "G TEE Auto pending keybox disabled" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.pending"
expect_no_file "G TEE Auto generated keybox disabled" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign_keybox.xml"
expect_file "G TEE Auto auto_sign saved with disabled suffix" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.disabled-by-onekeyhidden"
expect_file "G TEE Auto pending state saved with disabled suffix" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.pending.disabled-by-onekeyhidden"
expect_file "G TEE Auto generated keybox saved with disabled suffix" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign_keybox.xml.disabled-by-onekeyhidden"
expect_no_file "G keybox not written" "$OKH_ADB_DIR/tricky_store/keybox.xml"
expect_no_file "G TEESimulator keybox autoupdate config not written under BL guard" "$OKH_ADB_DIR/tricky_store/keybox_update.conf"
expect_no_file "G PIF prop not written" "$OKH_ADB_DIR/pif.prop"
expect_file "G embedded Printx still present" "$STAGE/internal/printx/PrintX.sh"
expect_grep "G selection shows locked BL" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^BL_STATE=locked$'
expect_grep "G disabled Shamiko is not counted" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^BL_HIDING_MODULE=none$'
expect_grep "G guard active" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^SKIP_ATTESTATION=1$'
expect_grep "G PIF skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PIF_REQUIRED=0$'
expect_grep "G TEESim skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEESIM_REQUIRED=0$'
expect_grep "G PathMask skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_REQUIRED=0$'
expect_grep "G Soter skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^SOTER_ENABLED=0$'
expect_file "G attestation_skipped marker" "$OKH_ADB_DIR/onekeyhidden/attestation_skipped"
bash "$STAGE/service.sh" >> "$TMP/install.out" 2>&1
expect_no_file "G service does not launch PIF worker" "$OKH_ADB_DIR/onekeyhidden/pif.log"
rm -f "$OKH_ADB_DIR/onekeyhidden/fusehide_configured"
bash "$STAGE/post-fs-data.sh" >> "$TMP/install.out" 2>&1
expect_file "G FuseHide still applies under BL guard" "$OKH_ADB_DIR/onekeyhidden/fusehide_configured"
expect_file "G FuseHide snapshot still exists" "$OKH_USER_ROOT/user_de/0/com.android.providers.media.module/shared_prefs/hide_config_snapshot.xml"

echo "== Scenario H: BL reads locked but enabled Shamiko exists -> normal stack =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef' Qualcomm kalama kalama locked
add_active_module zygisk_shamiko "Shamiko"
mkdir -p "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp"
: > "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.disabled-by-onekeyhidden"
: > "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.pending.disabled-by-onekeyhidden"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "H installer exits 0 with BL-hiding module present"; else fail "H rc=$INSTALL_RC"; tail -n 35 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "$EXPECTED_A" ]; then pass "H installs full 9-payload stack"; else fail "H order: $(ksud_sequence)"; fi
expect_grep "H selection detects Shamiko" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^BL_HIDING_MODULE=zygisk_shamiko$'
expect_grep "H no BL guard" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^SKIP_ATTESTATION=0$'
expect_file "H restored TEE Auto auto_sign state when guard no longer applies" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign"
expect_no_file "H restored pending file no longer has disabled suffix" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.pending.disabled-by-onekeyhidden"
expect_grep "H TEESim required" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEESIM_REQUIRED=1$'
expect_grep "H PIF required" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PIF_REQUIRED=1$'
expect_grep "H PathMask required" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_REQUIRED=1$'
expect_grep "H Soter enabled" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^SOTER_ENABLED=1$'
expect_file "H keybox written" "$OKH_ADB_DIR/tricky_store/keybox.xml"
expect_value "H Soter forge on" "$OKH_ADB_DIR/tricky_store/soter_forge" "1"
expect_no_file "H no attestation_skipped marker" "$OKH_ADB_DIR/onekeyhidden/attestation_skipped"

echo "== Scenario I: PIF spoofs props locked but raw bootconfig is unlocked -> do not false-skip =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef' Qualcomm kalama kalama locked unlocked
add_active_module playintegrityfix "Play Integrity Fix [INJECT]"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "I installer exits 0 with existing PIF"; else fail "I rc=$INSTALL_RC"; tail -n 35 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "$EXPECTED_A" ]; then pass "I reinstall keeps full stack"; else fail "I order: $(ksud_sequence)"; fi
expect_grep "I spoofed props are not treated as BL hider" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^BL_HIDING_MODULE=none$'
expect_grep "I raw bootconfig reports unlocked" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^BL_STATE=unlocked$'
expect_grep "I no BL guard" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^SKIP_ATTESTATION=0$'
expect_grep "I PIF reinstall allowed" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PIF_REQUIRED=1$'

echo "== Scenario J: update mode -> update installed Zygisk FuseHide normally; no config writes =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
install_baseline_active
add_active_module playintegrityfix "Play Integrity Fix [INJECT]"
add_active_module tricky_store "TEESimulator-RS_MapleSU"
add_active_module pathmask "PathMask 路径遮罩"
add_active_module zygisk_fusehide "Zygisk - FuseHide"
add_active_module TEE_Auto-ToolBox "TEE Auto ToolBox"
add_active_module nomount "NoMount"
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
printf 'old-fusehide-version\n' > "$OKH_ADB_DIR/modules/zygisk_fusehide/old_version_marker"
mkdir -p "$OKH_ADB_DIR/onekeyhidden" "$OKH_ADB_DIR/zygisksu" "$OKH_ADB_DIR/tricky_store" "$(dirname "$MEDIADE")"
printf 'old-install-complete\n' > "$OKH_ADB_DIR/onekeyhidden/install.complete"
printf 'old-pif-config\n' > "$OKH_ADB_DIR/onekeyhidden/pif_configured"
printf 'old-fuse-config\n' > "$OKH_ADB_DIR/onekeyhidden/fusehide_configured"
printf 'old-pif-log\n' > "$OKH_ADB_DIR/onekeyhidden/pif.log"
printf 'OLD-ZN-MEMORY\n' > "$OKH_ADB_DIR/zygisksu/memory_type"
printf 'OLD-ZN-DENY\n' > "$OKH_ADB_DIR/zygisksu/denylist_enforce"
printf '1\n' > "$OKH_ADB_DIR/zygisksu/denylist_policy"
printf 'OLD-KEYBOX\n' > "$OKH_ADB_DIR/tricky_store/keybox.xml"
printf 'enabled=1\nsource=custom\ncustom_url=https://example.invalid/k\ninterval_hours=6\ninstalled_sha256=keepme\n' > "$OKH_ADB_DIR/tricky_store/keybox_update.conf"
printf 'OLD-PIF-PROP\n' > "$OKH_ADB_DIR/pif.prop"
printf 'OLD-FUSE-SNAPSHOT\n' > "$MEDIADE"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "J update-mode installer exits 0"; else fail "J rc=$INSTALL_RC"; tail -n 35 "$TMP/install.out"; fi
EXPECTED_J="01-zygisksu.zip 02-hma_oss_zygisk.zip 04-playintegrityfix.zip 05-tricky_store.zip android14-6.1_pathmask-ksu.zip 07-zygisk_fusehide.zip 10-tee_auto_toolbox.zip 08-nomount.zip "
if [ "$(ksud_sequence)" = "$EXPECTED_J" ]; then pass "J updates installed members including Zygisk FuseHide and ToolBox"; else fail "J order: $(ksud_sequence)"; fi
expect_file "J Zygisk FuseHide payload updated normally" "$OKH_ADB_DIR/modules_update/zygisk_fusehide/module.prop"
expect_no_file "J legacy standalone Printx_Rubbish removed after embedding" "$OKH_ADB_DIR/modules/Printx_Rubbish"
expect_file "J obsolete fgetpriority automatically marked for removal" "$OKH_ADB_DIR/modules/fgetpriority/remove"
expect_grep "J selection records fgetpriority retirement" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_FGETPRIORITY_MARKED=1$'
expect_value "J FuseHide active files untouched" "$OKH_ADB_DIR/modules/zygisk_fusehide/old_version_marker" "old-fusehide-version"
expect_grep "J selection install mode update" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^INSTALL_MODE=update$'
expect_grep "J selection UPDATE_MODE=1" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_MODE=1$'
expect_grep "J selection Zygisk FuseHide update action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_FUSEHIDE=1$'
expect_grep "J selection no LSPosed FuseHide detected" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^FUSEHIDE_LSP_DETECTED=0$'
expect_grep "J selection marks legacy split modules for cleanup" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_SPLIT_MODULES_PRESENT=1$'
expect_grep "J selection ToolBox update action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_TOOLBOX=1$'
expect_grep "J selection records no ToolBox config writes" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEE_TOOLBOX_CONFIG_WRITES=0$'
expect_file "J installed ToolBox package updated" "$OKH_ADB_DIR/modules_update/TEE_Auto-ToolBox/module.prop"
expect_no_file "J OneStepHidden writes no ToolBox config during update" "$OKH_ADB_DIR/TEE_Auto-ToolBox/var/tricky-store.toml"
expect_grep "J selection PIF update action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PIF_REQUIRED=1$'
expect_grep "J selection TEESim update action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEESIM_REQUIRED=1$'
expect_grep "J selection PathMask update action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_REQUIRED=1$'
expect_grep "J selection mount update action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_MOUNT=1$'
expect_grep "J selection keeps installed NoMount" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MOUNT_SELECTION=nomount$'
expect_file "J update_only marker" "$OKH_ADB_DIR/onekeyhidden/update_only"
expect_no_file "J attestation_skipped absent" "$OKH_ADB_DIR/onekeyhidden/attestation_skipped"
expect_value "J ZN memory_type config untouched" "$OKH_ADB_DIR/zygisksu/memory_type" "OLD-ZN-MEMORY"
expect_value "J ZN denylist_enforce forced off even in update mode" "$OKH_ADB_DIR/zygisksu/denylist_enforce" "0"
expect_value "J ZN denylist_policy forced off even in update mode" "$OKH_ADB_DIR/zygisksu/denylist_policy" "0"
expect_grep "J selection records forced denylist off in update mode" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^ZYGISK_DENYLIST_FORCE=disabled$'
expect_value "J keybox untouched" "$OKH_ADB_DIR/tricky_store/keybox.xml" "OLD-KEYBOX"
expect_grep "J TEESimulator boot keybox autoupdate forced OFF in update mode" "$OKH_ADB_DIR/tricky_store/keybox_update.conf" '^enabled=0$'
expect_grep "J keybox_update custom URL preserved" "$OKH_ADB_DIR/tricky_store/keybox_update.conf" '^custom_url=https://example\.invalid/k$'
expect_grep "J keybox_update interval preserved" "$OKH_ADB_DIR/tricky_store/keybox_update.conf" '^interval_hours=6$'
expect_grep "J keybox_update installed hash preserved" "$OKH_ADB_DIR/tricky_store/keybox_update.conf" '^installed_sha256=keepme$'
expect_grep "J selection records keybox autoupdate disabled" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEESIM_KEYBOX_AUTOUPDATE=disabled$'
expect_value "J pif.prop untouched" "$OKH_ADB_DIR/pif.prop" "OLD-PIF-PROP"
expect_value "J FuseHide snapshot untouched" "$MEDIADE" "OLD-FUSE-SNAPSHOT"
expect_value "J pif_configured preserved" "$OKH_ADB_DIR/onekeyhidden/pif_configured" "old-pif-config"
expect_value "J fusehide_configured preserved" "$OKH_ADB_DIR/onekeyhidden/fusehide_configured" "old-fuse-config"
expect_value "J pif.log preserved" "$OKH_ADB_DIR/onekeyhidden/pif.log" "old-pif-log"
expect_grep "J install.complete refreshed" "$OKH_ADB_DIR/onekeyhidden/install.complete" '^completed='
bash "$STAGE/service.sh" >> "$TMP/install.out" 2>&1
expect_value "J service does not rerun PIF in update mode" "$OKH_ADB_DIR/onekeyhidden/pif.log" "old-pif-log"
bash "$STAGE/post-fs-data.sh" >> "$TMP/install.out" 2>&1
expect_value "J post-fs-data does not rewrite FuseHide in update mode" "$MEDIADE" "OLD-FUSE-SNAPSHOT"

echo "== Scenario K: update mode preserves disabled state/old mount variant; vendor rules still skip PathMask =="
reset_fixture Xiaomi Redmi 15 '6.6.30-android15-8-gdeadbeef' Qualcomm kalama kalama unlocked unlocked
install_baseline_active
: > "$OKH_ADB_DIR/modules/hma-uidfake/disable"
add_active_module playintegrityfix "Play Integrity Fix [INJECT]"
add_active_module tricky_store "TEESimulator-RS_MapleSU"
add_active_module pathmask "PathMask 路径遮罩"
add_active_module zygisk_fusehide "Zygisk - FuseHide"
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
add_active_module hybrid_mount "Hybrid Mount"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "K update-mode installer exits 0"; else fail "K rc=$INSTALL_RC"; tail -n 40 "$TMP/install.out"; fi
EXPECTED_K="01-zygisksu.zip 02-hma_oss_zygisk.zip 04-playintegrityfix.zip 05-tricky_store.zip 07-zygisk_fusehide.zip 10-tee_auto_toolbox.zip 09-hybrid_mount.zip "
if [ "$(ksud_sequence)" = "$EXPECTED_K" ]; then pass "K updates installed modules including Zygisk FuseHide and ToolBox, skips Xiaomi PathMask"; else fail "K order: $(ksud_sequence)"; fi
expect_file "K disabled hma-uidfake remains disabled after update" "$OKH_ADB_DIR/modules/hma-uidfake/disable"
expect_grep "K vendor gate kept off" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^SOTER_ENABLED=0$'
expect_grep "K PIF still updated despite vendor" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PIF_REQUIRED=1$'
expect_grep "K TEESim still updated despite vendor" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEESIM_REQUIRED=1$'
expect_grep "K PathMask skipped for Xiaomi" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_REQUIRED=0$'
expect_grep "K selection marks legacy split modules for cleanup" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_SPLIT_MODULES_PRESENT=1$'
expect_grep "K ToolBox is installed in update mode for older environments" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_TOOLBOX=1$'
expect_grep "K installed old HybridMount variant updated" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MOUNT_SELECTION=hybrid_mount$'
expect_grep "K fresh default would have been NoMount" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MOUNT_DEFAULT_SELECTION=nomount$'
expect_no_file "K no new NoMount installed" "$OKH_ADB_DIR/modules_update/nomount"
expect_file "K newly added ToolBox is staged in update mode" "$OKH_ADB_DIR/modules_update/TEE_Auto-ToolBox/module.prop"
expect_no_file "K PathMask payload not updated" "$OKH_ADB_DIR/modules_update/pathmask"
expect_file "K Zygisk FuseHide payload updated" "$OKH_ADB_DIR/modules_update/zygisk_fusehide/module.prop"
expect_grep "K selection Zygisk FuseHide update action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_FUSEHIDE=1$'
expect_no_file "K no keybox written in update mode" "$OKH_ADB_DIR/tricky_store/keybox.xml"
expect_grep "K TEESimulator boot keybox autoupdate OFF despite update mode" "$OKH_ADB_DIR/tricky_store/keybox_update.conf" '^enabled=0$'
expect_no_file "K no Soter forge written in update mode" "$OKH_ADB_DIR/tricky_store/soter_forge"
expect_no_file "K no pif.prop written in update mode" "$OKH_ADB_DIR/pif.prop"
expect_no_file "K legacy Printx standalone removed" "$OKH_ADB_DIR/modules/Printx_Rubbish"
expect_file "K HybridMount update staged" "$OKH_ADB_DIR/modules_update/hybrid_mount/module.prop"

echo "== Scenario L: update mode + fake-relock guard -> do not update installed TEESim/PIF/PathMask =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef' Qualcomm kalama kalama locked locked
install_baseline_active
add_active_module playintegrityfix "Play Integrity Fix [INJECT]"
add_active_module tricky_store "TEESimulator-RS_MapleSU"
add_active_module pathmask "PathMask 路径遮罩"
add_active_module zygisk_fusehide "Zygisk - FuseHide"
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
add_active_module nomount "NoMount"
add_active_module TEE_Auto-ToolBox "TEE Auto ToolBox"
mkdir -p "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp"
: > "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign"
: > "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.pending"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "L update-mode BL guard installer exits 0"; else fail "L rc=$INSTALL_RC"; tail -n 40 "$TMP/install.out"; fi
EXPECTED_L="01-zygisksu.zip 02-hma_oss_zygisk.zip 07-zygisk_fusehide.zip 08-nomount.zip "
if [ "$(ksud_sequence)" = "$EXPECTED_L" ]; then pass "L updates baseline/FuseHide/mount under BL guard, skips TEE Auto"; else fail "L order: $(ksud_sequence)"; fi
expect_no_file "L installed PIF not updated under BL guard" "$OKH_ADB_DIR/modules_update/playintegrityfix"
expect_no_file "L installed TEESim not updated under BL guard" "$OKH_ADB_DIR/modules_update/tricky_store"
expect_no_file "L installed PathMask not updated under BL guard" "$OKH_ADB_DIR/modules_update/pathmask"
expect_no_file "L installed TEE_Auto-ToolBox not updated under BL guard" "$OKH_ADB_DIR/modules_update/TEE_Auto-ToolBox"
expect_grep "L selection skips TEE Auto update under BL guard" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_TOOLBOX=0$'
expect_no_file "L TEE Auto auto_sign live flag disabled" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign"
expect_no_file "L TEE Auto pending keybox disabled" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.pending"
expect_file "L TEE Auto auto_sign saved with disabled suffix" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.disabled-by-onekeyhidden"
expect_file "L TEE Auto pending state saved with disabled suffix" "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign.pending.disabled-by-onekeyhidden"
expect_file "L Zygisk FuseHide updated normally under BL guard" "$OKH_ADB_DIR/modules_update/zygisk_fusehide/module.prop"
expect_file "L baseline ZN updated" "$OKH_ADB_DIR/modules_update/zygisksu/module.prop"
expect_no_file "L legacy Printx standalone removed" "$OKH_ADB_DIR/modules/Printx_Rubbish"
expect_file "L mount updated" "$OKH_ADB_DIR/modules_update/nomount/module.prop"
expect_grep "L PIF/TEESim not classified as dedicated BL hiders" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^BL_HIDING_MODULE=none$'
expect_grep "L BL guard active in update mode" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^SKIP_ATTESTATION=1$'
expect_grep "L PIF update skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PIF_REQUIRED=0$'
expect_grep "L TEESim update skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TEESIM_REQUIRED=0$'
expect_grep "L PathMask update skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_REQUIRED=0$'
expect_grep "L active PIF remains old fixture version" "$OKH_ADB_DIR/modules/playintegrityfix/module.prop" '^version=v1\.0\.0$'
expect_grep "L active TEESim remains old fixture version" "$OKH_ADB_DIR/modules/tricky_store/module.prop" '^version=v1\.0\.0$'
expect_grep "L active PathMask remains old fixture version" "$OKH_ADB_DIR/modules/pathmask/module.prop" '^version=v1\.0\.0$'
expect_file "L update_only marker" "$OKH_ADB_DIR/onekeyhidden/update_only"
expect_file "L attestation_skipped marker" "$OKH_ADB_DIR/onekeyhidden/attestation_skipped"
expect_no_file "L no keybox written" "$OKH_ADB_DIR/tricky_store/keybox.xml"
expect_no_file "L TEESimulator keybox autoupdate config untouched under BL guard" "$OKH_ADB_DIR/tricky_store/keybox_update.conf"
expect_no_file "L no pif.prop written" "$OKH_ADB_DIR/pif.prop"
bash "$STAGE/service.sh" >> "$TMP/install.out" 2>&1
expect_no_file "L no PIF worker log" "$OKH_ADB_DIR/onekeyhidden/pif.log"

echo "== Scenario M: update mode never fails on unsupported KMI when PathMask is not installed =="
reset_fixture samsung samsung 16 '6.1.75-android16-2-gdeadbeef'
install_baseline_active
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "M baseline-only update succeeds even without matching KMI payload"; else fail "M rc=$INSTALL_RC"; tail -n 30 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "01-zygisksu.zip 02-hma_oss_zygisk.zip 10-tee_auto_toolbox.zip " ]; then pass "M updates installed members triggered by Printx plus ToolBox, skipping unsupported fgetpriority KMI"; else fail "M order: $(ksud_sequence)"; fi
expect_grep "M update mode selected" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_MODE=1$'
expect_grep "M PathMask action not required" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_REQUIRED=0$'
expect_no_grep "M no KMI fatal in output" "$TMP/install.out" '没有匹配 KMI'
expect_file "M update_only marker" "$OKH_ADB_DIR/onekeyhidden/update_only"

echo "== Scenario N: installed PathMask with no matching KMI payload is kept, update continues =="
reset_fixture samsung samsung 16 '6.1.75-android16-2-gdeadbeef'
install_baseline_active
add_active_module pathmask "PathMask 路径遮罩"
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "N update succeeds when PathMask KMI payload is unavailable"; else fail "N rc=$INSTALL_RC"; tail -n 30 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "01-zygisksu.zip 02-hma_oss_zygisk.zip 10-tee_auto_toolbox.zip " ]; then pass "N skips unavailable PathMask and unsupported fgetpriority KMI, then updates Printx-triggered members plus ToolBox"; else fail "N order: $(ksud_sequence)"; fi
expect_grep "N warning explains unavailable KMI payload" "$TMP/install.out" '当前更新包不含本机匹配 KMI 的 PathMask 载荷'
expect_grep "N PathMask action turned off" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_REQUIRED=0$'
expect_grep "N installed PathMask remains old fixture version" "$OKH_ADB_DIR/modules/pathmask/module.prop" '^version=v1\.0\.0$'
expect_no_file "N PathMask not staged for update" "$OKH_ADB_DIR/modules_update/pathmask"

echo "== Scenario O: package version below GitHub latest -> open releases/latest and refuse =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
set_latest_release 'v9.9.9'
mkdir -p "$OKH_ADB_DIR/onekeyhidden"
printf 'keep-before-rejected-install\n' > "$OKH_ADB_DIR/onekeyhidden/fusehide_configured"
run_install
if [ "$INSTALL_RC" -ne 0 ]; then pass "O old package rejected with nonzero exit"; else fail "O old package unexpectedly installed"; fi
if [ -z "$(sed -n 's/^ksud install //p' "$MOCK_LOG")" ]; then pass "O no child module changed before rejection"; else fail "O child install occurred: $(ksud_sequence)"; fi
expect_grep "O output explains package is below GitHub latest" "$TMP/install.out" '低于 GitHub 最新 Release v9\.9\.9'
expect_grep "O opens GitHub releases/latest in browser" "$MOCK_LOG" '^am start -a android\.intent\.action\.VIEW -d https://github\.com/JiejueAwA/OneStepHidden/releases/latest$'
expect_value "O existing state marker untouched by rejected install" "$OKH_ADB_DIR/onekeyhidden/fusehide_configured" "keep-before-rejected-install"
expect_no_file "O no install.complete written" "$OKH_ADB_DIR/onekeyhidden/install.complete"
expect_no_file "O no update_only written" "$OKH_ADB_DIR/onekeyhidden/update_only"
expect_no_file "O rejected install writes no TEESimulator keybox autoupdate config" "$OKH_ADB_DIR/tricky_store/keybox_update.conf"

echo "== Scenario Q: fresh install with NyaZygisk (id zygisksu) + ReZygisk -> mark remove then install ZN =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
add_active_module zygisksu "NyaZygisk"
add_active_module rezygisk "ReZygisk"
add_active_module zygisk_shamiko "Shamiko"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "Q installation continues after marking conflicting Zygisk modules"; else fail "Q rc=$INSTALL_RC"; tail -n 40 "$TMP/install.out"; fi
expect_file "Q ReZygisk remove marker retained for next boot" "$OKH_ADB_DIR/modules/rezygisk/remove"
expect_grep "Q ksud saw NyaZygisk remove marker before ZN install" "$MOCK_LOG" '^ksud saw remove marker for zygisksu$'
expect_grep "Q NyaZygisk zygisksu slot is replaced by real Zygisk Next" "$OKH_ADB_DIR/modules/zygisksu/module.prop" '^name=Zygisk Next$'
expect_no_file "Q NyaZygisk remove marker consumed by ZN install" "$OKH_ADB_DIR/modules/zygisksu/remove"
expect_no_grep "Q normal Shamiko is not marked for removal" "$MOCK_LOG" '^ksud saw remove marker for zygisk_shamiko$'
expect_no_file "Q Shamiko remove marker not created" "$OKH_ADB_DIR/modules/zygisk_shamiko/remove"
expect_grep "Q selection records ReZygisk slot" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^CONFLICT_ZYGISK_MODULES=.*rezygisk'
expect_grep "Q selection records NyaZygisk zygisksu slot" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^CONFLICT_ZYGISK_MODULES=.*zygisksu'
if [ "$(ksud_sequence)" = "$EXPECTED_A" ]; then pass "Q full fresh install order still succeeds"; else fail "Q order: $(ksud_sequence)"; fi

echo "== Scenario R: update mode marks ReZygisk; failed online version lookup warns and continues =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
install_baseline_active
add_active_module rezygisk "ReZygisk"
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
printf '{}\n' > "$OKH_LATEST_RELEASE_FILE"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "R lookup failure does not block offline update"; else fail "R rc=$INSTALL_RC"; tail -n 35 "$TMP/install.out"; fi
expect_grep "R output warns version gate was skipped" "$TMP/install.out" '跳过版本门禁'
expect_file "R ReZygisk marked for removal before update" "$OKH_ADB_DIR/modules/rezygisk/remove"
expect_grep "R selection records ReZygisk conflict" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^CONFLICT_ZYGISK_MODULES=rezygisk$'
if [ "$(ksud_sequence)" = "01-zygisksu.zip 02-hma_oss_zygisk.zip 10-tee_auto_toolbox.zip " ]; then pass "R update continues for installed baseline plus Printx and ToolBox"; else fail "R order: $(ksud_sequence)"; fi

HEX8='[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'

echo "== Scenario S: MT Manager absent + Volume Up -> download, verify SHA, install, configure MT2 =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
export OKH_VOLUME_TEST_KEY=up
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "S MT install/configure succeeds"; else fail "S rc=$INSTALL_RC"; tail -n 45 "$TMP/install.out"; fi
expect_grep "S output asks whether to auto-install MT Manager" "$TMP/install.out" '是否自动安装 MT 管理器并配置 MT2 目录'
expect_grep "S output says default edition downloads APK" "$TMP/install.out" '默认版未内置 APK，正在从 MT 官网下载'
expect_grep "S default edition downloads to temporary APK" "$MOCK_LOG" '^curl -o .*MT2\.26\.13\.download\.apk$'
expect_grep "S verified APK is installed with pm" "$MOCK_LOG" '^pm install -r .*MT2\.26\.13\.download\.apk$'
expect_grep "S MT is stopped before editing preferences" "$MOCK_LOG" '^am force-stop bin\.mt\.plus$'
MPREFS="$OKH_MT_APP_DATA_ROOT/bin.mt.plus/shared_prefs/bin.mt.plus_preferences.xml"
expect_file "S MT default preferences written" "$MPREFS"
expect_grep "S default prefs store random /sdcard/<id>-MT as mt2_path" "$MPREFS" "<string name=\"mt2_path\">/sdcard/$HEX8-MT</string>"
expect_grep "S selection MT was absent before install" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_FOUND=0$'
expect_grep "S selection chosen install-and-configure action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_ACTION=install-configure$'
expect_grep "S selection MT result configured" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_RESULT=configured$'
expect_grep "S selection records new MT2 path" "$OKH_ADB_DIR/onekeyhidden/selection.env" "^MT2_PATH=/sdcard/$HEX8-MT$"
if ls -d "$OKH_MT_SDCARD_ROOT"/*-MT >/dev/null 2>&1; then pass "S new random MT2 directory created under sdcard"; else fail "S MT2 directory missing"; fi

echo "== Scenario T: MT Manager already installed + Volume Up -> only reconfigure mt2_path =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
export OKH_VOLUME_TEST_KEY=up
printf 'bin.mt.plus\n' > "$MOCK_MT_PACKAGES"
TMPREFSDIR="$OKH_MT_APP_DATA_ROOT/bin.mt.plus/shared_prefs"
mkdir -p "$TMPREFSDIR"
cat > "$TMPREFSDIR/bin.mt.plus_preferences.xml" <<'EOF'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <boolean name="keep_me" value="true" />
    <string name="mt2_path">/sdcard/MT2</string>
    <string name="other_pref">keep-value</string>
</map>
EOF
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "T configure-existing succeeds"; else fail "T rc=$INSTALL_RC"; tail -n 45 "$TMP/install.out"; fi
expect_grep "T output recognizes existing MT Manager" "$TMP/install.out" '检测到已安装 MT 管理器：bin\.mt\.plus'
expect_grep "T output asks only whether to reconfigure path" "$TMP/install.out" '是否重新配置 MT2 目录'
expect_no_grep "T existing MT is not reinstalled" "$MOCK_LOG" '^pm install '
expect_no_grep "T existing MT does not trigger APK download" "$MOCK_LOG" '^curl '
expect_grep "T MT is force-stopped before pref edit" "$MOCK_LOG" '^am force-stop bin\.mt\.plus$'
MPREFS="$OKH_MT_APP_DATA_ROOT/bin.mt.plus/shared_prefs/bin.mt.plus_preferences.xml"
expect_grep "T existing mt2_path replaced with random /sdcard/<id>-MT" "$MPREFS" "<string name=\"mt2_path\">/sdcard/$HEX8-MT</string>"
expect_no_grep "T old /sdcard/MT2 path is gone" "$MPREFS" '<string name="mt2_path">/sdcard/MT2</string>'
expect_grep "T unrelated boolean preference preserved" "$MPREFS" '<boolean name="keep_me" value="true" />'
expect_grep "T unrelated string preference preserved" "$MPREFS" '<string name="other_pref">keep-value</string>'
expect_grep "T selection recognized existing MT package" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_FOUND=1$'
expect_grep "T selection records configure action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_ACTION=configure$'
expect_grep "T selection MT result configured" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_RESULT=configured$'

echo "== Scenario U: MT Manager already installed + Volume Down -> keep existing path =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
export OKH_VOLUME_TEST_KEY=down
printf 'bin.mt.plus\n' > "$MOCK_MT_PACKAGES"
TMPREFSDIR="$OKH_MT_APP_DATA_ROOT/bin.mt.plus/shared_prefs"
mkdir -p "$TMPREFSDIR"
cat > "$TMPREFSDIR/bin.mt.plus_preferences.xml" <<'EOF'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <string name="mt2_path">/sdcard/MT2</string>
</map>
EOF
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "U declining existing MT config succeeds"; else fail "U rc=$INSTALL_RC"; tail -n 35 "$TMP/install.out"; fi
expect_grep "U output recognizes existing MT Manager before asking" "$TMP/install.out" '检测到已安装 MT 管理器：bin\.mt\.plus'
expect_grep "U old MT2 path remains untouched" "$TMPREFSDIR/bin.mt.plus_preferences.xml" '<string name="mt2_path">/sdcard/MT2</string>'
expect_grep "U selection records existing MT found" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_FOUND=1$'
expect_grep "U selection MT choice no" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_CHOICE=no$'
expect_grep "U selection action skip" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_ACTION=skip$'
expect_grep "U selection MT result skipped" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_RESULT=skipped$'
expect_no_grep "U declining does not force-stop MT" "$MOCK_LOG" '^am force-stop '
expect_no_grep "U declining does not install MT" "$MOCK_LOG" '^pm install '

echo "== Scenario V: withMT bundled APK + Volume Up -> install offline from package =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
export OKH_VOLUME_TEST_KEY=up
rm -rf "$STAGE/mt"
cp -a "$ROOT/mt" "$STAGE/mt"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "V withMT bundled install/configure succeeds"; else fail "V rc=$INSTALL_RC"; tail -n 45 "$TMP/install.out"; fi
expect_grep "V output uses bundled withMT APK" "$TMP/install.out" '使用 withMT 内置版 APK'
expect_no_grep "V bundled variant does not download APK" "$MOCK_LOG" '^curl '
expect_grep "V bundled variant still installs verified APK via pm" "$MOCK_LOG" '^pm install -r '
expect_grep "V bundled variant configures MT2 pref" "$OKH_MT_APP_DATA_ROOT/bin.mt.plus/shared_prefs/bin.mt.plus_preferences.xml" "<string name=\"mt2_path\">/sdcard/$HEX8-MT</string>"
expect_grep "V selection MT result configured" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_RESULT=configured$'
rm -rf "$STAGE/mt"

echo "== Scenario W: update mode + enabled LSPosed FuseHide -> install Zygisk, disable LSPosed, reconfigure =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
install_baseline_active
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
export MOCK_LSP_ENABLED=1
mkdir -p "$(dirname "$MEDIADE")"
printf 'OLD-LSP-SNAPSHOT\n' > "$MEDIADE"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "W LSPosed-to-Zygisk migration exits 0"; else fail "W rc=$INSTALL_RC"; tail -n 50 "$TMP/install.out"; fi
EXPECTED_W="01-zygisksu.zip 02-hma_oss_zygisk.zip 07-zygisk_fusehide.zip 10-tee_auto_toolbox.zip "
if [ "$(ksud_sequence)" = "$EXPECTED_W" ]; then pass "W LSPosed-only install gets Zygisk FuseHide in update mode"; else fail "W order: $(ksud_sequence)"; fi
expect_grep "W output detects LSPosed FuseHide" "$TMP/install.out" '检测到 LSPosed 版 FuseHide'
expect_file "W Zygisk FuseHide staged for install" "$OKH_ADB_DIR/modules_update/zygisk_fusehide/module.prop"
expect_grep "W LSPosed modules table disable issued" "$MOCK_LOG" '^sqlite3 lsp_disable modules$'
expect_grep "W LSPosed modules_state table disable issued" "$MOCK_LOG" '^sqlite3 lsp_disable modules_state$'
expect_file "W LSPosed module marked disabled" "$MOCK_LSP_DISABLED_FILE"
expect_grep "W selection detects LSPosed FuseHide" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^FUSEHIDE_LSP_DETECTED=1$'
expect_grep "W selection chooses FuseHide install in update mode" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_FUSEHIDE=1$'
expect_grep "W selection LSPosed module disabled" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^FUSEHIDE_LSP_DISABLED=1$'
expect_grep "W selection FuseHide reconfigured" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^FUSEHIDE_RECONFIGURED=1$'
expect_file "W FuseHide configured marker refreshed" "$OKH_ADB_DIR/onekeyhidden/fusehide_configured"
expect_no_file "W no pending reconfigure marker after immediate success" "$OKH_ADB_DIR/onekeyhidden/fusehide_reconfigure"
if cmp -s "$STAGE/assets/fusehide_hide_config_snapshot.xml" "$MEDIADE"; then pass "W FuseHide snapshot rewritten during migration"; else fail "W FuseHide snapshot not rewritten"; fi
expect_file "W FuseHide app prefs rewritten during migration" "$APPPREFS"
expect_grep "W FuseHide app config contains enabled switch" "$APPPREFS" 'name="enable_hide_all_root_entries" value="true"'
expect_file "W update_only marker still present for PIF skip" "$OKH_ADB_DIR/onekeyhidden/update_only"

echo "== Scenario X: LSPosed FuseHide + auto-disabled Zygisk FuseHide -> overwrite, re-enable Zygisk, clear arbitration flags =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
install_baseline_active
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
add_active_module zygisk_fusehide "Zygisk - FuseHide"
: > "$OKH_ADB_DIR/modules/zygisk_fusehide/disable"
: > "$OKH_ADB_DIR/modules/zygisk_fusehide/lsp_scope_enabled"
export MOCK_LSP_ENABLED=1
mkdir -p "$(dirname "$MEDIADE")"
printf 'OLD-LSP-SNAPSHOT\n' > "$MEDIADE"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "X dual-backend migration exits 0"; else fail "X rc=$INSTALL_RC"; tail -n 50 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "$EXPECTED_W" ]; then pass "X updates existing Zygisk FuseHide while disabling LSPosed backend"; else fail "X order: $(ksud_sequence)"; fi
expect_file "X Zygisk FuseHide package updated" "$OKH_ADB_DIR/modules_update/zygisk_fusehide/module.prop"
expect_no_file "X auto-disable marker removed so Zygisk FuseHide is enabled" "$OKH_ADB_DIR/modules/zygisk_fusehide/disable"
expect_no_file "X active LSP arbitration flag removed" "$OKH_ADB_DIR/modules/zygisk_fusehide/lsp_scope_enabled"
expect_no_file "X staged LSP arbitration flag removed" "$OKH_ADB_DIR/modules_update/zygisk_fusehide/lsp_scope_enabled"
expect_file "X LSPosed module disabled in database mock" "$MOCK_LSP_DISABLED_FILE"
expect_grep "X selection reports LSPosed disabled" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^FUSEHIDE_LSP_DISABLED=1$'
expect_grep "X selection reports FuseHide reconfigured" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^FUSEHIDE_RECONFIGURED=1$'
if cmp -s "$STAGE/assets/fusehide_hide_config_snapshot.xml" "$MEDIADE"; then pass "X FuseHide snapshot rewritten during dual-backend migration"; else fail "X FuseHide snapshot not rewritten"; fi

echo "== Scenario Y: Printx alone triggers update mode; low kernel removes HMA UID Fake; legacy teesim cleanup =="
reset_fixture samsung samsung 12 '5.9.99-custom'
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
add_active_module hma-uidfake "HMA UID Fake"
add_active_module teesim "TEESimulator"
add_active_module fuckgetpriority "Kill UID Seccomp"
mkdir -p "$OKH_ADB_DIR/teesim/subdir"
printf 'legacy-teesim-data\n' > "$OKH_ADB_DIR/teesim/subdir/state.txt"
mkdir -p "$OKH_ADB_DIR/fuckgetpriority/subdir"
printf 'legacy-uid-seccomp-data\n' > "$OKH_ADB_DIR/fuckgetpriority/subdir/state.txt"
mkdir -p "$OKH_ADB_DIR/modules_update/teesim"
printf 'staged-teesim\n' > "$OKH_ADB_DIR/modules_update/teesim/staged.txt"
mkdir -p "$OKH_ADB_DIR/modules_update/fuckgetpriority"
printf 'staged-uid-seccomp\n' > "$OKH_ADB_DIR/modules_update/fuckgetpriority/staged.txt"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "Y low-kernel Printx-only update and teesim cleanup exits 0"; else fail "Y rc=$INSTALL_RC"; tail -n 50 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "10-tee_auto_toolbox.zip " ]; then pass "Y legacy Printx_Rubbish alone marks update mode while missing baseline modules stay absent"; else fail "Y order: $(ksud_sequence)"; fi
expect_grep "Y selection update mode triggered by Printx alone" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^INSTALL_MODE=update$'
expect_file "Y update_only marker from Printx-only setup" "$OKH_ADB_DIR/onekeyhidden/update_only"
expect_grep "Y legacy teesim data directory removed" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_TEESIM_DATA_REMOVED=1$'
expect_grep "Y JingMatrix teesim module marked for removal" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_TEESIM_MODULE_MARKED=1$'
expect_no_file "Y /data/adb/teesim deleted recursively" "$OKH_ADB_DIR/teesim"
expect_file "Y active teesim module has remove marker" "$OKH_ADB_DIR/modules/teesim/remove"
expect_file "Y staged teesim update dir also marked remove" "$OKH_ADB_DIR/modules_update/teesim/remove"
expect_grep "Y Kill UID Seccomp data directory removed" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_UID_SECCOMP_DATA_REMOVED=1$'
expect_grep "Y Kill UID Seccomp module marked for removal" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_UID_SECCOMP_MODULE_MARKED=1$'
expect_no_file "Y /data/adb/fuckgetpriority deleted recursively" "$OKH_ADB_DIR/fuckgetpriority"
expect_file "Y active Kill UID Seccomp module has remove marker" "$OKH_ADB_DIR/modules/fuckgetpriority/remove"
expect_file "Y staged Kill UID Seccomp update dir also marked remove" "$OKH_ADB_DIR/modules_update/fuckgetpriority/remove"
expect_grep "Y output reports Kill UID Seccomp cleanup" "$TMP/install.out" '检测到 Kill UID Seccomp（fuckgetpriority），已标记卸载'
expect_grep "Y old HMA UID Fake removal recorded" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_HMA_UIDFAKE_MARKED=1$'
expect_file "Y existing HMA UID Fake marked remove in update mode without asking" "$OKH_ADB_DIR/modules/hma-uidfake/remove"
expect_no_file "Y HMA UID Fake not staged for update" "$OKH_ADB_DIR/modules_update/hma-uidfake"
expect_grep "Y low-kernel fgetpriority unsupported" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^TOSYA_SUPPORTED=0$'
expect_grep "Y embedded Tosya marks unsupported KMI" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^EMBEDDED_TOSYA=0$'
expect_file "Y I/O Hide stays embedded" "$STAGE/zygisk/arm64-v8a.so"
expect_grep "Y output explains embedded Tosya KMI skip" "$TMP/install.out" 'Tosya.*没有匹配的内核模块'
expect_no_file "Y legacy Printx standalone removed after embedding" "$OKH_ADB_DIR/modules/Printx_Rubbish"
expect_no_grep "Y no stale HMA FakeUID low-KMI warning" "$TMP/install.out" '当前内核KMI过低'
expect_grep "Y output reports legacy teesim cleanup" "$TMP/install.out" '检测到 JingMatrix TEESimulator（teesim），已标记卸载'

echo "== Scenario Z: fake-relock with mistakenly installed skipped modules -> volume-up confirms removal =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef' Qualcomm kalama kalama locked locked
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
add_active_module playintegrityfix "Play Integrity Fix [INJECT]"
add_active_module tricky_store "TEESimulator-RS_MapleSU"
add_active_module pathmask "PathMask 路径遮罩"
add_active_module TEE_Auto-ToolBox "TEE Auto ToolBox"
mkdir -p "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp"
: > "$OKH_ADB_DIR/TEE_Auto-ToolBox/rkp/auto_sign"
export OKH_GUARD_REMOVE_TEST_KEY=up
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "Z guard cleanup confirmation path exits 0"; else fail "Z rc=$INSTALL_RC"; tail -n 50 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "" ]; then pass "Z guard still skips forbidden modules, adds the two HMA replacements and updates Printx"; else fail "Z order: $(ksud_sequence)"; fi
expect_grep "Z output asks whether to clear mistakenly installed guard-unneeded modules" "$TMP/install.out" '检测到您错误的安装到了伪回锁不需要的模块，是否清除？'
expect_grep "Z output shows volume-up yes and volume-down no" "$TMP/install.out" '音量加 = 是（标记卸载这些模块）'
expect_grep "Z selection records installed guard-unneeded modules" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^GUARD_UNNEEDED_MODULES=.*playintegrityfix.*tricky_store.*pathmask.*TEE_Auto-ToolBox'
expect_grep "Z selection records user confirmed removal" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^GUARD_UNNEEDED_REMOVE=1$'
expect_file "Z PIF marked remove after confirmation" "$OKH_ADB_DIR/modules/playintegrityfix/remove"
expect_file "Z TEESimulator-RS marked remove after confirmation" "$OKH_ADB_DIR/modules/tricky_store/remove"
expect_file "Z PathMask marked remove after confirmation" "$OKH_ADB_DIR/modules/pathmask/remove"
expect_file "Z TEE_Auto-ToolBox marked remove after confirmation" "$OKH_ADB_DIR/modules/TEE_Auto-ToolBox/remove"
expect_no_file "Z guard still does not stage a PIF update" "$OKH_ADB_DIR/modules_update/playintegrityfix"
expect_no_file "Z guard still does not stage a TEESimulator update" "$OKH_ADB_DIR/modules_update/tricky_store"
expect_no_file "Z guard still does not stage a PathMask update" "$OKH_ADB_DIR/modules_update/pathmask"
expect_no_file "Z guard still does not stage a TEE Auto update" "$OKH_ADB_DIR/modules_update/TEE_Auto-ToolBox"

echo "== Scenario AA: update mode + no FuseHide -> volume-up confirms fresh Zygisk FuseHide install =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
export OKH_FUSEHIDE_INSTALL_TEST_KEY=up
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "AA manual FuseHide install in update mode exits 0"; else fail "AA rc=$INSTALL_RC"; tail -n 50 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "07-zygisk_fusehide.zip 10-tee_auto_toolbox.zip " ]; then pass "AA confirmed FuseHide install is added to update sequence with HMA replacements, Printx and ToolBox"; else fail "AA order: $(ksud_sequence)"; fi
expect_grep "AA output asks the requested no-FuseHide question" "$TMP/install.out" '^未检测到零宽修复 是否安装$'
expect_grep "AA output shows volume-up install and volume-down skip" "$TMP/install.out" '音量加 = 安装'
expect_grep "AA selection records FuseHide manual install request" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^FUSEHIDE_INSTALL_REQUESTED=1$'
expect_grep "AA selection records FuseHide update action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_FUSEHIDE=1$'
expect_grep "AA selection no LSPosed FuseHide" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^FUSEHIDE_LSP_DETECTED=0$'
expect_grep "AA selection FuseHide configured" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^FUSEHIDE_RECONFIGURED=1$'
expect_file "AA Zygisk FuseHide staged in update mode" "$OKH_ADB_DIR/modules_update/zygisk_fusehide/module.prop"
expect_file "AA FuseHide snapshot initialized during manual install" "$MEDIADE"
expect_file "AA FuseHide app prefs initialized during manual install" "$APPPREFS"
expect_file "AA FuseHide configured marker written" "$OKH_ADB_DIR/onekeyhidden/fusehide_configured"
expect_no_file "AA no pending FuseHide reconfigure marker" "$OKH_ADB_DIR/onekeyhidden/fusehide_reconfigure"
expect_file "AA update_only retained (PIF autopif still skipped)" "$OKH_ADB_DIR/onekeyhidden/update_only"

echo "== Scenario AB: newer installed PathMask -> confirm rollback, then confirm clear data before rollback =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
install_baseline_active
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
add_active_module pathmask "PathMask 路径遮罩"
printf 'version=2.9.3\nversionCode=63\n' > "$OKH_ADB_DIR/modules/pathmask/module.prop"
mkdir -p "$OKH_ADB_DIR/pathmask"
printf 'pathmask-user-data\n' > "$OKH_ADB_DIR/pathmask/sentinel.txt"
export OKH_PATHMASK_ROLLBACK_TEST_KEY=up
export OKH_PATHMASK_CLEAR_DATA_TEST_KEY=up
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "AB PathMask rollback with data-clear confirmation exits 0"; else fail "AB rc=$INSTALL_RC"; tail -n 60 "$TMP/install.out"; fi
if [ "$(ksud_sequence)" = "01-zygisksu.zip 02-hma_oss_zygisk.zip android14-6.1_pathmask-ksu.zip 10-tee_auto_toolbox.zip " ]; then pass "AB confirmed rollback stages PathMask 2.8.3 along with other update members"; else fail "AB order: $(ksud_sequence)"; fi
expect_grep "AB output asks whether to roll back PathMask" "$TMP/install.out" '检测到已安装 PathMask 2\.9\.3，本包为 2\.8\.3，是否回退？'
expect_grep "AB output asks whether to clear PathMask data after rollback confirmation" "$TMP/install.out" '是否清除 PathMask 数据后回退？'
expect_grep "AB selection records rollback confirmation" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_ROLLBACK=1$'
expect_grep "AB selection records data-clear confirmation" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_CLEAR_DATA=1$'
expect_grep "AB selection records installed PathMask version" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_INSTALLED_VERSION=2\.9\.3$'
expect_grep "AB selection records rolled-back payload version" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^PATHMASK_PAYLOAD_VERSION=2\.8\.3$'
expect_no_file "AB PathMask data directory cleared before rollback" "$OKH_ADB_DIR/pathmask"
expect_grep "AB rolled-back PathMask payload is 2.8.3" "$OKH_ADB_DIR/modules_update/pathmask/module.prop" '^version=2\.8\.3$'

echo "== Scenario AC: installed MT Manager is older than 2.26.13 -> volume-up updates it and reconfigures =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
printf 'bin.mt.plus\n' > "$MOCK_MT_PACKAGES"
export MOCK_MT_VERSION_CODE=26120347
export OKH_VOLUME_TEST_KEY=up
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "AC withMT/default flow for older MT exits 0"; else fail "AC rc=$INSTALL_RC"; tail -n 40 "$TMP/install.out"; fi
expect_grep "AC output reports installed MT is older than bundled 2.26.13" "$TMP/install.out" '检测到已安装 MT 管理器：bin\.mt\.plus（versionCode 26120347，低于本包 2\.26\.13 / 26122081）'
expect_grep "AC output offers updating MT Manager and reconfiguring" "$TMP/install.out" '是否更新 MT 管理器并重新配置 MT2 目录'
expect_grep "AC selection records needs-update" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_NEEDS_UPDATE=1$'
expect_grep "AC selection records installed MT versionCode" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_INSTALLED_VERSION_CODE=26120347$'
expect_grep "AC selection records bundled MT versionCode" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_BUNDLED_VERSION_CODE=26122081$'
expect_grep "AC selection records update-and-configure action" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_ACTION=update-configure$'
expect_grep "AC selection MT result configured after update" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^MT_MANAGER_RESULT=configured$'
expect_grep "AC default package downloads MT 2.26.13 for the update" "$MOCK_LOG" '^curl -o .*MT2\.26\.13\.download\.apk$'
expect_grep "AC updated MT 2.26.13 is installed via pm" "$MOCK_LOG" '^pm install -r --user 0 .*MT2\.26\.13\.download\.apk$'
expect_file "AC MT2 path configured after MT update" "$OKH_MT_APP_DATA_ROOT/bin.mt.plus/shared_prefs/bin.mt.plus_preferences.xml"

echo "== Scenario AD: installed onekeyhidden (without Printx) triggers update mode =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
install_baseline_active
add_active_module onekeyhidden "OneStepHidden"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "AD onekeyhidden-installed update exits 0"; else fail "AD rc=$INSTALL_RC"; tail -n 40 "$TMP/install.out"; fi
expect_grep "AD onekeyhidden installation alone selects update mode" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^UPDATE_MODE=1$'
expect_grep "AD no legacy split modules to clean" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_SPLIT_MODULES_PRESENT=0$'
if [ "$(ksud_sequence)" = "01-zygisksu.zip 02-hma_oss_zygisk.zip 10-tee_auto_toolbox.zip " ]; then pass "AD updates installed members without adding missing ones"; else fail "AD order: $(ksud_sequence)"; fi

echo "== Scenario AE: legacy split Tosya/I/O Hide/Printx directories and old data are deleted =="
reset_fixture samsung samsung 14 '6.1.75-android14-11-gdeadbeef'
add_active_module tosya "Tosya"
add_active_module zygisk_iohide "I/O Hide"
add_active_module Printx_Rubbish "A-循环清理乱拉屎的文件(夹)"
mkdir -p "$OKH_ADB_DIR/modules/tosya/state" "$OKH_ADB_DIR/service.d" "$OKH_USER_ROOT/media/0/Android/PrintX/清理垃圾"
printf 'old-state\n' > "$OKH_ADB_DIR/modules/tosya/state/selected_kmi"
printf 'old-config\n' > "$OKH_ADB_DIR/modules/zygisk_iohide/config.conf"
printf 'old-clean-config\n' > "$OKH_USER_ROOT/media/0/Android/PrintX/清理垃圾/配置文件.conf"
printf 'old-hook\n' > "$OKH_ADB_DIR/service.d/.tosyacleanup.sh"
run_install
if [ "$INSTALL_RC" -eq 0 ]; then pass "AE legacy-split migration exits 0"; else fail "AE rc=$INSTALL_RC"; tail -n 40 "$TMP/install.out"; fi
expect_grep "AE legacy split marker is set" "$OKH_ADB_DIR/onekeyhidden/selection.env" '^LEGACY_SPLIT_MODULES_PRESENT=1$'
expect_no_file "AE old Tosya module directory deleted" "$OKH_ADB_DIR/modules/tosya"
expect_no_file "AE old I/O Hide module directory deleted" "$OKH_ADB_DIR/modules/zygisk_iohide"
expect_no_file "AE old Printx module directory deleted" "$OKH_ADB_DIR/modules/Printx_Rubbish"
expect_no_file "AE old Printx config data deleted" "$OKH_USER_ROOT/media/0/Android/PrintX"
expect_no_file "AE old Tosya service.d hook deleted" "$OKH_ADB_DIR/service.d/.tosyacleanup.sh"
expect_file "AE embedded Printx stays in OneKeyHidden" "$STAGE/internal/printx/PrintX.sh"

printf '\nPASS=%s FAIL=%s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
