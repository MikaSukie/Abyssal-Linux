#!/bin/bash
set -euo pipefail
(($# >= 2)) || { echo "usage: migrate.sh FROM TO [--apply]"; exit 1; }
from=${1%/} to=${2%/} apply=${3:-}
conf=${ABYSSAL_MIGRATE_CONF:-$from/etc/abyssal/migrate.conf}
[ -r "$conf" ] || { echo "no $conf"; exit 1; }

put() {
    K=$2 V=$3 awk -F: '$1==ENVIRON["K"] {print ENVIRON["V"]; f=1; next} {print}
        END {if (!f) print ENVIRON["V"]}' "$1" > "$1.new"
    cat "$1.new" > "$1"; rm "$1.new"
}

accounts() {
    local users u g line members
    users=$(awk -F: '$3==0 || ($3>=1000 && $3<65534) {print $1}' "$from/etc/passwd")
    for u in $users; do
        echo "  account $u"
        [ "$apply" = --apply ] || continue
        for f in passwd shadow; do
            line=$(grep "^$u:" "$from/etc/$f") && put "$to/etc/$f" "$u" "$line"
        done
    done
    [ "$apply" = --apply ] || return 0
    while IFS=: read -r g _ gid members <&3; do
        if ! grep -q "^$g:" "$to/etc/group"; then
            ((gid >= 1000 && gid < 65534)) || continue
            echo "$g:x:$gid:" >> "$to/etc/group"
            [ ! -f "$to/etc/gshadow" ] || echo "$g:!::" >> "$to/etc/gshadow"
        fi
        for u in ${members//,/ }; do
            grep -qx "$u" <<< "$users" || continue
            awk -F: -v OFS=: -v g="$g" -v u="$u" '$1==g && index(","$4",", ","u",")==0 {$4 = $4=="" ? u : $4","u} {print}' \
                "$to/etc/group" > "$to/etc/group.new"
            cat "$to/etc/group.new" > "$to/etc/group"; rm "$to/etc/group.new"
        done
    done 3< "$from/etc/group"
}

echo "From ${from:-/} to $to:"
while read -r item <&4; do
    case $item in
        ''|'#'*) ;;
        accounts) accounts ;;
        /*) for src in "$from"$item; do
                [ -e "$src" ] || [ -L "$src" ] || continue
                rel=${src#"$from"}
                echo "  $rel"
                [ "$apply" = --apply ] || continue
                mkdir -p "$to$(dirname "$rel")"
                rm -rf -- "$to$rel"
                cp -a -- "$src" "$to$rel"
            done ;;
        *) echo "unknown line in $conf: $item"; exit 1 ;;
    esac
done 4< "$conf"
[ "$apply" = --apply ] || echo "Nothing copied (add --apply)."
