#!/usr/bin/env bash

dual_fstab() {
  local target="$1"
  [ -f "$target" ] || return 0
  awk '
    /^(\/dev\/block\/by-name\/)?(system|system_ext|vendor|product|odm)[[:space:]]/ {
      key = $1 "|" $2
      if (seen[key]++) next
      line_erofs = $0
      sub(/[[:space:]](ext4|erofs)[[:space:]]/, "\terofs\t", line_erofs)
      line_ext4 = $0
      sub(/[[:space:]](ext4|erofs)[[:space:]]/, "\text4\t", line_ext4)
      print line_erofs
      print line_ext4
      next
    }
    { print }
  ' "$target" > "${target}.new" && mv -f "${target}.new" "$target"
}

# Patch fstab di vendor agar partisi logis mendukung erofs dan ext4
# Partisi fisik (persist, dsp, efs, sec_efs) dibiarkan tetap ext4
for fstab in "$WORK_DIR"/vendor/etc/fstab.*; do
  dual_fstab "$fstab"
done

# Pastikan fstab di dalam ramdisk boot.img ikut mendukung erofs dan ext4
if [ -f "$WORK_DIR/kernel/boot.img" ] && command -v magiskboot >/dev/null 2>&1; then
  TMP_BOOT="$(mktemp -d)"
  (
    cd "$TMP_BOOT" || exit 1
    cp "$WORK_DIR/kernel/boot.img" boot.img
    magiskboot unpack boot.img || exit 1
    if [ -f ramdisk.cpio ]; then
      magiskboot cpio ramdisk.cpio "extract fstab.default fstab.default" || exit 1
      dual_fstab fstab.default
      magiskboot cpio ramdisk.cpio "add 0644 fstab.default fstab.default" || exit 1
      magiskboot cpio ramdisk.cpio test || exit 1
      magiskboot repack boot.img "$WORK_DIR/kernel/boot.img" || exit 1
    fi
  )
  rm -rf "$TMP_BOOT"
fi
