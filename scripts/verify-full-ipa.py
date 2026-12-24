#!/usr/bin/env python3
"""Reject incomplete Neko sideload packages on the macOS build runner."""
from pathlib import Path, PurePosixPath
import plistlib
import posixpath
import re
import stat
import subprocess
import sys
from tempfile import TemporaryDirectory
import zipfile


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify(ipa, directory):
    with zipfile.ZipFile(ipa) as archive:
        require(archive.testzip() is None, "IPA contains a corrupt ZIP member")
        members = archive.infolist()
        paths = [PurePosixPath(info.filename) for info in members]
        require(all(not path.is_absolute() and ".." not in path.parts for path in paths),
                "IPA contains an unsafe ZIP path")
        require(len(paths) == len(set(paths)), "IPA contains duplicate ZIP paths")
        for item, path in zip(members, paths):
            if not stat.S_ISLNK(item.external_attr >> 16):
                continue
            target = PurePosixPath(archive.read(item).decode("utf-8"))
            resolved = PurePosixPath(posixpath.normpath(str(path.parent / target)))
            app_path = PurePosixPath(*path.parts[:2])
            require(len(path.parts) > 2 and not target.is_absolute() and resolved.is_relative_to(app_path),
                    f"Unsafe ZIP symlink: {item.filename}")
    # ditto preserves app-bundle symlinks and executable modes.
    subprocess.run(["ditto", "-x", "-k", str(ipa), str(directory)], check=True)
    apps = list((directory / "Payload").glob("*.app"))
    require(len(apps) == 1, "Expected a single application in Payload")
    app = apps[0].resolve()
    for path in app.rglob("*"):
        if path.is_symlink():
            require(path.resolve().is_relative_to(app), f"Symlink escapes app bundle: {path}")
    info = plistlib.loads((app / "Info.plist").read_bytes())
    require(info["CFBundleIdentifier"] == "io.github.dphi77015max.neko", "Unexpected bundle ID")
    require(info["CFBundleDisplayName"] == "Neko Launcher", "Unexpected app display name")
    executable = app / info["CFBundleExecutable"]
    helper = app / "PlugIns/PrismaJITHelper.appex"
    helper_info = plistlib.loads((helper / "Info.plist").read_bytes())
    runtimes = app / "java_runtimes"
    framework_binaries = [
        "libgl4eszl2.dylib", "libnggl4es.dylib", "libtinygl4angle.dylib",
        "libmobileglues.dylib", "libltw.dylib", "libOSMesa.8.dylib",
        "libMoltenVK.dylib", "libOSMesa26.dylib", "libPrismaJITCoordinator.dylib",
        "libEGL.framework/libEGL", "libGLESv2.framework/libGLESv2",
        "liblwjgl.dylib", "liblwjgl_spng.dylib", "libSDL3.dylib", "libjnidispatch.dylib",
    ]
    binaries = [executable, helper / helper_info["CFBundleExecutable"], helper / "PrismaJITDirect"]
    binaries += [app / "Frameworks" / binary for binary in framework_binaries]
    for version in (8, 17, 21, 25):
        runtime = runtimes / f"java-{version}-openjdk"
        require((runtime / "release").is_file(), f"Missing Java {version} release metadata")
        for name in ("libjvm.dylib", "libjli.dylib", "libjava.dylib", "libawt_xawt.dylib"):
            libraries = list(runtime.glob(f"lib/**/{name}"))
            require(bool(libraries), f"Missing Java {version} library: {name}")
            binaries.extend(libraries)

    for binary in binaries:
        subprocess.run(["xcrun", "lipo", str(binary), "-verify_arch", "arm64"], check=True)
        build = subprocess.check_output(["xcrun", "vtool", "-arch", "arm64", "-show-build", str(binary)],
                                        text=True)
        require(re.search(r"(?im)^\s*platform\s+ios\s*$", build) or "LC_VERSION_MIN_IPHONEOS" in build,
                f"Expected iPhoneOS binary: {binary.relative_to(app)}")
        load_commands = subprocess.check_output(["otool", "-arch", "arm64", "-l", str(binary)], text=True)
        require("LC_CODE_SIGNATURE" in load_commands, f"Missing signature: {binary.relative_to(app)}")
        subprocess.run(["otool", "-arch", "arm64", "-L", str(binary)], check=True)

    entitlements = plistlib.loads(subprocess.check_output(["ldid", "-e", str(executable)]))
    require(entitlements == {"get-task-allow": True}, "Unexpected ad hoc signing entitlements")
    for relative in ("Assets.car", "AppIcon60x60@2x.png", "vi.lproj/Localizable.strings",
                     "renderer-catalog.json", "builtin-renderers/zink26/manifest.json", "libs/launcher.jar", "libs/lwjgl-333/lwjgl.jar", "libs/lwjgl-341/lwjgl.jar",
                     "Base.lproj/LaunchScreen.storyboardc/Info.plist"):
        require((app / relative).is_file(), f"Missing bundle resource: {relative}")
    print(f"Verified structural package checks for {ipa.name} ({ipa.stat().st_size} bytes)")


if __name__ == "__main__":
    with TemporaryDirectory() as temporary_directory:
        verify(Path(sys.argv[1]).resolve(), Path(temporary_directory))
