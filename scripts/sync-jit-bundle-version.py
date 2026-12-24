"""Match the embedded extension's version and bundle ID to its host."""

from pathlib import Path
import plistlib
import sys


app = Path(sys.argv[1])
main_info = plistlib.loads((app / "Info.plist").read_bytes())
extension = app / "PlugIns/NekoJITHelper.appex/Info.plist"
helper_info = plistlib.loads(extension.read_bytes())
for key in ("CFBundleVersion", "CFBundleShortVersionString"):
    helper_info[key] = main_info[key]
helper_info["CFBundleIdentifier"] = main_info["CFBundleIdentifier"] + ".JITHelper"
extension.write_bytes(plistlib.dumps(helper_info))
