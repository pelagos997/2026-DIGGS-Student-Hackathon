#!/usr/bin/env bash
set -euo pipefail

ROOT="/Users/ronanjones/Developer/PileDrivingApp"
OUT_DIR="$ROOT/.tmp/video_demo"
CLIP_DIR="$OUT_DIR/clips"
FONT="/System/Library/Fonts/Supplemental/Arial Bold.ttf"

rm -f "$CLIP_DIR"/*.mp4 "$OUT_DIR/concat.txt" "$OUT_DIR/app_workflow_demo.mp4"

make_clip() {
  local input="$1"
  local output="$2"
  local caption="$3"
  local duration="$4"

  ffmpeg -y -loop 1 -t "$duration" -i "$ROOT/$input" \
    -vf "scale=1080:2400:flags=lanczos,drawbox=x=0:y=2250:w=1080:h=150:color=black@0.70:t=fill,drawtext=fontfile='$FONT':text='$caption':fontcolor=white:fontsize=40:x=(w-text_w)/2:y=2295" \
    -c:v libx264 -pix_fmt yuv420p "$CLIP_DIR/$output" >/dev/null 2>&1
}

make_clip "emulator_screenshot.png" "01_intro.mp4" "1) Launch app and open setup" 3
make_clip "screen_after_restart.png" "02_setup.mp4" "2) Configure project and pile details" 3
make_clip "screen_after_filter_change.png" "03_hammer.mp4" "3) Select hammer make/model" 3
make_clip "screen_after_slider.png" "04_audio.mp4" "4) Tune stroke detection settings" 3
make_clip "screen_run_monitor.png" "05_monitor.mp4" "5) Start live run monitoring" 3
make_clip "screen_run_monitor_2.png" "06_monitor_data.mp4" "6) Capture blows and stroke data" 3
make_clip "screen_test_run.png" "07_logs.mp4" "7) Review run log intervals" 3
make_clip "screen_test_run_2.png" "08_logs2.mp4" "8) Confirm logged pile progress" 3
make_clip "screen_expandable.png" "09_export_start.mp4" "9) Open export actions" 3

ffmpeg -y -f lavfi -i color=c=#0f172a:s=1080x2400:d=6 \
  -vf "drawtext=fontfile='$FONT':text='10) Export to DIGGS XML':fontcolor=white:fontsize=54:x=(w-text_w)/2:y=120,drawtext=fontfile='/System/Library/Fonts/Supplemental/Arial.ttf':text='Output file: .tmp/generated_diggs_export.xml':fontcolor=#93c5fd:fontsize=34:x=(w-text_w)/2:y=220,drawbox=x=70:y=320:w=940:h=1930:color=white@0.12:t=2,drawtext=fontfile='/System/Library/Fonts/Supplemental/Courier New.ttf':textfile='$OUT_DIR/diggs_snippet.txt':fontcolor=white:fontsize=24:line_spacing=8:x=90:y=360" \
  -c:v libx264 -pix_fmt yuv420p "$CLIP_DIR/10_diggs.mp4" >/dev/null 2>&1

cat > "$OUT_DIR/concat.txt" <<TXT
file '$CLIP_DIR/01_intro.mp4'
file '$CLIP_DIR/02_setup.mp4'
file '$CLIP_DIR/03_hammer.mp4'
file '$CLIP_DIR/04_audio.mp4'
file '$CLIP_DIR/05_monitor.mp4'
file '$CLIP_DIR/06_monitor_data.mp4'
file '$CLIP_DIR/07_logs.mp4'
file '$CLIP_DIR/08_logs2.mp4'
file '$CLIP_DIR/09_export_start.mp4'
file '$CLIP_DIR/10_diggs.mp4'
TXT

ffmpeg -y -f concat -safe 0 -i "$OUT_DIR/concat.txt" -c copy "$OUT_DIR/app_workflow_demo.mp4" >/dev/null 2>&1

ffprobe -v error -show_entries format=duration,size -of default=noprint_wrappers=1 "$OUT_DIR/app_workflow_demo.mp4"
