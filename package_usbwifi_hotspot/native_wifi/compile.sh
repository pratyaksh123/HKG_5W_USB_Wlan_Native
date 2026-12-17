#!/bin/bash
# Run in a fresh Linux/amd64 build container. /project and /sources are read-only.
set -e
mkdir -p /opt/arm-eabi-4.7 /opt/src/rtl88x2bu
tar xzf /sources/gcc.tar.gz -C /opt/arm-eabi-4.7
tar xJf /sources/linux.tar.xz -C /opt/src
tar xzf /sources/rtl.tar.gz --strip-components=1 -C /opt/src/rtl88x2bu
cd /opt/src/linux-3.18.24
for platform in tcc897x tcc803x; do
    cp "/project/kernel_build/config_$platform.txt" ".config.$platform"
done
# Linux 3.18 host tools predate GCC 10's -fno-common default.
sed -i '/^HOSTCFLAGS[[:space:]]*=/s/$/ -fcommon/' Makefile
exec bash /project/kernel_build/build_both_ko.sh
