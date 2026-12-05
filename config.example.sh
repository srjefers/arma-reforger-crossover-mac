# config.sh — the values specific to your installation.
# Copy this file to config.sh and fill it in. It is read by play-reforger.command, undo.sh and
# fps-stats.py.

# The CrossOver bottle that has Steam and Arma Reforger (as CrossOver shows it).
BOTTLE="Steam"

# SHA-256 of the dxgi.dll you built yourself (./build.sh prints it when it finishes).
# The launcher refuses to start if the dxgi.dll in the game folder does not have this hash.
EXPECTED_SHA256=""

# Window size the launchers use. Leave empty for 1280 x 720.
# REFORGER_W / REFORGER_H in the environment override these for a single launch.
WINDOW_W=""
WINDOW_H=""

# Hashes of other dxgi.dll builds you installed earlier with this guide, separated by spaces.
# undo.sh only deletes a dxgi.dll whose hash is EXPECTED_SHA256 or one of these.
PREVIOUS_SHA256=""

# Homebrew formulae you installed only for this, in the order they should be uninstalled.
# Leave it empty if you already had them: undo.sh will then leave Homebrew alone.
# Example: BREW_FORMULAS="mingw-w64 libmpc mpfr isl"
BREW_FORMULAS=""
