#!/usr/bin/env python3
"""Tests for repository-aware builds and GitHub release metadata generation."""

from __future__ import annotations

import contextlib
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "scripts"))
import build  # noqa: E402
import release_meta  # noqa: E402

REPO = "ExampleOwner/OneStepHidden"
_PROP = build.read_module_prop()
TAG = _PROP["version"]
VERSION_CODE = int(_PROP["versionCode"])
ARTIFACT = build.artifact_name(TAG)


class ReleaseMetadataTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory(prefix="onesterephidden-release-")
        self.out = Path(self.temp.name)
        with contextlib.redirect_stdout(io.StringIO()):
            self.release_zip = build.build_module(REPO, self.out)
        self.local_zip = self.out / "local" / build.artifact_name(TAG)
        # Build a repo-less edition in a separate directory for negative tests.
        with contextlib.redirect_stdout(io.StringIO()):
            built_local = build.build_module(None, self.local_zip.parent)
        self.assertEqual(built_local, self.local_zip)

    def tearDown(self) -> None:
        self.temp.cleanup()

    def test_release_artifact_name_and_update_pointer(self) -> None:
        self.assertEqual(self.release_zip.name, ARTIFACT)
        self.assertTrue((self.out / f"{ARTIFACT}.sha256").is_file())
        with ZipFile(self.release_zip) as archive:
            prop = build.read_module_prop_bytes(archive.read("module.prop").decode("utf-8"))
        self.assertEqual(prop["id"], "onekeyhidden")
        self.assertEqual(prop["name"], "d3Ck's OneStepHidden")
        self.assertEqual(prop["author"], "ds & d3Ck")
        self.assertEqual(prop["updateJson"], f"https://raw.githubusercontent.com/{REPO}/release-meta/update.json")
        self.assertNotIn("updateJson", (ROOT / "src" / "module.prop").read_text(encoding="utf-8"))

    def test_local_build_has_no_placeholder_update_json(self) -> None:
        with ZipFile(self.local_zip) as archive:
            prop = build.read_module_prop_bytes(archive.read("module.prop").decode("utf-8"))
        self.assertNotIn("updateJson", prop)

    def test_update_json_and_notes(self) -> None:
        update, notes, zip_path = release_meta.create_release_metadata(REPO, TAG, self.release_zip)
        self.assertEqual(zip_path, self.release_zip)
        self.assertEqual(
            update,
            {
                "version": TAG,
                "versionCode": VERSION_CODE,
                "zipUrl": f"https://github.com/{REPO}/releases/download/{TAG}/{ARTIFACT}",
                "changelog": f"https://raw.githubusercontent.com/{REPO}/{TAG}/CHANGELOG.md",
            },
        )
        expected_notes = release_meta.extract_release_notes((ROOT / "CHANGELOG.md").read_text(encoding="utf-8"), TAG)
        self.assertEqual(notes, expected_notes)
        self.assertGreater(len(notes.strip()), 10)
        self.assertFalse(notes.startswith("—"), "release notes exclude the heading date/decoration")
        self.assertNotIn("## ", notes)
        update_path, notes_path = release_meta.write_release_metadata(REPO, TAG, self.out / "meta", self.release_zip)
        self.assertEqual(json.loads(update_path.read_text(encoding="utf-8")), update)
        self.assertEqual(notes_path.read_text(encoding="utf-8"), notes)

    def test_notes_extraction_is_version_specific(self) -> None:
        text = "# Changelog\n\n## v1.1.0\n\nNew stuff.\n\n## v1.0.0\n\nFirst stuff.\n"
        self.assertEqual(release_meta.extract_release_notes(text, "v1.0.0"), "First stuff.\n")
        self.assertEqual(release_meta.extract_release_notes(text, "v1.1.0"), "New stuff.\n")
        dated = "## v1.2.0 — 2026-12-18\n\nDated stuff.\n"
        self.assertEqual(release_meta.extract_release_notes(dated, "v1.2.0"), "Dated stuff.\n")
        with self.assertRaises(SystemExit):
            release_meta.extract_release_notes(text, "v9.9.9")

    def test_tag_must_match_module_prop(self) -> None:
        with self.assertRaises(SystemExit):
            release_meta.create_release_metadata(REPO, "v999.0.0", self.release_zip)

    def test_local_build_without_update_json_is_rejected_for_release(self) -> None:
        with self.assertRaises(SystemExit):
            release_meta.create_release_metadata(REPO, TAG, self.local_zip)

    def test_wrong_repository_pointer_is_rejected(self) -> None:
        with self.assertRaises(SystemExit):
            release_meta.create_release_metadata("SomebodyElse/OtherRepo", TAG, self.release_zip)

    def test_tampered_checksum_is_rejected(self) -> None:
        sidecar = self.release_zip.with_name(self.release_zip.name + ".sha256")
        sidecar.write_text("0" * 64 + f"  {self.release_zip.name}\n", encoding="utf-8")
        with self.assertRaises(SystemExit):
            release_meta.create_release_metadata(REPO, TAG, self.release_zip)

    def test_invalid_repo_slug_is_rejected(self) -> None:
        with self.assertRaises(SystemExit):
            build.build_module("bad repo/name", self.out / "bad")


if __name__ == "__main__":
    unittest.main(verbosity=2)
