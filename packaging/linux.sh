#!/usr/bin/env bash
# Makes the AppImage from an export. Usage: packaging/linux.sh <build/version> <where to put it>
set -euo pipefail
from=$(realpath "$1"); mkdir -p "$2"; to=$(realpath "$2")
root=$(dirname "$(realpath "$0")")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
get() { # address, checksum, file
	curl -sSfL --retry 3 -o "$3" "$1"
	echo "$2  $3" | sha256sum -c --quiet
}
get https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-x86_64.AppImage ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0 "$work/tool"
get https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64 2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d "$work/runtime"
chmod +x "$work/tool"
mkdir "$work/app"
cp "$from"/linux/* "$from"/LICENSE* "$from/NOTICE" "$work/app/"
cp "$root/AppRun" "$root/questling.desktop" "$work/app/"
cp "$root/../assets/icon.png" "$work/app/questling.png"
chmod +x "$work/app/AppRun" "$work/app/Questling.x86_64"
cd "$work"
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 ./tool --no-appstream --runtime-file runtime app "$to/Questling-Linux-x86_64.AppImage"
