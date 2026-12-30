
#!/usr/bin/env bash
set -Eeuo pipefail

cd iso/AbyssalLinux

REPO="MikaSukie/Abyssal-Linux"

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <iso-file>"
    exit 1
fi

ISO_FILE="$1"
SHA_FILE="${ISO_FILE}.sha256"

for cmd in gh sha256sum; do
    if ! command -v "$cmd" &>/dev/null; then
        echo "Error: $cmd is not installed."
        exit 1
    fi
done

if [[ ! -f "$ISO_FILE" ]]; then
    echo "Error: ISO file '$ISO_FILE' does not exist."
    exit 1
fi

read -r -p "Release tag (e.g. v0.1.0): " TAG
read -r -p "Release title: " TITLE
read -r -p "Release notes: " NOTES

while true; do
    read -r -p "Prerelease? (true/false): " PRERELEASE

    case "${PRERELEASE,,}" in
        true|false)
            PRERELEASE="${PRERELEASE,,}"
            break
            ;;
        *)
            echo "Please enter true or false."
            ;;
    esac
done

echo "Generating checksum..."
sha256sum "$ISO_FILE" > "$SHA_FILE"

echo "Created: $SHA_FILE"

GH_ARGS=(
    release create
    "$TAG"
    "$ISO_FILE"
    "$SHA_FILE"
    --repo "$REPO"
    --title "$TITLE"
    --notes "$NOTES"
)

if [[ "$PRERELEASE" == "true" ]]; then
    GH_ARGS+=(--prerelease)
fi

echo "Creating GitHub release..."
gh "${GH_ARGS[@]}"

echo "Release $TAG created successfully!"
