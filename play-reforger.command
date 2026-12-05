#!/bin/bash
# play-reforger.command — starts Arma Reforger (single player) in CrossOver with the dxgi.dll
# you built locally from enfusion-d3dmetal-fix.
#
# Reads the bottle name, the expected hash and the window size from config.sh (a copy of
# config.example.sh).
#
# Before starting it checks that:
#   1. the dxgi.dll in the game folder has the SHA-256 written in config.sh;
#   2. there is no dxgi_original.dll in the game folder or anywhere under drive_c/windows.
# If a check fails, it does not start the game and says why.
#
# It then calls run-reforger.sh from the patch repository, unmodified.
#
# Optional environment variables:
#   REFORGER_W / REFORGER_H   window size for this launch (overrides WINDOW_W / WINDOW_H from
#                             config.sh; without either, 1280 x 720)
#   ENF_LOG=1                 the DLL writes dxgi_hook.log in the game folder
#                             (this is what play-reforger-debug.command sets)
#   MTL_HUD_ENABLED=1         Metal performance HUD (play-reforger-hud.command)
#   REFORGER_DRY_RUN=1        run the checks and print the command without starting anything
set -u

fail() {
  echo
  echo "NOT STARTING: $1"
  echo
  exit 1
}

DIR="$(cd "$(dirname "$0")" && pwd)"
[ -f "$DIR/config.sh" ] || fail "config.sh is missing. Copy config.example.sh to config.sh and set your bottle and the hash of your dxgi.dll."
BOTTLE=""
EXPECTED_SHA256=""
WINDOW_W=""
WINDOW_H=""
. "$DIR/config.sh"
[ -n "$BOTTLE" ] || fail "BOTTLE is empty in config.sh."
[ -n "$EXPECTED_SHA256" ] || fail "EXPECTED_SHA256 is empty in config.sh. Set it to the SHA-256 of the dxgi.dll you built."

RUN="$DIR/enfusion-d3dmetal-fix/run-reforger.sh"
BOTTLE_DIR="$HOME/Library/Application Support/CrossOver/Bottles/$BOTTLE"
GAME_DIR="$BOTTLE_DIR/drive_c/Program Files (x86)/Steam/steamapps/common/Arma Reforger"
WIN_DIR="$BOTTLE_DIR/drive_c/windows"
W="${REFORGER_W:-${WINDOW_W:-1280}}"
H="${REFORGER_H:-${WINDOW_H:-720}}"
case "$W$H" in
  ''|*[!0-9]*) fail "the window size must be two whole numbers; got '$W' x '$H'." ;;
esac

[ -x "$RUN" ] || fail "run-reforger.sh not found at $RUN"
[ -d "$GAME_DIR" ] || fail "the game folder does not exist: $GAME_DIR"
[ -f "$GAME_DIR/dxgi.dll" ] || fail "dxgi.dll is missing from the game folder."

# 1. Hash of the installed dxgi.dll.
ACTUAL_SHA256="$(shasum -a 256 "$GAME_DIR/dxgi.dll" | awk '{print $1}')"
if [ "$ACTUAL_SHA256" != "$EXPECTED_SHA256" ]; then
  fail "the dxgi.dll in the game folder is not the one you built.
  expected: $EXPECTED_SHA256
  actual:   $ACTUAL_SHA256"
fi

# 2. dxgi_original.dll must not exist (the DLL would load it by name before the real dxgi).
FOUND="$(
  find "$GAME_DIR" -maxdepth 1 -iname 'dxgi_original.dll' 2>/dev/null
  find "$WIN_DIR" -iname 'dxgi_original.dll' 2>/dev/null
)"
if [ -n "$FOUND" ]; then
  fail "dxgi_original.dll exists and it should not:
$FOUND"
fi

echo "dxgi.dll verified ($EXPECTED_SHA256)."
echo "dxgi_original.dll does not exist. Good."
if [ "${ENF_LOG:-}" = "1" ]; then
  echo "Debug mode: ENF_LOG=1, the DLL will write to $GAME_DIR/dxgi_hook.log"
fi
if ! pgrep -f 'steam\.exe' >/dev/null; then
  echo "NOTE: Steam is not running in the bottle. run-reforger.sh will start it and wait 30 s."
fi
echo "Bottle: $BOTTLE"
echo "Window: ${W} x ${H}"
echo

# REFORGER_DRY_RUN=1: run the checks and print the command, without starting anything.
if [ "${REFORGER_DRY_RUN:-}" = "1" ]; then
  echo "DRY RUN, nothing is started. Command:"
  echo "  BOTTLE=\"$BOTTLE\" \"$RUN\" -window -screenWidth $W -screenHeight $H -noSplash -logStats 10000"
  exit 0
fi

# Keep this session's output (Wine and D3DMetal messages and, if the game dies with an error, the
# debugger backtrace) in a file, as well as showing it in the Terminal.
mkdir -p "$DIR/runs/launcher"
OUT="$DIR/runs/launcher/$(date +%Y-%m-%d_%H-%M-%S).out"
echo "Output of this session: $OUT"
exec > >(tee -a "$OUT") 2>&1
echo "start $(date '+%Y-%m-%d %H:%M:%S')  window ${W}x${H}  ENF_LOG=${ENF_LOG:-0}  MTL_HUD_ENABLED=${MTL_HUD_ENABLED:-0}"

BOTTLE="$BOTTLE" exec "$RUN" -window -screenWidth "$W" -screenHeight "$H" -noSplash -logStats 10000
