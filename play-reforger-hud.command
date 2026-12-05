#!/bin/bash
# play-reforger-hud.command — same as play-reforger.command, with the macOS Metal performance HUD
# (MTL_HUD_ENABLED=1): FPS, GPU time and frame interval drawn over the game window. It changes
# nothing in the bottle: the variable only exists in the environment of this launch.
# -logStats stays on, so the FPS also end up in console.log.
DIR="$(cd "$(dirname "$0")" && pwd)"
export MTL_HUD_ENABLED=1
exec "$DIR/play-reforger.command"
