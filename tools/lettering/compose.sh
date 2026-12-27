#!/bin/sh
# Combine the closing bay shot, animated lettering and stereo mix. Keep the
# opening 2507 video frames intact and time the dissolve from the end.
set -eu
scene=$1
frames=$2
film=$3
dest=$4
root=$(cd "$(dirname "$0")/../.." && pwd)
soundtrack="$root/design/lettering/soundtrack.m4a"
length=$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 "$scene")
fade=$((length-20))
frames=$(cd "$frames" && pwd)
work=$(mktemp -d "$frames/cut.XXXXXX")
trap 'rm -rf "$work"' EXIT
# Apply the same display-space glaze as the web and game lettering, after
# Blender's AgX transform but before the title shadow, fade and YUV encode.
"${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}" --path "$root/godot" \
 --resolution 360x202 --minimized --disable-render-loop --disable-vsync --audio-driver Dummy \
 --script "$root/tools/lettering/finish.gd" -- "$frames" "$work/graded"
test -s "$work/graded/$(printf '%04d' "$((length-1))").png"
ffmpeg -nostdin -v error -y -i "$film" -map 0:v:0 -frames:v 2507 -c:v copy "$work/start.mp4"
ffmpeg -nostdin -v error -y -i "$scene" -framerate 30 -i "$work/graded/%04d.png" \
 -filter_complex "[1:v]format=rgba,setsar=1,fade=out:s=$fade:n=19:alpha=1,split=2[fg][s];[s]colorchannelmixer=rr=0:gg=0:bb=0:aa=0.68,gblur=sigma=7[shadow];[0:v][shadow]overlay=x=3:y=9[a];[a][fg]overlay=x=0:y=0:format=yuv420[out]" \
 -map '[out]' -c:v libx264 -preset medium -threads 6 -crf 15.5 -profile:v high -level:v 4.0 -pix_fmt yuv420p \
 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range tv -g 60 -frames:v "$length" "$work/end.mp4"
printf "file 'start.mp4'\nduration 83.566667\nfile 'end.mp4'\n" > "$work/edit.txt"
ffmpeg -nostdin -v error -y -f concat -safe 1 -i "$work/edit.txt" -i "$soundtrack" -i "$film" \
 -map 0:v:0 -map 1:a:0 -c copy -map_metadata 2 -movflags +faststart "$work/master.mp4"
ffmpeg -nostdin -v error -xerror -i "$work/master.mp4" -f null -
test "$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 "$work/master.mp4")" = "$((2507+length))"
test "$(ffprobe -v error -select_streams a:0 -show_entries stream=duration_ts -of csv=p=0 "$work/master.mp4")" = "$(((2507+length)*1600))"
mv "$work/master.mp4" "$dest"
if [ -n "${5:-}" ]; then
  # Give the fine porcelain lines and moving lettering their own rate budget.
  ffmpeg -nostdin -v error -y -i "$dest" -map 0:v:0 -frames:v 2507 -c:v libx264 -crf 21 \
    -preset slow -threads 7 -maxrate 8240k -bufsize 8500k -pix_fmt yuv420p -g 45 "$work/start.mp4"
  ffmpeg -nostdin -v error -y -ss 83.566667 -i "$dest" -map 0:v:0 -frames:v "$length" -c:v libx264 -crf 17.5 \
    -preset medium -threads 6 -maxrate 11600k -bufsize 12000k -pix_fmt yuv420p -g 45 "$work/end.mp4"
  ffmpeg -nostdin -v error -y -f concat -safe 1 -i "$work/edit.txt" -i "$dest" \
    -map 0:v:0 -map 1:a:0 -c copy -map_metadata 1 -movflags +faststart "$work/web.mp4"
  ffmpeg -nostdin -v error -xerror -i "$work/web.mp4" -f null -
  mv "$work/web.mp4" "$5"
fi
