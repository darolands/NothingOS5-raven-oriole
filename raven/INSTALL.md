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

   **Linux:**
   ```bash
   curl -fSLO https://raw.githubusercontent.com/darolands/NothingOS5-raven-oriole/main/flash.sh
   chmod +x flash.sh
   ./flash.sh raven
   ```

   **Windows (PowerShell):** *(install [Google USB Driver](https://developer.android.com/studio/run/win-usb) if needed; `fastboot` and `zstd` download automatically)*
   ```powershell
   Invoke-WebRequest -Uri "https://raw.githubusercontent.com/darolands/NothingOS5-raven-oriole/main/flash.ps1" -OutFile "flash.ps1"
   powershell -NoProfile -ExecutionPolicy Bypass -File .\flash.ps1 -Device raven
   ```

3. Confirm `product = raven` and `unlocked = yes`, then type:
   ```text
   ERASE raven NOS5
   ```
4. The script downloads `system-raven.img.zst`, `system_ext.img.zst`, `product.img.zst`, and `vbmeta-raven.img` from `v1-beta.1`, verifies SHA-256 checksums, decompresses them, sets slot `a`, flashes `vbmeta_a` (`--disable-verity --disable-verification`), resizes & flashes `system_a`, `system_ext_a`, `product_a`, and erases `userdata` & `metadata`.
5. Reboot when prompted and wait several minutes for first boot.

## Option B: Manual Download & Flash (`v1-beta.1`)

1. Download these 5 files from [`v1-beta.1`](https://github.com/darolands/NothingOS5-raven-oriole/releases/tag/v1-beta.1) into a clean folder:
   - `system-raven.img.zst`
   - `system_ext.img.zst`
   - `product.img.zst`
   - `vbmeta-raven.img`
   - `SHA256SUMS.txt`

2. Verify SHA-256 checksums and decompress:
   ```bash
   grep -E "  (system-raven\.img\.zst|system_ext\.img\.zst|product\.img\.zst|vbmeta-raven\.img)$" SHA256SUMS.txt | sha256sum -c -
   zstd -d -f system-raven.img.zst -o system-raven.img
   zstd -d -f system_ext.img.zst -o system_ext.img
   zstd -d -f product.img.zst -o product.img
   ```

3. From **bootloader fastboot** (`Power + Volume Down`):
   ```bash
   fastboot set_active a
   fastboot --disable-verity --disable-verification flash vbmeta_a vbmeta-raven.img
   fastboot reboot fastboot
   ```

4. In **`fastbootd`**, resize & flash slot `a`, wipe, and reboot:
   ```bash
   fastboot resize-logical-partition system_a "$(stat -c%s system-raven.img)"
   fastboot resize-logical-partition system_ext_a "$(stat -c%s system_ext.img)"
   fastboot resize-logical-partition product_a "$(stat -c%s product.img)"
   fastboot flash system_a system-raven.img
   fastboot flash system_ext_a system_ext.img
   fastboot flash product_a product.img
   fastboot erase userdata
   fastboot erase metadata
   fastboot reboot
   ```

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
