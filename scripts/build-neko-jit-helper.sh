#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
output=${1:?Expected output directory}
mkdir -p "$output"
output=$(cd "$output" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

stik=$work/stikjit
revision=b3e01a30ded4cd0b27cf1b6bd42f123bbdf49c3a
git init -q "$stik"
git -C "$stik" fetch --depth=1 https://github.com/StikDebug/StikJIT.git "$revision"
git -C "$stik" checkout --detach FETCH_HEAD
test "$(git -C "$stik" rev-parse HEAD)" = "$revision"

build_ios() {
    local project=$1 target=$2
    (cd "$project" && xcodegen generate)
    xcodebuild -project "$project/$target.xcodeproj" -target "$target" -sdk iphoneos \
        -configuration Release SYMROOT="$work/products" OBJROOT="$work/objects" \
        CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= \
        ARCHS=arm64 ONLY_ACTIVE_ARCH=NO build
}

build_ios "$stik" StikJIT
products=$work/products/Release-iphoneos
helper=$work/helper
cp -R "$root/tools/NekoJITHelper" "$helper"
cp -R "$products/StikJIT.framework" "$helper/"
build_ios "$helper" NekoJITHelper

mkdir -p "$output/PlugIns" "$output/Frameworks"
cp -R "$products/NekoJITHelper.appex" "$output/PlugIns/"
cp -R "$products/StikJIT.framework" "$output/Frameworks/"
cp "$stik/LICENSE" "$output/LICENSE-StikJIT"
xcrun lipo "$output/PlugIns/NekoJITHelper.appex/NekoJITHelper" -verify_arch arm64
xcrun lipo "$output/Frameworks/StikJIT.framework/StikJIT" -verify_arch arm64
git -C "$stik" archive --prefix=StikJIT/ --format=tar.gz -o "$output/StikJIT-Source.tar.gz" HEAD
