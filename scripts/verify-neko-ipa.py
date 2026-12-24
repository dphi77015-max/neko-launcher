"""Validate the first-party bundle layout of the full Amethyst-based IPA."""

import plistlib
import struct
import sys
import zipfile



def arm64_load_commands(archive, path):
    with archive.open(path) as binary:
        header = binary.read(32)
        if header[:8] != bytes.fromhex("cffaedfe0c000001"):
            raise ValueError(f"Expected thin arm64 Mach-O: {path}")
        count, length = struct.unpack_from("<II", header, 16)
        commands = binary.read(length)

    offset = 0
    for _ in range(count):
        kind, size = struct.unpack_from("<II", commands, offset)
        if size < 8 or offset + size > len(commands):
            raise ValueError(f"Invalid Mach-O load command: {path}")
        yield kind, commands[offset:offset + size]
        offset += size
    if offset != length:
        raise ValueError(f"Incomplete Mach-O load commands: {path}")


def verify_native_layout(archive, app, executable):
    commands = list(arm64_load_commands(archive, app + executable))
    if not any(kind == 0x1D for kind, _ in commands):
        raise ValueError("Application executable has no code signature")
    expected_ids = {
        "libOSMesa26.dylib": "@rpath/libOSMesa26.dylib",
        "libNekoMobileGLMoltenVK.dylib": "@rpath/libNekoMobileGLMoltenVK.dylib",
    }
    renderers = [*expected_ids, "libMobileGL.dylib", "libgl4metal.dylib", "libvulkan.1.dylib"]
    for library in renderers:
        properties = {}
        for kind, payload in arm64_load_commands(archive, app + "Frameworks/" + library):
            if kind in (0xC, 0xD):
                name_offset, = struct.unpack_from("<I", payload, 8)
                name = payload[name_offset:].split(b"\0", 1)[0].decode()
                properties.setdefault(kind, []).append(name)
            elif kind == 0x32:
                platform, minimum = struct.unpack_from("<II", payload, 8)
                properties.setdefault(kind, []).append((platform, minimum))
        if not any(platform == 2 for platform, _ in properties.get(0x32, [])):
            raise ValueError(f"{library} must target iPhoneOS")
        if library in expected_ids and properties.get(0xD) != [expected_ids[library]]:
            raise ValueError(f"Unexpected native install name: {library}")
        if library == "libMobileGL.dylib":
            imports = properties.get(0xC, [])
            if expected_ids["libNekoMobileGLMoltenVK.dylib"] not in imports or "@rpath/libMoltenVK.dylib" in imports:
                raise ValueError("Witch MobileGL must use its private MoltenVK dependency")
        if library == "libvulkan.1.dylib" and (2, (26 << 16) | (2 << 8)) not in properties.get(0x32, []):
            raise ValueError("Update the Zink iOS compatibility check for the new Vulkan loader")


def verify(filename):
    with zipfile.ZipFile(filename) as archive:
        names = archive.namelist()
        if len(names) != len(set(names)):
            raise ValueError("Duplicate ZIP paths")
        plists = [
            name for name in names
            if name.startswith("Payload/") and name.endswith(".app/Info.plist")
            and name.count("/") == 2
        ]
        if len(plists) != 1:
            raise ValueError("Expected one application in Payload")
        app = plists[0].rsplit("/", 1)[0] + "/"
        info = plistlib.loads(archive.read(plists[0]))
        if info["CFBundleIdentifier"] != "io.github.dphi77015max.neko":
            raise ValueError("Unexpected bundle ID")
        if info.get("CFBundleDisplayName", info.get("CFBundleName")) != "Neko Launcher":
            raise ValueError("Unexpected display name")
        schemes = {scheme for row in info["CFBundleURLTypes"] for scheme in row["CFBundleURLSchemes"]}
        if schemes != {"neko-launcher"}:
            raise ValueError("Unexpected launcher URL schemes")
        contents = {name[len(app):] for name in names if name.startswith(app)}
        required = {
            info["CFBundleExecutable"], "LICENSE", "libs/lwjgl/lwjgl.jar",
            "en.lproj/Localizable.strings",
        }
        required.update(f"java_runtimes/java-{v}-openjdk/release" for v in (8, 17, 21, 25))
        required.update("Frameworks/" + lib for lib in (
            "libgl4es_114.dylib", "libtinygl4angle.dylib", "libmobileglues.dylib",
            "libltw.dylib", "libgl4metal.dylib", "libMobileGL.dylib",
            "libNekoMobileGLMoltenVK.dylib", "libc++_cxx23.dylib", "libc++abi_cxx23.dylib", "libOSMesa.8.dylib", "libOSMesa26.dylib", "libMoltenVK.dylib",
        ))
        if required - contents:
            raise ValueError(f"Missing bundle entries: {sorted(required - contents)}")
        if "libs/lwjgl.jar" in contents:
            raise ValueError("LWJGL is present in the wildcard classpath")
        if any(name.startswith("zh") and ".lproj/" in name.split("/", 1)[0] + "/" for name in contents):
            raise ValueError("Unexpected Chinese launcher localization")
        for version in (8, 17, 21, 25):
            root = f"java_runtimes/java-{version}-openjdk/"
            if not any(name.startswith(root) and name.endswith("/libjvm.dylib") for name in contents):
                raise ValueError(f"Missing JVM library for Java {version}")
        verify_native_layout(archive, app, info["CFBundleExecutable"])
        print("Neko IPA bundle layout verified")


if __name__ == "__main__":
    verify(sys.argv[1])
