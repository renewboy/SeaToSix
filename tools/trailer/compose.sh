#!/bin/sh
# Run from the project root. All cuts use a 30 fps timebase.
set -eu
src=design/trailer
out=${1:-export/trailer/把海送上六楼-宣传片-v8-1080p.mp4}
web=${2:-site/media/summer.mp4}
mkdir -p "$(dirname "$out")" "$(dirname "$web")"
ffmpeg -nostdin -hide_banner -v error -y \
  -i "$src/scene0.mp4" -i "$src/bell0.mp4" -i "$src/scene1.mp4" \
  -i "$src/bell1.mp4" -i "$src/scene2.mp4" -i "$src/bell2.mp4" \
  -i "$src/scene3.mp4" -i "$src/bell3.mp4" -i "$src/scene4.mp4" \
  -i "$src/window.mp4" -i design/lettering/soundtrack.m4a \
  -filter_complex '[0:v]split=2[intro][street];[intro]trim=end_frame=310,setpts=PTS-STARTPTS[a];[street]trim=start_frame=389:end_frame=623,setpts=PTS-STARTPTS[s];[2:v]trim=end_frame=275,setpts=PTS-STARTPTS[b];[4:v]trim=end_frame=631,setpts=PTS-STARTPTS[c];[6:v]trim=end_frame=48,setpts=PTS-STARTPTS[d];[8:v]trim=end_frame=541,setpts=PTS-STARTPTS[e];[a][9:v][s][1:v][b][3:v][c][5:v][d][7:v][e]concat=n=11:v=1:a=0,setsar=1,split=2[v][w]' \
  -map '[v]' -map 10:a -c:a copy -c:v libx264 -threads 7 -crf 14 -preset fast -g 60 -r 30 \
  -colorspace bt709 -color_trc bt709 -color_primaries bt709 -movflags +faststart "$out" \
  -map '[w]' -map 10:a -c:a copy -c:v libx264 -threads 6 -preset fast -crf 20 -maxrate 8200k -bufsize 8200k -r 30 -g 45 \
  -colorspace bt709 -color_trc bt709 -color_primaries bt709 -movflags +faststart "$web"
for file in "$out" "$web"; do
  test "$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 "$file")" = 2796
  test "$(ffprobe -v error -select_streams a:0 -show_entries stream=duration_ts -of csv=p=0 "$file")" = 4473600
  ffmpeg -v error -xerror -i "$file" -f null -
done
