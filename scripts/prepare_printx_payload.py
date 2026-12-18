#!/usr/bin/env python3
"""Create the non-interactive Printx_Rubbish payload from the original ZIP.

The original module is a legacy install.sh module. When an existing
/data/media/0/Android/PrintX/清理垃圾 directory exists, its installer waits for
VOLUME key events (getevent), which would block a one-click install.

This repack keeps every original file/data byte-for-byte except:
  * removes install.sh
  * adds a tiny customize.sh that only prints a message

KernelSU then follows its normal non-interactive extraction path and keeps any
existing PrintX configuration untouched.
"""

from __future__ import annotations

import argparse
import sys
from hashlib import sha256
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

SOURCE_SHA256 = "e8582477eb7fe14f79fbbc78f50354cd16d10fee7eeef1ccceaf8387d00107ab"
CUSTOMIZE_SH = """#!/system/bin/sh
# OneStepHidden non-interactive repack. Keep existing PrintX configuration.
ui_print "- Printx_Rubbish extracted; existing PrintX configuration is preserved"
"""


def fail(message: str) -> None:
    raise SystemExit(f"PRINTX PAYLOAD FAILED: {message}")


def prepare(source: Path, destination: Path) -> str:
    if not source.is_file():
        fail(f"source ZIP not found: {source}")
    digest = sha256(source.read_bytes()).hexdigest()
    if digest != SOURCE_SHA256:
        fail(f"unexpected Printx source SHA-256: {digest}")

    destination.parent.mkdir(parents=True, exist_ok=True)
    temp = destination.with_name(f".{destination.name}.tmp")
    if temp.exists():
        temp.unlink()

    with ZipFile(source) as original, ZipFile(temp, "w", allowZip64=True) as repacked:
        infos = original.infolist()
        names = {info.filename for info in infos}
        if "install.sh" not in names:
            fail("source ZIP has no legacy install.sh")
        for info in infos:
            if info.filename in ("install.sh", "customize.sh"):
                continue
            copy = ZipInfo(info.filename, date_time=info.date_time)
            copy.create_system = info.create_system
            copy.external_attr = info.external_attr
            copy.internal_attr = info.internal_attr
            copy.compress_type = ZIP_DEFLATED
            repacked.writestr(copy, original.read(info.filename), compress_type=ZIP_DEFLATED, compresslevel=9)

        customize = ZipInfo("customize.sh", date_time=(2026, 12, 18, 0, 0, 0))
        customize.create_system = 3
        customize.external_attr = (0o100644 & 0xFFFF) << 16
        customize.compress_type = ZIP_DEFLATED
        repacked.writestr(customize, CUSTOMIZE_SH.encode("utf-8"), compress_type=ZIP_DEFLATED, compresslevel=9)

    with ZipFile(temp) as check:
        if check.testzip() is not None:
            fail("repacked ZIP CRC check failed")
        repacked_names = check.namelist()
        if "install.sh" in repacked_names or "customize.sh" not in repacked_names or "module.prop" not in repacked_names:
            fail("repacked ZIP entry set is invalid")
        if check.read("module.prop") != ZipFile(source).read("module.prop"):
            fail("module.prop changed during repack")

    temp.replace(destination)
    output_digest = sha256(destination.read_bytes()).hexdigest()
    print(f"Prepared: {destination}")
    print(f"Source:   {source}")
    print(f"SHA256:   {output_digest}")
    return output_digest


def main(argv: list[str] | None = None) -> int:
    root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="original A-循环清理...zip")
    parser.add_argument("--output", type=Path, default=root / "payload" / "06-printx_rubbish.zip")
    args = parser.parse_args(argv)
    prepare(args.source, args.output)
    return 0


if __name__ == "__main__":
    sys.exit(main())
