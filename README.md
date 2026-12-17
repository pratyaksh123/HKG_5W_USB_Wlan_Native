# Native USB Wi-Fi for Hyundai and Kia Gen5W

The `usbwifi.native` NEMESIS package lets a Hyundai or Kia Standard-class Gen5W head unit use a compatible Realtek USB Wi-Fi adapter as its primary Android Wi-Fi interface, `wlan0`. Android manages the adapter and runs the head unit’s built-in hotspot (SoftAP).

Wireless CarPlay is one use for this connection. The separate projection packages provide CarPlay. This build uses `wireless.projection` to synchronize hotspot credentials and start the projection hotspot. In Enhanced Phone Projection (EPP), choose **Projection Network → Built-in** because Android sees the adapter as `wlan0`.

> [!IMPORTANT]
> This experimental build uses the US channel plan. Install it only on a head unit without factory Wi-Fi. It conflicts with `usbwifi.hotspot`. For the separate hotspot and Wi-Fi client package, see the [original HKG project](https://github.com/GRT47/HKG_5W_USB_Wlan).

## USB adapter compatibility

**Check the USB ID before choosing an adapter.** The driver recognizes 17 IDs, including the Archer T3U Nano. Find the USB vendor and product ID (`VID:PID`) with `lsusb` on Linux or System Information → USB on macOS. Hardware revisions can differ even when the model name is the same.

| TP-Link adapter | USB ID | Compatibility |
| --- | --- | --- |
| Archer T3U | `2357:012d` | Confirmed on a Hyundai Santa Fe |
| Archer T3U Nano | `2357:012e` | Driver match |
| Archer T3U Plus V1 | `2357:0138` | Driver match |
| Archer T4U V3 | `2357:0115` | Driver match |

<details>
<summary>13 more USB IDs in the native driver</summary>

| Vendor | Model examples | USB IDs |
| --- | --- | --- |
| ASUS | USB-AC55 B1, USB-AC53 Nano | `0b05:1841`, `0b05:184c` |
| D-Link | DWA-182, DWA-181 A1, DWA-183 | `2001:331c`, `2001:331e`, `2001:331f` |
| Edimax | EW-7822ULC, EW-7822UTC | `7392:b822`, `7392:c822` |
| Linksys | Includes WUSB3600 v2 | `13b1:0043`, `13b1:0045` |
| NETGEAR | A6150 | `0846:9055` |
| Realtek | OEM adapters | `0bda:b812`, `0bda:b82c` |
| TRENDnet | TEW-808UBM | `20f4:808a` |

</details>

## Head unit and software requirements

| Component | Requirements and tested setup |
| --- | --- |
| Head unit | US Gen5W without factory Wi-Fi. The build uses the US channel plan. |
| Platform | `tcc897x` and `tcc803x` |
| Kernel | `3.18.24-tcc` with an existing `/system/wifi/bcmdhd.ko`. The release string alone cannot guarantee module compatibility. |
| Package dependencies | `usb-handler` 1.17 or later and `wireless.projection` 2.0.8 or later |
| Tested projection setup | NEMESIS 1.17.4, Enhanced Phone Projection (EPP) 4.1.0, `projection.carplay-aa` 1.0.14 and `wireless.projection` 2.0.8 |

**Tested on a US Hyundai Santa Fe** with a `tcc897x` head unit and an Archer T3U. Wireless CarPlay plays music and navigation prompts through the car speakers, uses the car microphone for Siri, shows directions on the instrument cluster and reconnects after a vehicle restart.

Before installing, check the platform, kernel and existing interfaces. If another radio owns `wlan0`, leave it in place and skip this package.

```sh
adb shell 'getprop ro.board.platform; uname -r; ls -l /system/wifi/bcmdhd.ko; ls /sys/class/net'
```

## Build and install

If you already have a native installer ZIP, skip the build. To create one from the repository root, use Docker with Linux amd64 support, Bash, Python 3, curl and shasum.

```sh
sh package_usbwifi_hotspot/native_wifi/build.sh
```

The build creates `HKG_T3U_Native_WLAN0.zip` in the repository root. The [native build guide](package_usbwifi_hotspot/native_wifi/README.md#build-and-test) covers tests and repackaging.

1. Park the vehicle. Save your existing hotspot settings and installer. If `usbwifi.hotspot` is installed, unplug the Wi-Fi adapter, uninstall that package and reboot to clear the old driver.
2. In EPP, set **Projection Network → Built-in** (`projection_net=1`). Leave Wi-Fi client mode off and check that the stock hotspot has a valid WPA2 name and password.
3. Extract the **outer ZIP** to a FAT32 USB stick. Keep the inner ZIP intact. The stick should contain these paths at its root.

   ```text
   NEMESIS.data
   packages/usbwifi.native.zip
   ```

4. Install through NEMESIS. Remove the installer stick, plug in the Wi-Fi adapter and reboot to load the driver. Reboot after driver updates too.
5. Open **HKG Archer T3U native Wi-Fi** in NEMESIS. Confirm the HAL bind is active, Realtek owns `wlan0` and it has an IPv4 address. For wireless CarPlay, pair the iPhone through the head unit’s wireless projection screen, then test music and Siri.

For logs, USB reconnection troubleshooting and removal instructions, see the [installation and troubleshooting guide](package_usbwifi_hotspot/native_wifi/README.md#install-and-verify).

## How it works

- The [native driver build](package_usbwifi_hotspot/native_wifi/modules.sh) builds the Realtek driver and Wi-Fi compatibility module for each platform. Android handles DHCP on the standard ports.
- The [service](package_usbwifi_hotspot/native_wifi/service.sh) loads the Realtek driver as `wlan0`. It temporarily bind-mounts a [compatibility module](package_usbwifi_hotspot/native_wifi/bcmdhd.c) over `/system/wifi/bcmdhd.ko`. The module checks that the Realtek driver owns `wlan0`. The original file stays intact.
- The service uses `NemAp` from `wireless.projection` to synchronize hotspot credentials and asks PhoneProjection to start Android’s SoftAP.
- An [ARM Netlink listener](package_usbwifi_hotspot/native_wifi/wlan-watch.c) watches interface and IPv4 changes. When a replacement `wlan0` has a new interface index and an IPv4 address, the service requests a new iAP2 session.

This fork builds only `usbwifi.native`. To update it, install the new native ZIP through NEMESIS and reboot. The original HKG dashboard and OTA channel apply only to the standalone package.

## Credits

Built on [GRT47’s HKG USB Wi-Fi project](https://github.com/GRT47/HKG_5W_USB_Wlan). Thanks to [@mohavved](https://github.com/xwtk/hmg_nemesis/issues/213#issuecomment-7666855550) for describing the native Wi-Fi approach and [@distantsoil](https://github.com/xwtk/hmg_nemesis/issues/213#issuecomment-7785074600) for helping diagnose the CarPlay transport issue in [NEMESIS issue #213](https://github.com/xwtk/hmg_nemesis/issues/213).
