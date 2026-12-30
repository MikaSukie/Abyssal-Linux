#!/bin/bash
# Regression tests for the installer's pacman wrapper. No mounts or network needed.
set -euo pipefail
cd "$(dirname "$0")/.."
helper=iso-profiles/AbyssalLinux/root-overlay/usr/local/bin/abyssal-packages
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd_from=$PWD
cd "$tmp"
mkdir -p etc/pacman.d bin
export PATH="$PWD/bin:$PATH"
printf '[options]\nSigLevel = Required DatabaseOptional\n[system]\nInclude = /etc/pacman.d/mirrorlist\n' > etc/pacman.conf
printf 'Server = https://%s/repos/$repo/os/$arch\n' mirrors.rit.edu one.test two.test > etc/pacman.d/mirrorlist

# Redirect absolute paths in a temporary copy only. The stubs never spawn pacman.
sed "s@/etc/@$tmp/etc/@g; s@root=/mnt@root=$tmp/target@" "$cd_from/$helper" > wrapper
sed -i "s@^Include = /etc/@Include = $tmp/etc/@" etc/pacman.conf
mkdir -p "target$tmp"
cp -a etc "target$tmp/"
sha256sum etc/pacman.conf etc/pacman.d/mirrorlist > before
printf '#!/bin/bash\nexit 0\n' > bin/mountpoint
cat >bin/basestrap <<'MOCK'
#!/bin/bash
set -eu
if [[ $1 == -C ]]; then
    conf=$2
else
    [[ $1 == /mnt && $2 == pacman && $3 == --config ]]
    conf=$PWD/target$4
fi
grep -q '^SigLevel = Required' "$conf"
list=$(dirname "$conf")/mirrorlist
if grep -q mirrors.rit.edu "$list"; then exit 9; fi
head -1 "$list" >> attempts
case $case_name in
    download) grep -q two.test attempts && exit 0 ;;
    signature) echo 'invalid signature'; exit 1 ;;
esac
echo 'failed retrieving file'
exit 1
MOCK
cp bin/basestrap bin/artix-chroot
printf '#!/bin/bash\nexit 0\n' > bin/sleep
chmod +x bin/*
for mode in bootstrap target; do
    : > attempts
    case_name=download bash wrapper "$mode" package
    test "$(wc -l < attempts)" = 2
    grep -q 'one.test' <(head -1 attempts)
    grep -q 'two.test' <(tail -1 attempts)
    for failure in signature offline; do
        : > attempts
        if case_name=$failure bash wrapper "$mode" package; then exit 1; fi
        if [[ $failure == signature ]]; then n=1; else n=3; fi
        test "$(wc -l < attempts)" = "$n"
    done
done
sha256sum -c before
test -z "$(find . -name 'abyssal.*' -print -quit)"
echo 'Package retry tests passed'
