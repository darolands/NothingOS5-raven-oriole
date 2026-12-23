# Flashing Guide — Pixel 6 (`oriole`) & Pixel 6 Pro (`raven`)

**First installation erases all user data.** Never relock the bootloader while this port is installed.

## 1. Prerequisites

- Unlocked bootloader on **Pixel 6 (`oriole`)** or **Pixel 6 Pro (`raven`)**.
- Full stock factory image **`CP3A.261005.002.A2`** installed first for your exact device:
  - Pixel 6 (`oriole`): `oriole-cp3a.261005.002.a2-factory-3213dfd8.zip`
  - Pixel 6 Pro (`raven`): `raven-cp3a.261005.002.a2-factory-78abaa0f.zip`
- `adb`, `fastboot`, `e2fsprogs` (`debugfs`, `e2fsck`), and `zstd` on Linux.
- Source `panther_v27` images (`system.img`, `system_ext.img`, `product.img`) extracted from [`riffifi/nothing-os5-pixel7`](https://github.com/riffifi/nothing-os5-pixel7/releases/tag/v27).

## 2. Build & Flash

### Pixel 6 (`oriole`)
```bash
./oriole/patch-oriole.sh /path/to/panther_v27 /path/to/build-oriole-v1
# Flash stock oriole CP3A.261005.002.A2 first, then from bootloader fastboot:
./oriole/flash-nothingos5-oriole.sh
```

### Pixel 6 Pro (`raven`)
```bash
./raven/patch-raven.sh /path/to/panther_v27 /path/to/build-v1
# Flash stock raven CP3A.261005.002.A2 first, then from bootloader fastboot:
./raven/flash-nothingos5-raven.sh
```

Both installers flash **slot A only**, disable verity/verification on `vbmeta_a`, preserve bootloader/radio/slot B, and ask for explicit confirmation (`ERASE oriole NOS5` / `ERASE raven NOS5`).

## 3. Rollback to Stock

Boot into bootloader fastboot (`Power + Volume Down`) and run Google's `flash-all.sh` inside your device's `CP3A.261005.002.A2` factory image folder. Only consider relocking the bootloader after unmodified stock boots cleanly.
