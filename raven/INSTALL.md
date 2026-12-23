# Nothing OS 5.0 (Android 17) for Google Pixel 6 Pro (`raven`) — Installation Guide (`v1-beta.1`)

> [!WARNING]
> Experimental pre-hardware-test build. **Do not flash on a daily driver.** First installation **erases all user data**. **Never relock the bootloader** while this port is installed.

## Requirements

- **Google Pixel 6 Pro (`raven`)** with an **unlocked bootloader**
- **Stock `CP3A.261005.002.A2`** already installed on your Pixel 6 Pro (`raven-cp3a.261005.002.a2-factory-78abaa0f.zip`)
- Linux PC with `fastboot`, `curl`, `zstd`, and `sha256sum`
- *(No external ROM downloads needed — pre-patched images are hosted directly on this repo's [`v1-beta.1`](https://github.com/darolands/NothingOS5-raven-oriole/releases/tag/v1-beta.1) release.)*

## Option A: All-in-One Automatic Install (Recommended)

1. Boot your Pixel 6 Pro into **bootloader fastboot** (`Power + Volume Down`) and connect via USB.
2. Run:
   ```bash
   curl -fSLO https://raw.githubusercontent.com/darolands/NothingOS5-raven-oriole/main/flash.sh
   chmod +x flash.sh
   ./flash.sh raven
   ```
3. Confirm `product = raven` and `unlocked = yes`, then type:
   ```text
   ERASE raven NOS5
   ```
4. The script downloads `system-raven.img.zst`, `system_ext.img.zst`, `product.img.zst`, and `vbmeta-raven.img` from `v1-beta.1`, verifies SHA-256 checksums, decompresses them, sets slot `a`, flashes `vbmeta_a` (`--disable-verity --disable-verification`), resizes & flashes `system_a`, `system_ext_a`, `product_a`, and erases `userdata` & `metadata`.
5. Reboot when prompted and wait several minutes for first boot.

## Option B: Manual Download from Release `v1-beta.1`

Download these 4 files from [`v1-beta.1`](https://github.com/darolands/NothingOS5-raven-oriole/releases/tag/v1-beta.1) (plus `SHA256SUMS.txt`):
- `system-raven.img.zst`
- `system_ext.img.zst`
- `product.img.zst`
- `vbmeta-raven.img`

Verify and decompress with `zstd -d`, then flash with `fastboot` on slot `a` (`vbmeta_a` with `--disable-verity --disable-verification`, `system_a`, `system_ext_a`, `product_a` in `fastbootd`, and `erase userdata` / `erase metadata`).

## Reporting Logs

ADB is enabled automatically via `pixel-port-adb.rc`. If it bootloops or hits issues, open an issue at https://github.com/darolands/NothingOS5-raven-oriole/issues and attach:

```bash
adb logcat -b all > logcat.txt
adb shell dmesg > dmesg.txt
```

## Rollback to Stock

Boot into **bootloader fastboot** (`Power + Volume Down`) and run `./flash-all.sh` inside `raven-cp3a.261005.002.a2`. Only consider relocking the bootloader after unmodified stock boots cleanly.

## Kernel Source (GPLv2)

Uses Google's **unmodified stock kernel** from `CP3A.261005.002.A2` (`6.1.162-android14-11-gd7a0a08e0e15-ab16261946`):
- https://android.googlesource.com/kernel/manifest/ (`android-gs-raviole-6.1-*`)
- https://android.googlesource.com/kernel/gs/
- https://android.googlesource.com/kernel/devices/google/gs101/
- https://android.googlesource.com/kernel/google-modules/raviole-device/
