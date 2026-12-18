#!/usr/bin/env python3
"""Validate a release ZIP and produce update.json plus tag-specific notes.

The GitHub workflow calls this after building and testing, before creating the
GitHub Release. update.json points at the immutable release asset and at the
CHANGELOG.md snapshot carried by the tag itself.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from zipfile import BadZipFile, ZipFile

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
import build  # noqa: E402


def fail(message: str) -> None:
    raise SystemExit(f"RELEASE METADATA FAILED: {message}")


def extract_release_notes(changelog_text: str, tag: str) -> str:
    heading = re.search(rf"^##[ \t]+{re.escape(tag)}[^\n]*", changelog_text, flags=re.MULTILINE)
    if heading is None:
        fail(f"CHANGELOG.md has no '## {tag}' section")
    rest = changelog_text[heading.end():]
    next_heading = re.search(r"^##\s+", rest, flags=re.MULTILINE)
    section = rest[: next_heading.start()] if next_heading else rest
    notes = section.strip()
    if not notes:
        fail(f"CHANGELOG.md section for {tag} is empty")
    return notes + "\n"


def create_release_metadata(
    repo_slug: str,
    tag: str,
    zip_path: Path | str | None = None,
    changelog_path: Path | str | None = None,
) -> tuple[dict[str, object], str, Path]:
    if not build.REPO_RE.fullmatch(repo_slug):
        fail(f"invalid GitHub repository slug: {repo_slug!r}")
    if not build.VERSION_RE.fullmatch(tag):
        fail(f"tag must look like v1.2.3 or v1.2.3fix, got {tag!r}")

    zip_file = Path(zip_path) if zip_path is not None else ROOT / "dist" / build.artifact_name(tag)
    if not zip_file.is_file():
        fail(f"release ZIP not found: {zip_file}")

    sidecar = zip_file.with_name(zip_file.name + ".sha256")
    if not sidecar.is_file():
        fail(f"checksum sidecar not found: {sidecar}")
    sidecar_parts = sidecar.read_text(encoding="utf-8").split()
    if len(sidecar_parts) != 2 or sidecar_parts[1] != zip_file.name:
        fail(f"malformed checksum sidecar: {sidecar}")
    actual_digest = build.sha256_hex(zip_file.read_bytes())
    if sidecar_parts[0].lower() != actual_digest:
        fail(f"checksum sidecar does not match ZIP: {sidecar}")

    try:
        with ZipFile(zip_file) as archive:
            bad = archive.testzip()
            if bad is not None:
                fail(f"ZIP CRC failure at {bad}")
            packed_prop_text = archive.read("module.prop").decode("utf-8")
    except (BadZipFile, KeyError, UnicodeDecodeError) as exc:
        fail(f"cannot read module.prop from release ZIP: {exc}")

    source_prop = build.read_module_prop()
    packed_prop = build.read_module_prop_bytes(packed_prop_text)
    for key in ("id", "name", "version", "versionCode", "author", "description"):
        if packed_prop.get(key) != source_prop.get(key):
            fail(f"ZIP module.prop field {key!r} does not match src/module.prop")

    if packed_prop.get("version") != tag:
        fail(f"tag {tag!r} does not match module.prop version {packed_prop.get('version')!r}")
    if packed_prop.get("id") != build.MODULE_ID:
        fail(f"unexpected module id in release ZIP: {packed_prop.get('id')!r}")
    if packed_prop.get("name") != build.MODULE_NAME:
        fail(f"unexpected module name in release ZIP: {packed_prop.get('name')!r}")
    if packed_prop.get("author") != build.MODULE_AUTHOR:
        fail(f"unexpected module author in release ZIP: {packed_prop.get('author')!r}")
    try:
        version_code = int(str(packed_prop.get("versionCode", "")))
    except ValueError:
        fail("versionCode in release ZIP is not an integer")
    if not 0 < version_code <= 2147483647:
        fail(f"versionCode out of range: {version_code}")

    expected_update_url = build.update_json_url(repo_slug)
    if packed_prop.get("updateJson") != expected_update_url:
        fail(
            "release ZIP updateJson is missing or points at another repository; "
            f"expected {expected_update_url}, got {packed_prop.get('updateJson')!r}. "
            "Rebuild with: python3 build.py --repo OWNER/REPO"
        )

    changelog_file = Path(changelog_path) if changelog_path is not None else ROOT / "CHANGELOG.md"
    if not changelog_file.is_file():
        fail(f"changelog not found: {changelog_file}")
    notes = extract_release_notes(changelog_file.read_text(encoding="utf-8"), tag)

    update = {
        "version": tag,
        "versionCode": version_code,
        "zipUrl": f"https://github.com/{repo_slug}/releases/download/{tag}/{zip_file.name}",
        "changelog": f"https://raw.githubusercontent.com/{repo_slug}/{tag}/CHANGELOG.md",
    }
    return update, notes, zip_file


def write_release_metadata(
    repo_slug: str,
    tag: str,
    output_dir: Path | str,
    zip_path: Path | str | None = None,
    changelog_path: Path | str | None = None,
) -> tuple[Path, Path]:
    update, notes, _ = create_release_metadata(repo_slug, tag, zip_path, changelog_path)
    out = Path(output_dir)
    out.mkdir(parents=True, exist_ok=True)
    update_path = out / "update.json"
    notes_path = out / "release-notes.md"
    update_path.write_text(json.dumps(update, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
    notes_path.write_text(notes, encoding="utf-8", newline="\n")
    return update_path, notes_path


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Generate update.json and release notes for a built ZIP")
    parser.add_argument("--repo", required=True, help="GitHub OWNER/REPO")
    parser.add_argument("--tag", required=True, help="release tag/version, e.g. v1.0.0")
    parser.add_argument("--zip", type=Path, default=None, help="built ZIP path")
    parser.add_argument("--changelog", type=Path, default=None, help="CHANGELOG.md path")
    parser.add_argument("--output-dir", type=Path, required=True, help="where update.json and release-notes.md go")
    args = parser.parse_args(argv)
    update, notes, zip_file = create_release_metadata(
        args.repo, args.tag, zip_path=args.zip, changelog_path=args.changelog
    )
    update_path, notes_path = write_release_metadata(
        args.repo, args.tag, args.output_dir, zip_path=args.zip, changelog_path=args.changelog
    )
    print(f"Release ZIP: {zip_file.name}")
    print(f"update.json: {update_path}")
    print(f"notes:       {notes_path}")
    print(json.dumps(update, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
