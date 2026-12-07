#!/usr/bin/env bash
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# SPDX-License-Identifier: Apache-2.0
#
# Package a recovery image as a flashable ZIP (recovery installer).
#
# Usage: package-flashable.sh <recovery.img> <out.zip>

set -euo pipefail

IMG="${1:?recovery image required}"
OUT="${2:?output zip required}"

ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="$(cd "$(dirname "$OUT")" && pwd)"
OUT_ABS="$OUT_DIR/$(basename "$OUT")"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/META-INF/com/google/android"
cp "$ROOT/installer/META-INF/com/google/android/update-binary" \
   "$WORK/META-INF/com/google/android/update-binary"
cp "$ROOT/installer/META-INF/com/google/android/updater-script" \
   "$WORK/META-INF/com/google/android/updater-script"
chmod 0755 "$WORK/META-INF/com/google/android/update-binary"

cp "$IMG" "$WORK/recovery.img"

rm -f "$OUT_ABS"
( cd "$WORK" && zip -r9 "$OUT_ABS" . >/dev/null )

echo "[zip] $OUT_ABS"
unzip -l "$OUT_ABS"
