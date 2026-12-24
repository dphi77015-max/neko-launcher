#!/usr/bin/env python3
"""Linux compatibility helper for the vtool invocations in this build."""
import struct
import sys
from pathlib import Path

ARM64 = 0x0100000C
LC_BUILD_VERSION = 0x32
MIN_OS = {0x24: 1, 0x25: 2, 0x2f: 3, 0x30: 4}
PLATFORMS = {1: "MACOS", 2: "IOS", 3: "TVOS", 4: "WATCHOS"}

def slices(data):
    if data[:4] in (b"\xca\xfe\xba\xbe", b"\xca\xfe\xba\xbf"):
        fat64 = data[3] == 0xbf
        count = struct.unpack_from(">I", data, 4)[0]
        size = 32 if fat64 else 20
        if count > (len(data) - 8) // size:
            raise ValueError("invalid FAT table")
        for i in range(count):
            off = 8 + size * i
            cpu = struct.unpack_from(">I", data, off)[0]
            start, length = struct.unpack_from(">QQ" if fat64 else ">II", data, off + 8)
            if start + length > len(data):
                raise ValueError("invalid FAT slice")
            if cpu == ARM64:
                yield start, length
    else:
        yield 0, len(data)

def commands(data, start, length):
    if length < 32 or data[start:start+4] != b"\xcf\xfa\xed\xfe":
        raise ValueError("expected little-endian Mach-O 64-bit")
    cpu, = struct.unpack_from("<I", data, start + 4)
    if cpu != ARM64:
        return
    count, total = struct.unpack_from("<II", data, start + 16)
    pos, end = start + 32, start + 32 + total
    if end > start + length:
        raise ValueError("invalid load command table")
    for _ in range(count):
        cmd, size = struct.unpack_from("<II", data, pos)
        if size < 8 or pos + size > end:
            raise ValueError("invalid load command")
        if cmd == LC_BUILD_VERSION and size >= 24:
            yield pos, cmd, struct.unpack_from("<I", data, pos+8)[0]
        elif cmd in MIN_OS and size >= 16:
            yield pos, cmd, MIN_OS[cmd]
        pos += size

def version(text):
    parts = [int(v) for v in text.split(".")]
    parts += [0] * (3-len(parts))
    return (parts[0] << 16) | (parts[1] << 8) | parts[2]

def main():
    args = sys.argv[1:]
    file = Path(args[-1])
    data = bytearray(file.read_bytes())
    entries = [c for start,length in slices(data) for c in commands(data,start,length)]
    if not entries:
        raise ValueError("no ARM64 version load commands: " + str(file))
    if "-show" in args or "-show-build" in args:
        for pos,cmd,platform in entries:
            print("platform", PLATFORMS.get(platform, platform))
        return
    if args[:3] != ["-arch","arm64","-set-build-version"] or args[6:8] != ["-replace","-output"]:
        raise ValueError("unsupported vtool arguments")
    platform, minos, sdk = int(args[3]), version(args[4]), version(args[5])
    if platform != 2:
        raise ValueError("only iOS is supported by Linux workflow")
    for pos,cmd,_ in entries:
        if cmd == LC_BUILD_VERSION:
            struct.pack_into("<III", data, pos+8, platform, minos, sdk)
        else:
            struct.pack_into("<I", data, pos, 0x25)
            struct.pack_into("<II", data, pos+8, minos, sdk)
    output=Path(args[8])
    output.write_bytes(data)

if __name__ == "__main__":
    main()
