#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build-native/out
fetch() {
    if [ ! -f "build-native/$1" ]; then
        curl -fLsS "$2" -o "build-native/$1.partial"
        mv "build-native/$1.partial" "build-native/$1"
    fi
}
fetch linux.tar.xz https://cdn.kernel.org/pub/linux/kernel/v3.x/linux-3.18.24.tar.xz
fetch gcc.tar.gz https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/arm/arm-eabi-4.7/+archive/refs/heads/kitkat-release.tar.gz
fetch rtl.tar.gz https://codeload.github.com/cilynx/rtl88x2bu/tar.gz/04ed7009bac4b235fe1880ba29e23159f49a6121
(cd build-native && shasum -a 256 -c ../native_wifi/sources.sha256)
bash native_wifi/test.sh
sh native_wifi/build-watch.sh
docker build --platform linux/amd64 -t hkg-t3u-build - < native_wifi/Dockerfile
docker run --rm --network none --platform linux/amd64 \
    -v "$PWD/kernel_build:/project/kernel_build:ro" \
    -v "$PWD/native_wifi:/project/native_wifi:ro" \
    -v "$PWD/build-native:/sources:ro" -v "$PWD/build-native/out:/out" \
    hkg-t3u-build bash /project/native_wifi/compile.sh
python3 native_wifi/package.py
