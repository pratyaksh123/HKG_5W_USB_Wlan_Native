#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build-native/out
docker build -t hkg-t3u-watch - < native_wifi/Dockerfile.watch
docker run --rm --network none -v "$PWD/native_wifi:/src:ro" \
    -v "$PWD/build-native/out:/out" hkg-t3u-watch sh /src/compile-watch.sh
