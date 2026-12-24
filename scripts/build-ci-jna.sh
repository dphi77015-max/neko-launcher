#!/usr/bin/env bash
# Based on build_jnidispatch_ios.sh from Amethyst-iOS-MyRemastered PR #178.
# Build the native JNA 5.13.0 dispatch library from its matching upstream source.
set -euo pipefail

jna_rev=4962fd7758493b7395e86578705d8a32f6238872
OUT=$1
mkdir -p "$2" "$(dirname "$OUT")"
cd "$2"
git init -q jna
git -C jna fetch --quiet --depth 1 https://github.com/java-native-access/jna.git "$jna_rev"
git -C jna checkout --quiet --detach FETCH_HEAD
test "$(git -C jna rev-parse HEAD)" = "$jna_rev"
N="$PWD/jna/native"
F="$N/libffi"

# JNI version/checksum must match com.sun.jna.Native.VERSION_NATIVE. native/Makefile carries
# stale defaults (5.1.0), the authoritative values live in build.xml.
major=$(sed -n 's/.*name="jni.major" value="\([0-9]*\)".*/\1/p' jna/build.xml)
minor=$(sed -n 's/.*name="jni.minor" value="\([0-9]*\)".*/\1/p' jna/build.xml)
rev=$(sed -n 's/.*name="jni.revision" value="\([0-9]*\)".*/\1/p' jna/build.xml)
md5=$(sed -n 's/.*name="jni.md5" value="\([0-9a-f]*\)".*/\1/p' jna/build.xml)
JNI_VERSION="$major.$minor.$rev"
echo "[jnidispatch] JNA 5.13.0 native version $JNI_VERSION checksum $md5"

# Generate headers with the same JDK used to build the launcher Java code.
JNI_INCLUDE="$JAVA_HOME/include"
HDR="$PWD/hdr"
mkdir -p "$HDR" cls
find jna/src/com/sun/jna -name '*.java' > java-sources
"$JAVA_HOME/bin/javac" -h "$HDR" -d cls -nowarn -proc:none @java-sources

# The generator copies the iOS sources before attempting to configure every iOS
# architecture. Modern Xcode lacks the old 32-bit targets, so use the copied
# sources and generate the matching arm64 configuration below.
if (cd "$F" && python3 generate-darwin-source-and-headers.py --only-ios); then
    echo "Generated iOS libffi source and headers"
fi
test -f "$F/darwin_ios/src/aarch64/ffi_arm64.c"

W="$PWD/work"
mkdir -p "$W/inc" "$W/obj"
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
CC=(xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=14.0 -isysroot "$SDK")

sed -e 's/@VERSION@/3.4.4/' -e 's/@TARGET@/AARCH64/' -e 's/@HAVE_LONG_DOUBLE@/0/' \
    -e 's/@HAVE_LONG_DOUBLE_VARIANT@/0/' -e 's/@FFI_EXEC_TRAMPOLINE_TABLE@/1/' \
    "$F/include/ffi.h.in" > "$W/inc/ffi.h"
cp "$F/src/aarch64/ffitarget.h" "$W/inc/"
cat > "$W/inc/fficonfig.h" <<'EOC'
#define EH_FRAME_FLAGS "aw"
#define FFI_EXEC_TRAMPOLINE_TABLE 1
#define HAVE_INTTYPES_H 1
#define HAVE_MEMCPY 1
#define HAVE_MMAP 1
#define HAVE_MMAP_ANON 1
#define HAVE_MMAP_FILE 1
#define HAVE_MMAP_DEV_ZERO 0
#define HAVE_STDINT_H 1
#define HAVE_STDLIB_H 1
#define HAVE_STRING_H 1
#define HAVE_SYS_MMAN_H 1
#define HAVE_SYS_STAT_H 1
#define HAVE_SYS_TYPES_H 1
#define HAVE_UNISTD_H 1
#define HAVE_ALLOCA_H 1
#define STDC_HEADERS 1
#define SYMBOL_UNDERSCORE 1
#define VERSION "3.4.4"
#ifdef __ASSEMBLER__
#define FFI_HIDDEN(name) .private_extern name
#else
#define FFI_HIDDEN __attribute__((visibility("hidden")))
#endif
EOC
# note: HAVE_AS_CFI_PSEUDO_OP is intentionally left undefined (clang rejects the
# ".cfi_adjust_cfa_offset" expressions in sysv_arm64.S); only unwind info for ffi frames is lost.

INC=(-I"$W/inc" -I"$F/darwin_common/include" -I"$F/darwin_ios/src/aarch64" -I"$F/include" -I"$JNI_INCLUDE" -I"$JNI_INCLUDE/darwin" -I"$HDR")
COMMON=(-O2 -fPIC -fvisibility=hidden -DFFI_STATIC_BUILD -D_REENTRANT)

for f in prep_cif types raw_api java_raw_api closures tramp debug; do
  "${CC[@]}" "${COMMON[@]}" "${INC[@]}" -w -c "$F/darwin_common/src/$f.c" -o "$W/obj/$f.o"
done
"${CC[@]}" "${COMMON[@]}" "${INC[@]}" -w -c "$F/darwin_ios/src/aarch64/ffi_arm64.c" -o "$W/obj/ffi_arm64.o"
"${CC[@]}" "${COMMON[@]}" "${INC[@]}" -c "$F/darwin_ios/src/aarch64/sysv_arm64.S" -o "$W/obj/sysv_arm64.o"

JNA_DEFS=(-DJNA_JNI_VERSION="\"$JNI_VERSION\"" -DCHECKSUM="\"$md5\"" -DNO_JAWT -DNO_WEAK_GLOBALS
          -DFFI_MMAP_EXEC_WRIT -DHAVE_PROTECTION -DTARGET_RT_MAC_CFM=0)
for f in dispatch callback; do
  "${CC[@]}" "${COMMON[@]}" "${INC[@]}" "${JNA_DEFS[@]}" -x objective-c -w -c "$N/$f.c" -o "$W/obj/$f.o"
done

"${CC[@]}" -dynamiclib -install_name @rpath/libjnidispatch.dylib \
  -compatibility_version "$major.0.0" -current_version "$JNI_VERSION" \
  -framework Foundation -o "$W/libjnidispatch.dylib" "$W"/obj/*.o
cp "$W/libjnidispatch.dylib" "$OUT"
git -C jna archive --prefix=jna-5.13.0/ --format=tar.gz -o "$3" HEAD
echo "[jnidispatch] wrote $OUT"
vtool -show-build "$OUT" | sed -n 1,6p
