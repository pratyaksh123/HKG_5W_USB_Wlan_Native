FROM ubuntu:22.04
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    build-essential bc kmod cpio xz-utils python3 libssl-dev bison flex libelf-dev libc6-i386 lib32stdc++6 lib32z1 \
    && rm -rf /var/lib/apt/lists/*
