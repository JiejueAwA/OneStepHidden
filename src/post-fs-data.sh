#!/system/bin/sh
# Runs before Android starts the MediaProvider processes. FuseHide's injected
# snapshot must exist by the time MediaProvider loads its configuration.

MODDIR=${0%/*}
OKH_HOME="$MODDIR"
export OKH_HOME
. "$MODDIR/bin/common.sh"
. "$MODDIR/bin/fusehide.sh"

[ -f "$OKH_STATE_DIR/install.complete" ] || exit 0

if [ -f "$OKH_STATE_DIR/update_only" ]; then
    okh_log "post-fs-data: update-only mode; leaving existing FuseHide configuration untouched"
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
