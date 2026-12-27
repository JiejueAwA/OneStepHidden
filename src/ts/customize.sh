#!/system/bin/sh
# MapleSU packaging for the standalone TEESimulator-RS module (KSU/Lite).
#
# Upstream parity (TEESimulator-RS v6.0.1 customize.sh): SKIPUNZIP=1, so the
# KernelSU/Magisk installer does not auto-extract the archive; this script
# extracts exactly the files the module needs into $MODPATH. That removes the
# dependency on the host `unzip` behaviour and, with it, the old failure mode
# where a missing `core/` file ran `abort` and KernelSU deleted the module.
#
# Layout is flat, like the upstream module: classes.dex/daemon/inject/supervisor/
# libTEESimulator.so/libcertgen.so live at the module root, because the dex
# resolves ./inject, libTEESimulator.so and libcertgen.so relative to the
# daemon's working directory and service.sh starts it with `cd $MODDIR`.
SKIPUNZIP=1
MIN_SDK=29
CONFIG_DIR=/data/adb/tricky_store

if [ "$BOOTMODE" != true ]; then
  abort "! Install this module from the KernelSU/Magisk manager"
fi
if [ "$KSU" = true ] && [ "$KSU_VER_CODE" -lt 10670 ]; then
  abort "! Please update KernelSU and the KernelSU manager"
fi

ui_print "- Installing $(grep_prop name "$TMPDIR/module.prop") $(grep_prop version "$TMPDIR/module.prop")"

case "$ARCH" in
  arm64) ;;
  *) abort "! Unsupported architecture: $ARCH (this package ships arm64-v8a only)" ;;
esac
if [ "$API" -lt "$MIN_SDK" ]; then
  abort "! Unsupported SDK: $API (minimum required is $MIN_SDK)"
fi
ui_print "- Device platform: $ARCH, SDK $API"

# Cross-model: toybox ships unzip on AOSP, but some vendor ROMs strip it. Fall
# back to the KernelSU busybox so installs do not depend on one ROM's toybox.
UNZIP="unzip"
if ! command -v unzip >/dev/null 2>&1; then
  for _bb in /data/adb/ksu/bin/busybox /data/adb/magisk/busybox busybox; do
    if [ -x "$_bb" ] || command -v "$_bb" >/dev/null 2>&1; then
      UNZIP="$_bb unzip"; break
    fi
  done
fi
install_file() {
  $UNZIP -o -q "$ZIPFILE" "$1" -d "$MODPATH" || abort "! Failed to extract $1"
}

ui_print "- Extracting module files"
for f in module.prop service.sh uninstall.sh sepolicy.rule hide_bootloader.sh \
         classes.dex daemon inject supervisor libTEESimulator.so libcertgen.so \
         resetprop keybox.xml target.txt core/webui.sh core/compat.sh \
         webroot/index.html webroot/main.js webroot/request.js webroot/i18n.js \
         webroot/locales.js webroot/style.css ; do
  install_file "$f"
done

# KernelSU's default 0755/0644 pass is skipped when SKIPUNZIP=1, so set it here.
# (`|| true`: the Lite backend sources this file under `set -e`, so a permission
# call that a device refuses must not abort the install.)
set_perm_recursive "$MODPATH" 0 0 0755 0644 2>/dev/null || true
for f in service.sh uninstall.sh hide_bootloader.sh daemon inject supervisor \
         resetprop core/webui.sh core/compat.sh ; do
  chown 0:0 "$MODPATH/$f" 2>/dev/null || true
  chmod 0755 "$MODPATH/$f" 2>/dev/null || true
done

# --- config dir: the dex reads /data/adb/tricky_store unconditionally ---
[ -d "$CONFIG_DIR" ] || mkdir -p "$CONFIG_DIR" 2>/dev/null || true

seed_config() {
  [ -f "$CONFIG_DIR/$1" ] && return 0
  $UNZIP -o -q "$ZIPFILE" "$1" -d "$CONFIG_DIR" || return 1
  chmod 0644 "$CONFIG_DIR/$1" 2>/dev/null || true
  ui_print "- seeded $1 into $CONFIG_DIR"
}

seed_config keybox.xml || ui_print "! keybox.xml not seeded (service.sh retries at boot)"
seed_config target.txt || ui_print "! target.txt not seeded (service.sh retries at boot)"

if [ ! -f "$CONFIG_DIR/security_patch.txt" ]; then
  printf '%s\n' \
    '# TEESimulator default: mirror live device props.' \
    '# system=prop reads ro.build.version.security_patch at cert-gen time;' \
    '# boot and vendor are auto-forced to prop too.' \
    '# Override with explicit YYYY-MM-DD dates if you want active spoofing.' \
    'system=prop' > "$CONFIG_DIR/security_patch.txt" 2>/dev/null || true
  chmod 0644 "$CONFIG_DIR/security_patch.txt" 2>/dev/null || true
fi

if [ ! -s "$CONFIG_DIR/hbk" ]; then
  # 32 random bytes are a key-derivation input, not a boot gate; urandom cannot
  # block early in boot.
  head -c 32 /dev/urandom > "$CONFIG_DIR/hbk" 2>/dev/null \
    || head -c 32 /dev/random > "$CONFIG_DIR/hbk" 2>/dev/null || true
  chmod 0600 "$CONFIG_DIR/hbk" 2>/dev/null || true
fi

# Soter certificate lane ships ON; only seed the default when the file is absent
# so an explicit "off" written from the WebUI survives.
# 6.0.13: certificate chain defaults to OFF; nothing is seeded here.

# Two TEESimulator modules would both start a daemon and both inject into
# keystore2. The previous ids (teesimulator-rs, tricky_store) are migrated by
# service.sh on the next boot: their directories are disabled and their daemons
# stopped. User data lives in /data/adb/tricky_store and is kept.
for _old in teesimulator-rs trick_store; do
  if [ -d "/data/adb/modules/$_old" ]; then
    ui_print "- 检测到旧模块目录 $_old，开机时将自动迁移（配置保留）"
  fi
done

# Report only: nothing here can stop or stall the install. The result is also kept
# in $CONFIG_DIR/compat_report.json.
ui_print "- Compatibility check"
_compat_limit=
command -v timeout >/dev/null 2>&1 && _compat_limit="timeout 20"
$_compat_limit sh "$MODPATH/core/compat.sh" --install 2>/dev/null | while IFS= read -r _line; do
  ui_print "$_line"
done

ui_print "『时光流转，愿你能与珍爱之人再度重逢』"
ui_print "Channel：@MapleAutumn"
ui_print "By.MapleAutumn"
