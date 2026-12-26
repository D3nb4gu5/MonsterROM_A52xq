#!/usr/bin/env bash
set -euo pipefail

WORK_DIR="${WORK_DIR:?WORK_DIR belum diset}"
VENDOR_ETC="$WORK_DIR/vendor/etc"

set_prop() {
    local file="$1"
    local key="$2"
    local val="$3"
    [ -f "$file" ] || return 0
    if grep -q "^${key}=" "$file"; then
        sed -i "s|^${key}=.*|${key}=${val}|" "$file"
    else
        printf '\n%s=%s\n' "$key" "$val" >> "$file"
    fi
}

# 1. Patch fstab di /vendor/etc agar mencoba mount erofs lalu fallback ke ext4
for fstab_name in fstab.default fstab.emmc fstab.qcom; do
    fstab_path="$VENDOR_ETC/$fstab_name"
    [ -f "$fstab_path" ] || continue

    awk '
      /^(system|system_ext|product|vendor|odm)[[:space:]]/ {
        if (seen[$1]++) next
        line_erofs = $0
        sub(/[[:space:]](ext4|erofs)[[:space:]]/, "\terofs\t", line_erofs)
        line_ext4 = $0
        sub(/[[:space:]](ext4|erofs)[[:space:]]/, "\text4\t", line_ext4)
        print line_erofs
        print line_ext4
        next
      }
      { print }
    ' "$fstab_path" > "${fstab_path}.tmp"
    mv -f "${fstab_path}.tmp" "$fstab_path"
done

# 2. Identitas perangkat (Galaxy A52 5G / SM-A526B / a52xq / sm7225)
for prop_file in \
    "$WORK_DIR/system/system/build.prop" \
    "$WORK_DIR/system_ext/etc/build.prop" \
    "$WORK_DIR/product/etc/build.prop" \
    "$WORK_DIR/vendor/build.prop" \
    "$WORK_DIR/odm/etc/build.prop"; do
    [ -f "$prop_file" ] || continue

    part="system"
    case "$prop_file" in
        */system_ext/*) part="system_ext" ;;
        */product/*)    part="product" ;;
        */vendor/*)     part="vendor" ;;
        */odm/*)        part="odm" ;;
    esac

    set_prop "$prop_file" "ro.product.${part}.brand" "samsung"
    set_prop "$prop_file" "ro.product.${part}.manufacturer" "samsung"
    set_prop "$prop_file" "ro.product.${part}.model" "SM-A526B"
    set_prop "$prop_file" "ro.product.${part}.device" "a52xq"
    set_prop "$prop_file" "ro.product.${part}.name" "a52xqxx"
done

set_prop "$WORK_DIR/vendor/build.prop" "ro.board.platform" "sm7225"
set_prop "$WORK_DIR/vendor/build.prop" "ro.hardware" "qcom"

# 3. Konfigurasi hardware & grafis layar FHD+ 120Hz (a52xq)
set_prop "$WORK_DIR/vendor/build.prop" "ro.sf.lcd_density" "420"
set_prop "$WORK_DIR/vendor/build.prop" "ro.surface_flinger.use_content_detection_for_refresh_rate" "true"
set_prop "$WORK_DIR/vendor/build.prop" "ro.surface_flinger.set_idle_timer_ms" "250"
set_prop "$WORK_DIR/vendor/build.prop" "ro.surface_flinger.set_touch_timer_ms" "300"
set_prop "$WORK_DIR/vendor/build.prop" "ro.surface_flinger.set_display_power_timer_ms" "1000"
