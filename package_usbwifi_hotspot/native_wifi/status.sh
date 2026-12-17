#!/system/bin/sh
case "$0" in */*) app=${0%/*} ;; *) app=. ;; esac
. "$app/wifi.sh"
echo "$platform $kernel, persist.wifi.state=$(getprop persist.wifi.state)"
if [ "$modules/bcmdhd.ko" -ef "$target" ]; then echo "HAL bind active"; else echo "HAL bind missing"; fi
if [ -d "$usb" ]; then echo "Realtek wlan0 present"; else echo "Waiting for Realtek wlan0"; fi
grep -E '^(88x2bu|bcmdhd) ' /proc/modules
ip -4 addr show dev wlan0
