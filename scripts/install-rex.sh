#!/bin/bash
set -e

if [[ -d /Applications/Rex.app ]]; then
    echo "Rex is already installed."
    exit 0
fi

# Stage on the destination volume so the final rename is atomic.
stage=$(mktemp -d /Applications/.rex-install.XXXXXX)
cleanup() {
    if [[ -d "$stage/mnt" ]] && ! diskutil eject "$stage/mnt"; then
        echo "Could not eject the Rex image; leaving $stage for manual cleanup." >&2
        exit 1
    fi
    rm -rf "$stage"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

curl -fL -o "$stage/rex.dmg" https://blob.superlogical.com/download/rex-app/stable/latest.dmg
diskutil image attach --mountOptions nobrowse --readOnly --mountPoint "$stage/mnt" "$stage/rex.dmg"
ditto "$stage/mnt/Rex.app" "$stage/Rex.app"
# Require Superlogical's Developer ID Application signature.
codesign --verify --deep --strict -R='anchor apple generic and identifier "com.superlogical.rex"
    and certificate 1[field.1.2.840.113635.100.6.2.6] exists
    and certificate leaf[field.1.2.840.113635.100.6.1.13] exists
    and certificate leaf[subject.OU] = "AG92C3PT77"' "$stage/Rex.app"
mv "$stage/Rex.app" /Applications/
