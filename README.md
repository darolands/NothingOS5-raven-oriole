# Nothing OS 5.0 (Android 17) for Pixel 6 Pro (`raven`)

> [!WARNING]
> **Status:** Pre-hardware test (`v1`). Static checks (`SELinux 202604`, `VINTF gs101`, `e2fsck -n`, `super` sizing) have passed, but this build **has not yet been booted on real `raven` hardware**. **Do not flash on a daily driver** (especially if you rely on banking apps / Play Integrity).
>
> **Looking for testers:** If you have a **spare unlocked Pixel 6 Pro (`raven`)** and can test `v1`, please open an issue with your `logcat` / `dmesg` output (ADB is enabled automatically via `pixel-port-adb.rc`) so we can iterate on `v2`.

Experimental port of **Nothing OS 5.0** (Android 17, build `C5.0-260924-2115`) to the **Google Pixel 6 Pro (`raven`, Google Tensor `gs101`)**, running on top of Google's official **`CP3A.261005.002.A2`** stock vendor/boot/radio.

Adapted from the Pixel 7 (`panther`) port by [`riffifi/nothing-os5-pixel7`](https://github.com/riffifi/nothing-os5-pixel7) (v27) with insights from [`plusminusios/NothingOS-komodo`](https://github.com/plusminusios/NothingOS-komodo) and [`cashhwocky/NothingOS-frankel`](https://github.com/cashhwocky/NothingOS-frankel).

> **Note:** Like the reference repositories, this repo contains only scripts, patches, and documentation — **no proprietary Nothing or Google images/APKs** are committed to Git.

## Kernel Source (GPLv2 Compliance)

This port **does not include, modify, or redistribute any custom kernel**. It runs on Google's **unmodified stock kernel** (`boot.img` / `vendor_boot.img` / `vendor_dlkm.img`) from the official Pixel 6 Pro (`raven`) factory image **`CP3A.261005.002.A2`** (`6.1.162-android14-11-gd7a0a08e0e15-ab16261946`).

Direct links to Google's official kernel source repositories for Pixel 6 Pro (`raven` / `gs101` / `raviole`):
- Kernel common / manifest: https://android.googlesource.com/kernel/manifest/ (branch family: `android-gs-raviole-6.1-*`)
- GS Tensor kernel source: https://android.googlesource.com/kernel/gs/
- GS101 device kernel config: https://android.googlesource.com/kernel/devices/google/gs101/
- Raviole (Pixel 6 / 6 Pro) kernel modules: https://android.googlesource.com/kernel/google-modules/raviole-device/

## Base & Compatibility (`v1`)

| Component | Version / Detail |
| --- | --- |
| Device | Google Pixel 6 Pro (`raven`, `gs101`) |
| Required stock base | `CP3A.261005.002.A2` (Android 17, SDK `37.1`, `2026-10-05`) |
| System source | `riffifi/nothing-os5-pixel7` v27 (`C5.0-260924-2115`, SDK `37.0`, `2026-09-01`) |
| SELinux policy level | `202604` (exact match across `system`, `system_ext`, `product`, `vendor`) |
| VINTF FCM level | `target-level="7"` (`gs101` compatibility matrix patched into `product.img`) |
| Filesystem | `ext4` (no `vendor_boot.img` fstab patch required) |
| `super` slot A usage | `7637.52 MiB` / `8132.00 MiB` (`~494 MiB` free) |

## Patches Applied (`v1`)

1. **`product.img` → `etc/vintf/pixel-port-compatibility_matrix.xml.xml`**
   Replaced with `raven` stock's `gs101` matrix (`patches/raven_product_compatibility_matrix.xml`), fixing 5 `gs201 → gs101` HAL mismatches:
   - Removed `android.hardware.security.timestamp`
   - Removed `vendor.google.plat_security`
   - `com.google.hardware.pixel.display`: `24-25` → `23`
   - `vendor.google.radioext`: `1.5` → `1.3`
   - `vendor.google.wireless_charger`: `7-9` → `7-8`
2. **`system.img` → `system/build.prop`** (`patches/system_build.prop.patch`)
   - `ro.product.cpu_info=Google Tensor G2` → `Google Tensor`
   - Added `ro.build.nothing.feature.diff.device.raven=0x10000000000000000000000000L`

## Repository Contents

- `patch-raven.sh` — reproduces `build-v1/` from the `panther_v27` images and `raven` patches using `debugfs`.
- `flash-nothingos5-raven.sh` — safe `fastboot`/`fastbootd` installer (slot A only, preserves bootloader/radio/slot B).
- `patches/` — `raven` VINTF compatibility matrix and `system/build.prop` diff.
- `FLASHING.md` — installation and rollback guide.
- `KNOWN_ISSUES.md` — current status and items pending first hardware test.
