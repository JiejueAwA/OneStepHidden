#!/usr/bin/env bash
# Unit tests for the post-unlock PathMask auto-reload watcher. All filesystem
# paths point at a temporary directory; rmmod/process-module state are mocked.

set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); printf 'ok   %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL %s\n' "$1"; }
assert_eq() {
    if [ "$2" = "$3" ]; then pass "$1"; else fail "$1 (expected [$3], got [$2])"; fi
}

TMPD=$(mktemp -d)
cleanup() { rm -rf "$TMPD"; }
trap cleanup EXIT

MOD="$TMPD/module"
ADB="$TMPD/adb"
STATE="$ADB/onekeyhidden"
PM="$ADB/modules/pathmask"
PMCONF="$ADB/pathmask"
MOCK="$TMPD/mockbin"
mkdir -p "$MOD/bin" "$STATE" "$PM" "$PMCONF" "$MOCK"
cp "$ROOT/src/bin/pathmask-autoreload.sh" "$ROOT/src/bin/common.sh" "$MOD/bin/"
printf 'id=pathmask\nversion=v2.8.3\n' > "$PM/module.prop"
printf 'pathmask 123 0 - Live 0x0\n' > "$TMPD/proc_modules"
: > "$STATE/install.complete"
: > "$STATE/webui.conf"
printf 'pathmask_auto_reload=1\n' > "$STATE/webui.conf"
SERVICE_LOG="$TMPD/service.log"
RMMOD_LOG="$TMPD/rmmod.log"
: > "$SERVICE_LOG"
: > "$RMMOD_LOG"

cat > "$PM/service.sh" <<'STUB'
#!/bin/sh
printf 'service called\n' >> "$PM_SERVICE_LOG"
printf 'RESET=%s IGNORE=%s INITIAL=%s WAIT=%s\n' \
  "${PATHMASK_RESET_FAIL_GUARD:-}" "${PATHMASK_IGNORE_FAIL_GUARD:-}" \
  "${PATHMASK_INITIAL_DELAY_SECONDS:-}" "${PATHMASK_WAIT_SECONDS:-}" >> "$PM_SERVICE_LOG"
exit "${PM_SERVICE_EXIT:-0}"
STUB
cat > "$MOCK/rmmod" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$1" >> "$RM_ACTION_LOG"
if [ -z "${MOCK_RMMOD_NOOP:-}" ] && [ -f "$OKH_AUTORELOAD_PROC_MODULES" ]; then
    grep -v "^$1 " "$OKH_AUTORELOAD_PROC_MODULES" > "$OKH_AUTORELOAD_PROC_MODULES.tmp" 2>/dev/null || true
    mv -f "$OKH_AUTORELOAD_PROC_MODULES.tmp" "$OKH_AUTORELOAD_PROC_MODULES"
fi
exit 0
STUB
cat > "$MOCK/getprop" <<'STUB'
#!/bin/sh
case "$1" in
    sys.boot_completed) printf '%s\n' "${MOCK_BOOT_COMPLETED:-1}" ;;
    sys.user.0.ce_available) printf '%s\n' "${MOCK_CE_AVAILABLE:-true}" ;;
    *) printf '\n' ;;
esac
STUB
cat > "$MOCK/dumpsys" <<'STUB'
#!/bin/sh
printf 'KeyguardServiceDelegate\n  showing=true\n'
STUB
chmod +x "$MOCK/rmmod" "$MOCK/getprop" "$MOCK/dumpsys"

run_watcher() {
    env -i \
        PATH="$MOCK:$PATH" \
        HOME="$TMPD" \
        OKH_ADB_DIR="$ADB" \
        OKH_HOME="$MOD" \
        OKH_AUTORELOAD_PROC_MODULES="$TMPD/proc_modules" \
        OKH_AUTORELOAD_BOOT_ID="$1" \
        OKH_AUTORELOAD_POLL_SECONDS="${3:-0}" \
        OKH_AUTORELOAD_SETTLE_SECONDS=0 \
        OKH_AUTORELOAD_WAIT_SECONDS="${2:-0}" \
        PM_SERVICE_LOG="$SERVICE_LOG" \
        RM_ACTION_LOG="$RMMOD_LOG" \
        MOCK_CE_AVAILABLE="${MOCK_CE_AVAILABLE:-true}" \
        MOCK_BOOT_COMPLETED="${MOCK_BOOT_COMPLETED:-1}" \
        PM_SERVICE_EXIT="${PM_SERVICE_EXIT:-0}" \
        MOCK_RMMOD_NOOP="${MOCK_RMMOD_NOOP:-}" \
        sh "$MOD/bin/pathmask-autoreload.sh" >/dev/null 2>&1
}

count_service() { grep -c '^service called$' "$SERVICE_LOG" 2>/dev/null || true; }

# 1. The WebUI switch must suppress reload completely.
printf 'pathmask_auto_reload=0\n' > "$STATE/webui.conf"
run_watcher boot-disabled || fail "disabled watcher exits 0"
assert_eq "disabled watcher does not call PathMask service" "$(count_service)" "0"
printf 'pathmask_auto_reload=1\n' > "$STATE/webui.conf"

# 2. A normal post-unlock run performs the official reload sequence.
printf 'pathmask 123 0 - Live 0x0\n' > "$TMPD/proc_modules"
printf 'stale' > "$PMCONF/load_fail_count"
printf 'stale' > "$PMCONF/load_fail_reason"
printf 'stale' > "$PMCONF/scene_debugfs_watch.stop"
run_watcher boot-a
rc=$?
assert_eq "watcher exits 0 after unlocked reload" "$rc" "0"
assert_eq "PathMask service called once" "$(count_service)" "1"
assert_eq "reload unsets fail guard and uses fast reload env" "$(grep '^RESET=' "$SERVICE_LOG" | tail -n 1)" "RESET=1 IGNORE=1 INITIAL=0 WAIT=5"
assert_eq "pathmask was unloaded before service.sh" "$(grep -x 'pathmask' "$RMMOD_LOG" | wc -l | tr -d ' ')" "1"
assert_eq "fail/Scene sentinels cleared" "$([ ! -e "$PMCONF/load_fail_count" ] && [ ! -e "$PMCONF/load_fail_reason" ] && [ ! -e "$PMCONF/scene_debugfs_watch.stop" ] && echo yes)" "yes"
assert_eq "state records boot and success" "$(grep -c -E '^boot_id=boot-a$|^status=success$' "$STATE/pathmask_autoreload.state" | tr -d ' ')" "2"

# 3. A second run in the same boot must not reload again.
run_watcher boot-a
assert_eq "same-boot second watcher is a no-op" "$(count_service)" "1"

# 4. procguard is unloaded first only when its config is enabled.
printf 'pathmask 123 0 - Live 0x0\nprocguard 456 0 - Live 0x0\n' > "$TMPD/proc_modules"
printf '1\n' > "$PMCONF/procguard.conf"
: > "$RMMOD_LOG"
run_watcher boot-b
rc=$?
assert_eq "procguard-enabled watcher exits 0" "$rc" "0"
assert_eq "procguard unloaded before pathmask" "$(tr '\n' ',' < "$RMMOD_LOG")" "procguard,pathmask,"

# 5. A missing/disabled PathMask is a clean no-op.
printf 'pathmask 123 0 - Live 0x0\n' > "$TMPD/proc_modules"
mv "$PM/module.prop" "$PM/module.prop.hidden"
run_watcher boot-c
rc=$?
assert_eq "missing PathMask watcher exits 0" "$rc" "0"
assert_eq "missing PathMask does not call service" "$(count_service)" "2"
mv "$PM/module.prop.hidden" "$PM/module.prop"

# 6. Reload failure is recorded as failed and returns non-zero.
printf 'pathmask 123 0 - Live 0x0\n' > "$TMPD/proc_modules"
if PM_SERVICE_EXIT=1 run_watcher boot-e; then fail "failed reload returns non-zero"; else pass "failed reload returns non-zero"; fi
assert_eq "failed reload records failed state" "$(grep -x 'status=failed' "$STATE/pathmask_autoreload.state" | wc -l | tr -d ' ')" "1"

# 7. Waiting can time out cleanly without a reload.
printf 'pathmask 123 0 - Live 0x0\n' > "$TMPD/proc_modules"
MOCK_CE_AVAILABLE=false run_watcher boot-f 1 1
rc=$?
assert_eq "timeout watcher exits 0" "$rc" "0"
assert_eq "timeout records timeout state" "$(grep -x 'status=timeout' "$STATE/pathmask_autoreload.state" | wc -l | tr -d ' ')" "1"
assert_eq "timeout did not call PathMask service" "$(count_service)" "3"

# 8. service.sh must start this watcher before PIF/update-only early exits.
if grep -q 'pathmask-autoreload.sh' "$ROOT/src/service.sh"; then pass "service.sh launches PathMask auto-reload watcher"; else fail "service.sh launches PathMask auto-reload watcher"; fi

printf '\nPASS=%s FAIL=%s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
