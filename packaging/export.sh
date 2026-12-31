#!/usr/bin/env bash
# Exports the game for all three systems into build/<version>/. Needs Godot and its export templates.
# Usage: packaging/export.sh [version]   A different version makes a copy to test updating from.
set -euo pipefail
cd "$(dirname "$0")/.."
godot=${GODOT:-godot}
here=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
version=${1:-$here}
out=$PWD/build/$version
[ -e "$out" ] && { echo "$out is already there" >&2; exit 1; }
mkdir -p "$out"/{windows,macos,linux}
touch build/.gdignore
work=$PWD
if [ "$version" != "$here" ]; then
	# Never change the real project just for a test.
	work=$(mktemp -d)
	trap 'rm -rf "$work"' EXIT
	tar --exclude=./build --exclude=./.git -cf - . | tar -xf - -C "$work"
	sed -i "s/^config\/version=.*/config\/version=\"$version\"/" "$work/project.godot"
fi
"$godot" --headless --path "$work" --import
for one in "Windows:windows/Questling.exe" "macOS:macos/Questling.zip" "Linux:linux/Questling.x86_64"; do
	"$godot" --headless --path "$work" --export-release "${one%%:*}" "$out/${one#*:}" 2>&1 | tee "$out/log.txt"
	if grep -q "^ERROR" "$out/log.txt"; then echo "The ${one%%:*} export had errors" >&2; exit 1; fi
	[ -s "$out/${one#*:}" ]
done
rm "$out/log.txt"
cp LICENSE NOTICE LICENSE-ASSETS.md "$out"
# Godot's own licence has to travel with it.
cat > "$out/licences.gd" <<'G'
extends SceneTree
func _initialize() -> void:
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string("Questling is made with Godot Engine.\n\n" + Engine.get_license_text())
	for part in Engine.get_copyright_info():
		file.store_string("\n\n" + part["name"])
		for piece in part["parts"]:
			file.store_string("\n  Copyright (c) " + "\n  Copyright (c) ".join(piece["copyright"]) + "\n  Licence: " + piece["license"])
	for title in Engine.get_license_info():
		file.store_string("\n\n---- " + title + " ----\n" + Engine.get_license_info()[title])
	file.close()
	quit()
G
"$godot" --headless --script "$out/licences.gd" -- "$out/LICENSE-GODOT.txt"
rm "$out/licences.gd"
[ -s "$out/LICENSE-GODOT.txt" ]
