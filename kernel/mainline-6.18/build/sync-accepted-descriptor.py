#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later

from __future__ import annotations

import argparse
import json
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--bundle-dir", type=Path, required=True)
    parser.add_argument("--descriptor", type=Path, required=True)
    args = parser.parse_args()

    manifest = json.loads(
        (args.bundle_dir / "kernel-artifact.json").read_text(encoding="utf-8")
    )
    fields = [
        ("SCHEMA", manifest["schema_version"]),
        ("RELEASE_ID", manifest["release_id"]),
        ("DIRECTORY_NAME", manifest["directory_name"]),
        ("FAMILY", manifest["family"]),
        ("SLICE", manifest["slice"]),
        ("RELEASE", manifest["release"]),
        ("PAGE_SIZE", manifest["page_size"]),
        ("FINAL_TREE", manifest["source"]["final_tree"]),
        ("ABI_VERSION", manifest["abi"]["version"]),
        ("ABI_FINGERPRINT", manifest["abi"]["fingerprint"]),
    ]
    lines = ["# SPDX-License-Identifier: GPL-2.0-or-later"]
    for key, value in fields:
        lines.append(f"UML_KERNEL_ARTIFACT_{key}='{value}'")
    args.descriptor.parent.mkdir(parents=True, exist_ok=True)
    args.descriptor.write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
