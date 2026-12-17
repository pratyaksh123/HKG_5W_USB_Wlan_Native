#!/system/bin/sh
case "$0" in */*) app=${0%/*} ;; *) app=. ;; esac
. "$app/wifi.sh"
check_platform || exit 0
# Only remove our own file bind. Leave the live USB driver to the next reboot.
if [ "$modules/bcmdhd.ko" -ef "$target" ]; then
    umount "$target" || exit 1
fi
echo "Reboot to unload the native Wi-Fi modules"
