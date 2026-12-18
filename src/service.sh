#!/system/bin/sh
# KernelSU runs service.sh during the service stage. Only launch the one-shot
# PIF network worker here; it backgrounds itself and logs under /data/adb.

MODDIR=${0%/*}
OKH_HOME="$MODDIR"
export OKH_HOME
. "$MODDIR/bin/common.sh"

[ -f "$OKH_STATE_DIR/install.complete" ] || exit 0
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
