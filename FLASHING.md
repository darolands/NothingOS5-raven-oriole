# Flashing Guide — Pixel 6 Pro (`raven`)

**First installation erases all user data.** Never relock the bootloader while this port is installed.

## 1. Prerequisites

- Unlocked bootloader on **Pixel 6 Pro (`raven`)**.
- Full stock factory image **`raven-cp3a.261005.002.a2-factory-78abaa0f.zip`** installed first (so `bootloader`, `radio`, `boot`, `vendor_boot`, `dtbo`, `vendor`, and `vendor_dlkm` match).
- `adb`, `fastboot`, `e2fsprogs` (`debugfs`, `e2fsck`), and `zstd` on Linux.
- Source `panther_v27` images (`system.img`, `system_ext.img`, `product.img`) extracted from [`riffifi/nothing-os5-pixel7`](https://github.com/riffifi/nothing-os5-pixel7/releases/tag/v27).

## 2. Build `v1` images

```bash
./patch-raven.sh /path/to/panther_v27 /path/to/build-v1
```

## 3. Flash

1. Boot the Pixel 6 Pro into **bootloader fastboot**.
2. Flash stock `CP3A.261005.002.A2` using Google's `flash-all.sh`.
3. Reboot back into **bootloader fastboot** and run:
   ```bash
   ./flash-nothingos5-raven.sh
   ```
4. Type `ERASE raven NOS5` when prompted.
5. Reboot and wait several minutes for first boot.

## 4. Rollback to Stock

Boot into bootloader fastboot (`Power + Volume Down`) and run Google's `flash-all.sh` inside `raven-cp3a.261005.002.a2`. Only consider relocking the bootloader after unmodified stock boots cleanly.
