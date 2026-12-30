
#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="/usr/local/bin"

echo "Installing Abyssal Linux utilities..."

sudo mkdir -p "$INSTALL_DIR"

sudo wget -O "$INSTALL_DIR/abyssal-disks" \
    "https://raw.githubusercontent.com/MikaSukie/Abyssal-Linux/refs/heads/main/iso-profiles/AbyssalLinux/root-overlay/usr/local/bin/abyssal-disks"

sudo wget -O "$INSTALL_DIR/abyssal-restrap" \
    "https://github.com/MikaSukie/Abyssal-Linux/raw/refs/heads/main/iso-profiles/AbyssalLinux/root-overlay/usr/local/bin/abyssal-restrap"

sudo wget -O "$INSTALL_DIR/abyssal-strap-nvidia" \
    "https://github.com/MikaSukie/Abyssal-Linux/raw/refs/heads/main/iso-profiles/AbyssalLinux/root-overlay/usr/local/bin/abyssal-strap-nvidia"

sudo wget -O "$INSTALL_DIR/abyxstall" \
    "https://github.com/MikaSukie/Abyssal-Linux/raw/refs/heads/main/iso-profiles/AbyssalLinux/root-overlay/usr/local/bin/abyxstall"

sudo chmod +x \
    "$INSTALL_DIR/abyssal-disks" \
    "$INSTALL_DIR/abyssal-restrap" \
    "$INSTALL_DIR/abyssal-strap-nvidia" \
    "$INSTALL_DIR/abyxstall"

echo "Abyssal Linux utilities installed successfully!"
