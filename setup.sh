#!/bin/bash
cd "$(dirname "$(readlink -f "$0")")" || exit 1

sudo pacman -S --needed artools-iso iso-profiles make
sudo modprobe loop
mkdir -p ~/.config/artools
cp put_in_dot_config_slash_artools/artools-iso.conf ~/.config/artools/

make -C artools PREFIX=/usr || exit 1

echo BUILDING!
sudo LIBDIR="$PWD/artools/build/lib" artools/build/bin/buildiso -p AbyssalLinux -i openrc