#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later

from __future__ import annotations

import argparse
import hashlib
import os
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--archive", type=Path, required=True)
    parser.add_argument("--descriptor", type=Path, required=True)
    parser.add_argument("--release", default="starter-20260928-boot-base-r1")
    args = parser.parse_args()

    archive = args.archive
    size = archive.stat().st_size
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    architecture = "aarch64"
    file_name = f"uml-boot-base-{architecture}.cpio.gz"

    lines = [
        "# SPDX-License-Identifier: GPL-2.0-or-later",
        f"UML_BOOT_BASE_SCHEMA=1",
        f"UML_BOOT_BASE_RELEASE='{args.release}'",
        f"UML_BOOT_BASE_FILE='{file_name}'",
        f"UML_BOOT_BASE_ARCHITECTURE='{architecture}'",
        f"UML_BOOT_BASE_SIZE={size}",
        f"UML_BOOT_BASE_SHA256='{digest}'",
    ]
    args.descriptor.parent.mkdir(parents=True, exist_ok=True)
    args.descriptor.write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
