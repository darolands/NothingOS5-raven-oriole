#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="/home/esabato/Descargas/nothingos5-raven/base-oriole/oriole-cp3a.261005.002.a2"
ORIOLE_VBMETA="/home/esabato/Descargas/nothingos5-raven/base-oriole/extracted/vbmeta.img"
SYS_DIR="/home/esabato/Descargas/nothingos5-raven/build-oriole-v1"
LOG="/home/esabato/Descargas/nothingos5-raven/flash-oriole-v1.log"

SYSTEM_IMG="$SYS_DIR/system.img"
SYSTEM_EXT_IMG="$SYS_DIR/system_ext.img"
PRODUCT_IMG="$SYS_DIR/product.img"

exec > >(tee -a "$LOG") 2>&1

echo "========================================================"
echo "  NothingOS 5.0 (Android 17) -> Pixel 6 (oriole) v1"
echo "  Base requerida: CP3A.261005.002.A2"
echo "  Log: $LOG"
echo "========================================================"
echo ""

for f in "$SYSTEM_IMG" "$SYSTEM_EXT_IMG" "$PRODUCT_IMG" "$ORIOLE_VBMETA"; do
    if [[ ! -f "$f" ]]; then
        echo "ERROR: Falta archivo: $f"
        exit 1
    fi
done

echo "[1/5] Verificando dispositivo en fastboot..."
fastboot devices
PRODUCT=$(fastboot getvar product 2>&1 | awk -F': ' '/product:/ {print $2}' | tr -d '\r\n')
UNLOCKED=$(fastboot getvar unlocked 2>&1 | awk -F': ' '/unlocked:/ {print $2}' | tr -d '\r\n')
SLOT=$(fastboot getvar current-slot 2>&1 | awk -F': ' '/current-slot:/ {print $2}' | tr -d '\r\n')
echo "  product      = $PRODUCT"
echo "  unlocked     = $UNLOCKED"
echo "  current-slot = $SLOT"

if [[ "$PRODUCT" != "oriole" ]]; then
    echo "ABORTADO: El dispositivo no es 'oriole' (detectado: '$PRODUCT')."
    exit 1
fi
if [[ "$UNLOCKED" != "yes" ]]; then
    echo "ABORTADO: El bootloader no está desbloqueado."
    exit 1
fi

echo ""
echo "ATENCIÓN: Este proceso:"
echo "  - Redimensionará y flasheará system_a, system_ext_a y product_a"
echo "  - Flasheará vbmeta_a con --disable-verity --disable-verification"
echo "  - Borrará userdata y metadata (formateo completo)"
echo "  - NO toca bootloader, radio ni slot B"
echo ""
echo "Asegúrate de haber flasheado primero la base stock CP3A.261005.002.A2"
echo "(puedes hacerlo con: cd '$BASE_DIR' && ./flash-all.sh)."
echo ""
read -r -p "Escribe EXACTAMENTE 'ERASE oriole NOS5' para continuar: " CONFIRM
if [[ "$CONFIRM" != "ERASE oriole NOS5" ]]; then
    echo "Cancelado."
    exit 1
fi

echo ""
echo "[2/5] Cambiando a slot A y entrando a fastbootd..."
fastboot set_active a
fastboot --disable-verity --disable-verification flash vbmeta_a "$ORIOLE_VBMETA"
fastboot reboot fastboot

echo ""
echo "[3/5] Redimensionando particiones dinámicas en super (slot A)..."
SYS_SIZE=$(stat -c%s "$SYSTEM_IMG")
SEXT_SIZE=$(stat -c%s "$SYSTEM_EXT_IMG")
PROD_SIZE=$(stat -c%s "$PRODUCT_IMG")

fastboot resize-logical-partition system_a "$SYS_SIZE"
fastboot resize-logical-partition system_ext_a "$SEXT_SIZE"
fastboot resize-logical-partition product_a "$PROD_SIZE"

echo ""
echo "[4/5] Flasheando system_a, system_ext_a y product_a..."
fastboot flash system_a "$SYSTEM_IMG"
fastboot flash system_ext_a "$SYSTEM_EXT_IMG"
fastboot flash product_a "$PRODUCT_IMG"

echo ""
echo "[5/5] Limpiando userdata y metadata..."
fastboot erase userdata
fastboot erase metadata

echo ""
echo "========================================================"
echo "  LISTO! Flasheo oriole v1 completado."
echo "========================================================"
read -r -p "¿Reiniciar a System ahora? [s/N]: " REB
if [[ "$REB" =~ ^[sSyY]$ ]]; then
    fastboot reboot
else
    echo "El teléfono sigue en fastbootd. Reinicia con: fastboot reboot"
fi
