#!/usr/bin/env bash
set -euo pipefail
out="${1:?Expected output directory}"
mkdir -p "$out"
app="$out/NekoRendererPreview.app"
mkdir -p "$app/en.lproj"
cp Natives/resources/en.lproj/Localizable.strings "$app/en.lproj/"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>io.github.dphi77015max.neko.renderer-preview</string>
<key>CFBundleExecutable</key><string>NekoRendererPreview</string>
<key>CFBundleName</key><string>Neko Renderer Preview</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>UILaunchScreen</key><dict/>
<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
</dict></plist>
PLIST
xcrun --sdk iphonesimulator clang -target "$(uname -m)-apple-ios16.0-simulator" \
  -isysroot "$(xcrun --sdk iphonesimulator --show-sdk-path)" -fobjc-arc \
  -I Natives -framework UIKit -framework Foundation Natives/Preview/NekoRendererSmoke.m \
  -o "$app/NekoRendererPreview"
sim_json="$(xcrun simctl list devices available -j)"
id=io.github.dphi77015max.neko.renderer-preview
for family in iPhone iPad; do
  device="$(printf '%s' "$sim_json" | python3 -c '
import json, sys
runtimes = json.load(sys.stdin)["devices"]
for runtime in sorted(runtimes, key=lambda k: tuple(map(int, k.split("iOS-")[1].split("-"))) if "iOS-" in k else (), reverse=True):
    for device in runtimes[runtime]:
        if "iOS-" in runtime and device["name"].startswith(sys.argv[1]):
            print(device["udid"])
            raise SystemExit(0)
raise SystemExit("No simulator available for " + sys.argv[1])
' "$family")"
  xcrun simctl boot "$device"
  xcrun simctl bootstatus "$device" -b
  xcrun simctl install "$device" "$app"
  SIMCTL_CHILD_AppleLanguages='(en)' xcrun simctl launch "$device" "$id"
  data="$(xcrun simctl get_app_container "$device" "$id" data)"
  for ((attempt=0; attempt<20; attempt++)); do
    if [[ -f "$data/Documents/renderer-smoke.txt" ]]; then break; fi
    sleep 1
  done
  test "$(cat "$data/Documents/renderer-smoke.txt")" = PASS
  xcrun simctl io "$device" screenshot "$out/$family.png"
  xcrun simctl shutdown "$device"
done
