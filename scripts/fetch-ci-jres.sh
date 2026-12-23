#!/usr/bin/env bash
set -euo pipefail
archives=$1
destination=$2
mkdir -p "$archives"
gh release download jre-runtimes-20261108 --repo Witch-Launcher/JDK-Java_iOS \
  --pattern 'jre*-ios-aarch64.tar.xz' --dir "$archives"
for version in 21 25; do
  name="jre${version}-ios-aarch64.zip"
  curl --fail --location --retry 2 --max-time 180 \
    "https://assets.angelauramc.dev/openjdk/ios-arm64/$name" --output "$archives/$name"
done
python3 scripts/unpack-ci-jres.py "$archives" "$destination"
