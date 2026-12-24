"""Validate the first-party bundle layout of the full Amethyst-based IPA."""

import plistlib
import sys
import zipfile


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
        with archive.open(app + info["CFBundleExecutable"]) as executable:
            if executable.read(8) != bytes.fromhex("cffaedfe0c000001"):
                raise ValueError("Expected a thin arm64 Mach-O application executable")
        print("Neko IPA bundle layout verified")


if __name__ == "__main__":
    verify(sys.argv[1])
