#!/usr/bin/env bash
set -euo pipefail
work="${1:?Expected build directory}"
sdk="${2:?Expected iPhoneOS SDK path}"
commit=895ba96d5fb0a8929a369e8df1afc58a208e9b30
source_dir="$work/gl4metal-source"
if [[ ! -d "$source_dir/.git" ]]; then
  mkdir -p "$source_dir"
  git -C "$source_dir" init
  git -C "$source_dir" remote add origin https://github.com/congcq/gl4metal.git
fi
git -C "$source_dir" fetch --depth=1 origin "$commit"
git -C "$source_dir" checkout --detach "$commit"
git -C "$source_dir" submodule update --init --recursive --depth=1
if [[ "$(uname -s)" == Linux ]]; then
  # The Linux cross-build SDK predates Metal 4. Use the matching HynisJE release binary.
  hynis_commit=be4996735395955bd58cacea74c59d0a1806e5cb
  digest=f137e0d90564874967eb8649bbcb11f96808db04d181a9c700d6ab07cdf15451
  curl --fail --location --retry 3 \
    "https://raw.githubusercontent.com/congcq/HynisJE/$hynis_commit/Natives/resources/Frameworks/libgl4metal.dylib" \
    -o "$work/libgl4metal.dylib"
  printf '%s  %s\n' "$digest" "$work/libgl4metal.dylib" | shasum -a 256 -c -
  xcrun lipo "$work/libgl4metal.dylib" -verify_arch arm64
  xcrun vtool -show-build "$work/libgl4metal.dylib" | awk '$1 == "platform" && $2 == "IOS" { ok=1 } END { exit !ok }'
  exit 0
fi
cmake -S "$source_dir" -B "$work/gl4metal-build" \
  -DCMAKE_SYSTEM_NAME=Darwin -DCMAKE_SYSTEM_PROCESSOR=aarch64 -DCMAKE_OSX_SYSROOT="$sdk" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0 \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5
cmake --build "$work/gl4metal-build" --target gl4metal --parallel
cp "$work/gl4metal-build/libgl4metal.dylib" "$work/libgl4metal.dylib"
