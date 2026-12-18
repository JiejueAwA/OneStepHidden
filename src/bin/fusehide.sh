#!/system/bin/sh
# FuseHide reads its saved UI config through its own ContentProvider and keeps
# an injected-process copy in MediaProvider's device-protected SharedPreferences.
# Writing both places makes the first boot deterministic, even when the optional
# FuseHide manager APK was never installed or was never opened.

OKH_FUSEHIDE_APP=io.github.xiaotong6666.fusehide
OKH_FUSEHIDE_PACKAGES='com.android.providers.media.module com.google.android.providers.media.module'
OKH_FUSEHIDE_MODULE_ID=zygisk_fusehide
OKH_LSPOSED_DB=${OKH_LSPOSED_DB:-/data/adb/lspd/config/modules_config.db}

okh_find_sqlite3() {
    if [ -n "${OKH_SQLITE3_BIN:-}" ] && [ -x "$OKH_SQLITE3_BIN" ]; then
        printf '%s\n' "$OKH_SQLITE3_BIN"
        return 0
    fi
    if command -v sqlite3 >/dev/null 2>&1; then
        command -v sqlite3
        return 0
    fi
    return 1
}

# Detect the LSPosed/libxposed FuseHide backend. The FuseHide Zygisk module
# already understands the same LSPosed scope database and leaves an
# lsp_scope_enabled marker when it has detected a duplicate backend. Prefer
# those signals; otherwise query the two schemas used by LSPosed itself.
okh_lsposed_fusehide_enabled() {
    for _okh_flag in \
        "$OKH_MODULES_DIR/$OKH_FUSEHIDE_MODULE_ID/lsp_scope_enabled" \
        "$OKH_MODULES_UPDATE_DIR/$OKH_FUSEHIDE_MODULE_ID/lsp_scope_enabled"
    do
        [ -e "$_okh_flag" ] && return 0
    done
    [ -r "$OKH_LSPOSED_DB" ] || return 1
    _okh_sqlite=$(okh_find_sqlite3) || return 1

    _okh_sql="SELECT 1 FROM modules m JOIN scope s ON m.mid = s.mid WHERE m.module_pkg_name='$OKH_FUSEHIDE_APP' AND s.app_pkg_name IN ('com.android.providers.media.module', 'com.google.android.providers.media.module') AND s.user_id=0 AND m.enabled=1 LIMIT 1;"
    _okh_lsp_result=$("$_okh_sqlite" "$OKH_LSPOSED_DB" "$_okh_sql" 2>/dev/null) || _okh_lsp_result=""
    [ "$(printf '%s' "$_okh_lsp_result" | tr -d '[:space:]')" = "1" ] && return 0

    _okh_sql="SELECT 1 FROM modules_state ms JOIN scope s ON ms.module_pkg_name = s.module_pkg_name AND ms.user_id = s.user_id WHERE ms.module_pkg_name='$OKH_FUSEHIDE_APP' AND s.app_pkg_name IN ('com.android.providers.media.module', 'com.google.android.providers.media.module') AND ms.user_id=0 AND ms.enabled=1 LIMIT 1;"
    _okh_lsp_result=$("$_okh_sqlite" "$OKH_LSPOSED_DB" "$_okh_sql" 2>/dev/null) || _okh_lsp_result=""
    [ "$(printf '%s' "$_okh_lsp_result" | tr -d '[:space:]')" = "1" ] && return 0
    return 1
}

# Turn off FuseHide in the LSPosed module database. Returns non-zero if the
# database cannot be updated or the module still reads as enabled.
okh_disable_lsp_fusehide() {
    [ -f "$OKH_LSPOSED_DB" ] || return 1
    _okh_sqlite=$(okh_find_sqlite3) || return 1
    "$_okh_sqlite" "$OKH_LSPOSED_DB" "PRAGMA busy_timeout=5000; UPDATE modules SET enabled=0 WHERE module_pkg_name='$OKH_FUSEHIDE_APP';" >/dev/null 2>&1 || return 1
    # Older LSPosed versions only have modules; newer versions mirror state per
    # user. Updating it when present prevents a different per-user value.
    "$_okh_sqlite" "$OKH_LSPOSED_DB" "PRAGMA busy_timeout=5000; UPDATE modules_state SET enabled=0 WHERE module_pkg_name='$OKH_FUSEHIDE_APP';" >/dev/null 2>&1 || true
    _okh_lsp_result=$("$_okh_sqlite" "$OKH_LSPOSED_DB" "SELECT COALESCE(MAX(enabled),0) FROM modules WHERE module_pkg_name='$OKH_FUSEHIDE_APP';" 2>/dev/null) || return 1
    [ "$(printf '%s' "$_okh_lsp_result" | tr -d '[:space:]')" = "0" ] || return 1
    _okh_lsp_result=$("$_okh_sqlite" "$OKH_LSPOSED_DB" "SELECT COALESCE(MAX(enabled),0) FROM modules_state WHERE module_pkg_name='$OKH_FUSEHIDE_APP';" 2>/dev/null) || _okh_lsp_result="0"
    [ "$(printf '%s' "$_okh_lsp_result" | tr -d '[:space:]')" = "0" ] || return 1
    return 0
}

okh_package_owner() {
    _okh_pkg=$1
    for _okh_dir in \
        "$OKH_USER_ROOT/user/0/$_okh_pkg" \
        "$OKH_USER_ROOT/user_de/0/$_okh_pkg"
    do
        if [ -d "$_okh_dir" ]; then
            stat -c '%u:%g' "$_okh_dir" 2>/dev/null | head -n 1
            return $?
        fi
    done

    _okh_plist="$OKH_USER_ROOT/system/packages.list"
    if [ -r "$_okh_plist" ]; then
        _okh_uid=$(awk -v p="$_okh_pkg" '$1 == p { print $2; exit }' "$_okh_plist" 2>/dev/null)
        if [ -n "$_okh_uid" ]; then
            printf '%s:%s\n' "$_okh_uid" "$_okh_uid"
            return 0
        fi
    fi
    return 1
}

okh_apply_prefs_context() {
    _okh_prefs_dir=$1
    _okh_reference=${2:-}

    if [ -n "$_okh_reference" ] && [ -d "$_okh_reference" ] && command -v chcon >/dev/null 2>&1; then
        # Copy the complete app-data context, including the MLS categories.
        # Plain restorecon/file_contexts does not carry an app's categories,
        # so prefer the existing package directory as the reference.
        _okh_context=$(stat -c '%C' "$_okh_reference" 2>/dev/null | head -n 1)
        case "$_okh_context" in
            *:*:*) ;;
            *) _okh_context="" ;;
        esac
        if [ -z "$_okh_context" ]; then
            _okh_context=$(ls -dZ "$_okh_reference" 2>/dev/null | awk 'NR == 1 { print $1 }')
            case "$_okh_context" in
                *:*:*) ;;
                *) _okh_context="" ;;
            esac
        fi
        if [ -n "$_okh_context" ] && chcon -R "$_okh_context" "$_okh_prefs_dir" >/dev/null 2>&1; then
            return 0
        fi
        if chcon -R --reference="$_okh_reference" "$_okh_prefs_dir" >/dev/null 2>&1; then
            return 0
        fi
    fi

    # Last resort. Do not use restorecon -F here: forcing the file_contexts
    # value can drop categories that the package process needs.
    if command -v restorecon >/dev/null 2>&1; then
        if restorecon -R "$_okh_prefs_dir" >/dev/null 2>&1; then
            return 0
        fi
    fi
    return 1
}

okh_install_prefs_file() {
    _okh_pkg=$1
    _okh_storage=$2
    _okh_basename=$3
    _okh_source=$4
    _okh_owner=$5
    _okh_pkg_dir="$OKH_USER_ROOT/$_okh_storage/0/$_okh_pkg"
    _okh_prefs_dir="$_okh_pkg_dir/shared_prefs"
    _okh_target="$_okh_prefs_dir/$_okh_basename"
    _okh_created_pkg=0
    _okh_created_prefs=0
    if [ -d "$OKH_USER_ROOT/user/0/$_okh_pkg" ]; then
        _okh_reference="$OKH_USER_ROOT/user/0/$_okh_pkg"
    elif [ -d "$_okh_pkg_dir" ]; then
        _okh_reference="$_okh_pkg_dir"
    else
        _okh_reference=""
    fi

    if [ ! -d "$_okh_pkg_dir" ]; then
        mkdir -p "$_okh_pkg_dir" || return 1
        _okh_created_pkg=1
    fi
    if [ ! -d "$_okh_prefs_dir" ]; then
        mkdir -p "$_okh_prefs_dir" || return 1
        _okh_created_prefs=1
    fi

    if [ "$_okh_created_pkg" = 1 ]; then
        chown -R "$_okh_owner" "$_okh_pkg_dir" || return 1
        chmod 0700 "$_okh_pkg_dir" || return 1
    fi
    if [ "$_okh_created_prefs" = 1 ]; then
        chown "$_okh_owner" "$_okh_prefs_dir" || return 1
        chmod 0771 "$_okh_prefs_dir" || return 1
    fi

    _okh_tmp="$_okh_prefs_dir/.${_okh_basename}.okh.$$"
    if ! cat "$_okh_source" > "$_okh_tmp"; then
        rm -f "$_okh_tmp"
        return 1
    fi
    chown "$_okh_owner" "$_okh_tmp" || { rm -f "$_okh_tmp"; return 1; }
    chmod 0660 "$_okh_tmp" || { rm -f "$_okh_tmp"; return 1; }
    mv -f "$_okh_tmp" "$_okh_target" || { rm -f "$_okh_tmp"; return 1; }
    chown "$_okh_owner" "$_okh_target" || return 1
    chmod 0660 "$_okh_target" || return 1
    okh_apply_prefs_context "$_okh_prefs_dir" "$_okh_reference" || return 1
    return 0
}

okh_configure_fusehide() {
    _okh_good=0
    _okh_snapshot_src="$OKH_HOME/assets/fusehide_hide_config_snapshot.xml"
    _okh_app_src="$OKH_HOME/assets/fusehide_hide_config.xml"

    [ -r "$_okh_snapshot_src" ] || {
        okh_log "FuseHide snapshot template missing"
        return 1
    }

    for _okh_pkg in $OKH_FUSEHIDE_PACKAGES; do
        _okh_owner=$(okh_package_owner "$_okh_pkg") || continue
        if okh_install_prefs_file "$_okh_pkg" user_de hide_config_snapshot.xml "$_okh_snapshot_src" "$_okh_owner"; then
            _okh_good=$((_okh_good + 1))
            okh_log "FuseHide snapshot written for $_okh_pkg"
        else
            okh_log "FuseHide snapshot write failed for $_okh_pkg"
        fi
    done

    if [ "$_okh_good" -gt 0 ]; then
        # If the optional FuseHide manager is installed, make its provider return
        # the same two enabled switches instead of overriding the injected copy.
        if _okh_app_owner=$(okh_package_owner "$OKH_FUSEHIDE_APP"); then
            for _okh_storage in user user_de; do
                if [ -d "$OKH_USER_ROOT/$_okh_storage/0/$OKH_FUSEHIDE_APP" ] && [ -r "$_okh_app_src" ]; then
                    if okh_install_prefs_file "$OKH_FUSEHIDE_APP" "$_okh_storage" hide_config.xml "$_okh_app_src" "$_okh_app_owner"; then
                        okh_log "FuseHide manager prefs written in $_okh_storage"
                    else
                        okh_log "FuseHide manager prefs write failed in $_okh_storage"
                    fi
                fi
            done
        fi
        return 0
    fi
    return 1
}
