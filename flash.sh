#!/usr/bin/env bash
set -euo pipefail

# One-command installer for Nothing OS 5.0 (Android 17) on Pixel 6 (oriole) & Pixel 6 Pro (raven)
# Downloads pre-patched images directly from this repo's GitHub Release (no external ROM downloads needed).

RELEASE_TAG="${NOS5_RELEASE_TAG:-v1-beta.1}"
REPO_URL="https://github.com/darolands/NothingOS5-raven-oriole/releases/download/${RELEASE_TAG}"
DEVICE="${1:-}"
WORK_DIR="${NOS5_WORK_DIR:-$PWD/nos5-downloads}"
LOG="${WORK_DIR}/flash.log"

mkdir -p "$WORK_DIR"

echo "========================================================"
echo "  Nothing OS 5.0 (Android 17) — All-in-One Installer"
echo "  Release: ${RELEASE_TAG}"
echo "  Repo:    https://github.com/darolands/NothingOS5-raven-oriole"
echo "========================================================"
echo ""

for tool in fastboot curl zstd sha256sum; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Missing required tool: $tool"
        echo "Install fastboot, curl, zstd, and coreutils, then retry."
        exit 1
    fi
done

echo "[1/6] Checking connected device in fastboot..."
fastboot devices
DETECTED_PRODUCT=$(fastboot getvar product 2>&1 | awk -F': ' '/product:/ {print $2}' | tr -d '\r\n')
UNLOCKED=$(fastboot getvar unlocked 2>&1 | awk -F': ' '/unlocked:/ {print $2}' | tr -d '\r\n')
SLOT=$(fastboot getvar current-slot 2>&1 | awk -F': ' '/current-slot:/ {print $2}' | tr -d '\r\n')

echo "  product      = ${DETECTED_PRODUCT}"
echo "  unlocked     = ${UNLOCKED}"
echo "  current-slot = ${SLOT}"

if [[ -n "$DEVICE" && "$DEVICE" != "$DETECTED_PRODUCT" ]]; then
    echo "ABORTED: Requested device '$DEVICE', but connected device is '$DETECTED_PRODUCT'."
    exit 1
fi
DEVICE="$DETECTED_PRODUCT"

if [[ "$DEVICE" != "oriole" && "$DEVICE" != "raven" ]]; then
    echo "ABORTED: Unsupported device '${DEVICE}'. Only 'oriole' (Pixel 6) and 'raven' (Pixel 6 Pro) are supported."
    exit 1
fi
if [[ "$UNLOCKED" != "yes" ]]; then
    echo "ABORTED: Bootloader is not unlocked."
    exit 1
fi

SYS_ZST="system-${DEVICE}.img.zst"
SEXT_ZST="system_ext.img.zst"
PROD_ZST="product.img.zst"
VBMETA_IMG="vbmeta-${DEVICE}.img"

echo ""
echo "WARNING: This will:"
echo "  - Download pre-patched Nothing OS 5.0 images for ${DEVICE} (~3.5 GiB)"
echo "  - Resize and flash system_a, system_ext_a, and product_a"
echo "  - Flash vbmeta_a with --disable-verity --disable-verification"
echo "  - ERASE userdata and metadata (full wipe)"
echo "  - Leave bootloader, radio, vendor, kernel, and slot B untouched"
echo ""
echo "Make sure stock CP3A.261005.002.A2 is already installed on your ${DEVICE}."
echo "Do NOT flash on a daily driver. NEVER relock the bootloader with this port installed."
echo ""
read -r -p "Type EXACTLY 'ERASE ${DEVICE} NOS5' to continue: " CONFIRM
if [[ "$CONFIRM" != "ERASE ${DEVICE} NOS5" ]]; then
    echo "Cancelled."
    exit 1
fi

exec > >(tee -a "$LOG") 2>&1

echo ""
echo "[2/6] Downloading pre-patched images from GitHub Release ${RELEASE_TAG}..."
cd "$WORK_DIR"
curl -fSL -o SHA256SUMS.txt "${REPO_URL}/SHA256SUMS.txt"
for f in "$SYS_ZST" "$SEXT_ZST" "$PROD_ZST" "$VBMETA_IMG"; do
    echo "  -> Downloading ${f}..."
    curl -fSL -C - -o "$f" "${REPO_URL}/${f}"
done

echo ""
echo "[3/6] Verifying SHA-256 checksums..."
grep -E "  (${SYS_ZST}|${SEXT_ZST}|${PROD_ZST}|${VBMETA_IMG})$" SHA256SUMS.txt | sha256sum -c -

echo ""
echo "[4/6] Decompressing images..."
zstd -d -f "$SYS_ZST" -o "system-${DEVICE}.img"
zstd -d -f "$SEXT_ZST" -o "system_ext.img"
zstd -d -f "$PROD_ZST" -o "product.img"

echo ""
echo "[5/6] Flashing ${DEVICE} (slot A)..."
fastboot set_active a
fastboot snapshot-update cancel 2>/dev/null || true
fastboot reboot fastboot

# Free any slot-B logical partitions / COW snapshots in super (common after flashing stock to both slots)
for p in product_b system_b system_ext_b vendor_b vendor_dlkm_b \
         product_b-cow system_b-cow system_ext_b-cow vendor_b-cow vendor_dlkm_b-cow \
         product_a-cow system_a-cow system_ext_a-cow vendor_a-cow vendor_dlkm_a-cow; do
    fastboot delete-logical-partition "$p" 2>/dev/null || true
done

SYS_SIZE=$(stat -c%s "system-${DEVICE}.img")
SEXT_SIZE=$(stat -c%s "system_ext.img")
PROD_SIZE=$(stat -c%s "product.img")

# Shrink product_a first to free room in super before growing system_a / system_ext_a
fastboot resize-logical-partition product_a "$PROD_SIZE"
fastboot resize-logical-partition system_a "$SYS_SIZE"
fastboot resize-logical-partition system_ext_a "$SEXT_SIZE"

fastboot -S 16M flash system_a "system-${DEVICE}.img"
fastboot -S 16M flash system_ext_a "system_ext.img"
fastboot -S 16M flash product_a "product.img"

echo ""
echo "[6/6] Disabling AVB verification and formatting userdata (fastboot -w)..."
fastboot reboot bootloader
fastboot --disable-verity --disable-verification flash vbmeta_a "$VBMETA_IMG"
fastboot -w
fastboot set_active a

echo ""
echo "========================================================"
echo "  DONE! Nothing OS 5.0 flashed to ${DEVICE} (slot A)."
echo "  Log saved to: ${LOG}"
echo "========================================================"
read -r -p "Reboot to System now? [y/N]: " REB
if [[ "$REB" =~ ^[sSyY]$ ]]; then
    fastboot reboot
else
    echo "Device remains in fastbootd. Reboot with: fastboot reboot"
fi
