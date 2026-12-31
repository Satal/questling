#!/usr/bin/env bash
# Makes the disk image, on a Mac. Usage: packaging/macos.sh <build/version> <where to put it>
set -euo pipefail
from=$1; to=$2; mkdir -p "$to"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/disk"
ditto -x -k "$from/macos/Questling.zip" "$work/disk"
codesign --verify --deep --strict "$work/disk/Questling.app"
cp "$from"/LICENSE* "$from/NOTICE" "$work/disk/"
ln -s /Applications "$work/disk/Applications"
hdiutil create -volname Questling -srcfolder "$work/disk" -format UDZO -ov "$to/Questling-macOS.dmg"
