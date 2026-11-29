#!/bin/bash
# Flag Survival Arena - 24/7 YouTube live stream from a VPS.
# Run as user 'arena' inside tmux:   ~/arena/stream.sh
# Optional settings (put them before the command), e.g.:
#   TITLE="MY CHANNEL" FORMAT=endless RES=720 ~/arena/stream.sh
DIR="$HOME/arena"
KEY="$(tr -d ' \r\n' < "$DIR/key.txt" 2>/dev/null)"
if [ -z "$KEY" ]; then echo "❌ No stream key. Run:  echo 'YOUR-KEY' > ~/arena/key.txt"; exit 1; fi

RES="${RES:-1080}"                       # 1080 = 1080x1920, 720 = 720x1280 (use if the VPS is too slow)
if [ "$RES" = "720" ]; then W=720; H=1280; BITRATE=${BITRATE:-3500}; else W=1080; H=1920; BITRATE=${BITRATE:-6000}; fi
FPS="${FPS:-30}"
FORMAT="${FORMAT:-tournament}"           # tournament | endless
TITLE_Q=$(printf '%s' "${TITLE:-}" | sed 's/ /%20/g')
SEGMENT="${SEGMENT:-11h55m}"             # YouTube only saves streams shorter than 12 hours
URL="file://$DIR/index.html?autostart&format=$FORMAT${TITLE_Q:+&title=$TITLE_Q}"
if [ "$KEY" = "test" ]; then OUT="$DIR/test.flv"; SEGMENT=25s; else OUT="rtmp://a.rtmp.youtube.com/live2/$KEY"; fi

export DISPLAY=:99
cleanup(){ pkill -f "arena-profile" 2>/dev/null; pkill -f "Xvfb :99" 2>/dev/null; }
trap 'cleanup; exit 0' INT TERM

# virtual screen + virtual speaker
pkill -f "Xvfb :99" 2>/dev/null; sleep 1
Xvfb :99 -screen 0 ${W}x${H}x24 -nolisten tcp >/dev/null 2>&1 &
sleep 2
pulseaudio --check 2>/dev/null || pulseaudio --start --exit-idle-time=-1 >/dev/null 2>&1
sleep 1
pactl list short sinks | grep -q arena_sink || pactl load-module module-null-sink sink_name=arena_sink >/dev/null
pactl set-default-sink arena_sink

PART=1
while true; do
  echo "🎬 $(date '+%d %b %H:%M')  Starting stream part $PART  (${W}x${H} @ ${FPS}fps, ${BITRATE}k)"
  pkill -f "arena-profile" 2>/dev/null; sleep 1
  google-chrome --user-data-dir="$DIR/arena-profile" --no-first-run --no-default-browser-check \
    --kiosk --window-size=$W,$H --window-position=0,0 \
    --autoplay-policy=no-user-gesture-required --disable-session-crashed-bubble --disable-infobars \
    --disable-features=Translate,MediaRouter --disable-background-timer-throttling \
    --disable-renderer-backgrounding --disable-backgrounding-occluded-windows \
    --password-store=basic "$URL" >/dev/null 2>&1 &
  sleep 12   # let the page load and the countdown begin

  timeout "$SEGMENT" ffmpeg -hide_banner -loglevel error -stats \
    -thread_queue_size 1024 -f x11grab -draw_mouse 0 -video_size ${W}x${H} -framerate $FPS -i :99 \
    -thread_queue_size 1024 -f pulse -i arena_sink.monitor \
    -c:v libx264 -preset veryfast -pix_fmt yuv420p -r $FPS -g $((FPS*2)) -keyint_min $((FPS*2)) \
    -b:v ${BITRATE}k -maxrate ${BITRATE}k -bufsize $((BITRATE*2))k \
    -c:a aac -b:a 128k -ar 44100 -ac 2 \
    -f flv "$OUT"

  pkill -f "arena-profile" 2>/dev/null
  if [ "$KEY" = "test" ]; then echo "✅ Test recording saved to $OUT"; cleanup; exit 0; fi
  echo "⏸  Part $PART ended (or connection dropped). Restarting in 60 s..."
  PART=$((PART+1))
  sleep 60
done
