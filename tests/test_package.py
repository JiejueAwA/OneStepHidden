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
check(len(manifest) == 20, "payload manifest covers all 20 bundled files")
check(set(manifest) == build.REQUIRED_PAYLOAD, "payload file set is exactly the intended release set")
source_prop = build.read_module_prop()
check(source_prop.get("id") == "onekeyhidden", "module id stays onekeyhidden")
check(source_prop.get("name") == "d3Ck's OneStepHidden", "module display name is d3Ck's OneStepHidden")
check(source_prop.get("author") == "ds & d3Ck", "module author is ds & d3Ck")
check(bool(re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+(?:fix[0-9]*)?", source_prop.get("version", ""))), "module version has vX.Y.Z or vX.Y.Zfix format")
check(source_prop.get("versionCode", "").isdigit() and int(source_prop.get("versionCode", "0")) > 0, "module versionCode is a positive integer")

flat_expected = {
    "01-zygisksu.zip": "zygisksu",
    "02-hma_oss_zygisk.zip": "hma_oss_zygisk",
    "03-tosya.zip": "tosya",
    "04-playintegrityfix.zip": "playintegrityfix",
    "05-tricky_store.zip": "tricky_store",
    "06-printx_rubbish.zip": "Printx_Rubbish",
    "07-zygisk_fusehide.zip": "zygisk_fusehide",
    "08-nomount.zip": "nomount",
    "09-hybrid_mount.zip": "hybrid_mount",
    "10-tee_auto_toolbox.zip": "TEE_Auto-ToolBox",
    "11-zygisk_iohide.zip": "zygisk_iohide",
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

with ZipFile(ROOT / "payload" / "10-tee_auto_toolbox.zip") as archive:
    prop = archive.read("module.prop").decode("utf-8")
    check("versionCode=20261201" in prop, "TEE_Auto-ToolBox payload is the v1.0 build")
    check("customize.sh" in archive.namelist(), "TEE_Auto-ToolBox payload is installed as a normal module")

with ZipFile(ROOT / "payload" / "pathmask" / "android16-6.12_pathmask-ksu.zip") as archive:
    prop = archive.read("module.prop").decode("utf-8")
check("id=pathmask" in prop, "PathMask payload is the Android16-6.12 KSU build")
check(prop.count("version=2.8.3") == 1, "PathMask payload is rolled back to 2.8.3")

with ZipFile(ROOT / "payload" / "03-tosya.zip") as archive:
    prop = archive.read("module.prop").decode("utf-8")
    check("id=tosya" in prop and "version=v0.7.0-10215" in prop, "Tosya payload is v0.7.0-10215")
    check(any(name.startswith("ko/android14-6.1_") for name in archive.namelist()), "Tosya payload carries its KMI kernel modules")

with ZipFile(ROOT / "payload" / "11-zygisk_iohide.zip") as archive:
    prop = archive.read("module.prop").decode("utf-8")
    check("id=zygisk_iohide" in prop and "version=v2.0.1" in prop, "I/O Hide payload is v2.0.1")

for web_file in ("webroot/index.html", "webroot/style.css", "webroot/app.js", "bin/webui.sh"):
    check(web_file in build.REQUIRED_SOURCES, f"WebUI source is tracked by the build: {web_file}")

with ZipFile(ROOT / "payload" / "06-printx_rubbish.zip") as archive:
    printx_names = archive.namelist()
    printx_prop = archive.read("module.prop").decode("utf-8")
    printx_customize = archive.read("customize.sh").decode("utf-8")
check("id=Printx_Rubbish" in printx_prop, "path-cleanup payload is Printx_Rubbish")
check("version=V1.3.4_Steady" in printx_prop, "Printx payload keeps original version")
check("install.sh" not in printx_names, "Printx payload removes blocking legacy install.sh")
check("customize.sh" in printx_names, "Printx payload uses non-interactive modern customize.sh")
check("getevent" not in printx_customize and "PrintX_Detect" not in printx_customize, "Printx payload no longer waits for volume keys")
check("PrintX.sh" in printx_names and "service.sh" in printx_names and "清理环境.sh" in printx_names, "Printx payload keeps all runtime files")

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
    check("autoReloadSwitch" in web_html and 'role="switch"' in web_html, "WebUI exposes the PathMask auto-reload switch")
    check("pathmask_auto_reload" in web_js and "window.ksu" in web_js, "WebUI uses the KernelSU bridge to read/write the toggle")
    check("prefers-color-scheme" in web_css and "miuix-switch" in web_css, "WebUI includes Miuix-style light/dark switch styling")
    check(len(names) == len(set(names)), "output ZIP has no duplicate paths")
    for required in build.REQUIRED_SOURCES + ("README.md", "LICENSE", "payload/SHA256SUMS", "payload/keybox.xml"):
        check(required in names, f"ZIP contains {required}")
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
    for rel in ("01-zygisksu.zip", "07-zygisk_fusehide.zip", "pathmask/android16-6.12_pathmask-ksu.zip"):
        import io

        with ZipFile(io.BytesIO(archive.read(f"payload/{rel}"))) as nested:
            check(nested.testzip() is None, f"nested payload CRC passes after outer ZIP round-trip: {rel}")

print(f"\nPASS={passed} FAIL={failed}")
sys.exit(1 if failed else 0)
