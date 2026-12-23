#!/usr/bin/env python3
"""Check the renderer catalog against the packages committed to this repository."""
import hashlib
import json
from pathlib import Path
import re
from zipfile import ZipFile

root = Path(__file__).resolve().parents[1] / "renderer-repo"
catalog = json.loads((root / "index.json").read_text())
if catalog.get("schema") != 1 or not catalog.get("renderers"):
    raise SystemExit("Missing renderer catalog or unsupported schema")

identifiers = set()
for entry in catalog["renderers"]:
    name = entry["file"]
    if not re.fullmatch(r"plugins/[a-zA-Z0-9][a-zA-Z0-9._-]*\.zip", name):
        raise SystemExit(f"Invalid renderer package path: {name}")
    if entry["id"] in identifiers:
        raise SystemExit(f"Duplicate renderer ID: {entry['id']}")
    identifiers.add(entry["id"])
    package = root / name
    with package.open("rb") as stream:
        actual = hashlib.file_digest(stream, "sha256").hexdigest()
    if actual != entry["sha256"] or package.stat().st_size != entry["size"]:
        raise SystemExit(f"Unexpected renderer package hash or size: {name}")
    with ZipFile(package) as archive:
        if archive.testzip() is not None:
            raise SystemExit(f"ZIP CRC check failed: {name}")
    print(f"{entry['id']}: {actual}")
