"""Validate the first-party bundle layout of the full Amethyst-based IPA."""

import plistlib
import struct
import sys
import zipfile
from pathlib import Path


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


def verify_native_layout(archive, app, executable, minimum_ios):
    commands = list(arm64_load_commands(archive, app + executable))
    if not any(kind == 0x1D for kind, _ in commands):
        raise ValueError("Application executable has no code signature")
    components = [int(part) for part in minimum_ios.split(".")]
    major, minor, patch = (components + [0, 0])[:3]
    expected_version = (major << 16) | (minor << 8) | patch
    if not any(kind == 0x32 and struct.unpack_from("<II", payload, 8) == (2, expected_version)
               for kind, payload in commands):
        raise ValueError(f"Executable deployment target does not match Info.plist iOS {minimum_ios}")
    if not any(kind == 0x32 and struct.unpack_from("<I", payload, 16)[0] == 16 << 16
               for kind, payload in commands):
        raise ValueError("Application executable must be tagged with the iOS 16.0 SDK")
    expected_ids = {
        "libOSMesa26.dylib": "@rpath/libOSMesa26.dylib",
        "libNekoMobileGLMoltenVK.dylib": "@rpath/libNekoMobileGLMoltenVK.dylib",
        "libtinygl4angle_metal.dylib": "@rpath/libtinygl4angle_metal.dylib",
        "libEGL_angle_metal.dylib": "@rpath/libEGL_angle_metal.dylib",
        "libGLESv2_angle_metal.dylib": "@rpath/libGLESv2_angle_metal.dylib",
        "libtglmt.dylib": "@rpath/libtglmt.dylib",
        "libgl4eszl2.dylib": "@rpath/libgl4eszl2.dylib",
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
        if library == "libtinygl4angle_metal.dylib":
            relative_imports = {name for name in properties.get(0xC, []) if name.startswith("@rpath/")}
            if relative_imports != {expected_ids["libEGL_angle_metal.dylib"], expected_ids["libGLESv2_angle_metal.dylib"]}:
                raise ValueError("ANGLE Metal must link to its own EGL and GLES libraries")
        if library in ("libEGL_angle_metal.dylib", "libGLESv2_angle_metal.dylib") and (2, 16 << 16) not in properties.get(0x32, []):
            raise ValueError("Update the ANGLE Metal minimum iOS check for the new native libraries")
        if library == "libvulkan.1.dylib" and (2, (26 << 16) | (2 << 8)) not in properties.get(0x32, []):
            raise ValueError("Update the Zink iOS compatibility check for the new Vulkan loader")


def verify_entitlements(archive, executable, is_trollstore):
    command = next(command for kind, command in arm64_load_commands(archive, executable) if kind == 0x1D)
    offset, size = struct.unpack_from("<II", command, 8)
    signature = archive.read(executable)[offset:offset + size]
    magic, length, count = struct.unpack_from(">III", signature)
    if magic != 0xFADE0CC0 or length > len(signature) or 12 + 8 * count > length:
        raise ValueError("Invalid embedded code signature")
    slots = dict(struct.unpack_from(">II", signature, 12 + 8 * i) for i in range(count))
    entitlement_offset = slots[5]
    entitlement_magic, entitlement_size = struct.unpack_from(">II", signature, entitlement_offset)
    if entitlement_magic != 0xFADE7171 or entitlement_offset + entitlement_size > length:
        raise ValueError("Invalid embedded entitlements")
    actual = plistlib.loads(signature[entitlement_offset + 8:entitlement_offset + entitlement_size], fmt=plistlib.FMT_XML)
    profile = "trollstore" if is_trollstore else "sideload"
    source = Path(__file__).resolve().parents[1] / f"entitlements.{profile}.xml"
    with source.open("rb") as expected:
        if actual != plistlib.load(expected, fmt=plistlib.FMT_XML):
            raise ValueError(f"Application entitlements differ from the {profile} profile")


def verify_jit_helper(archive, app, info):
    extension = app + "PlugIns/NekoJITHelper.appex/"
    helper = plistlib.loads(archive.read(extension + "Info.plist"))
    if helper["CFBundleIdentifier"] != info["CFBundleIdentifier"] + ".JITHelper":
        raise ValueError("JIT helper bundle identifier does not match its host")
    for key in ("CFBundleVersion", "CFBundleShortVersionString"):
        if helper[key] != info[key]:
            raise ValueError(f"JIT helper {key} does not match its host")
    if helper["NSExtension"]["NSExtensionPrincipalClass"] != "NekoJITHelperHandler":
        raise ValueError("Unexpected JIT extension entry point")
    names = (extension + helper["CFBundleExecutable"], app + "Frameworks/StikJIT.framework/StikJIT")
    for binary in names:
        commands = tuple(arm64_load_commands(archive, binary))
        if not any(kind == 0x32 and struct.unpack_from("<I", payload, 8)[0] == 2 for kind, payload in commands):
            raise ValueError(f"Expected an iPhoneOS JIT binary: {binary}")
        if not any(kind == 0x1D for kind, _ in commands):
            raise ValueError(f"JIT binary has no embedded signature: {binary}")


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
            "LICENSE-ANGLE", "LICENSE-StikJIT", "LICENSE-TGLMT", "LICENSE-TGLMT-glslang",
            "LICENSE-TGLMT-SPIRV-Cross",
            "en.lproj/Localizable.strings",
            "Assets.car", "AppIcon-Light60x60@2x.png", "AppIcon-Light76x76@2x~ipad.png",
            "Base.lproj/LaunchScreen.storyboardc/Info.plist",
            "UniversalJIT26.js", "UniversalJIT26Extension.js",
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
        if "libs/arc_dns_injector.jar" in contents:
            raise ValueError("Bundle contains the removed DNS injection agent")
        if any(name.startswith("zh") and ".lproj/" in name.split("/", 1)[0] + "/" for name in contents):
            raise ValueError("Unexpected Chinese launcher localization")
        for version in (8, 17, 21, 25):
            root = f"java_runtimes/java-{version}-openjdk/"
            if not any(name.startswith(root) and name.endswith("/libjvm.dylib") for name in contents):
                raise ValueError(f"Missing JVM library for Java {version}")
        verify_native_layout(archive, app, info["CFBundleExecutable"], info["MinimumOSVersion"])
        verify_entitlements(archive, app + info["CFBundleExecutable"], Path(filename).suffix == ".tipa")
        verify_jit_helper(archive, app, info)
        bad_entry = archive.testzip()
        if bad_entry:
            raise ValueError(f"Invalid ZIP entry: {bad_entry}")
        print("Neko IPA bundle layout, resources, entitlements and ZIP integrity verified")


if __name__ == "__main__":
    verify(sys.argv[1])
