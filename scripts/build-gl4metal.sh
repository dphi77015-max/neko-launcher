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
cmake -S "$source_dir" -B "$work/gl4metal-build" \
  -DCMAKE_SYSTEM_NAME=Darwin -DCMAKE_SYSTEM_PROCESSOR=aarch64 -DCMAKE_OSX_SYSROOT="$sdk" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0 \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5
cmake --build "$work/gl4metal-build" --target gl4metal --parallel
cp "$work/gl4metal-build/libgl4metal.dylib" "$work/libgl4metal.dylib"
