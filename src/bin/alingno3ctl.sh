#!/system/bin/sh
set -eu
umask 077
if [ -z "${ALINGNO3_TOOLBOX_BUSYBOX_REEXEC:-}" ]; then
  for busybox in /data/adb/ksu/bin/busybox /data/adb/ap/bin/busybox /data/adb/magisk/busybox; do
    if [ -x "$busybox" ]; then
      export ALINGNO3_TOOLBOX_BUSYBOX_REEXEC=1
      export ASH_STANDALONE=1
      exec "$busybox" sh "$0" "$@"
    fi
  done
fi
SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
MODULE_ROOT="${ALINGNO3_TOOLBOX_ROOT:-$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd)}"
DATA_ROOT="${ALINGNO3_TOOLBOX_DATA_ROOT:-/data/adb/TEE_Auto-ToolBox}"
SEARCHED_CANDIDATES=""
WANTS_JSON=1
[ -t 1 ] && WANTS_JSON=0
for candidate in \
  "$MODULE_ROOT/bin/Whitelist520-d" \
  "$MODULE_ROOT/target/aarch64-linux-android/release/Whitelist520-d" \
  "$MODULE_ROOT/target/aarch64-linux-android/debug/Whitelist520-d" \
  "$MODULE_ROOT/target/release/Whitelist520-d" \
  "$MODULE_ROOT/target/debug/Whitelist520-d"
do
  if [ -n "$SEARCHED_CANDIDATES" ]; then
    SEARCHED_CANDIDATES="$SEARCHED_CANDIDATES, "
  fi
  SEARCHED_CANDIDATES="${SEARCHED_CANDIDATES}${candidate}"
  if [ -f "$candidate" ] && [ ! -x "$candidate" ]; then
    chmod 700 "$candidate" 2>/dev/null || true
  fi
  if [ -x "$candidate" ]; then
    export ALINGNO3_TOOLBOX_ROOT="$MODULE_ROOT"
    export ALINGNO3_TOOLBOX_DATA_ROOT="$DATA_ROOT"
    if "$candidate" "$@"; then
      exit 0
    else
      status=$?
    fi
    if [ "$status" -eq 126 ] || [ "$status" -eq 127 ]; then
      continue
    fi
    exit "$status"
  fi
done
if [ "$WANTS_JSON" -eq 1 ]; then
  printf '%s\n' "{\"ok\":false,\"api\":1,\"command\":\"bootstrap.wrapper\",\"data\":null,\"error\":{\"code\":\"binary_not_found\",\"message\":\"TEE Auto ToolBox backend binary is missing or not executable.\",\"details\":{\"module_root\":\"$MODULE_ROOT\",\"searched\":\"$SEARCHED_CANDIDATES\"}}}"
else
  echo "TEE Auto ToolBox backend binary is missing or not executable under $MODULE_ROOT" >&2
  echo "searched: $SEARCHED_CANDIDATES" >&2
fi
exit 127
