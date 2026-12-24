#!/usr/bin/env bash
set -euo pipefail
dest="${1:?Expected Frameworks directory}"
root=https://raw.githubusercontent.com/Witch-Launcher/Witch_launcher/c5ffaaf0e06649709b010529b9c45100e0b95d80
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT

while read -r digest name; do
  curl --fail --location --retry 3 "$root/Natives/resources/Frameworks/$name" -o "$temp/$name"
  printf '%s  %s\n' "$digest" "$temp/$name" | shasum -a 256 -c -
  xcrun lipo "$temp/$name" -verify_arch arm64
  xcrun vtool -show-build "$temp/$name" | awk '$1 == "platform" && $2 == "IOS" { ok=1 } END { exit !ok }'
done <<'HASHES'
b8fc14fc441327627c3c69084765bd2c4061807128fa8edc43d9e8f9c4159e60 libMobileGL.dylib
499ec796a3640beae8636234b306a248d6c7f6e7ed13bd8854907f08d0c5ef3b libMoltenVK.dylib
7243bc688668be685ded042c58b44b41dd6fd92ee8e3014606ad47e7159c5f66 libc++_cxx23.dylib
bfb6ddabd3b7aeaed38946fc1d0f488258d726a33b7459a73afba94b44a1a390 libc++abi_cxx23.dylib
e739eb1f3b28ba6ffbd919213d9efb3e395fb3d91a333626050948db90aff678 libtinygl4angle_metal.dylib
d0c137ba5f8536c17b99ff9865db1f9fd897594034817e7f2608aa972f4e45c0 libEGL_angle_metal
23f8651668c7f79e9dd3266562ae6a18c57ea6ca11862d7ec560c4444c8d8603 libGLESv2_angle_metal.dylib
HASHES

# Never overwrite Amethyst's MoltenVK. Redirect MobileGL to its matching build.
xcrun install_name_tool -id @rpath/libNekoMobileGLMoltenVK.dylib "$temp/libMoltenVK.dylib"
xcrun install_name_tool -change @rpath/libMoltenVK.dylib @rpath/libNekoMobileGLMoltenVK.dylib "$temp/libMobileGL.dylib"
for name in libMobileGL.dylib libc++_cxx23.dylib libc++abi_cxx23.dylib libNekoMobileGLMoltenVK.dylib \
            libtinygl4angle_metal.dylib libEGL_angle_metal.dylib libGLESv2_angle_metal.dylib; do
  test ! -e "$dest/$name"
done
mv "$temp/libMoltenVK.dylib" "$dest/libNekoMobileGLMoltenVK.dylib"
mv "$temp/libMobileGL.dylib" "$temp/libc++_cxx23.dylib" "$temp/libc++abi_cxx23.dylib" "$dest/"
mv "$temp/libEGL_angle_metal" "$dest/libEGL_angle_metal.dylib"
mv "$temp/libtinygl4angle_metal.dylib" "$temp/libGLESv2_angle_metal.dylib" "$dest/"
