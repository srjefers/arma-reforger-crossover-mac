#!/bin/bash
# undo.sh — reverts what was changed to install the Arma Reforger patch in CrossOver.
# It does not use sudo and does not touch Steam, CrossOver or any game file we did not add.
# Reads the bottle, the hashes and the Homebrew formulae from config.sh.
#
# Usage:
#   ./undo.sh              revert everything (game folder + the formulae in BREW_FORMULAS)
#   ./undo.sh --game-only  only remove dxgi.dll and dxgi_hook.log from the game folder
set -u

GAME_ONLY=0
[ "${1:-}" = "--game-only" ] && GAME_ONLY=1

DIR="$(cd "$(dirname "$0")" && pwd)"
if [ ! -f "$DIR/config.sh" ]; then
  echo "config.sh is missing (a copy of config.example.sh). Without it there is no way to know which bottle or which DLL to revert."
  exit 1
fi
BOTTLE=""
EXPECTED_SHA256=""
PREVIOUS_SHA256=""
BREW_FORMULAS=""
. "$DIR/config.sh"
if [ -z "$BOTTLE" ]; then
  echo "BOTTLE is empty in config.sh."
  exit 1
fi

GAME_DIR="$HOME/Library/Application Support/CrossOver/Bottles/$BOTTLE/drive_c/Program Files (x86)/Steam/steamapps/common/Arma Reforger"
# Backup of a dxgi.dll that was already in the game folder before ours was installed.
BACKUP="$GAME_DIR/dxgi.dll.backup-pre-enfusion"

echo "== undo.sh (bottle: $BOTTLE) =="

# --- dxgi.dll and dxgi_hook.log in the game folder ---
if pgrep -f 'ArmaReforgerSteam' >/dev/null; then
  echo "Arma Reforger is running. Close it and run undo.sh again."
  exit 1
fi
if [ -d "$GAME_DIR" ]; then
  if [ -f "$GAME_DIR/dxgi.dll" ]; then
    SHA="$(shasum -a 256 "$GAME_DIR/dxgi.dll" | awk '{print $1}')"
    OURS=0
    for K in $EXPECTED_SHA256 $PREVIOUS_SHA256; do
      [ "$SHA" = "$K" ] && OURS=1
    done
    if [ "$OURS" = "1" ]; then
      rm "$GAME_DIR/dxgi.dll" && echo "Game: removed dxgi.dll from the game folder."
    else
      echo "Game: the dxgi.dll in the game folder is NOT one of ours ($SHA)."
      echo "      Not deleting it. Check it by hand: $GAME_DIR/dxgi.dll"
    fi
  else
    echo "Game: there is no dxgi.dll in the game folder."
  fi
  if [ -f "$BACKUP" ]; then
    if [ -e "$GAME_DIR/dxgi.dll" ]; then
      echo "Game: there is a backup but dxgi.dll is still there; not restoring. Backup: $BACKUP"
    else
      mv "$BACKUP" "$GAME_DIR/dxgi.dll" && echo "Game: restored the dxgi.dll that was there before."
    fi
  fi
  if [ -f "$GAME_DIR/dxgi_hook.log" ]; then
    rm "$GAME_DIR/dxgi_hook.log" && echo "Game: removed dxgi_hook.log."
  else
    echo "Game: there is no dxgi_hook.log."
  fi
else
  echo "Game: the game folder does not exist ($GAME_DIR); nothing to remove."
fi

if [ "$GAME_ONLY" = "1" ]; then
  echo "Done (game folder only; Homebrew left alone)."
  exit 0
fi

# --- Homebrew: only the formulae config.sh says were installed for this ---
if [ -z "$BREW_FORMULAS" ]; then
  echo "Homebrew: BREW_FORMULAS is empty in config.sh; nothing is uninstalled."
elif command -v brew >/dev/null 2>&1; then
  for f in $BREW_FORMULAS; do
    if brew list --formula "$f" >/dev/null 2>&1; then
      echo "Homebrew: brew uninstall $f"
      # No --ignore-dependencies: if another formula needs it, brew refuses and leaves it.
      HOMEBREW_NO_AUTO_UPDATE=1 brew uninstall "$f" || echo "  ($f was not uninstalled; see brew's message)"
    else
      echo "Homebrew: $f is not installed, nothing to do."
    fi
  done
else
  echo "Homebrew: brew not found, nothing is uninstalled."
fi

# The patch clone (./enfusion-d3dmetal-fix, with dist/dxgi.dll), the launchers and the saved
# outputs live inside this folder. They are not deleted here; remove the folder to get rid of them.
# The data the game itself created (profile, settings and logs under
# Documents/My Games/ArmaReforger inside the bottle) is not touched either.

echo "Done."
