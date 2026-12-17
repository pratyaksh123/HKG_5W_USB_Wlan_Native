# Sourced by the shared kernel build after the Realtek hot-unplug patches.
kernel=/opt/src/linux-3.18.24
rtl=/opt/src/rtl88x2bu
shim=/opt/src/shim
mkdir -p "$shim"
cp /project/native_wifi/bcmdhd.c "$shim/"
echo 'obj-m := bcmdhd.o' > "$shim/Makefile"
for platform in tcc897x tcc803x; do
    irqs=160
    if [ "$platform" = tcc803x ]; then irqs=256; fi
    prepare_kernel ".config.$platform" "$irqs"
    make -C "$kernel" M="$rtl" clean
    make -C "$kernel" M="$rtl" CONFIG_RTL8822BU=m -j6 modules
    make -C "$kernel" M="$shim" clean
    make -C "$kernel" M="$shim" KBUILD_EXTRA_SYMBOLS="$rtl/Module.symvers" modules
    arm-eabi-strip --strip-debug "$rtl/88x2bu.ko" "$shim/bcmdhd.ko"
    mkdir -p "/out/$platform"
    cp "$rtl/88x2bu.ko" "$shim/bcmdhd.ko" "/out/$platform/"
done
