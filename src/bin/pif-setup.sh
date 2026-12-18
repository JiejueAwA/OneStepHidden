#!/system/bin/sh
# First-boot, one-shot PIF setup worker. It waits for Android to finish booting,
# runs PIF's bundled autopif.sh (latest random Pixel Canary profile), then
# verifies that spoofVendingSdk survived autopif's flag-preservation logic.

OKH_HOME=${OKH_HOME:-$(cd "${0%/*}/.." 2>/dev/null && pwd)}
. "$OKH_HOME/bin/common.sh"

mkdir -p "$OKH_STATE_DIR" 2>/dev/null
LOG="$OKH_STATE_DIR/pif.log"
if [ -f "$LOG" ]; then
    _log_size=$(wc -c < "$LOG" 2>/dev/null | tr -d ' ')
    if [ "${_log_size:-0}" -gt 262144 ] 2>/dev/null; then
        mv -f "$LOG" "$LOG.old" 2>/dev/null
    fi
fi
exec >> "$LOG" 2>&1

export PATH="$OKH_ADB_DIR/ksu/bin:$OKH_ADB_DIR/ap/bin:$OKH_ADB_DIR/magisk:/system/bin:/system/xbin:$PATH"
export OKH_HOME OKH_ADB_DIR OKH_STATE_DIR OKH_PIF_PROP
export OKH_MODULES_DIR OKH_MODULES_UPDATE_DIR
# autopif honours a pre-set PRODUCT; clear it so it performs its own random
# selection from the latest Canary device list on every attempt.
unset PRODUCT MODEL

case "$PIF_RETRIES" in ''|*[!0-9]*|0) PIF_RETRIES=5 ;; esac
case "$PIF_RETRY_DELAY" in ''|*[!0-9]*) PIF_RETRY_DELAY=20 ;; esac
case "$PIF_WAIT_SECONDS" in ''|*[!0-9]*) PIF_WAIT_SECONDS=180 ;; esac
case "$PIF_NETWORK_WAIT_SECONDS" in ''|*[!0-9]*) PIF_NETWORK_WAIT_SECONDS=300 ;; esac

okh_network_ready() {
    # On Android, a validated network is the strongest cheap signal. Some
    # networks (notably without Google connectivity validation) still work for
    # the autopif sites, so fall back to a couple of well-known ICMP targets.
    if command -v dumpsys >/dev/null 2>&1; then
        dumpsys connectivity 2>/dev/null | grep -q 'VALIDATED' && return 0
    fi
    if command -v ping >/dev/null 2>&1; then
        ping -c 1 -W 2 223.5.5.5 >/dev/null 2>&1 && return 0
        ping -c 1 -W 2 1.1.1.1 >/dev/null 2>&1 && return 0
    fi
    return 1
}

okh_log "PIF worker started"

if [ -f "$OKH_STATE_DIR/pif_configured" ]; then
    echo "[$(okh_now)] already configured, nothing to do"
    exit 0
fi

_waited=0
while [ "$(okh_getprop sys.boot_completed)" != "1" ]; do
    if [ "$_waited" -ge "$PIF_WAIT_SECONDS" ]; then
        echo "[$(okh_now)] sys.boot_completed wait timed out after ${_waited}s"
        printf 'boot-completed timeout after %ss\n' "$_waited" > "$OKH_STATE_DIR/pif.failed"
        okh_log "PIF worker: boot-completed timeout"
        exit 1
    fi
    sleep 2
    _waited=$((_waited + 2))
done

# First boot after installation often reaches boot_completed before Wi-Fi or
# mobile data has finished connecting. Wait for connectivity here instead of
# burning all autopif attempts immediately and falling back to "next reboot".
_net_waited=0
if [ "$PIF_NETWORK_WAIT_SECONDS" -gt 0 ]; then
    while ! okh_network_ready; do
        if [ "$_net_waited" -ge "$PIF_NETWORK_WAIT_SECONDS" ]; then
            echo "[$(okh_now)] network probe timed out after ${_net_waited}s; still trying autopif"
            okh_log "PIF worker: network probe timeout, attempting autopif anyway"
            break
        fi
        sleep 5
        _net_waited=$((_net_waited + 5))
    done
    echo "[$(okh_now)] network probe wait finished after ${_net_waited}s"
fi

# Make sure spoofVendingSdk is already on before autopif starts. autopif reads
# toggles from this file and preserves them while writing the new fingerprint.
if [ ! -s "$OKH_PIF_PROP" ]; then
    _template=$(okh_find_module_file playintegrityfix pif.prop) || _template=""
    if [ -n "$_template" ]; then
        _tmp="$OKH_PIF_PROP.okh.tmp.$$"
        if cp "$_template" "$_tmp" && chmod 0600 "$_tmp" && mv -f "$_tmp" "$OKH_PIF_PROP"; then
            echo "[$(okh_now)] seeded pif.prop from $_template"
        else
            rm -f "$_tmp"
            echo "[$(okh_now)] unable to seed pif.prop from $_template"
            printf 'could not seed pif.prop\n' > "$OKH_STATE_DIR/pif.failed"
            exit 1
        fi
    else
        echo "[$(okh_now)] pif.prop and PIF template are both missing"
        printf 'pif.prop template missing\n' > "$OKH_STATE_DIR/pif.failed"
        exit 1
    fi
fi

if ! okh_set_prop_value "$OKH_PIF_PROP" spoofVendingSdk true || ! grep -qx 'spoofVendingSdk=true' "$OKH_PIF_PROP"; then
    echo "[$(okh_now)] could not enable spoofVendingSdk in $OKH_PIF_PROP"
    printf 'spoofVendingSdk write failed\n' > "$OKH_STATE_DIR/pif.failed"
    exit 1
fi
if ! okh_set_prop_value "$OKH_PIF_PROP" spoofVendingBuild false || ! grep -qx 'spoofVendingBuild=false' "$OKH_PIF_PROP"; then
    echo "[$(okh_now)] could not disable spoofVendingBuild in $OKH_PIF_PROP"
    printf 'spoofVendingBuild write failed\n' > "$OKH_STATE_DIR/pif.failed"
    exit 1
fi

_attempt=1
while [ "$_attempt" -le "$PIF_RETRIES" ]; do
    echo "[$(okh_now)] PIF template fetch attempt $_attempt/$PIF_RETRIES"
    _autopif=$(okh_find_module_file playintegrityfix autopif.sh) || _autopif=""
    if [ -z "$_autopif" ]; then
        _rc=127
        echo "[$(okh_now)] PIF autopif.sh not found"
    else
        sh "$_autopif"
        _rc=$?
        echo "[$(okh_now)] autopif exit code: $_rc"
    fi

    if [ "$_rc" -eq 0 ]; then
        # Defensive: if a future autopif rewrite drops the toggle, put it back.
        okh_set_prop_value "$OKH_PIF_PROP" spoofVendingSdk true || true
        okh_set_prop_value "$OKH_PIF_PROP" spoofVendingBuild false || true
        if grep -q '^FINGERPRINT=google/' "$OKH_PIF_PROP" \
            && grep -q '^MANUFACTURER=Google' "$OKH_PIF_PROP" \
            && grep -q '^MODEL=' "$OKH_PIF_PROP" \
            && grep -q '^SECURITY_PATCH=' "$OKH_PIF_PROP" \
            && grep -qx 'spoofVendingSdk=true' "$OKH_PIF_PROP" \
            && grep -qx 'spoofVendingBuild=false' "$OKH_PIF_PROP"
        then
            {
                printf 'completed=%s\n' "$(okh_now)"
                grep -E '^(FINGERPRINT|MODEL|SECURITY_PATCH|DEVICE_INITIAL_SDK_INT|spoofVendingSdk|spoofVendingBuild)=' "$OKH_PIF_PROP"
            } > "$OKH_STATE_DIR/pif_configured.tmp.$$" \
                && mv -f "$OKH_STATE_DIR/pif_configured.tmp.$$" "$OKH_STATE_DIR/pif_configured"
            rm -f "$OKH_STATE_DIR/pif.failed"
            echo "[$(okh_now)] PIF template applied with spoofVendingSdk=true"
            okh_log "PIF configured with latest random template"
            exit 0
        fi
        echo "[$(okh_now)] autopif succeeded but pif.prop verification failed"
    fi

    _attempt=$((_attempt + 1))
    if [ "$_attempt" -le "$PIF_RETRIES" ]; then
        sleep "$PIF_RETRY_DELAY"
    fi
done

echo "[$(okh_now)] PIF setup failed after $PIF_RETRIES attempts; it will retry next boot"
printf 'autopif failed after %s attempts\n' "$PIF_RETRIES" > "$OKH_STATE_DIR/pif.failed"
okh_log "PIF setup failed after all attempts; retry next boot"
exit 1
