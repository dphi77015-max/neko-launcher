#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=${1:?Expected build directory}
sdk=${2:?Expected iPhoneOS SDK path}
revision=6effeb392875b9a9f6990f04322b5f009f8b70b9
source_dir="$work/tglmt-source"

if [[ ! -d "$source_dir/.git" ]]; then
    git init -q "$source_dir"
    git -C "$source_dir" fetch --depth=1 https://github.com/Witch-Launcher/TGLMT.git "$revision"
    git -C "$source_dir" checkout --detach FETCH_HEAD
fi
test "$(git -C "$source_dir" rev-parse HEAD)" = "$revision"
git -C "$source_dir" submodule update --init --recursive --depth=1
for file in tglmt-bgra-present.patch tglmt-ios-device.patch; do
    patch="$root/renderer-sources/$file"
    if ! git -C "$source_dir" apply --reverse --check "$patch" 2>/dev/null; then
        git -C "$source_dir" apply "$patch"
    fi
done

# The Darwin configuration uses the iPhoneOS SDK on both build hosts.
linker_args=()
if [[ $(uname -s) == Linux ]]; then
    export OBJCXX="${CXX:?Set the arm64 iPhoneOS C++ compiler}"
    # Linux has no iOS compiler-rt, so provide the @available runtime check.
    mkdir -p "$work"
    ${CC:?Set the arm64 iPhoneOS C compiler} -isysroot "$sdk" -fobjc-arc \
        -c "$root/Natives/non_darwin_utils.m" -o "$work/tglmt-availability.o"
    linker_args=("-DCMAKE_SHARED_LINKER_FLAGS=${LDFLAGS:-} $work/tglmt-availability.o -framework Foundation")
fi
cmake -S "$source_dir" -B "$work/tglmt-build" \
    -DCMAKE_SYSTEM_NAME=Darwin -DCMAKE_SYSTEM_PROCESSOR=aarch64 \
    -DCMAKE_OSX_SYSROOT="$sdk" -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=16.0 -DCMAKE_BUILD_TYPE=Release \
    -DTGLMT_APPLE_METAL=ON -DTGLMT_BUILD_TESTS=OFF -DTGLMT_BUILD_SHARED=ON \
    ${linker_args[@]+"${linker_args[@]}"}
cmake --build "$work/tglmt-build" --target tglmt_shared --parallel "${3:-2}"
cp -L "$work/tglmt-build/libtglmt.dylib" "$work/libtglmt.dylib"
xcrun lipo "$work/libtglmt.dylib" -verify_arch arm64
xcrun install_name_tool -id @rpath/libtglmt.dylib "$work/libtglmt.dylib"
