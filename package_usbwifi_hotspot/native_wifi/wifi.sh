#!/system/bin/sh
# Shared preflight for installation, service and uninstall.
platform=$(getprop ro.board.platform)
read -r kernel < /proc/sys/kernel/osrelease
target=/system/wifi/bcmdhd.ko
net=/sys/class/net
usb=/proc/net/rtl88x2bu/wlan0
app=${app:-.}
modules=$app/modules/$platform
jar=
for root in /data/nemesis/apps /data/nemesis/packages; do
    if [ -f "$root/wireless.projection/bin/nemap.jar" ]; then
        jar=$root/wireless.projection/bin/nemap.jar
        break
    fi
done

check_platform() {
    case "$platform" in
        tcc897x|tcc803x) ;;
        *) echo "Unsupported platform $platform"; return 1 ;;
    esac
    [ "$kernel" = 3.18.24-tcc ] || { echo "Unsupported kernel"; return 1; }
    [ -f "$target" ] || { echo "Missing $target"; return 1; }
}

preflight() {
    check_platform || return 1
    [ -f "$jar" ] || { echo "Missing wireless.projection helper"; return 1; }
    if [ -d "$net/wlan0" ] && [ ! -d "$usb" ]; then
        echo "wlan0 already in use, leaving it alone"
        return 1
    fi
    if [ -d /sys/module/88x2bu ] && ! grep -q ' hkg_is_usb_wifi \[88x2bu\]' /proc/kallsyms; then
        echo "Another 88x2bu driver is loaded. Uninstall usbwifi.hotspot and reboot."
        return 1
    fi
    if [ -d /sys/module/bcmdhd ] && [ ! -d /sys/module/88x2bu/holders/bcmdhd ]; then
        echo "Stock bcmdhd already loaded, leaving it alone"
        return 1
    fi
    if grep -q " $target " /proc/mounts && ! [ "$modules/bcmdhd.ko" -ef "$target" ]; then
        echo "Another mount already owns $target"
        return 1
    fi
}

case "$0" in *wifi.sh) preflight || exit 1 ;; esac
