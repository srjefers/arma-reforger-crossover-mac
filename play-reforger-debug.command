#!/bin/bash
# play-reforger-debug.command — same as play-reforger.command, with ENF_LOG=1: the DLL writes
# dxgi_hook.log in the game folder (it appends, it does not overwrite).
# The checks (hash of dxgi.dll, no dxgi_original.dll) are done by the normal launcher.
DIR="$(cd "$(dirname "$0")" && pwd)"
export ENF_LOG=1
exec "$DIR/play-reforger.command"
