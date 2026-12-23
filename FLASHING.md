# Flashing Guide — Pixel 6 (`oriole`) & Pixel 6 Pro (`raven`) — `v1-beta.1`

> [!WARNING]
> **First installation erases all user data.** Experimental pre-hardware-test build — **do not flash on a daily driver**. **Never relock the bootloader** while this port is installed.

## Prerequisites

- Unlocked bootloader on **Pixel 6 (`oriole`)** or **Pixel 6 Pro (`raven`)**.
- Stock factory image **`CP3A.261005.002.A2`** already installed on the device:
  - Pixel 6 (`oriole`): `oriole-cp3a.261005.002.a2-factory-3213dfd8.zip`
  - Pixel 6 Pro (`raven`): `raven-cp3a.261005.002.a2-factory-78abaa0f.zip`
- Linux PC with `fastboot`, `curl`, `zstd`, and `sha256sum`.
- *(No external ROM downloads or patching scripts needed — pre-patched images are hosted directly on [`v1-beta.1`](https://github.com/darolands/NothingOS5-raven-oriole/releases/tag/v1-beta.1).)*

---

## Method 1: Easy / Automatic Install (Recommended)

1. Boot your phone into **bootloader fastboot** (`Power + Volume Down`) and connect via USB.
   - *(Windows users: make sure the [Google USB Driver](https://developer.android.com/studio/run/win-usb) is installed so Windows detects both `fastboot` and `fastbootd`.)*
2. Run the installer for your OS:

   **Linux:**
   ```bash
   curl -fSLO https://raw.githubusercontent.com/darolands/NothingOS5-raven-oriole/main/flash.sh
   chmod +x flash.sh
   ./flash.sh
   ```
   *(Optionally pass `./flash.sh oriole` or `./flash.sh raven`.)*

   **Windows (PowerShell):**
   ```powershell
   Invoke-WebRequest -Uri "https://raw.githubusercontent.com/darolands/NothingOS5-raven-oriole/main/flash.ps1" -OutFile "flash.ps1"
   powershell -NoProfile -ExecutionPolicy Bypass -File .\flash.ps1
   ```
   *(Optionally pass `-Device oriole` or `-Device raven`. Or place `flash.bat` and `flash.ps1` in the same folder and double-click `flash.bat`. `fastboot` and portable `zstd` are downloaded automatically if missing.)*

3. Confirm the detected `product` and `unlocked = yes`, then type:
   - Pixel 6: `ERASE oriole NOS5`
   - Pixel 6 Pro: `ERASE raven NOS5`
4. The script automatically downloads the 4 matching files from `v1-beta.1`, verifies SHA-256 checksums, decompresses them, flashes slot `a`, erases `userdata` & `metadata`, and asks to reboot.

---

## Method 2: Manual Install

Replace `<device>` with **`oriole`** (Pixel 6) or **`raven`** (Pixel 6 Pro).

1. Download these 5 files from [`v1-beta.1`](https://github.com/darolands/NothingOS5-raven-oriole/releases/tag/v1-beta.1) into a clean folder:
   - `system-<device>.img.zst`
   - `system_ext.img.zst`
   - `product.img.zst`
   - `vbmeta-<device>.img`
   - `SHA256SUMS.txt`

2. Verify SHA-256 checksums:
   ```bash
   grep -E "  (system-<device>\.img\.zst|system_ext\.img\.zst|product\.img\.zst|vbmeta-<device>\.img)$" SHA256SUMS.txt | sha256sum -c -
   ```

3. Decompress the images:
   ```bash
   zstd -d -f system-<device>.img.zst -o system-<device>.img
   zstd -d -f system_ext.img.zst -o system_ext.img
   zstd -d -f product.img.zst -o product.img
   ```

4. Boot your phone into **bootloader fastboot** (`Power + Volume Down`), switch to slot `a`, disable verification on `vbmeta_a`, and enter `fastbootd`:
   ```bash
   fastboot set_active a
   fastboot --disable-verity --disable-verification flash vbmeta_a vbmeta-<device>.img
   fastboot reboot fastboot
   ```

5. Resize logical partitions in `super` (slot `a`) and flash the images:
   ```bash
   fastboot resize-logical-partition system_a "$(stat -c%s system-<device>.img)"
   fastboot resize-logical-partition system_ext_a "$(stat -c%s system_ext.img)"
   fastboot resize-logical-partition product_a "$(stat -c%s product.img)"

   fastboot flash system_a system-<device>.img
   fastboot flash system_ext_a system_ext.img
   fastboot flash product_a product.img
   ```

6. Wipe `userdata` and `metadata`, then reboot:
   ```bash
   fastboot erase userdata
   fastboot erase metadata
   fastboot reboot
   ```

---

## Reporting Logs

ADB is enabled automatically via `pixel-port-adb.rc`. If it bootloops or hits issues, open an issue at https://github.com/darolands/NothingOS5-raven-oriole/issues and attach:

```bash
adb logcat -b all > logcat.txt
adb shell dmesg > dmesg.txt
```

## Rollback to Stock

Boot into **bootloader fastboot** (`Power + Volume Down`) and run Google's `./flash-all.sh` inside your device's `CP3A.261005.002.A2` factory image folder. Only consider relocking the bootloader after unmodified stock boots cleanly.
