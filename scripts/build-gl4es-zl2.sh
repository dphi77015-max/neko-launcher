#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=${1:?Expected build directory}
sdk=${2:?Expected iPhoneOS SDK path}

revision=55b139cfa4f308c310a523af7f59e0b8d3fc26b4
source_repo="$work/gl4es-zl2-fetch"
source="$work/gl4es-zl2-source"
vendor_path=ThirdParty/gl4es_extra_extra

if [[ ! -d "$source_repo/.git" ]]; then
    git init -q "$source_repo"
    git -C "$source_repo" remote add origin https://github.com/dphi77015-max/neko-launcher.git
    git -C "$source_repo" config remote.origin.promisor true
    git -C "$source_repo" config remote.origin.partialCloneFilter blob:none
    git -C "$source_repo" sparse-checkout set "$vendor_path"
fi
if [[ "$(git -C "$source_repo" rev-parse --verify HEAD 2>/dev/null)" != "$revision" ]]; then
    git -C "$source_repo" fetch --depth=1 --filter=blob:none origin "$revision"
    git -C "$source_repo" checkout --detach "$revision"
fi
test "$(git -C "$source_repo" rev-parse "$revision:$vendor_path")" = 97141f1e6f20fed71ba824fef22e388e42fe0580
mkdir -p "$source"
cp -R "$source_repo/$vendor_path/." "$source/"

cmake -S "$source" -B "$work/gl4es-zl2-build" \
    -DCMAKE_SYSTEM_NAME=Darwin -DCMAKE_SYSTEM_PROCESSOR=aarch64 \
    -DCMAKE_OSX_SYSROOT="$sdk" -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=16.0 -DCMAKE_BUILD_TYPE=Release \
    -DGL4ESZL2_FRAMEWORK_DIR="$root/Natives/resources/Frameworks"
cmake --build "$work/gl4es-zl2-build" --target gl4eszl2 --parallel "${3:-2}"
cp "$work/gl4es-zl2-build/libgl4eszl2.dylib" "$work/libgl4eszl2.dylib"
xcrun lipo "$work/libgl4eszl2.dylib" -verify_arch arm64
xcrun install_name_tool -id @rpath/libgl4eszl2.dylib "$work/libgl4eszl2.dylib"
