#!/usr/bin/env python3
"""Verify the upstream Witch JDK-Java_iOS release and stage the four iOS JREs."""
import argparse
import hashlib
from pathlib import Path
import re
import struct
import tarfile
import tempfile


def check_ios_arm64(path):
    with path.open("rb") as binary:
        header = binary.read(32)
        magic, cpu, _, _, count, size, _, _ = struct.unpack("<8I", header)
        if magic != 0xFEEDFACF or cpu != 0x0100000C or size > 1024 * 1024:
            raise ValueError(f"{path}: expected a thin arm64 Mach-O")
        commands = binary.read(size)
    offset = 0
    for _ in range(count):
        command, length = struct.unpack_from("<II", commands, offset)
        if length < 8 or offset + length > size:
            break
        if command == 0x25 or (
            command == 0x32 and length >= 24
            and struct.unpack_from("<I", commands, offset + 8)[0] == 2
        ):
            return
        offset += length
    raise ValueError(f"{path}: no iPhoneOS load command")


def stage_runtime(archive, digest, destination, version):
    with archive.open("rb") as stream:
        actual = hashlib.file_digest(stream, "sha256").hexdigest()
    if actual != digest:
        raise ValueError(f"{archive.name}: SHA-256 {actual}, expected {digest}")
    with tempfile.TemporaryDirectory(dir=destination.parent) as staging:
        stage = Path(staging)
        with tarfile.open(archive, "r:xz") as runtime:
            def extraction_filter(member, target):
                if member.name.startswith("/") or ".." in member.name.split("/"):
                    raise tarfile.FilterError(f"Invalid runtime path: {member.name}")
                if not (member.isfile() or member.isdir() or member.issym()):
                    raise tarfile.FilterError(f"Invalid runtime member: {member.name}")
                if member.issym() and member.linkname.startswith("/"):
                    raise tarfile.FilterError(f"Absolute runtime symlink: {member.name}")
                return tarfile.data_filter(member, target)

            runtime.extractall(stage, filter=extraction_filter)
        release = (stage / "release").read_text()
        match = re.search(r'^JAVA_VERSION="(?:1\.)?(\d+)(?:[._+\-][^"]*)?"$', release, re.M)
        if not match or int(match[1]) != version:
            raise ValueError(f"{archive.name}: expected Java {version}")
        jvm = stage / "lib/server/libjvm.dylib"
        if version == 8 and not jvm.exists():
            jvm = stage / "lib/libjvm.dylib"
        check_ios_arm64(jvm)
        with jvm.open("rb") as stream:
            jvm_digest = hashlib.file_digest(stream, "sha256").hexdigest()
        stage.rename(destination)
        print(f"Java {version}: archive SHA-256 {actual}, libjvm SHA-256 {jvm_digest}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archives", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    args.destination.mkdir(parents=True, exist_ok=True)
    lock = Path(__file__).with_name("jre-runtime-sha256.txt")
    for line in lock.read_text().splitlines():
        digest, name = line.split()
        version = int(re.fullmatch(r"jre(8|17|21|25)-ios-aarch64.tar.xz", name)[1])
        stage_runtime(args.archives / name, digest,
                      args.destination / f"java-{version}-openjdk", version)


if __name__ == "__main__":
    main()
