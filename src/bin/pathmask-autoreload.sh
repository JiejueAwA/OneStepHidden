#!/system/bin/sh
# One-shot, post-boot PathMask reload after the first phone unlock.
#
# service.sh starts this watcher once per boot. It waits for Android to finish
# booting AND for user 0's credential-encrypted storage to become available
# (or the keyguard to report that it is gone), then performs the same reload
# sequence as PathMask's own WebUI "Save & reload" button:
#   clear the fail/Scene-stop sentinels, unload procguard when enabled, unload
#   pathmask, then run PathMask's service.sh with the fast-reload environment.
# It never rewrites PathMask configuration files.

MODDIR=${0%/*}
OKH_HOME=${OKH_HOME:-${MODDIR%/bin}}
export OKH_HOME
. "$MODDIR/common.sh"

OKH_AR_PROC_MODULES=${OKH_AUTORELOAD_PROC_MODULES:-/proc/modules}
OKH_AR_STATE_FILE=${OKH_PATHMASK_AUTORELOAD_STATE:-$OKH_STATE_DIR/pathmask_autoreload.state}
OKH_AR_POLL_SECONDS=${OKH_AUTORELOAD_POLL_SECONDS:-2}
OKH_AR_SETTLE_SECONDS=${OKH_AUTORELOAD_SETTLE_SECONDS:-1}
OKH_AR_WAIT_SECONDS=${OKH_AUTORELOAD_WAIT_SECONDS:-0}
OKH_AR_BOOT_ID=${OKH_AUTORELOAD_BOOT_ID:-}
if [ -z "$OKH_AR_BOOT_ID" ]; then
    OKH_AR_BOOT_ID=$(tr -d '\r\n ' < /proc/sys/kernel/random/boot_id 2>/dev/null)
fi

okh_ar_log() {
    okh_log "$*"
    # Also expose milestones in logcat for on-device diagnosis via ADB.
    if command -v log >/dev/null 2>&1; then
        log -p i -t onekeyhidden "$*" 2>/dev/null || true
    fi
}

okh_ar_write_state() {
    _okh_ar_state=$1
    _okh_ar_detail=$2
    mkdir -p "$OKH_STATE_DIR" 2>/dev/null || true
    _okh_ar_tmp="${OKH_AR_STATE_FILE}.tmp.$$"
    if printf 'boot_id=%s\nstatus=%s\nupdated=%s\ndetail=%s\n' \
        "$OKH_AR_BOOT_ID" "$_okh_ar_state" "$(okh_now)" "$_okh_ar_detail" > "$_okh_ar_tmp" 2>/dev/null; then
        mv -f "$_okh_ar_tmp" "$OKH_AR_STATE_FILE" 2>/dev/null || rm -f "$_okh_ar_tmp"
    else
        rm -f "$_okh_ar_tmp" 2>/dev/null || true
    fi
}

okh_ar_pathmask_ready() {
    _okh_ar_pm_dir="$OKH_MODULES_DIR/pathmask"
    [ -f "$_okh_ar_pm_dir/module.prop" ] || return 1
    [ -f "$_okh_ar_pm_dir/service.sh" ] || return 1
    [ ! -e "$_okh_ar_pm_dir/remove" ] || return 1
    [ ! -e "$_okh_ar_pm_dir/disable" ] || return 1
    return 0
}

okh_ar_user_unlocked() {
    # sys.user.0.ce_available is the AOSP credential-encrypted storage flag: it
    # stays false until the first successful unlock after boot. Fall back to the
    # WMS keyguard state on ROMs that do not expose that property.
    if [ "$(okh_getprop sys.user.0.ce_available)" = "true" ]; then
        return 0
    fi
    if dumpsys window policy 2>/dev/null | grep -qE '^[[:space:]]*showing=false'; then
        return 0
    fi
    return 1
}

okh_ar_reload() {
    _okh_ar_pm_dir="$OKH_MODULES_DIR/pathmask"
    _okh_ar_cfg="$OKH_ADB_DIR/pathmask"

    # Same sentinel cleanup as PathMask's WebUI reloadModule().
    rm -f "$_okh_ar_cfg/scene_debugfs_watch.stop" \
        "$_okh_ar_cfg/load_fail_count" "$_okh_ar_cfg/load_fail_reason" 2>/dev/null || true

    if grep -q '^1' "$_okh_ar_cfg/procguard.conf" 2>/dev/null &&
        grep -q '^procguard ' "$OKH_AR_PROC_MODULES" 2>/dev/null; then
        rmmod procguard 2>/dev/null || true
    fi

    if grep -q '^pathmask ' "$OKH_AR_PROC_MODULES" 2>/dev/null; then
        rmmod pathmask 2>/dev/null || return 1
    fi
    if grep -q '^pathmask ' "$OKH_AR_PROC_MODULES" 2>/dev/null; then
        return 1
    fi

    PATHMASK_RESET_FAIL_GUARD=1 \
    PATHMASK_IGNORE_FAIL_GUARD=1 \
    PATHMASK_INITIAL_DELAY_SECONDS=0 \
    PATHMASK_WAIT_SECONDS=5 \
        sh "$_okh_ar_pm_dir/service.sh"
}

okh_ar_already_handled() {
    [ -n "$OKH_AR_BOOT_ID" ] || return 1
    [ -r "$OKH_AR_STATE_FILE" ] || return 1
    grep -qx "boot_id=$OKH_AR_BOOT_ID" "$OKH_AR_STATE_FILE" 2>/dev/null || return 1
    grep -qE '^status=(success|failed|reloading)$' "$OKH_AR_STATE_FILE" 2>/dev/null
}

if [ "${1:-}" = "--reload-now" ]; then
    okh_ar_pathmask_ready || exit 1
    okh_ar_reload
    exit $?
fi

okh_ar_log "pathmask-autoreload: watcher started for boot ${OKH_AR_BOOT_ID:-unknown}"
if [ ! -f "$OKH_STATE_DIR/install.complete" ]; then
    okh_ar_log "pathmask-autoreload: install.complete missing; skipped"
    exit 0
fi
if [ "$(okh_webui_setting_get pathmask_auto_reload 2>/dev/null)" != "1" ]; then
    okh_ar_log "pathmask-autoreload: setting disabled; skipped"
    exit 0
fi
if ! okh_ar_pathmask_ready; then
    okh_ar_log "pathmask-autoreload: PathMask is not installed or is disabled; skipped"
    exit 0
fi
if okh_ar_already_handled; then
    okh_ar_log "pathmask-autoreload: already handled for boot ${OKH_AR_BOOT_ID}; skipped"
    exit 0
fi

okh_ar_write_state waiting "waiting for first unlock"
okh_ar_log "pathmask-autoreload: waiting for first unlock"

_okh_ar_waited=0
while :; do
    if [ "$(okh_webui_setting_get pathmask_auto_reload 2>/dev/null)" != "1" ]; then
        okh_ar_write_state cancelled "setting turned off while waiting"
        okh_ar_log "pathmask-autoreload: setting turned off while waiting; cancelled"
        exit 0
    fi
    if ! okh_ar_pathmask_ready; then
        okh_ar_write_state cancelled "PathMask became unavailable while waiting"
        okh_ar_log "pathmask-autoreload: PathMask became unavailable while waiting; cancelled"
        exit 0
    fi
    if [ "$(okh_getprop sys.boot_completed)" = "1" ] && okh_ar_user_unlocked; then
        break
    fi
    if [ "$OKH_AR_WAIT_SECONDS" != "0" ] && [ "$_okh_ar_waited" -ge "$OKH_AR_WAIT_SECONDS" ]; then
        okh_ar_write_state timeout "timed out waiting for first unlock"
        okh_ar_log "pathmask-autoreload: timed out waiting for first unlock"
        exit 0
    fi
    sleep "$OKH_AR_POLL_SECONDS"
    _okh_ar_waited=$((_okh_ar_waited + OKH_AR_POLL_SECONDS))
done

okh_ar_log "pathmask-autoreload: first unlock detected; reloading PathMask"
okh_ar_write_state reloading "unlock detected"
if [ "$OKH_AR_SETTLE_SECONDS" != "0" ]; then
    sleep "$OKH_AR_SETTLE_SECONDS"
fi

if okh_ar_reload > "$OKH_STATE_DIR/pathmask_autoreload.last.log" 2>&1; then
    okh_ar_write_state success "PathMask reloaded after unlock"
    okh_ar_log "pathmask-autoreload: PathMask reloaded after unlock"
    exit 0
fi
okh_ar_write_state failed "PathMask reload failed after unlock"
okh_ar_log "pathmask-autoreload: PathMask reload failed after unlock (see pathmask_autoreload.last.log)"
exit 1
