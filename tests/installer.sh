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
sed -e "s@/sys/firmware/efi@$t/efi@g" -e "s@/run/abyssal-install@$t/run/state@g" \
    -e "s@/mnt/etc/@%MNTETC%@g" -e "s@/etc/@$t/etc/@g" -e "s@%MNTETC%@/mnt/etc/@g" -e "s@/usr/local/bin/@$t/usr/local/bin/@g" \
    -e "s@/\$f\\\\\"@$t/\$f\\\\\"@g" -e "s@/mnt\b@$t/mnt@g" \
    -e "s@geteuid() != 0@false@" -e "s@is_root = geteuid() == 0@is_root = true@" "$src" > t.ros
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
      mkdir -p "$M$T/etc/pacman.d" "$M/etc/default" "$M/etc/conf.d" "$M/etc/sudoers.d" "$M/usr/share/zoneinfo/Europe" "$M/usr/local/bin"
      [[ -e $M$T/etc/pacman.conf ]] || cp "$T/etc/pacman.conf" "$M$T/etc/"
      [[ -e $M$T/etc/pacman.d/mirrorlist ]] || cp "$T/etc/pacman.d/mirrorlist" "$M$T/etc/pacman.d/"
      [[ -e $M/etc/pacman.conf ]] || printf '#Color\n#ParallelDownloads = 5\n' > "$M/etc/pacman.conf"
      echo '#en_US.UTF-8 UTF-8' > "$M/etc/locale.gen"
      touch "$M/usr/share/zoneinfo/Europe/Brussels" "$M/etc/hosts" "$M/etc/default/grub"
      mirror_check bootstrap "$2" ;;
  artix-chroot)
      shift
      case "$1 ${2:-}" in
        pacman\ --config) mirror_check target "$M$3" ;;
        "id -u") grep -qx "$3" "$T/users" 2>/dev/null && echo 1000 ;;
        useradd\ *) echo "${@: -1}" >> "$T/users" ;;
        grub-install\ *) [[ ! -e $T/break-grub ]] ;;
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
echo 'All installer tests passed'