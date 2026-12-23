# Nothing OS 5.0 (Android 17) for Google Pixel 6 (`oriole`) — Installation Guide (`v1-alpha.2`)

> [!WARNING]
> Experimental pre-hardware-test build. **Do not flash on a daily driver.** First installation **erases all user data**. **Never relock the bootloader** while this port is installed.

## Requirements

- **Google Pixel 6 (`oriole`)** with an **unlocked bootloader**
- Linux PC with `adb`, `fastboot`, `zstd`, `e2fsprogs` (`debugfs`, `e2fsck`), and `python3`
- Official stock factory image **`CP3A.261005.002.A2`** for `oriole`:
  `https://dl.google.com/dl/android/aosp/oriole-cp3a.261005.002.a2-factory-3213dfd8.zip`
- Source system images (`system.img.zst`, `system_ext.img.zst`, `product.img.zst`) from [`riffifi/nothing-os5-pixel7` v27](https://github.com/riffifi/nothing-os5-pixel7/releases/tag/v27)
- **`NothingOS5-oriole-v1-alpha.2.tar.gz`** from [`v1-alpha.2`](https://github.com/darolands/NothingOS5-raven/releases/tag/v1-alpha.2)

## Step 1: Flash Stock `CP3A.261005.002.A2` Base

This ensures your `bootloader`, `radio`, `boot`, `vendor_boot`, `dtbo`, `vendor`, and `vendor_dlkm` match the port.

1. Extract `oriole-cp3a.261005.002.a2-factory-3213dfd8.zip`.
2. Boot your Pixel 6 into **bootloader fastboot** (`Power + Volume Down`) and connect via USB.
3. Run Google's flash script:
   ```bash
   cd oriole-cp3a.261005.002.a2
   ./flash-all.sh
   ```
4. Let it complete, then reboot back into **bootloader fastboot** (`Power + Volume Down`).

## Step 2: Prepare the Patched `oriole` Images

1. Decompress the `panther_v27` images:
   ```bash
   mkdir -p panther_v27
   zstd -d system.img.zst -o panther_v27/system.img
   zstd -d system_ext.img.zst -o panther_v27/system_ext.img
   zstd -d product.img.zst -o panther_v27/product.img
   ```
2. Extract the `oriole` package and run the patcher:
   ```bash
   tar -xzf NothingOS5-oriole-v1-alpha.2.tar.gz
   cd NothingOS5-oriole-v1-alpha.2
   ./oriole/patch-oriole.sh /path/to/panther_v27 /path/to/build-oriole-v1
   ```
   *(Patches `system/build.prop` for `oriole` / Google Tensor, replaces the VINTF compatibility matrix with `gs101`, preserves `u:object_r:system_file:s0`, and verifies all 3 images with `e2fsck -n`.)*

## Step 3: Flash Nothing OS 5.0 (`oriole` v1)

1. Update `BASE_DIR`, `ORIOLE_VBMETA`, and `SYS_DIR` at the top of `oriole/flash-nothingos5-oriole.sh` if your paths differ from the defaults.
2. With your Pixel 6 in **bootloader fastboot**, run:
   ```bash
   ./oriole/flash-nothingos5-oriole.sh
   ```
3. Confirm `product = oriole` and `unlocked = yes`, then type:
   ```text
   ERASE oriole NOS5
   ```
4. The script will set active slot to `a`, flash `vbmeta_a` with `--disable-verity --disable-verification`, reboot to `fastbootd`, resize and flash `system_a`, `system_ext_a`, and `product_a` (leaving `bootloader`, `radio`, and slot `b` untouched), and erase `userdata` and `metadata`.
5. Reboot when prompted and wait several minutes for first boot.

## Step 4: Reporting Logs

ADB is enabled automatically via `pixel-port-adb.rc`. If it bootloops or hits issues, open an issue at https://github.com/darolands/NothingOS5-raven/issues and attach:

```bash
adb logcat -b all > logcat.txt
adb shell dmesg > dmesg.txt
```

## Rollback to Stock

Boot into **bootloader fastboot** (`Power + Volume Down`) and run `./flash-all.sh` inside `oriole-cp3a.261005.002.a2`. Only consider relocking the bootloader after unmodified stock boots cleanly.

## Kernel Source (GPLv2)

Uses Google's **unmodified stock kernel** from `CP3A.261005.002.A2` (`6.1.162-android14-11-gd7a0a08e0e15-ab16261946`):
- https://android.googlesource.com/kernel/manifest/ (`android-gs-raviole-6.1-*`)
- https://android.googlesource.com/kernel/gs/
- https://android.googlesource.com/kernel/devices/google/gs101/
- https://android.googlesource.com/kernel/google-modules/raviole-device/
