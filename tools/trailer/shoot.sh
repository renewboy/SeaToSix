#!/bin/sh
set -eu
base="$PWD/tools/trailer"
work="$PWD/.local/trailer-edit"
mkdir -p "$work"
shoot() {
  mkdir -p "$work/$1"
  "${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}" --path godot --resolution 2880x1620 \
    --audio-driver Dummy --fixed-fps 30 --disable-vsync --disable-render-loop \
    --script "$base/$2.gd" -- "$work/$1" "$3"
}
shoot reshoot motion white,join,whale,pan,curl,rise
shoot reshoot2 edit/links rail,bowl
shoot reshoot3 bells spout,swifts
shoot reshoot4 window window
cd "$work"
clang++ -std=c++17 -O3 -dynamiclib "$base/paint.cc" -o paint.dylib
python3 "$base/edit/bells.py"
python3 "$base/edit/window.py"
