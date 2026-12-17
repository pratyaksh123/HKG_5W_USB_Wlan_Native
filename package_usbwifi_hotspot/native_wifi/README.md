# Archer T3U as Android Wi-Fi

Experimental US profile for a Gen5W **without factory Wi-Fi**. It replaces the standalone HKG hotspot. The normal HKG installer and OTA files still use the isolated hotspot.

An AirPlay session reporting `%rtwlan0 ... T=Enet` reached the head unit over Wi-Fi. Its projection software classified that session as wired. The classifier is outside this repo. The test is whether the stock Android hotspot on `wlan0` gets a Wi-Fi session **and** an audio stream.

## Before installing

Use a US unit with the TP-Link Archer T3U (RTL88x2BU), NEMESIS 1.17.x, wireless.projection 2.0.8 and compatible projection.carplay-aa / Enhanced Phone Projection packages. This profile uses the US channel plan. It does not force a channel. The K5 report used older projection software. This build uses the newer NemAp helper and has not been tested in a vehicle.

Check the unit before changing packages. Keep a copy of your existing settings and installer. The original HKG hotspot SSID, password and dashboard will no longer control Wi-Fi.

```sh
adb shell 'getprop ro.board.platform; cat /proc/sys/kernel/osrelease; cat /proc/version; ls -l /system/wifi/bcmdhd.ko; ls /sys/class/net; cat /proc/modules'
```

Proceed only on `tcc897x` or `tcc803x` with kernel `3.18.24-tcc` and an existing `/system/wifi/bcmdhd.ko`. The installer checks the platform and release. Those checks cannot confirm the exact vendor kernel ABI. If another radio owns `wlan0` or the stock Broadcom module is loaded, the service refuses to take over.

## Install and verify

1. In Enhanced Phone Projection 4.1.0 choose **Projection Network → Built-in** (`projection_net=1`). External adapter mode looks for `rtwlan0` or `rtwlan1`. Leave the car's Wi-Fi client mode off.
2. Unplug the T3U, uninstall `usbwifi.hotspot` in NEMESIS and reboot to clear its driver. Keep `wireless.projection` installed. Verify your stock hotspot has a valid WPA2 name and password. The helper can copy them to the projection entry in `softap.conf`.
3. Extract `HKG_T3U_Native_WLAN0.zip` onto a FAT32 stick. Its root should contain `NEMESIS.data` and `packages/usbwifi.native.zip`. Install through NEMESIS, remove the stick, connect the T3U and reboot.
4. Open **HKG Archer T3U native Wi-Fi** in NEMESIS. Look for an active HAL bind, Realtek wlan0 and a hotspot IPv4 address. Pair through the unit's wireless projection UI. The phone should use the stock hotspot.
5. Play audio. Check the new session for `%wlan0`, a Wi-Fi transport classification and a main audio stream start. An IP address alone does not establish that CarPlay audio works.

```sh
adb shell 'getprop persist.wifi.state; ls /proc/net/rtl88x2bu; ip -4 addr show dev wlan0; grep bcmdhd /proc/mounts'
adb shell 'logcat -d' | grep -Ei 'HKG-T3U|WifiService|WifiMonitor|hostapd|AirPlay session started|transportType|audio stream'
```

The service also writes `t3u.log` in its installed package directory. If the session still says Wired, capture the session and audio lines before changing other settings. If there is no IP, check the HAL bind and Android hotspot logs first.

## USB replug test (1.1.2)

Version 1.1.0 worked for wireless CarPlay audio on a Santa Fe with tcc897x, but unplugging during projection left the old wlan0 registered. Subsequent connections appeared as eth1 and eth2. Version 1.1.1 uses the driver unregister path on physical disconnect. Version 1.1.2 also leaves bcmdhd unloading to Android's Wi-Fi HAL during SoftAP shutdown. Both changes need vehicle testing.

Reboot after updating to load the new kernel module. With the vehicle parked, start CarPlay and play music. Unplug the T3U, check that wlan0 disappears, then reconnect it. Check that wlan0 returns with a different ifindex, gets IPv4 and triggers one iAP2 request. Confirm audio resumes. Repeat with a quick replug. If recovery fails, capture the interface list and logcat before rebooting.

## Link and address events

The service uses Linux route Netlink to watch for `wlan0` appearing or disappearing and IPv4 addresses being added or removed. It checks Realtek ownership through `/proc/net/rtl88x2bu/wlan0`. A physical USB insertion alone cannot start projection until the driver registers the interface.

The ARM helper `bin/wlan-watch` subscribes before the first state check and passes the socket to the shell on file descriptor 3. Events that arrive while Android is processing a request stay queued. The first check covers a dongle that was already connected at boot. When the adapter is absent or has an address, the service blocks until something changes. A new interface index after a previous ready connection triggers one iAP2 request once IPv4 is present. Repeated link events and address changes on the same interface do not trigger another request.

The service still uses timers while waiting for Android properties and during hotspot retries. If the helper is unavailable or Netlink fails, it logs the fallback and resumes the original five-second checks. Look for `Listening for wlan0 link and IPv4 events` or `Netlink unavailable` in `t3u.log`.

## Roll back

Uninstall `usbwifi.native`, unplug the adapter and reboot. The bind mount is temporary and the original system driver file stays intact. Reboot clears both modules. Reinstall the original HKG package for the separate hotspot and restore the previous projection network setting. Android's synchronized hotspot credentials can persist. Restore them in the stock UI if needed.

## Build and test

From the repository root, with Docker (Linux amd64 support), curl, shasum, Bash and Python 3 installed, run

```sh
bash package_usbwifi_hotspot/native_wifi/test.sh
sh package_usbwifi_hotspot/native_wifi/build.sh
```

The build verifies cached source archives, shares HKG's USB disconnect fixes, and omits both DHCP port rewrites. It builds a driver and HAL compatibility module per platform. Only the native package uses these files. The build also cross-compiles the static ARM listener and runs its tests under QEMU and mksh in an offline container. After editing only the listener, run `sh package_usbwifi_hotspot/native_wifi/build-watch.sh` before repacking. To repack existing native modules and listener after a shell edit, run `python3 package_usbwifi_hotspot/native_wifi/package.py`.

The service loads the matching Realtek module with `ifname=wlan0` and bind-mounts the matching compatibility module over the path Android loads. The latter returns ENODEV unless the Realtek driver owns wlan0. The service relies on wireless.projection to set `persist.wifi.state=3` and uses its `NemAp native` helper to synchronize the stored credentials. It requests the stock hotspot via PhoneProjection, tries `NemAp up` if needed and requests an iAP2 session on reconnect. It runs no HKG hostapd, DHCP server or NAT rules.
