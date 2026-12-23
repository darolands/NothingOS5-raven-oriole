#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="${1:-/home/esabato/Descargas/nothingos5-raven/panther_v27}"
OUT_DIR="${2:-/home/esabato/Descargas/nothingos5-raven/build-oriole-v1}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMON_PATCH_DIR="$SCRIPT_DIR/../common/patches"

mkdir -p "$OUT_DIR"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "[1/4] Copying source images..."
cp -f --reflink=auto "$SRC_DIR/system.img" "$OUT_DIR/system.img"
cp -f --reflink=auto "$SRC_DIR/system_ext.img" "$OUT_DIR/system_ext.img"
cp -f --reflink=auto "$SRC_DIR/product.img" "$OUT_DIR/product.img"

printf 'u:object_r:system_file:s0\0' > "$TMP_DIR/selinux_system_file.bin"

echo "[2/4] Patching system/build.prop for Pixel 6 (oriole)..."
debugfs -R "cat system/build.prop" "$OUT_DIR/system.img" 2>/dev/null > "$TMP_DIR/system_build.prop.orig"
python3 - "$TMP_DIR/system_build.prop.orig" "$TMP_DIR/system_build.prop.new" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src, "r", encoding="utf-8", errors="surrogateescape").read()
text = text.replace(
    "ro.product.cpu_info=Google Tensor G2",
    "ro.product.cpu_info=Google Tensor",
    1,
)
marker = "ro.build.nothing.feature.diff.device.panther=0x10000000000000000000000000L"
if marker in text and "ro.build.nothing.feature.diff.device.oriole=" not in text:
    text = text.replace(
        marker,
        marker + "\nro.build.nothing.feature.diff.device.oriole=0x10000000000000000000000000L",
        1,
    )
open(dst, "w", encoding="utf-8", errors="surrogateescape").write(text)
PY
debugfs -w -R "rm system/build.prop" "$OUT_DIR/system.img"
debugfs -w -R "write $TMP_DIR/system_build.prop.new system/build.prop" "$OUT_DIR/system.img"
debugfs -w -R "set_inode_field system/build.prop uid 0" "$OUT_DIR/system.img"
debugfs -w -R "set_inode_field system/build.prop gid 0" "$OUT_DIR/system.img"
debugfs -w -R "ea_set -f $TMP_DIR/selinux_system_file.bin system/build.prop security.selinux" "$OUT_DIR/system.img"

echo "[3/4] Patching product/etc/vintf/pixel-port-compatibility_matrix.xml.xml (gs101)..."
debugfs -w -R "rm etc/vintf/pixel-port-compatibility_matrix.xml.xml" "$OUT_DIR/product.img"
debugfs -w -R "write $COMMON_PATCH_DIR/gs101_product_compatibility_matrix.xml etc/vintf/pixel-port-compatibility_matrix.xml.xml" "$OUT_DIR/product.img"
debugfs -w -R "set_inode_field etc/vintf/pixel-port-compatibility_matrix.xml.xml uid 0" "$OUT_DIR/product.img"
debugfs -w -R "set_inode_field etc/vintf/pixel-port-compatibility_matrix.xml.xml gid 0" "$OUT_DIR/product.img"
debugfs -w -R "ea_set -f $TMP_DIR/selinux_system_file.bin etc/vintf/pixel-port-compatibility_matrix.xml.xml security.selinux" "$OUT_DIR/product.img"

echo "[4/4] Verifying ext4 integrity..."
e2fsck -n "$OUT_DIR/system.img"
e2fsck -n "$OUT_DIR/system_ext.img"
e2fsck -n "$OUT_DIR/product.img"
echo "Done! Patched oriole images written to: $OUT_DIR"
