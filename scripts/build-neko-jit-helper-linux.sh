#!/usr/bin/env bash
# Cross-builds the JIT app extension and StikJIT on Linux (no Xcode).
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
output=${1:?Expected output directory}
sdk=${2:?Expected iPhoneOS SDK path}
swiftbin=${3:?Expected Swift toolchain bin directory}
mkdir -p "$output"
output=$(cd "$output" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

stik=$work/stikjit
revision=b3e01a30ded4cd0b27cf1b6bd42f123bbdf49c3a
git init -q "$stik"
git -C "$stik" fetch --depth=1 https://github.com/StikDebug/StikJIT.git "$revision"
git -C "$stik" checkout -q --detach FETCH_HEAD
test "$(git -C "$stik" rev-parse HEAD)" = "$revision"

# The Theos SDK omits the API notes that give Dispatch/os types their Swift names.
notes=https://raw.githubusercontent.com/swiftlang/swift/swift-6.1.2-RELEASE/apinotes
curl --fail --silent --show-error --location -o "$sdk/usr/include/dispatch/Dispatch.apinotes" "$notes/Dispatch.apinotes"
echo "b354c48b4da0c515870e9e1c5280b0cb62e7cdb1302b91957048c17ff657481a  $sdk/usr/include/dispatch/Dispatch.apinotes" | sha256sum -c -
curl --fail --silent --show-error --location -o "$work/os.apinotes" "$notes/os.apinotes"
if [[ -d "$sdk/usr/include/os" ]]; then cp "$work/os.apinotes" "$sdk/usr/include/os/os.apinotes"; fi
mkdir -p "$work/apinotes"
cp "$sdk/usr/include/dispatch/Dispatch.apinotes" "$work/os.apinotes" "$work/apinotes/"
# The Linux toolchain ships its own libdispatch module that would shadow the SDK's,
# so expose only the compiler headers and shims from its resource directory.
resources=$swiftbin/../lib/swift
mkdir -p "$work/resources"
ln -s "$(cd "$resources/clang" && pwd -P)" "$work/resources/clang"
ln -s "$(cd "$resources/shims" && pwd -P)" "$work/resources/shims"
cp -R "$work/apinotes" "$work/resources/apinotes"

framework=$output/Frameworks/StikJIT.framework
appex=$output/PlugIns/NekoJITHelper.appex
mkdir -p "$framework" "$appex" "$work/modules"
target=arm64-apple-ios17.4
swift=("$swiftbin/swiftc" -target "$target" -sdk "$sdk" -O -wmo -parse-as-library
    -resource-dir "$work/resources" -swift-version 5 -runtime-compatibility-version none -module-cache-path "$work/cache"
    -Xcc -fapinotes-modules -Xcc -iapinotes-modules -Xcc "$work/apinotes")
link=("$swiftbin/clang" -target "$target" -isysroot "$sdk" -fuse-ld=lld --ld-path=/usr/bin/ld64.lld-18
    -L"$sdk/usr/lib/swift" -framework Foundation -framework JavaScriptCore
    -framework Network -framework Security -framework CFNetwork
    -framework SystemConfiguration -framework IOKit
    # Swift 5.9 runtime entry points (iOS 17+) that the 16.5 SDK stubs do not list.
    -Wl,-U,_swift_getTypeByMangledNameInContext2
    -Wl,-U,_swift_getTypeByMangledNameInContextInMetadataState2)

"${swift[@]}" -module-name StikJIT -application-extension \
    -I "$stik/idevice" -I "$stik/iokit" -Xcc -I"$stik/idevice" -Xcc -I"$stik/iokit" \
    -emit-module -emit-module-path "$work/modules/StikJIT.swiftmodule" \
    -emit-object -o "$work/StikJIT.o" "$stik"/Sources/*.swift
"${link[@]}" -dynamiclib -fapplication-extension "$work/StikJIT.o" \
    -L"$stik/idevice" -Wl,-hidden-lidevice_ffi -Wl,-dead_strip \
    -install_name @rpath/StikJIT.framework/StikJIT -o "$framework/StikJIT"
cp "$stik"/Scripts/*.js "$framework/"

helper=$root/tools/NekoJITHelper
"${swift[@]}" -module-name NekoJITHelper -application-extension \
    -I "$work/modules" -I "$stik/idevice" -I "$stik/iokit" \
    -Xcc -I"$stik/idevice" -Xcc -I"$stik/iokit" \
    -emit-object -o "$work/helper.o" "$helper"/Sources/*.swift
"${link[@]}" -fapplication-extension "$work/helper.o" "$framework/StikJIT" \
    -Wl,-e,_NSExtensionMain -Wl,-rpath,@executable_path/../../Frameworks \
    -Wl,-dead_strip -o "$appex/NekoJITHelper"

python3 - "$helper/Info.plist" "$appex/Info.plist" "$framework/Info.plist" <<'PY'
import plistlib, sys
with open(sys.argv[1], "rb") as f:
    info = plistlib.load(f)
info.update(CFBundleDevelopmentRegion="en", CFBundleExecutable="NekoJITHelper",
            CFBundleIdentifier="io.github.dphi77015max.neko.JITHelper",
            CFBundleName="NekoJITHelper", CFBundleSupportedPlatforms=["iPhoneOS"])
with open(sys.argv[2], "wb") as f:
    plistlib.dump(info, f)
with open(sys.argv[3], "wb") as f:
    plistlib.dump(dict(CFBundleExecutable="StikJIT", CFBundleIdentifier="com.stik.StikJIT",
        CFBundleName="StikJIT", CFBundlePackageType="FMWK", CFBundleShortVersionString="2.0.1",
        CFBundleVersion="12", CFBundleInfoDictionaryVersion="6.0",
        CFBundleSupportedPlatforms=["iPhoneOS"], MinimumOSVersion="17.4"), f)
PY

cp "$stik/LICENSE" "$output/LICENSE-StikJIT"
llvm-lipo-18 "$appex/NekoJITHelper" -verify_arch arm64
llvm-lipo-18 "$framework/StikJIT" -verify_arch arm64
git -C "$stik" archive --prefix=StikJIT/ --format=tar.gz -o "$output/StikJIT-Source.tar.gz" HEAD
