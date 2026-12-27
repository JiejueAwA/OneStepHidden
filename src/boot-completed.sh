#!/system/bin/sh
# Dispatcher for the embedded Tosya boot-completed hook. KernelSU only runs
# scripts at the top level of a module, so forward to the internal copy.
MODDIR=${0%/*}
OKH_HOME="$MODDIR"
export OKH_HOME
. "$MODDIR/bin/common.sh"
if [ "$(okh_webui_setting_get tosya_enabled)" = "1" ] &&
    [ -f "$MODDIR/internal/tosya/state/selected_kmi" ] && [ -f "$MODDIR/internal/tosya/boot-completed.sh" ]; then
    sh "$MODDIR/internal/tosya/boot-completed.sh" >/dev/null 2>&1 || true
fi
exit 0
