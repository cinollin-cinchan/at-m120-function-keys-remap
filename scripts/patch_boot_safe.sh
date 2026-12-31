#!/usr/bin/env bash
# Safely patch ALT MIVE Style Folder 1 (AT-M120) stock boot.img on-device via ADB
# using KEEPVERITY=true and KEEPFORCEENCRYPT=true to avoid init_user0_failed.
#
# Usage:
#   ./patch_boot_safe.sh <magisk_patch_dir> <stock_boot.img> [output_patched.img]
#
# Requirements:
#   - <magisk_patch_dir> contains ARM32 Magisk files (boot_patch.sh, util_functions.sh,
#     magisk, magiskboot, magiskinit, init-ld, busybox)
#   - Phone booted into Android with USB debugging enabled
#   - Optional: ANDROID_SERIAL=<serial>

set -euo pipefail

if [ $# -lt 2 ]; then
  echo "Usage: $0 <magisk_patch_dir> <stock_boot.img> [output_patched.img]"
  exit 1
fi

PATCH_DIR="$1"
STOCK_BOOT="$2"
OUT_IMG="${3:-./magisk_patched_safe.img}"
TMP_DIR="/data/local/tmp/mpatch_safe"

ADB=(adb)
if [ -n "${ANDROID_SERIAL:-}" ]; then
  ADB=(adb -s "$ANDROID_SERIAL")
fi

# Verify input boot image header before pushing
MAGIC="$(head -c 8 "$STOCK_BOOT")"
if [ "$MAGIC" != "ANDROID!" ]; then
  echo "ERROR: $STOCK_BOOT does not start with ANDROID! header"
  exit 1
fi

echo "== [1/4] Pushing Magisk tools and stock boot.img =="
"${ADB[@]}" shell "rm -rf $TMP_DIR && mkdir -p $TMP_DIR"
"${ADB[@]}" push "$PATCH_DIR/." "$TMP_DIR/"
"${ADB[@]}" push "$STOCK_BOOT" "$TMP_DIR/boot.img"

echo "== [2/4] Patching with KEEPVERITY=true KEEPFORCEENCRYPT=true =="
"${ADB[@]}" shell "cd $TMP_DIR && chmod -R 755 . && BOOTMODE=true KEEPVERITY=true KEEPFORCEENCRYPT=true PATCHVBMETAFLAG=false RECOVERYMODE=false ./busybox sh ./boot_patch.sh boot.img"

echo "== [3/4] Verifying patched ramdisk & fstab.mt6761 =="
"${ADB[@]}" shell "cd $TMP_DIR && ./magiskboot cpio ramdisk.cpio 'extract fstab.mt6761 $TMP_DIR/fstab_check' && grep -E 'fileencryption=|avb' $TMP_DIR/fstab_check"

echo "== [4/4] Pulling patched image to $OUT_IMG =="
"${ADB[@]}" pull "$TMP_DIR/new-boot.img" "$OUT_IMG"
"${ADB[@]}" shell "rm -rf $TMP_DIR"

ls -la "$OUT_IMG"
sha256sum "$OUT_IMG"
echo "Done! Verify the output above still contains 'fileencryption=aes-256-xts:aes-256-cts:v2' before flashing."
