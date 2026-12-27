#!/bin/sh
# Run from the repository root. The viewer embeds Three and loads one sculpture.
set -eu
export NODE_PATH="$PWD/.local/hai/node_modules"
"$NODE_PATH/.bin/esbuild" tools/lettering/hai/view.js --bundle --format=esm --minify --target=es2020 --outfile=site/hai/letter.js
for image in ba_liu/ba hai/hai song_lou/song staircase/shang ba_liu/liu song_lou/lou; do
  if test -f ".local/$image.png"; then
    cwebp -quiet -q 94 ".local/$image.png" -o "site/hai/$(basename "$image").webp"
  fi
done
