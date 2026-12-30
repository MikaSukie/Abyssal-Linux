#!/bin/bash

sudo pacman -S artools-iso iso-profiles
sudo modprobe loop
mkdir -p ~/.config/artools
cp put_in_dot_config_slash_artools/artools-iso.conf ~/.config/artools/
echo Config Check:
buildiso -p AbyssalLinux -q
echo BUILDING!
buildiso -p AbyssalLinux -i openrc