#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
src=$PWD/abyxstall.ros
rosaline=$(realpath "${ROSALINE:-./rosaline}")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
mkdir -p bin efi run etc/pacman.d/hooks usr/share/abyssal usr/share/grub/themes/abyssal usr/local/bin etc/xdg/fastfetch mnt

# Point every system path into the sandbox and pretend to be root. (fake root!)
# paths under the target root ($ABX_T) are not host paths: hide them from the rewrite
sed -e 's@\(ABX_T[\\"]*\)/etc/@\1%TETC%@g' -e 's@\(ABX_T[\\"]*\)/usr/local/bin/@\1%TBIN%@g' \
    -e "s@/sys/firmware/efi@$t/efi@g" -e "s@/run/abyssal-install@$t/run/state@g" \
    -e "s@/mnt/etc/@%MNTETC%@g" -e "s@/etc/@$t/etc/@g" -e "s@%MNTETC%@/mnt/etc/@g" -e "s@/usr/local/bin/@$t/usr/local/bin/@g" \
    -e "s@/\$f\\\\\"@$t/\$f\\\\\"@g" -e "s@/mnt\b@$t/mnt@g" \
    -e "s@geteuid() != 0@false@" -e "s@is_root = geteuid() == 0@is_root = true@" \
    -e "s@%TETC%@/etc/@g" -e "s@%TBIN%@/usr/local/bin/@g" "$src" > t.ros
"$rosaline" t.ros -o t.ll
clang -Wno-override-module t.ll -o abyxstall
cp abyxstall usr/local/bin/abyxstall

printf '[options]\nSigLevel = Required DatabaseOptional\n[system]\nInclude = %s/etc/pacman.d/mirrorlist\n' "$t" > etc/pacman.conf
printf 'Server = https://%s/$repo\n' mirrors.rit.edu one.test two.test > etc/pacman.d/mirrorlist
echo 'ID=abyssal' > etc/os-release
touch etc/pacman.d/hooks/abyssal-restrap.hook

cat > bin/fake <<'MOCK'
#!/bin/bash
name=${0##*/}
echo "$name $*" >> "$T/log"
M=$T/mnt
mirror_check() {  # stage, config file
  grep -q '^SigLevel = Required' "$2" || exit 9
  local list; list=$(dirname "$2")/mirrorlist
  ! grep -q mirrors.rit.edu "$list" || exit 9
  [[ ${STAGE:-bootstrap} == "$1" ]] || return 0
  head -1 "$list" >> "$T/mirrors"
  case ${NET:-} in
    flaky) grep -q two.test "$T/mirrors" || { echo 'failed retrieving file'; exit 1; } ;;
    badsig) echo 'invalid signature'; exit 1 ;;
    offline) echo 'could not resolve host'; exit 1 ;;
  esac
}
case $name in
  mountpoint) [[ -e $T/mounted ]] ;;
  mount) mkdir -p "${@: -1}"; touch "$T/mounted" ;;
  umount) rm -f "$T/mounted" ;;
  findmnt) echo "$M /dev/sda2 uuid 1" ;;
  lsblk) case "$*" in
           *"-dno TYPE"*) if [[ ${@: -1} =~ [0-9]$ ]]; then echo part; elif [[ ${@: -1} == /dev/sda ]]; then echo disk; fi ;;
           *-nro*|*-nrpo*) : ;;
           *) echo "sda 100G disk" ;;
         esac ;;
  swapon) : ;;
  blkid) echo swap-uuid ;;
  fstabgen) printf 'UUID=a / ext4 rw 0 1\nUUID=b /boot/efi vfat rw 0 2\n/dev/zram0 none swap defaults 0 0\n' ;;
  curl) echo Europe/Brussels ;;
  lspci) echo '01:00.0 VGA compatible controller: NVIDIA Corporation AD104 [10de:2786]' ;;
  basestrap)
      M=$3
      mkdir -p "$M$T/etc/pacman.d" "$M/etc/default" "$M/etc/conf.d" "$M/etc/sudoers.d" "$M/usr/share/zoneinfo/Europe" "$M/usr/local/bin"
      [[ -e $M$T/etc/pacman.conf ]] || cp "$T/etc/pacman.conf" "$M$T/etc/"
      [[ -e $M$T/etc/pacman.d/mirrorlist ]] || cp "$T/etc/pacman.d/mirrorlist" "$M$T/etc/pacman.d/"
      [[ -e $M/etc/pacman.conf ]] || printf '#Color\n#ParallelDownloads = 5\n' > "$M/etc/pacman.conf"
      echo '#en_US.UTF-8 UTF-8' > "$M/etc/locale.gen"
      touch "$M/usr/share/zoneinfo/Europe/Brussels" "$M/etc/hosts" "$M/etc/default/grub"
      mirror_check bootstrap "$2" ;;
  artix-chroot)
      M=$1; shift
      case "$1 ${2:-}" in
        pacman\ --config) mirror_check target "$M$3" ;;
        "id -u") grep -qx "$3" "$T/users" 2>/dev/null && echo 1000 ;;
        useradd\ *) echo "${@: -1}" >> "$T/users" ;;
        grub-install\ *) [[ ! -e $T/break-grub ]] ;;
        grub-mkconfig\ *) mkdir -p "$M/boot/grub" "$T/mnt$T/boot/grub"; echo cfg > "$M/boot/grub/grub.cfg" ;;
      esac ;;
esac
MOCK
chmod +x bin/fake
for c in mountpoint mount umount findmnt lsblk swapon swapoff sfdisk udevadm mkfs.fat mkfs.ext4 mkswap blkid \
         fstabgen basestrap artix-chroot sleep curl lspci nm-online pgrep pacman mkinitcpio; do ln -s fake "bin/$c"; done
export T=$t PATH=$t/bin:$PATH
fail() { echo "FAIL: $*"; tail -40 out; exit 1; }
count() { grep -c "$1" log || true; }

touch break-grub
printf '%s\n' y x w nope sda lots 1 2 0 wrong sda y "bad name" MyPC nope "" "" 9bad mika n q |
    NET=flaky ./abyxstall > out 2>&1 && fail "expected quit"
for msg in "type w or e" "not a whole disk" "Whole numbers only" "does not match" \
           "Start with a letter" "No such timezone" "did not finish"; do
    grep -q "$msg" out || fail "missing: $msg"
done
[[ $(cat mnt/etc/hostname) == mypc ]] || fail hostname
grep -q '^UUID=swap-uuid none swap' mnt/etc/fstab || fail "selected swap missing"
! grep -q zram mnt/etc/fstab || fail "live swap leaked into fstab"
head -1 mirrors | grep -q one.test || fail "rit mirror not skipped"
sed -n 2p mirrors | grep -q two.test || fail "no mirror rotation"
formats=$(count '^mkfs') boots=$(count '^basestrap') users=$(count useradd)

rm break-grub
printf '%s\n' r | ./abyxstall > out 2>&1 || fail "resume failed"
grep -q 'Done! Reboot' out || fail "not finished"
[[ $(count '^mkfs') == "$formats" && $(count '^basestrap') == "$boots" && $(count useradd) == "$users" ]] ||
    fail "resume repeated work"

cp etc/pacman.conf conf.orig
cp etc/pacman.d/mirrorlist mirrors.orig
for stage in bootstrap target; do
    for net in flaky:2 badsig:1 offline:3; do
        rm -rf mounted run/state mirrors users mnt
        mkdir mnt
        printf '%s\n' w sda 1 0 0 sda n quit | STAGE=$stage NET=${net%:*} ./abyxstall > out 2>&1 && fail "expected quit"
        [[ $(wc -l < mirrors) == "${net#*:}" ]] || fail "$stage ${net%:*}: wrong number of attempts"
        head -1 mirrors | grep -q one.test || fail "$stage: wrong first mirror"
        [[ ${net%:*} == badsig ]] || sed -n 2p mirrors | grep -q two.test || fail "$stage: no rotation"
        for root in "$t" "$t/mnt$t"; do
            cmp -s conf.orig "$root/etc/pacman.conf" || fail "$stage: pacman.conf changed"
            cmp -s mirrors.orig "$root/etc/pacman.d/mirrorlist" || fail "$stage: mirrorlist changed"
        done
        [[ -z $(find . -name 'abyssal.*' -print -quit) ]] || fail "$stage: temp files left behind"
    done
done

timeout 5 ./abyxstall </dev/null > out 2>&1 && fail "EOF should fail"
grep -q 'Input closed' out || fail "EOF message"
echo 'MODULES=()' > etc/mkinitcpio.conf
printf '%s\n' y | ./abyxstall nvidia > out 2>&1 || fail nvidia
grep -q 'nvidia nvidia_modeset' etc/mkinitcpio.conf || fail "modules not added"
grep -q 'Target=nvidia-open-dkms' etc/pacman.d/hooks/nvidia.hook || fail "hook"

rm -rf mounted run/state mirrors users mnt
mkdir -p mnt/boot/grub && echo cfg > mnt/boot/grub/grub.cfg
printf 'echo "layers $*" >> "$T/log"\n' > layers-stub
printf '%s\n' w sda 1 0 0 sda n mypc Europe/Brussels "" mika n |
    ABX_LAYERS=$t/layers-stub ./abyxstall layered > out 2>&1 || fail "layered install"
[[ $(cat mnt/abyssal/base/1/etc/hostname) == mypc ]] || fail "layered hostname"
[[ ! -e mnt/etc/hostname ]] || fail "layered wrote outside base"
! grep -q ' / ext4' mnt/abyssal/base/1/etc/fstab || fail "layered fstab has /"
grep -q 'layers finalize' log || fail "finalize not run"

lib=$(dirname "$src")/iso-profiles/AbyssalLinux/root-overlay/usr/share/abyssal/layered
mkdir -p old/etc/ssh new/etc
printf 'root:x:0:0::/root:/bin/bash\nmika:x:1000:1000::/home/mika:/bin/bash\n' > old/etc/passwd
printf 'root:HASH:1::::::\nmika:HASH2:1::::::\n' > old/etc/shadow
printf 'wheel:x:998:mika\nmika:x:1000:\n' > old/etc/group
printf 'root:x:0:0::/root:/bin/bash\nnewsvc:x:970:970::/:/bin/false\n' > new/etc/passwd
printf 'root:*:1::::::\nnewsvc:!:1::::::\n' > new/etc/shadow
printf 'wheel:x:998:\nnewsvc:x:970:\n' > new/etc/group
echo key > old/etc/ssh/ssh_host_ed25519_key
export ABYSSAL_MIGRATE_CONF=$lib/etc/abyssal/migrate.conf
bash "$lib/usr/local/lib/abyssal/migrate.sh" old new > out
[[ ! -e new/etc/ssh ]] || fail "preview copied files"
for i in 1 2; do bash "$lib/usr/local/lib/abyssal/migrate.sh" old new --apply > out; done
grep -q '^newsvc:' new/etc/passwd || fail "system user lost"
[[ $(grep -c '^mika:' new/etc/passwd) == 1 ]] || fail "user missing or duplicated"
grep -q '^root:HASH:' new/etc/shadow || fail "root password"
grep -qx 'wheel:x:998:mika' new/etc/group || fail "group membership"
cmp -s old/etc/ssh/ssh_host_ed25519_key new/etc/ssh/ssh_host_ed25519_key || fail "ssh key"

export ABYSSAL_TEST=1 ABYSSAL_DISK=$t/disk ABYSSAL_BUILD=$t/build ABYSSAL_SRC=$t/old ABYSSAL_CMDLINE=$t/cmdline
: > cmdline
mkdir -p disk/abyssal/base/1/etc/abyssal disk/abyssal/gen/g0 build/boot build/var/cache/pacman/pkg old/etc/abyssal build/etc
cp new/etc/passwd new/etc/shadow new/etc/group build/etc/
echo 1 > disk/abyssal/gen/g0/base; echo g0 > disk/abyssal/latest
cp -a "$lib/etc/abyssal/." old/etc/abyssal/; echo htop >> old/etc/abyssal/packages
echo k > build/boot/vmlinuz-linux; echo i > build/boot/initramfs-linux.img
printf '#!/bin/sh\nexit 0\n' > bin/grub-editenv; chmod +x bin/grub-editenv
bash "$lib/usr/local/lib/abyssal/layers.sh" rebuild > out 2>&1 || fail rebuild
grep -q 'pacman -S --needed --noconfirm htop' log || fail "packages not installed"
grep -q 'abyssal_gen=' disk/boot/grub/grub.cfg || fail "no menu entry"
grep -q 'abyssal_mode=base' disk/boot/grub/grub.cfg || fail "no base entry"
echo abyssal_mode=base > cmdline
bash "$lib/usr/local/lib/abyssal/layers.sh" rebuild > out 2>&1 && fail "rebuild allowed in base mode"
ABYSSAL_IN_BUILD=1 sh "$lib/usr/local/lib/abyssal/guard" || fail "guard blocks builds"
rm -f mounted; touch mounted
sh "$lib/usr/local/lib/abyssal/guard" > out && fail "guard allows live pacman"
echo 'All installer tests passed'