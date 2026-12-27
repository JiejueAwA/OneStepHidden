#!/system/bin/sh
# KernelSU runs service.sh during the service stage. Only launch the one-shot
# PIF network worker here; it backgrounds itself and logs under /data/adb.

MODDIR=${0%/*}
OKH_HOME="$MODDIR"
export OKH_HOME
. "$MODDIR/bin/common.sh"

[ -f "$OKH_STATE_DIR/install.complete" ] || exit 0

# Embedded PIF keeps its original service script (resetprop + OEM prop pass).
# It waits for sys.boot_completed itself and is independent of update-only
# mode, so start it before any early exit below.
if [ "$OKH_ADB_DIR" = "/data/adb" ] &&
    [ ! -f "$OKH_STATE_DIR/attestation_skipped" ] &&
    [ "$(okh_webui_setting_get pif_enabled)" = "1" ] &&
    [ -f "$MODDIR/pif/service.sh" ]; then
    ( cd "$MODDIR/pif" && sh "$MODDIR/pif/service.sh" ) \
        >> "$OKH_STATE_DIR/pif.log" 2>&1 &
fi

# Embedded TEE Simulator (MapleSU fork): its original flat runtime lives in
# ts/. It derives MODDIR from $0, so invoke it by path and let it cd there.
if [ "$(okh_webui_setting_get ts_enabled)" = "1" ] &&
    [ ! -f "$OKH_STATE_DIR/attestation_skipped" ] &&
    [ -f "$MODDIR/ts/service.sh" ]; then
    # Detach into its own session. A plain background child is reaped when
    # KernelSU finishes the service stage, which after a soft reboot left the
    # TS status frozen at "supervisor". setsid keeps the probe alive until it
    # writes inject=ok / done=1.
    ( MAPLESU_TEE_MODULE_DIR="$MODDIR/ts" setsid sh "$MODDIR/ts/service.sh" \
        >> "$OKH_STATE_DIR/ts-service.log" 2>&1 < /dev/null & )
fi

# Embedded Tosya and Printx used to be separate KernelSU modules with their
# own service.sh entrypoints. Both now run directly from their internal cwd.
if [ "$(okh_webui_setting_get tosya_enabled)" = "1" ] &&
    [ -f "$MODDIR/internal/tosya/state/selected_kmi" ] && [ -f "$MODDIR/internal/tosya/service.sh" ]; then
    ( TOSYA_ADB_DIR="$OKH_ADB_DIR" TOSYA_MODULE_DIR="$MODDIR/internal/tosya" \
        sh "$MODDIR/internal/tosya/service.sh" >/dev/null 2>&1 & )
fi
if [ -f "$MODDIR/internal/printx/service.sh" ]; then
    ( sh "$MODDIR/internal/printx/service.sh" >/dev/null 2>&1 & )
fi

# PathMask auto-reload is a user setting independent of the PIF one-shot
# worker and of update-only / BL-relock guard modes. Start its small watcher
# before those early exits; it waits for the first boot unlock and exits.
# Only do this inside a real Android runtime (the dry-run test harness has a
# fake /data tree and no app_process).
if [ -x /system/bin/app_process64 ] || [ -x /system/bin/app_process ]; then
    if command -v log >/dev/null 2>&1; then
        log -p i -t onekeyhidden "service: launching PathMask auto-reload watcher" 2>/dev/null || true
    fi
    (
        OKH_HOME="$OKH_HOME" sh "$MODDIR/bin/pathmask-autoreload.sh" >/dev/null 2>&1 &
    )
fi

if [ -f "$OKH_STATE_DIR/update_only" ]; then
    okh_log "service: update-only mode; not launching PIF worker and not rewriting configs"
    exit 0
fi
if [ -f "$OKH_STATE_DIR/attestation_skipped" ]; then
    okh_log "service: attestation stack skipped by BL-relock guard; not launching PIF worker"
    exit 0
fi
if [ ! -f "$OKH_STATE_DIR/pif_configured" ]; then
    (
        OKH_HOME="$OKH_HOME" sh "$MODDIR/bin/pif-setup.sh" >/dev/null 2>&1 &
    )
fi
exit 0
