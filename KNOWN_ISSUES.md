# Known Issues — `v1` (Pre-Hardware Test)

This build has passed static compatibility checks (`SELinux 202604`, `VINTF target-level 7`, `e2fsck -n`, `super` partition sizing) and is ready for its **first boot test on physical `raven` hardware**.

## To Verify on First Boot

| Area | Notes |
| --- | --- |
| First boot / ADB | `pixel-port-adb.rc` enables ADB automatically to capture `logcat`/`dmesg` if needed. |
| Display / Cutout / UDFPS | `raven` is `1440×3120` curved vs `panther` `1080×2400` flat — overlays may need tuning in `v2`. |
| Camera (`NTCamera`) | Tuned for `panther`; may need adjustment or Pixel Camera APK. |
| Cellular / IMS / VoLTE | `ShannonIms` is included; needs testing on `g5123b` modem. |
| Wi-Fi / Bluetooth / NFC | Needs hardware verification. |
| Face unlock / Glyph | Inherited from `panther_v27`; needs hardware verification. |
| OTA / Play Integrity | No OTA service. Verified Boot is disabled; bootloader must stay unlocked. |
