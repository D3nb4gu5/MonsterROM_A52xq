# Patch fstab di vendor agar partisi logis dimount sebagai erofs
# Partisi fisik (persist, dsp, efs, sec_efs) dibiarkan tetap ext4
for fstab in "$WORK_DIR"/vendor/etc/fstab.*; do
    [ -f "$fstab" ] || continue
    sed -i -E \
        '/^(\/dev\/block\/by-name\/)?(system|system_ext|vendor|product|odm)[[:space:]]/ s/\bext4\b/erofs/g' \
        "$fstab"
done

# Pastikan fstab di dalam ramdisk boot.img (jika tersedia di WORK_DIR/kernel) ikut ter-patch
if [ -f "$WORK_DIR/kernel/boot.img" ] && command -v magiskboot >/dev/null 2>&1; then
    TMP_BOOT="$(mktemp -d)"
    (
        cd "$TMP_BOOT" || exit 1
        cp "$WORK_DIR/kernel/boot.img" boot.img
        magiskboot unpack boot.img || exit 1
        if [ -f ramdisk.cpio ]; then
            mkdir -p rd && cd rd || exit 1
            cpio -idmv < ../ramdisk.cpio >/dev/null 2>&1
            for f in $(find . -name "fstab*"); do
                sed -i -E \
                    '/^(\/dev\/block\/by-name\/)?(system|system_ext|vendor|product|odm)[[:space:]]/ s/\bext4\b/erofs/g' \
                    "$f"
            done
            find . -mindepth 1 | sed 's|^\./||' | cpio -o -H newc > ../ramdisk.cpio 2>/dev/null
            cd ..
            magiskboot repack boot.img "$WORK_DIR/kernel/boot.img" || exit 1
        fi
    )
    rm -rf "$TMP_BOOT"
fi
