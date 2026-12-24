#!/usr/bin/env python3
"""Check the renderer catalog against the packages committed to this repository."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import stat
from zipfile import ZipFile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--stage-zink", type=Path, metavar="APP_BUNDLE")
args = parser.parse_args()

root = Path(__file__).resolve().parents[1] / "renderer-repo"
catalog = json.loads((root / "index.json").read_text())
if catalog.get("schema") != 1 or not catalog.get("renderers"):
    raise SystemExit("Missing renderer catalog or unsupported schema")

identifiers = set()
zink = None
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
        members = archive.infolist()
        if any(not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", item.filename)
               or stat.S_ISLNK(item.external_attr >> 16) for item in members):
            raise SystemExit(f"Invalid renderer ZIP members: {name}")
        manifest = json.loads(archive.read("manifest.json"))
        if (manifest["id"] != entry["id"] or manifest["version"] != entry["version"]
                or "arm64" not in manifest["abi"]):
            raise SystemExit(f"Renderer manifest disagrees with catalog: {name}")
        if sorted(archive.namelist()) != sorted(["manifest.json", manifest["dylib"]]):
            raise SystemExit(f"Unexpected renderer ZIP contents: {name}")
        if entry["id"] == "zink26":
            if manifest["dylib"] != "libOSMesa26.dylib":
                raise SystemExit("Invalid Zink library name")
            if args.stage_zink:
                zink = (archive.read("manifest.json"), archive.read("libOSMesa26.dylib"))
    print(f"{entry['id']}: {actual}")


if args.stage_zink:
    if zink is None:
        raise SystemExit("Zink is missing from the validated renderer catalog")
    manifest, library = zink
    destination = args.stage_zink / "builtin-renderers/zink26"
    destination.mkdir(parents=True, exist_ok=True)
    (destination / "manifest.json").write_bytes(manifest)
    (args.stage_zink / "Frameworks/libOSMesa26.dylib").write_bytes(library)
