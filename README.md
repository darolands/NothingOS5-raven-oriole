# Nothing OS 5.0 (Android 17) for Pixel 6 (`oriole`) & Pixel 6 Pro (`raven`)

> [!WARNING]
> **Status:** Pre-hardware test (`v1-beta.1`). Static checks (`SELinux 202604`, `VINTF gs101`, `e2fsck -n`, `super` sizing) have passed for **both `oriole` and `raven`**, but these builds **have not yet been booted on real hardware**. **Do not flash on a daily driver** (especially if you rely on banking apps / Play Integrity).
>
> **Looking for testers:** If you have a **spare unlocked Pixel 6 (`oriole`) or Pixel 6 Pro (`raven`)** and can test `v1-beta.1`, please open an issue with your `logcat` / `dmesg` output (ADB is enabled automatically via `pixel-port-adb.rc`) so we can iterate on `v2`.

Experimental ports of **Nothing OS 5.0** (Android 17, build `C5.0-260924-2115`) to the **Google Pixel 6 (`oriole`)** and **Pixel 6 Pro (`raven`)** (`gs101`), running on top of Google's official **`CP3A.261005.002.A2`** stock vendor/boot/radio.

Adapted from the Pixel 7 (`panther`) port by [`riffifi/nothing-os5-pixel7`](https://github.com/riffifi/nothing-os5-pixel7) (v27) with insights from [`plusminusios/NothingOS-komodo`](https://github.com/plusminusios/NothingOS-komodo) and [`cashhwocky/NothingOS-frankel`](https://github.com/cashhwocky/NothingOS-frankel).

## Quick Install (All-in-One — No External ROM Downloads Needed!)

All pre-patched images are hosted directly on the [`v1-beta.1` GitHub Release](https://github.com/darolands/NothingOS5-raven-oriole/releases/tag/v1-beta.1). You only need **stock `CP3A.261005.002.A2`** installed on your unlocked Pixel 6 / 6 Pro first.

**Linux / macOS:**
```bash
curl -fSLO https://raw.githubusercontent.com/darolands/NothingOS5-raven-oriole/main/flash.sh
chmod +x flash.sh
./flash.sh
```

**Windows (PowerShell):**
```powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/darolands/NothingOS5-raven-oriole/main/flash.ps1" -OutFile "flash.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File .\flash.ps1
```
*(Or download `flash.bat` + `flash.ps1` and double-click `flash.bat`. `flash.ps1` automatically downloads `fastboot` and portable `zstd` if missing — install the [Google USB Driver](https://developer.android.com/studio/run/win-usb) if Windows doesn't recognize your phone in `fastboot`/`fastbootd`.)*

`flash.sh` / `flash.ps1` automatically detect `oriole` or `raven` in `fastboot`, download only the pre-patched images for your device from `v1-beta.1`, verify SHA-256 checksums, decompress them, and flash slot A (leaving bootloader, radio, vendor, kernel, and slot B untouched).

Prefer flashing step by step? See the **manual instructions** in [`FLASHING.md`](FLASHING.md), [`oriole/INSTALL.md`](oriole/INSTALL.md), or [`raven/INSTALL.md`](raven/INSTALL.md).

## Kernel Source (GPLv2 Compliance)

These ports **do not include, modify, or redistribute any custom kernel**. Both run on Google's **unmodified stock kernel** (`boot.img` / `vendor_boot.img` / `vendor_dlkm.img`) from the official `CP3A.261005.002.A2` factory images (`6.1.162-android14-11-gd7a0a08e0e15-ab16261946`).

Direct links to Google's official kernel source repositories for Pixel 6 / 6 Pro (`oriole` / `raven` / `gs101` / `raviole`):
- Kernel common / manifest: https://android.googlesource.com/kernel/manifest/ (branch family: `android-gs-raviole-6.1-*`)
- GS Tensor kernel source: https://android.googlesource.com/kernel/gs/
- GS101 device kernel config: https://android.googlesource.com/kernel/devices/google/gs101/
- Raviole (Pixel 6 / 6 Pro) kernel modules: https://android.googlesource.com/kernel/google-modules/raviole-device/

## Supported Devices & Compatibility (`v1-beta.1`)

| Device | Codename | Stock Base | SELinux | VINTF | `super` slot A usage |
| --- | :---: | :---: | :---: | :---: | :---: |
| **Pixel 6** | `oriole` | `CP3A.261005.002.A2` (SDK `37.1`) | `202604` | `target-level="7"` (`gs101`) | `7634.92 / 8132.00 MiB` (`~497 MiB` free) |
| **Pixel 6 Pro** | `raven` | `CP3A.261005.002.A2` (SDK `37.1`) | `202604` | `target-level="7"` (`gs101`) | `7637.52 / 8132.00 MiB` (`~494 MiB` free) |

Both devices share the exact same **byte-for-byte identical** `gs101` product VINTF compatibility matrix, `ext4` filesystem layout (no `vendor_boot.img` fstab patch required), and kernel version (`6.1.162`).

## Repository Structure

- `flash.sh` — **recommended Linux installer** (auto-detects `oriole`/`raven`, downloads pre-patched images from `v1-beta.1`, verifies SHA-256, flashes slot A).
- `flash.ps1` / `flash.bat` — **recommended Windows installer** (same flow; auto-downloads Google Platform Tools and portable `zstd` if missing).
- `common/patches/gs101_product_compatibility_matrix.xml` — shared `gs101` VINTF compatibility matrix (fixes 5 `gs201 → gs101` mismatches: removed `timestamp` & `plat_security`, `pixel.display` `24-25 → 23`, `radioext` `1.5 → 1.3`, `wireless_charger` `7-9 → 7-8`).
- `oriole/` — **Pixel 6** guide ([`INSTALL.md`](oriole/INSTALL.md)), patcher (`patch-oriole.sh`), manual installer (`flash-nothingos5-oriole.sh`), and `system_build.prop.patch` (`ro.build.nothing.feature.diff.device.oriole`).
- `raven/` — **Pixel 6 Pro** guide ([`INSTALL.md`](raven/INSTALL.md)), patcher (`patch-raven.sh`), manual installer (`flash-nothingos5-raven.sh`), and `system_build.prop.patch` (`ro.build.nothing.feature.diff.device.raven`).
- `FLASHING.md` — installation and rollback guide for both devices.
- `KNOWN_ISSUES.md` — current status and items pending first hardware test.
