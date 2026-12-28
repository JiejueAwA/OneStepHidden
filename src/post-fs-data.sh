#!/system/bin/sh
# Runs before Android starts the MediaProvider processes. FuseHide's injected
# snapshot must exist by the time MediaProvider loads its configuration.

MODDIR=${0%/*}
OKH_HOME="$MODDIR"
export OKH_HOME
. "$MODDIR/bin/common.sh"
. "$MODDIR/bin/fusehide.sh"

[ -f "$OKH_STATE_DIR/install.complete" ] || exit 0
okh_fix_modules_dir_permissions

# Embedded Play Integrity Fix: only its original boot scripts are used; the
# Zygisk library is staged in a metadata-less helper directory. Keep this
# before the update-only early exit so the boot property setup still applies.
if [ "$OKH_ADB_DIR" = "/data/adb" ] &&
    [ ! -f "$OKH_STATE_DIR/attestation_skipped" ] &&
    [ "$(okh_webui_setting_get pif_enabled)" = "1" ] &&
    [ -f "$MODDIR/pif/post-fs-data.sh" ]; then
    ( cd "$MODDIR/pif" && sh "$MODDIR/pif/post-fs-data.sh" ) \
        >> "$OKH_STATE_DIR/pif.log" 2>&1 ||
        okh_log "post-fs-data: embedded PIF boot script failed"
fi

# Embedded Tosya (formerly a separate module): the source-built userspace and
# all nine .ko files are signed for the internal/tosya path. TOSYA_* paths
# keep its cleanup helper scoped to this module (and to test fixtures).
if [ "$(okh_webui_setting_get tosya_enabled)" = "1" ] &&
    [ -f "$MODDIR/internal/tosya/state/selected_kmi" ] && [ -f "$MODDIR/internal/tosya/post-fs-data.sh" ]; then
    TOSYA_ADB_DIR="$OKH_ADB_DIR" TOSYA_MODULE_DIR="$MODDIR/internal/tosya" \
        sh "$MODDIR/internal/tosya/post-fs-data.sh" ||
        okh_log "post-fs-data: embedded Tosya bootstrap failed"
fi

if [ -f "$OKH_STATE_DIR/update_only" ]; then
    if [ -f "$OKH_STATE_DIR/fusehide_reconfigure" ]; then
        if okh_configure_fusehide; then
            printf 'configured=%s\n' "$(okh_now)" > "$OKH_STATE_DIR/fusehide_configured"
            rm -f "$OKH_STATE_DIR/fusehide_reconfigure" 2>/dev/null
            okh_log "post-fs-data: FuseHide configuration applied after LSPosed-to-Zygisk migration"
        else
            okh_log "post-fs-data: FuseHide migration reconfigure retry found no usable target"
        fi
    else
        okh_log "post-fs-data: update-only mode; leaving existing FuseHide configuration untouched"
    fi
    exit 0
fi

if [ ! -f "$OKH_STATE_DIR/fusehide_configured" ]; then
    if okh_configure_fusehide; then
        printf 'configured=%s\n' "$(okh_now)" > "$OKH_STATE_DIR/fusehide_configured"
        okh_log "FuseHide prefs applied before MediaProvider start"
    else
        okh_log "FuseHide prefs not applied in post-fs-data; no MediaProvider package data directory was usable"
    fi
fi
exit 0
