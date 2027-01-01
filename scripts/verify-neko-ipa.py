"""Verify the full Neko Launcher bundle without requiring Apple tooling."""

import plistlib
import sys
import zipfile
from pathlib import Path


JAVA_VERSIONS = (8, 17, 21, 25)
REQUIRED_FRAMEWORKS = (
    "libMoltenVK.dylib",
    "libOSMesa.8.dylib",
    "libgl4es_114.dylib",
    "libvulkan.1.dylib",
)
MINECRAFT_ASSET_PATHS = (
    "/.minecraft/assets/",
    "/minecraft/assets/",
    "/assets/indexes/",
    "/assets/objects/",
    "/assets/minecraft/",
)


def verify(filename):
    with zipfile.ZipFile(filename) as archive:
        names = archive.namelist()
        if len(names) != len(set(names)):
            raise ValueError("IPA contains duplicate ZIP paths")

        info_paths = [
            name for name in names
            if name.startswith("Payload/") and name.endswith(".app/Info.plist")
            and name.count("/") == 2
        ]
        if len(info_paths) != 1:
            raise ValueError("Expected one app bundle in Payload")

        app = info_paths[0].rsplit("/", 1)[0] + "/"
        info = plistlib.loads(archive.read(info_paths[0]))
        if info.get("CFBundleIdentifier") != "io.github.dphi77015max.neko":
            raise ValueError("Unexpected Neko Launcher bundle identifier")
        executable = info.get("CFBundleExecutable")
        if not executable or app + executable not in names:
            raise ValueError("Launcher executable is missing")

        contents = {name[len(app):] for name in names if name.startswith(app)}
        required = {
            "Assets.car",
            "libs/lwjgl/lwjgl.jar",
            "Frameworks/libmobileglues.dylib",
            "Frameworks/libtinygl4angle.dylib",
        }
        if (Path(__file__).resolve().parents[1] / "Natives/resources/NekoLauncherLogo.jpeg").is_file():
            required.add("NekoLauncherLogo.jpeg")
        required.update(f"java_runtimes/java-{version}-openjdk/release" for version in JAVA_VERSIONS)
        required.update(
            f"java_runtimes/java-{version}-openjdk/lib/server/libjvm.dylib"
            for version in JAVA_VERSIONS
        )
        required.update("Frameworks/" + name for name in REQUIRED_FRAMEWORKS)
        if required - contents:
            raise ValueError(f"Missing full-build entries: {sorted(required - contents)}")

        if any(marker in f"/{name}" for name in contents for marker in MINECRAFT_ASSET_PATHS):
            raise ValueError("IPA must not bundle Minecraft game assets")

        if "libs/lwjgl.jar" in contents:
            raise ValueError("Unexpected wildcard LWJGL jar")
        bad_entry = archive.testzip()
        if bad_entry:
            raise ValueError(f"Corrupt IPA archive entry: {bad_entry}")
        print("Full Neko Launcher IPA layout, Java runtimes, renderers, and ZIP integrity verified")


if __name__ == "__main__":
    verify(sys.argv[1])
