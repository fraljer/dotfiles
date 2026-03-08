#!/usr/bin/env bash

NOUPLOAD=false
AREA=false

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

FAIL_SOUND="$SCRIPT_DIR/notiff.wav"
DONE_SOUND="$SCRIPT_DIR/notiff.wav"

play_sound() {
  FILE="$1"
  [ -f "$FILE" ] && pw-play "$FILE" >/dev/null 2>&1 &
}

for arg in "$@"; do
  case "$arg" in
    --noupload)
      NOUPLOAD=true
      ;;
    --area)
      AREA=true
      ;;
  esac
done

if [ "$NOUPLOAD" = true ]; then
  SAVE_DIR="$HOME/Bilder/Captures"
  mkdir -p "$SAVE_DIR"
  FILE="$SAVE_DIR/$(date +%Y%m%d--%H-%M-%S).png"
else
  FILE="/tmp/shot_$(date +%s).png"
fi

if [ "$AREA" = true ]; then
  grimblast save area "$FILE"
else
  grimblast save screen "$FILE"
fi

if [ "$NOUPLOAD" = true ]; then
  if command -v wl-copy >/dev/null 2>&1; then
    wl-copy < "$FILE"
  elif command -v xclip >/dev/null 2>&1; then
    xclip -selection clipboard -t image/png -i "$FILE"
  fi

  notify-send "Skärmdump sparad" "$FILE"
  play_sound "$DONE_SOUND"
  exit 0
fi

UPLOAD_SERVICE="Catbox"

LINK=$(catbox -s -n file "$FILE" 2>/dev/null)
STATUS=$?

if [ $STATUS -ne 0 ] || [ -z "$LINK" ]; then
  UPLOAD_SERVICE="x0.at"
  LINK=$(curl -s -F "file=@$FILE" https://x0.at/)
fi

if [ -z "$LINK" ]; then
  notify-send "Uppladdningen misslyckades" "Catbox och x0.at misslyckades båda"
  play_sound "$FAIL_SOUND"
  rm -f "$FILE"
  exit 1
fi

CLEAN_LINK="${LINK#https://}"
CLEAN_LINK="${CLEAN_LINK#http://}"

if command -v wl-copy >/dev/null 2>&1; then
  echo -n "$LINK" | wl-copy
elif command -v xclip >/dev/null 2>&1; then
  echo -n "$LINK" | xclip -selection clipboard
fi

notify-send "Uploaded via $UPLOAD_SERVICE" "$LINK"
play_sound "$DONE_SOUND"

LOG_DIR="$HOME/.logs"
LOG_FILE="$LOG_DIR/screen_uploads.txt"
mkdir -p "$LOG_DIR"

{
  echo "[$(date +%Y%m%d) (yyymmdd)]"
  echo "[$(date +%H:%M)] $CLEAN_LINK"
} >> "$LOG_FILE"

rm -f "$FILE"
