#!/system/bin/sh
# Narrow backend for the KernelSU WebUI. Only whitelisted settings from
# okh_webui_setting_default() are readable/writable; values are 0 or 1.

MODDIR=${0%/*}
. "$MODDIR/common.sh"

case "${1:-}" in
    get)
        okh_webui_setting_get "${2:-}" || {
            echo "unsupported setting" >&2
            exit 2
        }
        ;;
    set)
        okh_webui_setting_set "${2:-}" "${3:-}" || {
            echo "invalid setting or write failed" >&2
            exit 2
        }
        ;;
    *)
        echo "usage: webui.sh get <key> | set <key> 0|1" >&2
        exit 2
        ;;
esac
exit 0
