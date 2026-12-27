#!/system/bin/sh
# MapleSU packaging: stop what service.sh started and remove the module's own
# runtime state. Removing a process that is not running is not an error.
MODDIR=${0%/*}
MODDIR=${MODDIR%/}
CONFIG_DIR=/data/adb/tricky_store

for _p in $(pidof TEESimulator 2>/dev/null); do
    kill "$_p" 2>/dev/null
    echo "stopped TEESimulator: $_p"
done

# Only this module's supervisor: its command line carries this module directory.
for _p in $(pidof supervisor 2>/dev/null); do
    case $(tr '\0' ' ' < "/proc/$_p/cmdline" 2>/dev/null) in
        *"$MODDIR"*)
            kill "$_p" 2>/dev/null
            echo "stopped supervisor: $_p"
            ;;
    esac
done

# Only this module's own runtime state. keybox.xml / target.txt /
# security_patch.txt / hbk under /data/adb/tricky_store are user data (and that
# directory may be shared with another tricky-store module), so they are kept;
# a fresh install seeds whatever is missing.
rm -f "$CONFIG_DIR/ksu_status" "$CONFIG_DIR/ksu_boot.log"
echo "removed $CONFIG_DIR/ksu_status and ksu_boot.log"

# The Lite mirror only ever holds copies/symlinks of the canonical files above.
rm -rf /data/adb/maplesu/tee
echo "removed /data/adb/maplesu/tee"
exit 0
