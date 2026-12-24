"""Stage the Prisma Mesa 26 OSMesa build with its distinct Mach-O identity."""
import hashlib
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import zipfile

package = Path(__file__).resolve().parents[1] / "renderer-sources/zink26-26.3.1.zip"
digest = "7768656ed7dce75568a8a7daac3a424ee731897430079395a9556b945c7bb72d"
if hashlib.sha256(package.read_bytes()).hexdigest() != digest:
    sys.exit("Unexpected Prisma Zink package checksum")

destination = Path(sys.argv[1]) / "libOSMesa26.dylib"
with tempfile.TemporaryDirectory(dir=destination.parent) as directory:
    staged = Path(directory) / destination.name
    with zipfile.ZipFile(package) as archive:
        if sorted(archive.namelist()) != ["libOSMesa26.dylib", "manifest.json"]:
            sys.exit("Unexpected Prisma Zink package contents")
        staged.write_bytes(archive.read(staged.name))
    subprocess.run(["xcrun", "lipo", str(staged), "-verify_arch", "arm64"], check=True)
    platform = subprocess.check_output(["xcrun", "vtool", "-show-build", str(staged)], text=True)
    if not re.search(r"^\s*platform\s+IOS\s*$", platform, re.MULTILINE):
        sys.exit("The Prisma Zink binary must target iPhoneOS")
    subprocess.run(["xcrun", "install_name_tool", "-id", "@rpath/" + staged.name, str(staged)], check=True)
    staged.replace(destination)
