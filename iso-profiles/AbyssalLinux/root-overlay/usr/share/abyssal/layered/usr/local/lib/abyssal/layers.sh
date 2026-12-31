#!/bin/bash
set -euo pipefail
disk=${ABYSSAL_DISK:-/run/abyssal/disk}
a=$disk/abyssal
build=${ABYSSAL_BUILD:-/run/abyssal/build}
src=${ABYSSAL_SRC:-}
esp=${ABYSSAL_ESP:-/boot/efi}
tree=$(cd "$(dirname "$0")/../../../.." && pwd)

die() { echo "abyssal: $*" >&2; exit 1; }
chr() { ABYSSAL_IN_BUILD=1 artix-chroot "$@"; }

kernel() { # root, name
    install -Dm644 "$1/boot/vmlinuz-linux" "$disk/boot/abyssal/$2/vmlinuz"
    install -Dm644 "$1/boot/initramfs-linux.img" "$disk/boot/abyssal/$2/initramfs.img"
}

entry() {
    printf 'menuentry "%s" --id %s {\n  linux /boot/abyssal/%s/vmlinuz root=UUID=%s rw %s\n  initrd /boot/abyssal/%s/initramfs.img\n}\n' \
        "$1" "$2" "$3" "$uuid" "$4" "$3"
}

grubcfg() {
    local uuid esp_uuid id b cmdline cfg=$disk/boot/grub/grub.cfg
    uuid=$(findmnt -no UUID "$disk")
    [ -n "$uuid" ] || die "no UUID for $disk"
    esp_uuid=$(findmnt -no UUID "$esp")
    [ -n "$esp_uuid" ] || die "EFI partition is not mounted at $esp"
    mkdir -p "$disk/boot/grub"
    {
        cat <<HEAD
insmod part_gpt
insmod ext2
insmod btrfs
insmod fat
search --no-floppy --fs-uuid --set=esp $esp_uuid
set envfile=(\$esp)/abyssal/grubenv
load_env --file \$envfile
set default="\${saved_entry}"
if [ "\${next_entry}" ]; then
  set default="\${next_entry}"
  set next_entry=
  save_env --file \$envfile next_entry
fi
set timeout=5
HEAD
        for id in $(ls -1r "$a/gen"); do
            [ -f "$a/gen/$id/ok" ] || continue
            cmdline=$(cat "$a/gen/$id/cmdline")
            entry "Abyssal $id" "abyssal-$id" "$id" "abyssal_gen=$id $cmdline"
        done
        for b in $(ls -1 "$a/base"); do
            id=$(ls -1 "$a/gen" | while read -r g; do if [ -f "$a/gen/$g/ok" ] && [ "$(cat "$a/gen/$g/base")" = "$b" ]; then echo "$g"; fi; done | tail -n1)
            [ -n "$id" ] || continue
            entry "Abyssal base $b (changes are discarded)" "abyssal-base-$b" "base-$b" "abyssal_gen=$id abyssal_mode=base"
        done
    } > "$cfg.new"
    mv "$cfg.new" "$cfg"
}

cleanup() { umount -R "$build" 2>/dev/null || true; }

rebuild() {
    local base=$1 id g pkgs cfg svc lvl
    [ -d "$a/base/$base" ] || die "no base $base"
    id=$(date +%Y%m%d-%H%M%S); g=$a/gen/$id
    cfg=$src/etc/abyssal
    mkdir -p "$g/upper" "$g/work" "$build" "$a/state/var/cache/pacman/pkg"
    echo "$base" > "$g/base"
    cp "$cfg/cmdline" "$g/cmdline"
    trap cleanup EXIT
    mount -t overlay overlay -o "lowerdir=$a/base/$base,upperdir=$g/upper,workdir=$g/work" "$build"
    mount --bind "$a/state/var/cache/pacman/pkg" "$build/var/cache/pacman/pkg"

    mapfile -t pkgs < <(sed 's/#.*//; /^[[:space:]]*$/d' "$cfg/packages")
    if ((${#pkgs[@]})); then
        chr "$build" pacman -S --needed --noconfirm "${pkgs[@]}"
    fi
    mkdir -p "$build/etc/abyssal"
    cp -a "$cfg/." "$build/etc/abyssal/"
    bash "$(dirname "$0")/migrate.sh" "${src:-/}" "$build" --apply
    cp -a "$cfg/files/." "$build/"
    rm -f "$build/.keep"
    while read -r svc lvl <&3; do
        case $svc in ''|'#'*) continue ;; esac
        [ -e "$build/etc/runlevels/$lvl/$svc" ] || chr "$build" rc-update add "$svc" "$lvl"
    done 3< "$cfg/services"
    chr "$build" locale-gen
    chr "$build" mkinitcpio -P
    kernel "$build" "$id"
    cp -an "$build/var/." "$a/state/var/" || true
    cleanup
    trap - EXIT
    touch "$g/ok"
    echo "$id" > "$a/latest"
    grubcfg
    echo "Built generation $id on base $base."
}

next_boot() { grub-editenv "$esp/abyssal/grubenv" set "next_entry=abyssal-$(cat "$a/latest")"; }

update() {
    local old new
    old=$(cat "$a/gen/$(cat "$a/latest")/base")
    new=$(($(ls -1 "$a/base" | sort -n | tail -n1) + 1))
    cp -a --reflink=auto "$a/base/$old" "$a/base/$new"
    mkdir -p "$build"
    trap cleanup EXIT
    mount --bind "$a/base/$new" "$build"
    mount --bind "$a/state/var/cache/pacman/pkg" "$build/var/cache/pacman/pkg"
    chr "$build" pacman -Syu --noconfirm
    chr "$build" mkinitcpio -P
    kernel "$build" "base-$new"
    cleanup
    trap - EXIT
    rebuild "$new"
}

finalize() {
    local t=$a/base/1 id
    esp=${ABYSSAL_ESP:-$disk/boot/efi}
    cp -a "$tree/." "$t/"
    chmod 755 "$t"/usr/local/lib/abyssal/* "$t/etc/local.d/abyssal-good.start" "$t/etc/initcpio/hooks/abyssal" "$t/etc/initcpio/install/abyssal"
    if [ -d "$t/var/lib/pacman" ]; then
        mkdir -p "$t/usr/lib/pacman"
        cp -a "$t/var/lib/pacman/." "$t/usr/lib/pacman/"
        rm -rf "$t/var/lib/pacman"
    fi
    sed -i 's|^#\?DBPath.*|DBPath = /usr/lib/pacman/|' "$t/etc/pacman.conf"
    grep -q '^DBPath' "$t/etc/pacman.conf" || sed -i '/^\[options\]/a DBPath = /usr/lib/pacman/' "$t/etc/pacman.conf"
    grep -q '^HOOKS=.*abyssal' "$t/etc/mkinitcpio.conf" || sed -i '/^HOOKS=/ s/filesystems/filesystems abyssal/' "$t/etc/mkinitcpio.conf"
    grep -q '^HOOKS=.*abyssal' "$t/etc/mkinitcpio.conf" || die "could not add the abyssal hook to HOOKS"
    chr "$t" mkinitcpio -P
    mkdir -p "$a/state/var" "$a/gen"
    cp -an "$t/var/." "$a/state/var/" || true
    kernel "$t" base-1
    src=$t; rebuild 1
    id=$(cat "$a/latest")
    mkdir -p "$esp/abyssal"
    [ -f "$esp/abyssal/grubenv" ] || grub-editenv "$esp/abyssal/grubenv" create
    grub-editenv "$esp/abyssal/grubenv" set "saved_entry=abyssal-$id"
}

((EUID == 0)) || [ -n "${ABYSSAL_TEST:-}" ] || die "run as root"
case ${1:-} in
    rebuild|update)
        grep -qw abyssal_mode=base "${ABYSSAL_CMDLINE:-/proc/cmdline}" && die "boot a normal generation first"
        if [ "$1" = rebuild ]; then rebuild "$(cat "$a/gen/$(cat "$a/latest")/base")"; else update; fi
        next_boot
        echo "Reboot to try it. If it fails, reboot again for the previous one." ;;
    finalize) finalize ;;
    grubcfg) grubcfg ;;
    *) die "usage: layers.sh rebuild|update|finalize|grubcfg" ;;
esac