"""Stage Java 8, 17 and 21 from the verified Amethyst 2.1.3 release."""

import hashlib
from pathlib import Path, PurePosixPath
import shutil
import stat
import struct
import subprocess
import sys
import tempfile
import zipfile

ASSET = "AngelAuraAmethyst-2.1.3.ipa"
URL = f"https://github.com/catsruledogs/Amethyst-iOS-25/releases/download/2.1.3/{ASSET}"
DIGEST = "2c0d01d117b2dc8caa96fef7843429d5c331f4a90be33a9049dada17fe13ab65"
PREFIX = "Payload/AngelAuraAmethyst.app/java_runtimes/"
VERSIONS = ("java-8-openjdk", "java-17-openjdk", "java-21-openjdk")
DETECTOR_OFFSETS = {"java-17-openjdk": 0x7B3CD0, "java-21-openjdk": 0x81FB8C}
DETECTOR = bytes.fromhex("20008052c0035fd6")


def verified_download(cache):
    path = cache / ASSET
    if not path.exists():
        with tempfile.TemporaryDirectory(dir=cache) as temp:
            incoming = Path(temp) / ASSET
            subprocess.run(["curl", "--fail", "--location", "--retry", "3",
                            "--output", str(incoming), URL], check=True)
            check_digest(incoming)
            incoming.replace(path)
    else:
        check_digest(path)
    return path


def check_digest(path):
    with path.open("rb") as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    if digest != DIGEST:
        raise ValueError(f"Unexpected SHA-256 for {path}: {digest}")


def stage(archive_path, destination):
    entries = set()
    with zipfile.ZipFile(archive_path) as archive:
        for entry in archive.infolist():
            if not entry.filename.startswith(PREFIX) or entry.filename == PREFIX:
                continue
            name = entry.filename[len(PREFIX):].rstrip("/")
            parts = name.split("/")
            if parts[0] not in VERSIONS:
                continue
            if any(part in ("", ".", "..") for part in parts) or "\\" in name or name in entries:
                raise ValueError(f"Unsafe or duplicate runtime entry: {entry.filename}")
            entries.add(name)
            relative = PurePosixPath(name)
            target = destination.joinpath(*relative.parts)
            mode = entry.external_attr >> 16
            if entry.is_dir() and stat.S_ISDIR(mode):
                target.mkdir(parents=True, exist_ok=True)
            elif not entry.is_dir() and stat.S_ISREG(mode):
                target.parent.mkdir(parents=True, exist_ok=True)
                with archive.open(entry) as source, target.open("xb") as output:
                    shutil.copyfileobj(source, output)
                target.chmod(mode & 0o777)
            else:
                raise ValueError(f"Unsupported runtime entry type: {entry.filename}")

    for version in VERSIONS:
        root = destination / version
        metadata = (root / "release").read_text().splitlines()
        if not {'OS_ARCH="aarch64"', 'OS_NAME="Darwin"'}.issubset(metadata):
            raise ValueError(f"Unexpected runtime metadata: {version}")
        with (root / "lib/server/libjvm.dylib").open("rb") as binary:
            if binary.read(8) != struct.pack("<II", 0xFEEDFACF, 0x0100000C):
                raise ValueError(f"Expected arm64 JVM: {version}")
            if version in DETECTOR_OFFSETS:
                binary.seek(DETECTOR_OFFSETS[version])
                if binary.read(len(DETECTOR)) != DETECTOR:
                    raise ValueError(f"Unexpected mirror-mapping detector: {version}")
                if (root / ".amethyst-mirror-mapping").read_bytes() != b"amethyst-mirror-mapping-v1\n":
                    raise ValueError(f"Missing upstream mirror-mapping marker: {version}")


if __name__ == "__main__":
    cache, destination = map(Path, sys.argv[1:])
    stage(verified_download(cache), destination)
