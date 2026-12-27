#!/bin/sh
# Run from the repository root with Godot 4.8 and cwebp.
set -eu
dest="$PWD/site/atelier/assets"
mkdir -p "$dest"
"${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}" --resolution 1920x1080 \
    --audio-driver Dummy --path godot --script "$PWD/tools/atelier/plates.gd" -- "$dest"
cwebp -quiet -q 87 design/models/Grandmother.png -o "$dest"/reference.webp
