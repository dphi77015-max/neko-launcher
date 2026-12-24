#!/usr/bin/env bash
# Compile the LWJGL SPNG JNI module for iPhoneOS from LWJGL 3.4.1 sources.
set -euo pipefail

lwjgl_rev=b800ccffab14396fc529ddb6c931b7c5c5226763
output=$1
mkdir -p "$2" "$(dirname "$output")"
cd "$2"
git init -q lwjgl
git -C lwjgl fetch --quiet --depth 1 https://github.com/LWJGL/lwjgl3.git "$lwjgl_rev"
git -C lwjgl checkout --quiet --detach FETCH_HEAD
test "$(git -C lwjgl rev-parse HEAD)" = "$lwjgl_rev"

modules=lwjgl/modules/lwjgl
core="$modules/core/src/main/c"
spng="$modules/spng/src"
miniz="$core/dependencies/miniz"
xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=14.0 \
    -O2 -DLWJGL_MACOS -DLWJGL_arm64 -dynamiclib -install_name @rpath/liblwjgl_spng.dylib \
    -I"$JAVA_HOME/include" -I"$JAVA_HOME/include/darwin" \
    -I"$core" -I"$core/macos" -I"$miniz" -I"$spng/main/c" \
    "$spng/generated/c/org_lwjgl_util_spng_LibSPNG.c" \
    "$spng/generated/c/org_lwjgl_util_spng_SPNG.c" \
    "$miniz/miniz.c" -o "$output"
git -C lwjgl archive --prefix=lwjgl-3.4.1/ --format=tar.gz -o "$3" HEAD
