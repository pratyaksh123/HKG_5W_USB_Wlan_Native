"""Build a standalone native T3U NEMESIS package, separate from HKG hotspot OTA."""
import struct
import sys
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT))
from build_package import parse_elf32_ko, verify_shell_compat

OUT = ROOT / "build-native" / "out"
VERMAGIC = "3.18.24-tcc SMP preempt mod_unload ARMv7 p2v8 "


def verify_module(path):
    symbols, metadata, size = parse_elf32_ko(path)
    if size != 0x154 or metadata.get("vermagic") != [VERMAGIC]:
        raise ValueError(f"Wrong kernel ABI for {path}")
    data = path.read_bytes()
    if path.name == "88x2bu.ko":
        if not any(a.startswith("usb:v2357p012D") for a in metadata["alias"]):
            raise ValueError("Missing Archer T3U USB ID")
        if b"__ksymtab_hkg_is_usb_wifi\0" not in data or b"rtwlan%d" in data:
            raise ValueError("Expected native Realtek module")
        params = {entry.split(":")[0] for entry in metadata["parmtype"]}
        required = {"ifname", "if2name", "rtw_country_code", "rtw_power_mgnt",
                    "rtw_ips_mode", "rtw_enusbss", "rtw_en_napi", "rtw_en_gro"}
        if required - params:
            raise ValueError(f"Missing insmod parameters {required - params}")
    elif "hkg_is_usb_wifi" not in symbols or metadata.get("depends") != ["88x2bu"]:
        raise ValueError("Missing HAL driver check")
    print(f"Verified {path.parent.name}/{path.name} ({len(symbols)} undefined symbols)")


def build():
    scripts = {name: (HERE / name).read_text() for name in
               ("wifi.sh", "service.sh", "remove.sh", "status.sh")}
    verify_shell_compat(scripts)
    modules = [OUT / soc / filename for soc in ("tcc897x", "tcc803x")
               for filename in ("88x2bu.ko", "bcmdhd.ko")]
    for path in modules:
        verify_module(path)
    watcher = OUT / "wlan-watch"
    if not watcher.is_file() or watcher.stat().st_mtime_ns < (HERE / "wlan-watch.c").stat().st_mtime_ns:
        raise ValueError("Missing or outdated wlan-watch. Run sh native_wifi/build-watch.sh")
    binary = watcher.read_bytes()
    if binary[:6] != b"\x7fELF\x01\x01" or struct.unpack_from("<HH", binary, 16) != (2, 40):
        raise ValueError("Expected an ELF32 ARM executable")
    offset = struct.unpack_from("<I", binary, 28)[0]
    size, count = struct.unpack_from("<HH", binary, 42)
    if any(struct.unpack_from("<I", binary, offset + i * size)[0] in (2, 3) for i in range(count)):
        raise ValueError("wlan-watch must be statically linked")
    package = OUT / "usbwifi.native.zip"
    with zipfile.ZipFile(package, "w", zipfile.ZIP_DEFLATED) as z:
        z.write(HERE / "NEMESIS.data", "NEMESIS.data")
        for name, code in {**scripts, "bin/wlan-watch": binary}.items():
            info = zipfile.ZipInfo(name)
            info.external_attr = 0o100755 << 16
            z.writestr(info, code, compress_type=zipfile.ZIP_DEFLATED)
        for path in modules:
            z.write(path, "modules/" + path.relative_to(OUT).as_posix())
    bundle = ROOT.parent / "HKG_T3U_Native_WLAN0.zip"
    with zipfile.ZipFile(bundle, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("NEMESIS.data", "[nemesis]\nversion=1.0\ntype=install\npath=packages/usbwifi.native.zip\n")
        z.write(package, "packages/usbwifi.native.zip")
    print(bundle)


if __name__ == "__main__":
    build()
