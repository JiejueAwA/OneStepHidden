#!/usr/bin/env python3
"""Static verification of bundled configs and the built module ZIP."""

from __future__ import annotations

import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
import build  # noqa: E402

passed = 0
failed = 0


def check(condition: bool, label: str) -> None:
    global passed, failed
    if condition:
        passed += 1
        print(f"ok   {label}")
    else:
        failed += 1
        print(f"FAIL {label}")


def read_xml(name: str) -> dict[str, tuple[str, str]]:
    tree = ET.parse(ROOT / "src" / "assets" / name)
    values: dict[str, tuple[str, str]] = {}
    for child in tree.getroot():
        if child.tag in ("boolean", "int"):
            text = child.attrib.get("value", "")
        else:
            text = child.text or ""
        values[child.attrib["name"]] = (child.tag, text)
    return values


EXPECTED_DEFAULTS = "Android\nDCIM\nDocument\nDownload\nMovies\nPictures"
EXPECTED_RULES = [["xinhao"], ["MT2", "xinhao"]]

snapshot = read_xml("fusehide_hide_config_snapshot.xml")
app = read_xml("fusehide_hide_config.xml")

for label, values in (("snapshot", snapshot), ("app", app)):
    check(values["enable_hide_all_root_entries"] == ("boolean", "true"), f"{label}: hide all first-level dirs is ON")
    check(
        values["enable_hide_all_public_root_entries"] == ("boolean", "true"),
        f"{label}: hide all public volume root entries is ON",
    )
    check(values["hide_all_root_entries_exemptions"][1] == EXPECTED_DEFAULTS, f"{label}: first-level exemptions match release defaults")
    check(
        values["hide_all_public_root_entries_exemptions"][1] == EXPECTED_DEFAULTS,
        f"{label}: public-volume exemptions match release defaults",
    )
    check(values["hidden_root_entry_names"][1].splitlines() == ["su", "daemonsu"], f"{label}: default hidden names preserved")
    check("com.eltavine.duckdetector" in values["hidden_packages"][1], f"{label}: default hidden packages preserved")
    check(json.loads(values["package_rule_root_entry_names"][1]) == EXPECTED_RULES, f"{label}: package rules preserve valid JSON")
    check(json.loads(values["package_rule_relative_paths"][1]) == [[], []], f"{label}: package relative paths preserve valid JSON")

check(snapshot["snapshot_version"] == ("int", "1"), "snapshot: snapshot_version=1 for injected config loader")
check("snapshot_version" not in app, "app: ordinary saved config has no snapshot_version")
check(set(snapshot) == set(app) | {"snapshot_version"}, "both FuseHide preference files contain the same config keys")

manifest = build.verify_payload()
check(len(manifest) == 14, "payload manifest covers all 14 bundled payloads including the FuseHide manager APK")
check(set(manifest) == build.REQUIRED_PAYLOAD, "payload file set is exactly the intended release set")
source_prop = build.read_module_prop()
check(source_prop.get("id") == "onekeyhidden", "module id stays onekeyhidden")
check(source_prop.get("name") == "d3Ck's OneStepHidden", "module display name is d3Ck's OneStepHidden")
check(source_prop.get("author") == "ds & d3Ck", "module author is ds & d3Ck")
check(bool(re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+(?:fix[0-9]*)?", source_prop.get("version", ""))), "module version has vX.Y.Z or vX.Y.Zfix format")
check(source_prop.get("versionCode", "").isdigit() and int(source_prop.get("versionCode", "0")) > 0, "module versionCode is a positive integer")

source_common = (ROOT / "src/bin/common.sh").read_text(encoding="utf-8")
source_customize = (ROOT / "src/customize.sh").read_text(encoding="utf-8")
source_webui = (ROOT / "src/bin/webui.sh").read_text(encoding="utf-8")
check(source_prop.get("version") == "v1.0.7fix", "v1.0.7fix version bump is present")
check("A-Za-z0-9]\\{8\\}" in source_common and "okh_compare_versions" in source_common, "Release build-ID suffix is tolerated by the version comparator")
check("OKH_TOTAL_STEPS=$((UPDATE_ZYGISKSU + UPDATE_HMAOSS + PATHMASK_REQUIRED + UPDATE_MOUNT))" in source_customize, "installer step total equals actual install actions")
check("SKIP_ZYGISK_NEXT" in source_customize and "SKIP_HMAOSS_NO_ZYGISK" in source_customize and "KSU_UAPI_VER" in source_customize, "UAPI <7 skips Zygisk Next and dependent HMA-OSS")
check("okh_prompt_manual_kmi" in source_customize and "okh_manual_kmi_to_id" in source_common, "manual KMI payload chooser is wired")
check("payload/fusehide-manager.apk" in source_webui and (ROOT / "payload/fusehide-manager.apk").is_file(), "FuseHide manager APK payload is used by the action handler")
check("okh_ensure_hma_manager_app" in source_customize and "pm install -r -d --user 0" in source_customize, "HMA-OSS manager APK post-install fallback is present")

flat_expected = {
    "01-zygisksu.zip": "zygisksu",
    "02-hma_oss_zygisk.zip": "hma_oss_zygisk",
    "08-nomount.zip": "nomount",
    "09-hybrid_mount.zip": "hybrid_mount",
}
for rel, expected_id in flat_expected.items():
    with ZipFile(ROOT / "payload" / rel) as archive:
        prop = archive.read("module.prop").decode("utf-8")
    actual_id = next(line.split("=", 1)[1].strip() for line in prop.splitlines() if line.startswith("id="))
    check(actual_id == expected_id, f"{rel}: module id is {expected_id}")

with ZipFile(ROOT / "payload" / "08-nomount.zip") as archive:
    prop = archive.read("module.prop").decode("utf-8")
    check("version=v2.4.0 (875)" in prop, "NoMount payload is the v2.4.0 (875) release")
    check("versionCode=875" in prop, "NoMount payload versionCode is 875")

with ZipFile(ROOT / "payload" / "02-hma_oss_zygisk.zip") as archive:
    hma_names = archive.namelist()
    hma_manager = archive.read("customize.d/35-install-manager-app.sh").decode("utf-8")
    check("manager.apk" in hma_names, "HMA-OSS payload still contains its desktop manager APK")
    check("customize.d/35-install-manager-app.sh" in hma_names, "HMA-OSS fresh install keeps its manager-app installer")
    check("pm install --user" in hma_manager and "manager.apk" in hma_manager, "HMA-OSS manager app install step is not blocked or rewritten")

with ZipFile(ROOT / "payload" / "pathmask" / "android16-6.12_pathmask-ksu.zip") as archive:
    prop = archive.read("module.prop").decode("utf-8")
check("id=pathmask" in prop, "PathMask payload is the Android16-6.12 KSU build")
check(prop.count("version=2.8.3") == 1, "PathMask payload is rolled back to 2.8.3")

with ZipFile(ROOT / "payload" / "01-zygisksu.zip") as archive:
    prop = archive.read("module.prop").decode("utf-8")
    check("versionCode=903" in prop and "903-ee759c9-release" in prop, "Zygisk Next payload is the official 903 CI build")
    check(manifest["01-zygisksu.zip"] == "df8671f710678f57d72e9b2750200aefa8b5e4c9e0b6cca77ef571a8734560ec", "Zygisk Next 903 hash matches the official CI release digest")

tosya_dir = ROOT / "src" / "internal" / "tosya"
tosya_prop = (tosya_dir / "module.prop").read_text(encoding="utf-8")
tosya_manifest = (tosya_dir / "viola.manifest").read_bytes()
check(
    "id=tosya" in tosya_prop
    and "name=Tosya (Development)" in tosya_prop
    and "version=v0.8.0-okh-10220-dev" in tosya_prop
    and "versionCode=10220" in tosya_prop
    and int.from_bytes(tosya_manifest[20:24], "little") == 2,
    "embedded Tosya is the source-built v0.8.0-okh-10220-dev dev-signed build",
)
check(len(list((tosya_dir / "ko").glob("*_arm64_tosya.ko"))) == 9, "embedded Tosya carries all nine KMI kernel modules")
check((tosya_dir / "bin" / "viola").is_file() and (tosya_dir / "post-fs-data.sh").is_file(), "embedded Tosya keeps Viola and its lifecycle scripts")
customize_text = (ROOT / "src" / "customize.sh").read_text(encoding="utf-8")
check(
    'module.prop.orig' in customize_text
    and 'internal/tosya/post-fs-data.sh' in (ROOT / "src" / "post-fs-data.sh").read_text(encoding="utf-8")
    and 'tosya-ns.sh' not in (ROOT / "src" / "post-fs-data.sh").read_text(encoding="utf-8"),
    "installer prepares Viola module.prop.orig and boot invokes the embedded Tosya path directly",
)

iohide_so = (ROOT / "src" / "zygisk" / "arm64-v8a.so").read_bytes()
check(b"/data/adb/modules/onekeyhidden/iohide.conf" in iohide_so, "embedded I/O Hide Zygisk library uses the OneKeyHidden config path")
check((ROOT / "src" / "iohide.conf").is_file() and "enabled=1" in (ROOT / "src" / "iohide.conf").read_text(encoding="utf-8"), "embedded I/O Hide default config is present")
iohide_index = (ROOT / "src" / "webroot" / "index.html").read_text(encoding="utf-8")
check('id="iohideApp"' in iohide_index and 'src="./iohide.html"' not in iohide_index, "embedded I/O Hide UI is merged into the main OneKeyHidden WebUI")
check(not (ROOT / "src" / "webroot" / "iohide.html").exists(), "the standalone I/O Hide WebUI file is gone")

for web_file in ("webroot/index.html", "webroot/style.css", "webroot/app.js", "bin/webui.sh"):
    check(web_file in build.REQUIRED_SOURCES, f"WebUI source is tracked by the build: {web_file}")

printx_dir = ROOT / "src" / "internal" / "printx"
printx_prop = (printx_dir / "module.prop").read_text(encoding="utf-8")
check("id=Printx_Rubbish" in printx_prop and "versionCode=22" in printx_prop, "embedded Printx_Rubbish is the provided v22 package")
check((printx_dir / "PrintX.sh").is_file() and (printx_dir / "service.sh").is_file(), "embedded Printx_Rubbish keeps its cron runtime scripts")
check('Rubbish_Path="/data/adb/modules/onekeyhidden/internal/printx"' in (printx_dir / "PrintX.sh").read_text(encoding="utf-8"), "embedded Printx_Rubbish points cron at its OneKeyHidden subdirectory")

if "--rebuild" in sys.argv:
    check(build.build_module() is not None, "build.py builds a local package")
prop = build.read_module_prop()
zip_path = ROOT / "dist" / f"OneStepHidden-{prop['version']}.zip"
checksum_path = zip_path.with_name(zip_path.name + ".sha256")
check(zip_path.is_file(), "output ZIP exists (run python build.py before this test)")
if not zip_path.is_file():
    print(f"\nPASS={passed} FAIL={failed}")
    sys.exit(1)
check(checksum_path.is_file(), "output SHA-256 sidecar exists")
check(build.sha256_hex(zip_path.read_bytes()) == checksum_path.read_text(encoding="utf-8").split()[0], "output SHA-256 sidecar matches")

with ZipFile(zip_path) as archive:
    check(archive.testzip() is None, "output ZIP CRC check passes")
    names = archive.namelist()
    web_html = archive.read("webroot/index.html").decode("utf-8")
    web_js = archive.read("webroot/app.js").decode("utf-8")
    web_css = archive.read("webroot/style.css").decode("utf-8")
    web_ui_sh = archive.read("bin/webui.sh").decode("utf-8")
    check("autoReloadSwitch" in web_html and 'role="switch"' in web_html, "WebUI exposes the PathMask auto-reload switch")
    check("pathmask_auto_reload" in web_js and "window.ksu" in web_js, "WebUI uses the KernelSU bridge to read/write the toggle")
    check("prefers-color-scheme" in web_css and "miuix-switch" in web_css, "WebUI includes Miuix-style light/dark switch styling")
    check(
        all(f'data-page-panel="{page}"' in web_html for page in ("home", "config", "settings")),
        "WebUI contains home, config and settings pages",
    )
    check("bottomNavIndicator" in web_html and "railIndicator" in web_html, "WebUI contains both mobile bar and tablet rail indicators")
    check(
        'id="iohideWorking"' in web_html and 'id="tosyaWorking"' in web_html
        and "module.working" in web_js and "kernel_ok=" in web_ui_sh,
        "module settings expose live working-status badges",
    )
    check(
        "width: calc(100vw - 24px);" in web_css
        and "width: min(calc(100vw - 24px), 440px)" not in web_css,
        "phone-mode bottom bar spans the full portrait width",
    )
    tosya_installer = archive.read("customize.sh").decode("utf-8")
    check(
        'chmod 0755 "$_okh_tosya_root"/*.sh "$_okh_tosya_root"/bin/viola "$_okh_tosya_root"/bin/tosya-sync' in tosya_installer
        and 'chmod 0644 "$_okh_tosya_root"/*.sha256 "$_okh_tosya_root"/bin/*.sha256 "$_okh_tosya_root"/ko/*' in tosya_installer
        and 'chmod 0755 "$_okh_tosya_root"/*.sh "$_okh_tosya_root"/bin/* 2>/dev/null' not in tosya_installer,
        "installer keeps Viola sidecar checksums non-executable",
    )
    check("languageTrigger" in web_html and ">语言 / language<" in web_html, "WebUI exposes the literal language preference label")
    check("theme_mode" in web_js and "language" in web_js and "status" in web_js, "WebUI reads theme, language and live status")
    check(
        "NAV_DRAG_FOLLOW" in web_js and "edgeSpring" not in web_js
        and "textRect.width + 2" in web_js and "textRect.height + 1" in web_js,
        "WebUI ports Miuix indicator drag physics and text-width+2/height+1 dropdown start rect",
    )
    check("tabDrag" in web_js and "animateTabToSlot" in web_js, "WebUI segmented theme control is draggable with spring selection")
    check(
        "is-rail-collapsed" in web_js and "0px minmax(0, 760px)" in web_css and "--rail-collapsed-width" in web_css,
        "WebUI tablet rail collapses to the Miuix top-centred labels-only capsule",
    )
    check("dampRailOverscroll" in web_js and "first * 0.25" in web_js and "second * 0.05" in web_js, "rail drag has bounded 25-5-1 overscroll damping")
    check("scale: 0.9" in web_css and "is-hovering" in web_css and "is-drag-hover" in web_js, "WebUI has press-scale and list drag-hover feedback")
    check("min(200px" in web_css and "288px" in web_css and "padding: 10px 20px" in web_css, "language list uses the Miuix popup width and item padding range")
    check(
        "cover - 0.10" in web_js and "languageValueHost.style.opacity" in web_js
        and "languageValueHost.style.transform" in web_js
        and "el.languageTrigger.style.opacity = String" not in web_js
        and "translateY(${fadeProgress" not in web_js,
        "WebUI fades only the right-hand subtitle area; the language title stays still and crisp",
    )
    check("border-radius: 0" in web_css and "Full rectangular hit target" in web_css, "WebUI rounded controls keep rectangular touch targets")
    check(
        "backdrop-filter: blur(10px) saturate(125%) brightness(1.03) !important;" in web_css
        and "backdrop-filter: blur(10px) saturate(125%) brightness(1.03);" in web_css
        and "--frosted-tint" in web_css and "hydrateGlassSurfaces" in web_js
        and "glass-base" not in web_css and "surface-glass" not in web_css and "dropdown-glass" not in web_css
        and "glass-rim" not in web_css and "glass-xiaomi" not in web_css and "blur(80px)" not in web_css
        and "scale(1.02)" not in web_css and "--glass-edge-px" not in web_css
        and "conic-gradient" not in web_css and "drop-shadow(" not in web_css,
        "shared surfaces use plain live Frosted Glass after the 6%/2%/blur80 material was rolled back",
    )
    check(
        ".status-card, .info-card" in web_js and "status-card.glass-surface::after" in web_css
        and "opacity: 0.60" in web_css,
        "home status card uses Frosted Glass with a 60 percent state-theme mask",
    )
    check(
        "page-enter" not in web_css and "bg.jpg" not in web_css and "bg.jpg" not in web_html
        and "background: var(--surface);" in web_css,
        "all pages switch instantly with no backdrop-rooting animation and a plain solid theme background",
    )
    check("languageSlider" in web_html and "updateLanguageSlider" in web_js, "language list has a sliding selection indicator")
    check(
        "progress < 0.70" in web_js and "open ? 0.40 : 0.26" in web_js and "open ? 0.26 : 0.40" in web_js,
        "list arc is slightly slower and interruptions are gated at 70 percent",
    )
    check(
        not (ROOT / "src" / "webroot" / "bg.jpg").exists() and "webroot/bg.jpg" not in build.REQUIRED_SOURCES
        and "bg.jpg" not in names,
        "temporary photo background has been removed from src and the package",
    )
    check(len(names) == len(set(names)), "output ZIP has no duplicate paths")
    for required in build.REQUIRED_SOURCES + ("README.md", "LICENSE", "payload/SHA256SUMS", "payload/keybox.xml"):
        check(required in names, f"ZIP contains {required}")
    check(
        "bin/pathmask-autoreload.sh" in names and "pathmask-autoreload.sh" in archive.read("service.sh").decode("utf-8")
        and "app_process" in archive.read("service.sh").decode("utf-8"),
        "service.sh launches the bundled post-unlock PathMask watcher on real Android only",
    )
    expected_names = set(build.REQUIRED_SOURCES) | {"README.md", "LICENSE", "payload/SHA256SUMS"}
    expected_names |= {f"payload/{rel}" for rel in manifest}
    check(set(names) == expected_names, "ZIP has no unexpected or stale entries")
    check(not any(name.startswith("mt/") for name in names), "default ZIP does not bundle the MT Manager APK")
    check(
        build.MT_SOURCE.is_file() and build.sha256_hex(build.MT_SOURCE.read_bytes()) == build.MT_SHA256,
        "withMT source APK is present and matches the pinned SHA-256",
    )
    for rel in build.REQUIRED_SOURCES:
        if rel in names:
            if rel == "module.prop":
                packed_text = archive.read(rel).decode("utf-8")
                packed_lines = packed_text.splitlines()
                update_lines = [line for line in packed_lines if line.startswith("updateJson=")]
                without_update = "\n".join(line for line in packed_lines if not line.startswith("updateJson=")) + "\n"
                check(without_update == (ROOT / "src" / rel).read_text(encoding="utf-8"), "ZIP module.prop matches current src/module.prop apart from updateJson")
                check(
                    len(update_lines) <= 1
                    and all(
                        re.fullmatch(r"updateJson=https://raw\.githubusercontent\.com/[^/]+/[^/]+/release-meta/update\.json", line)
                        for line in update_lines
                    ),
                    "optional updateJson uses the rolling release-meta branch and a real GitHub slug",
                )
            else:
                check(archive.read(rel) == (ROOT / "src" / rel).read_bytes(), f"ZIP source matches current src/: {rel}")
    if "README.md" in names:
        check(archive.read("README.md") == (ROOT / "README.md").read_bytes(), "ZIP README matches current README.md")
    if "LICENSE" in names:
        license_bytes = archive.read("LICENSE")
        check(license_bytes == (ROOT / "LICENSE").read_bytes(), "ZIP LICENSE matches current LICENSE")
        check("不可贩卖" in license_bytes.decode("utf-8") and "仅作者可以商用" in license_bytes.decode("utf-8"), "ZIP license includes non-sale and author-only commercial terms")
    if "customize.sh" in names:
        customize = archive.read("customize.sh")
        common_sh = archive.read("bin/common.sh")
        check(b'$OKH_ZYGISK_DIR/denylist_enforce' in common_sh, "ZIP bin/common.sh writes denylist_enforce (not enforce_denylist)")
        check(b'$OKH_ZYGISK_DIR/denylist_policy' in common_sh, "ZIP bin/common.sh writes denylist_policy")
        check(b'/enforce_denylist' not in customize and b'/enforce_denylist' not in common_sh, "ZIP has no stale enforce_denylist path")
    check(not any(name.startswith(("tests/", "dist/", "_work/")) for name in names), "ZIP excludes tests, dist and work files")
    check(not any("__pycache__" in name for name in names), "ZIP excludes Python cache files")
    for rel, expected in manifest.items():
        archive_name = f"payload/{rel}"
        check(archive_name in names, f"ZIP contains payload/{rel}")
        if archive_name in names:
            check(build.sha256_hex(archive.read(archive_name)) == expected, f"ZIP payload hash matches manifest: {rel}")
    for rel in ("01-zygisksu.zip", "pathmask/android16-6.12_pathmask-ksu.zip"):
        import io

        with ZipFile(io.BytesIO(archive.read(f"payload/{rel}"))) as nested:
            check(nested.testzip() is None, f"nested payload CRC passes after outer ZIP round-trip: {rel}")

print(f"\nPASS={passed} FAIL={failed}")
sys.exit(1 if failed else 0)
