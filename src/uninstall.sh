#!/system/bin/sh
# Remove only OneKeyHidden's own state. The installed modules and their configs
# are intentionally left in place so the user can remove them selectively.

MODDIR=${0%/*}
OKH_HOME="$MODDIR"
. "$MODDIR/bin/common.sh"

if [ -n "$OKH_STATE_DIR" ] && [ "$OKH_STATE_DIR" != "/" ]; then
    rm -rf "$OKH_STATE_DIR"
fi
exit 0
