#!/system/bin/sh
# Remove OneKeyHidden state plus the internal Tosya/I/O Hide/Printx runtime
# data. Other independently installed child modules are left untouched.

MODDIR=${0%/*}
OKH_HOME="$MODDIR"
. "$MODDIR/bin/common.sh"

if [ -n "$OKH_STATE_DIR" ] && [ "$OKH_STATE_DIR" != "/" ]; then
    rm -rf "$OKH_STATE_DIR"
fi
rm -f "$OKH_ADB_DIR/service.d/.tosyacleanup.sh" 2>/dev/null || true
if [ -n "${OKH_USER_ROOT:-}" ] && [ "$OKH_USER_ROOT" != "/" ]; then
    rm -rf -- "$OKH_USER_ROOT/media/0/Android/PrintX" 2>/dev/null || true
fi
for _okh_old_id in tosya zygisk_iohide Printx_Rubbish; do
    rm -rf -- "$OKH_MODULES_DIR/$_okh_old_id" "$OKH_MODULES_UPDATE_DIR/$_okh_old_id" 2>/dev/null || true
done
rm -rf -- "$OKH_MODULES_DIR/.okh-pif-zygisk" "$OKH_MODULES_DIR/.okh-fusehide-zygisk" 2>/dev/null || true
exit 0
