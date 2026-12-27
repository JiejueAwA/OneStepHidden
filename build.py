#!/usr/bin/env python3
"""Validate and build the d3Ck's OneStepHidden KernelSU module ZIP.

The module id stays `onekeyhidden`. Every normal build embeds an `updateJson`
pointing at the official repository's rolling `release-meta` branch, matching
the GitHub Release build. `--repo OWNER/REPO` (or ONESTEPHIDDEN_REPO /
GITHUB_REPOSITORY) overrides it for forks or testing.
"""

from __future__ import annotations

import argparse
import os
import re
import secrets
import string
import sys
from hashlib import sha256
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo


ROOT = Path(__file__).resolve().parent
SRC = ROOT / "src"
PAYLOAD = ROOT / "payload"
DIST = ROOT / "dist"

MODULE_ID = "onekeyhidden"
MODULE_NAME = "d3Ck's OneStepHidden"
MODULE_AUTHOR = "ds & d3Ck"
DEFAULT_REPO = "JiejueAwA/OneStepHidden"
UPDATE_BRANCH = "release-meta"
MT_VERSION = "2.26.13"
MT_APK_BASENAME = "MT2.26.13.apk"
MT_SOURCE = ROOT / "mt" / MT_APK_BASENAME
MT_ENTRY = f"mt/{MT_APK_BASENAME}"
MT_SHA256 = "44eb58584727b27161c502b9ced19166121877225ef3e8718904271ffa271058"
REPO_RE = re.compile(r"^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")
VERSION_RE = re.compile(r"^v[0-9]+\.[0-9]+\.[0-9]+(?:fix[0-9]*)?$")

REQUIRED_PAYLOAD = {
    "01-zygisksu.zip",
    "02-hma_oss_zygisk.zip",
    "10-tee_auto_toolbox.zip",
    "08-nomount.zip",
    "09-hybrid_mount.zip",
    "keybox.xml",
    "pathmask/android12-5.10_pathmask-ksu.zip",
    "pathmask/android13-5.10_pathmask-ksu.zip",
    "pathmask/android13-5.15_pathmask-ksu.zip",
    "pathmask/android14-5.15_pathmask-ksu.zip",
    "pathmask/android14-6.1_pathmask-ksu.zip",
    "pathmask/android15-6.6_pathmask-ksu.zip",
    "pathmask/android16-6.12_pathmask-ksu.zip",
    "pathmask/android17-6.18_pathmask-ksu.zip",
}
REQUIRED_SOURCES = (
    "module.prop",
    "customize.sh",
    "post-fs-data.sh",
    "service.sh",
    "boot-completed.sh",
    "uninstall.sh",
    "emulated-soft-reboot.sh",
    "bin/common.sh",
    "bin/fusehide.sh",
    "bin/pif-setup.sh",
    "bin/webui.sh",
    "bin/pathmask-autoreload.sh",
    "bin/alingno3ctl.sh",
    "bin/Whitelist520-d",
    "bin/pid_wrap",
    "iohide.conf",
    "zygisk/arm64-v8a.so",
    "webroot/index.html",
    "webroot/style.css",
    "webroot/app.js",
    "build-id",
    "assets/fusehide_hide_config.xml",
    "assets/fusehide_hide_config_snapshot.xml",
)

# Tosya, I/O Hide and Printx are embedded runtimes rather than separate
# child-module payloads. Keep every internal file in the source allow-list.
for _embedded_dir in (
    "internal/tosya",
    "internal/iohide",
    "internal/printx",
    "pif",
    "fusehide",
    "webroot/pif",
    "ts",
    "webroot/ts",
):
    for _internal_path in sorted((SRC / _embedded_dir).rglob("*")):
        if _internal_path.is_file():
            REQUIRED_SOURCES += (_internal_path.relative_to(SRC).as_posix(),)


def fail(message: str) -> None:
    raise SystemExit(f"BUILD FAILED: {message}")


def sha256_hex(data: bytes) -> str:
    return sha256(data).hexdigest()


def artifact_name(version: str, with_mt: bool = False) -> str:
    suffix = "-withMT" if with_mt else ""
    return f"OneStepHidden-{version}{suffix}.zip"


def update_json_url(repo_slug: str) -> str:
    if not REPO_RE.fullmatch(repo_slug):
        fail(f"invalid GitHub repository slug: {repo_slug!r} (expected OWNER/REPO)")
    return f"https://raw.githubusercontent.com/{repo_slug}/{UPDATE_BRANCH}/update.json"


def read_module_prop_bytes(text: str | None = None) -> dict[str, str]:
    if text is None:
        text = (SRC / "module.prop").read_text(encoding="utf-8")
    values: dict[str, str] = {}
    for line in text.splitlines():
        if line and not line.startswith("#") and "=" in line:
            key, value = line.split("=", 1)
            values[key.strip()] = value.strip()
    return values


def read_module_prop() -> dict[str, str]:
    return read_module_prop_bytes()


def module_prop_bytes(repo_slug: str | None = DEFAULT_REPO) -> bytes:
    """Return module.prop bytes with updateJson injected; None uses the official repo.

    An explicit empty string intentionally omits updateJson and is kept only as
    a negative-test fixture; the command-line builder always uses a real repo.
    """
    if repo_slug is None:
        repo_slug = DEFAULT_REPO
    lines = (SRC / "module.prop").read_text(encoding="utf-8").splitlines()
    lines = [line for line in lines if not line.startswith("updateJson=")]
    if repo_slug:
        lines.append(f"updateJson={update_json_url(repo_slug)}")
    return ("\n".join(lines) + "\n").encode("utf-8")


def verify_payload() -> dict[str, str]:
    manifest_path = PAYLOAD / "SHA256SUMS"
    if not manifest_path.is_file():
        fail("payload/SHA256SUMS is missing")
    manifest: dict[str, str] = {}
    for lineno, line in enumerate(manifest_path.read_text(encoding="utf-8").splitlines(), 1):
        if not line.strip():
            continue
        match = re.fullmatch(r"([0-9a-f]{64})  ([A-Za-z0-9._/\-]+)", line)
        if not match:
            fail(f"payload/SHA256SUMS line {lineno} is malformed")
        expected, rel = match.groups()
        if rel in manifest:
            fail(f"duplicate manifest entry: {rel}")
        manifest[rel] = expected
    if set(manifest) != REQUIRED_PAYLOAD:
        missing = sorted(REQUIRED_PAYLOAD - set(manifest))
        extra = sorted(set(manifest) - REQUIRED_PAYLOAD)
        fail(f"manifest file set mismatch; missing={missing}, extra={extra}")
    for rel, expected in manifest.items():
        path = PAYLOAD / rel
        if not path.is_file():
            fail(f"missing payload file: {rel}")
        actual = sha256_hex(path.read_bytes())
        if actual != expected:
            fail(f"SHA-256 mismatch: {rel} (expected {expected}, got {actual})")
    return manifest


def collect_entries(with_mt: bool = False) -> list[tuple[Path, str]]:
    entries: list[tuple[Path, str]] = []
    for path in sorted(SRC.rglob("*")):
        if path.is_file() and "__pycache__" not in path.parts:
            entries.append((path, path.relative_to(SRC).as_posix()))
    for extra_name in ("README.md", "LICENSE"):
        extra = ROOT / extra_name
        if extra.is_file():
            entries.append((extra, extra_name))
    for path in sorted(PAYLOAD.rglob("*")):
        if path.is_file():
            entries.append((path, path.relative_to(ROOT).as_posix()))
    if with_mt:
        entries.append((MT_SOURCE, MT_ENTRY))
    return entries


def add_entry(archive: ZipFile, path: Path, arcname: str, data: bytes | None = None) -> None:
    info = ZipInfo(arcname, date_time=(2026, 12, 18, 0, 0, 0))
    info.external_attr = (0o100644 & 0xFFFF) << 16
    # Nested module ZIPs are already compressed; storing them saves install CPU.
    compression = ZIP_STORED if arcname.endswith(".zip") else ZIP_DEFLATED
    archive.writestr(info, path.read_bytes() if data is None else data, compress_type=compression, compresslevel=9)


def build_module(
    repo_slug: str | None = None,
    output_dir: Path | str | None = None,
    with_mt: bool = False,
) -> Path:
    if repo_slug is None:
        repo_slug = DEFAULT_REPO
    prop = read_module_prop()
    module_id = prop.get("id", "")
    version = prop.get("version", "")
    if module_id != MODULE_ID:
        fail(f"unexpected module id: {module_id!r}")
    if prop.get("name") != MODULE_NAME:
        fail(f"unexpected module name: {prop.get('name')!r}")
    if prop.get("author") != MODULE_AUTHOR:
        fail(f"unexpected module author: {prop.get('author')!r}")
    if not VERSION_RE.fullmatch(version):
        fail(f"unexpected module version: {version!r}")
    if not str(prop.get("versionCode", "")).isdigit() or not 0 < int(prop["versionCode"]) <= 2147483647:
        fail(f"invalid versionCode: {prop.get('versionCode')!r}")

    verify_payload()
    if with_mt:
        if not MT_SOURCE.is_file():
            fail(f"withMT source APK is missing: {MT_SOURCE}")
        actual_mt = sha256_hex(MT_SOURCE.read_bytes())
        if actual_mt != MT_SHA256:
            fail(f"withMT APK SHA-256 mismatch: expected {MT_SHA256}, got {actual_mt}")
    build_id = os.environ.get("OKH_BUILD_ID", "").strip()
    if not re.fullmatch(r"[A-Za-z0-9]{8}", build_id):
        build_id = "".join(secrets.choice(string.ascii_letters + string.digits) for _ in range(8))
    (SRC / "build-id").write_text(build_id + "\n", encoding="utf-8")

    for rel in REQUIRED_SOURCES:
        if not (SRC / rel).is_file():
            fail(f"missing source file: src/{rel}")
    actual_sources = {path.relative_to(SRC).as_posix() for path in SRC.rglob("*") if path.is_file()}
    unexpected_sources = sorted(actual_sources - set(REQUIRED_SOURCES))
    if unexpected_sources:
        fail(f"unexpected files under src/: {unexpected_sources}")

    entries = collect_entries(with_mt=with_mt)
    target_dir = Path(output_dir) if output_dir is not None else DIST
    target_dir.mkdir(parents=True, exist_ok=True)
    zip_name = artifact_name(version, with_mt=with_mt)
    output = target_dir / zip_name
    temp = target_dir / f".{zip_name}.tmp"
    if temp.exists():
        temp.unlink()

    prop_payload = module_prop_bytes(repo_slug)
    module_prop = read_module_prop_bytes(prop_payload.decode("utf-8"))
    with ZipFile(temp, "w", allowZip64=True) as archive:
        for path, arcname in entries:
            add_entry(archive, path, arcname, prop_payload if arcname == "module.prop" else None)

    with ZipFile(temp) as archive:
        bad = archive.testzip()
        if bad is not None:
            fail(f"ZIP CRC check failed at {bad}")
        names = archive.namelist()
        if len(names) != len(set(names)):
            fail("duplicate ZIP entries")
        if not all(name in names for name in REQUIRED_SOURCES):
            fail("ZIP is missing required source entries")
        if with_mt:
            if MT_ENTRY not in names:
                fail("withMT ZIP is missing its bundled MT Manager APK")
            if sha256_hex(archive.read(MT_ENTRY)) != MT_SHA256:
                fail("bundled MT Manager APK hash mismatch after ZIP round-trip")
        elif MT_ENTRY in names or any(name.startswith("mt/") for name in names):
            fail("default ZIP unexpectedly bundles MT Manager")
        packed_prop = read_module_prop_bytes(archive.read("module.prop").decode("utf-8"))
        if packed_prop.get("id") != MODULE_ID or packed_prop.get("version") != version:
            fail("packed module.prop is inconsistent")
        if repo_slug and packed_prop.get("updateJson") != update_json_url(repo_slug):
            fail("packed updateJson does not match repository")
        if not repo_slug and "updateJson" in packed_prop:
            fail("local build unexpectedly contains updateJson")

    temp.replace(output)
    digest = sha256_hex(output.read_bytes())
    checksum_path = target_dir / f"{zip_name}.sha256"
    checksum_path.write_text(f"{digest}  {zip_name}\n", encoding="utf-8", newline="\n")

    print(f"Built: {output}")
    print(f"Variant: {'withMT (bundled MT Manager)' if with_mt else 'default (no MT Manager APK)'}")
    print(f"Size:  {output.stat().st_size:,} bytes")
    print(f"Files: {len(entries)} entries ({len(REQUIRED_PAYLOAD)} verified payload files)")
    print(f"Name:  {module_prop.get('name')} | version={version} | versionCode={module_prop.get('versionCode')}")
    print(f"Update URL: {module_prop.get('updateJson', '(omitted)')}")
    print(f"SHA256: {digest}")
    return output


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Build the d3Ck's OneStepHidden module ZIP")
    parser.add_argument(
        "--repo",
        default=os.environ.get("ONESTEPHIDDEN_REPO") or os.environ.get("GITHUB_REPOSITORY") or DEFAULT_REPO,
        help=f"GitHub OWNER/REPO used for updateJson (default: ONESTEPHIDDEN_REPO, GITHUB_REPOSITORY, or {DEFAULT_REPO})",
    )
    parser.add_argument("--out-dir", type=Path, default=None, help="output directory (default: dist/)")
    parser.add_argument("--with-mt", action="store_true", help="bundle MT Manager APK and build the -withMT variant")
    args = parser.parse_args(argv)
    repo_slug = args.repo.strip() or DEFAULT_REPO
    if not REPO_RE.fullmatch(repo_slug):
        fail(f"invalid --repo value: {repo_slug!r} (expected OWNER/REPO)")
    build_module(repo_slug=repo_slug, output_dir=args.out_dir, with_mt=args.with_mt)
    return 0


if __name__ == "__main__":
    sys.exit(main())
