# Arma Reforger on Apple Silicon Macs (CrossOver + enfusion-d3dmetal-fix)

A guide to playing Arma Reforger in **single player** on an Apple Silicon Mac, using CrossOver and
the community patch [enfusion-d3dmetal-fix](https://github.com/BlenderRUS/enfusion-d3dmetal-fix),
built by you from source.

Without the patch the game does not start under CrossOver. With it, it starts on the first try and
is playable. Status as of 5 December 2026.

## Result

Tested on one machine:

| Component | Version |
|---|---|
| Mac | MacBook Pro M4 Max (16 CPU cores, 40 GPU cores), 48 GB of RAM |
| macOS | 27.2.1 |
| CrossOver | 26.3.0, D3DMetal 3.0 graphics backend |
| Arma Reforger | 1.9.0.42 (Steam, build 26639613) |
| Patch | enfusion-d3dmetal-fix v1.0, commit `753df2c624df5c1df95c9510130c7173190ff301` |
| Compiler | Homebrew mingw-w64 14.0.0_3 (GCC 16.2.0) |

FPS measured with `-logStats` (one sample every 10 s), in a window, on the Medium quality preset
(the one the game picked by itself), with vsync on, no FSR and no antialiasing:

| Scenario | Window | Time measured | Average FPS | Lowest FPS | Highest FPS |
|---|---|---|---|---|---|
| Main menu | 1280x720 | — | 118 | 113 | 120 |
| Tutorial | 1280x720 | 9 min | 85.2 | 68.1 | 108.1 |
| Combat Ops – Arland | 1280x720 | 24 min | 79.4 | 59.9 | 105.5 |
| Operation Omega, first mission | 1280x720 | 5 min | 70.8 | 55.8 | 100.3 |
| Operation Omega, first mission | 1600x900 | 56 min | 62.6 | 47.4 | 120.0 |
| Operation Omega, first mission | 1728x972 | 10 min | 61.9 | 43.1 | 90.1 |

"Lowest FPS" is the worst 10-second sample, not counting loading screens.

The Operation Omega rows are not the same stretch of play: the 1280x720 one only covers the first
five minutes of the mission. Over the first five minutes of each of the four attempts at 1600x900
the average was 66.5 FPS, about 6 % lower than at 1280x720 for 56 % more pixels. Going from
1600x900 to 1728x972 made practically no difference, which suggests the CPU is the limit rather
than the GPU.

1728x972 is the largest 16:9 window that fits on this display. Fullscreen was not tested.

## What works and what does not

Works:

- Startup, main menu, tutorial, Combat Ops – Arland and the first Operation Omega mission.
- The patch's vertex fix is applied (its log confirms it), and no stretched polygons or noisy
  textures were seen.
- The macOS Metal performance HUD over the game window.

Does not work, or is not tested:

- **BattlEye servers.** The game is started without the BattlEye launcher, so protected servers
  kick you. According to the patch's author, single player and servers without BattlEye do work;
  only single player was tested here.
- **Steam's Play button and the Arma Reforger icon in CrossOver.** Both launch
  `steam://rungameid/1874880`, which goes through the BattlEye launcher and does not load the
  patch's `dxgi.dll`. Use the launcher from this guide instead. (Clicking them was not tried.)
- **Fullscreen:** not tested.
- **Workshop addons in game:** not tested. Downloads do start from the in-game Workshop menu and
  write to the addons folder (see below).

Problems seen:

- **"R6025" error when exiting to the menu, once.** After 24 minutes of Combat Ops – Arland,
  choosing to exit to the main menu showed the dialog "Wine C++ Runtime Library — Runtime error!
  R6025" and the game closed. The game had already been saved. It happened in 1 of 6 exits to the
  menu; four scenario restarts in later sessions were also fine. R6025 is a pure
  virtual function call; of the modules in the process, only the game's executable uses the
  function that shows that dialog, so it points to the game itself and not to the patch. It is
  not known whether it also happens on Windows.
- **D3DMetal message at startup:**
  `Unsupported API: Creating a partial view of a 3D texture is not supported!`. It appears once
  per session. No visual effect has been noticed.
- **Script exceptions in the tutorial** (`NULL pointer to instance` at the firing range). The
  game writes them to `crash.log` and keeps running.
- **Errors while downloading from the Workshop.** `console.log` shows
  `Cannot move a file ... .jpg` for the preview thumbnails, and the download dialog throws script
  exceptions (`SCR_WorkshopDownloadSequence`). The game keeps running and the addon data is
  written. The log does not say when a download finishes, so do not close the game right after
  queueing them.

## What you need

- An Apple Silicon Mac with Rosetta 2.
- [CrossOver](https://www.codeweavers.com/crossover) (paid, with a free trial).
- Arma Reforger bought on Steam.
- [Homebrew](https://brew.sh) and the Xcode Command Line Tools (`git`).
- About 35 GB free: 30 GB for the game and 1.4 GB for mingw-w64.

## Installation

The paths below use these two variables. Replace `Steam` with the name of your bottle:

```bash
BOTTLE_DIR="$HOME/Library/Application Support/CrossOver/Bottles/Steam"
GAME_DIR="$BOTTLE_DIR/drive_c/Program Files (x86)/Steam/steamapps/common/Arma Reforger"
```

### 1. Bottle, Steam and the game

1. In CrossOver, create a bottle with Steam (or use one that already has it).
2. In the bottle's settings, check that the graphics backend is **D3DMetal**. In `cxbottle.conf`
   it shows as `"CX_GRAPHICS_BACKEND" = "d3dmetal"`.
3. Open Steam inside the bottle, sign in and install Arma Reforger in the default library.
   **Do not press Play.**

### 2. Checks before you start

```bash
ls "$GAME_DIR/ArmaReforgerSteam.exe"           # must exist
ls "$GAME_DIR"/dxgi*.dll                       # there must be none
find "$BOTTLE_DIR" -iname dxgi_original.dll    # must find nothing
```

If there is already a `dxgi.dll` in the game folder, back it up before going on. If a
`dxgi_original.dll` exists in the bottle, find out where it came from: the patch would load it by
name instead of the real `dxgi.dll`.

### 3. This guide and the patch source

```bash
git clone https://github.com/srjefers/arma-reforger-crossover-mac reforger
cd reforger
git clone https://github.com/BlenderRUS/enfusion-d3dmetal-fix
cd enfusion-d3dmetal-fix
git checkout --detach 753df2c624df5c1df95c9510130c7173190ff301
shasum -a 256 src/dxgi_fix.cpp src/input_layout_fix.inc src/dxgi.def build.sh run-reforger.sh
```

The patch clone has to end up in `reforger/enfusion-d3dmetal-fix`, which is where the launcher
looks for it. The hashes must be these:

```
a498a7dbfc1d4d16ee91b8d97cf3a9e38e2be1afe4dfe740eca8e6cdf740ac8e  src/dxgi_fix.cpp
d1fe4aaca4aca07e29c0765d89dac9f29c00851ad5fd3eadc60ebbf4c8199871  src/input_layout_fix.inc
ecc9305485c5c6e3c70b436438a6238b49a6fb636f027cccf71e324263a8512a  src/dxgi.def
db748346c8e95210743d2f74abfe269316714092301be7c99f6ef1f6095b992a  build.sh
734fff7ff3cd3fc5bbcf7481a52d48fc74689157df2edbb499183a77cc75a932  run-reforger.sh
```

That commit is the `v1.0` tag, the one that was reviewed and used here. If the repository has
newer commits, this guide does not cover them.

### 4. Build

```bash
brew install mingw-w64
./build.sh
```

`build.sh` leaves `dist/dxgi.dll` and prints its SHA-256. **Write it down.** It will differ from
the one in this guide and from the one on the Releases page, because the binary carries its build
date.

It was built here with mingw-w64 14.0.0, the version Homebrew installs; no other version was
tried.

### 5. Verify the DLL

```bash
x86_64-w64-mingw32-objdump -p dist/dxgi.dll | grep -E "DLL Name|CreateDXGIFactory"
```

It must export only `CreateDXGIFactory`, `CreateDXGIFactory1` and `CreateDXGIFactory2`, and import
only from `KERNEL32.dll` and `api-ms-win-crt-*.dll`. If any other DLL shows up (network, registry,
shell), do not install it.

### 6. Install the DLL and set up the launcher

```bash
cp dist/dxgi.dll "$GAME_DIR/dxgi.dll"
cd ..
cp config.example.sh config.sh
```

Edit `config.sh` and set:

- `BOTTLE`: the name of your bottle.
- `EXPECTED_SHA256`: the hash you wrote down in step 4.
- `BREW_FORMULAS`: the formulae Homebrew installed in step 4 that you did not already have, in
  case you later want to uninstall them with `undo.sh`.
- `WINDOW_W` and `WINDOW_H` (optional): the window size the launchers use. Empty means 1280x720.

This is the only file added to the game folder. No file of the game, Steam or CrossOver is
modified, and neither is the bottle's configuration.

### 7. First launch

With Steam open inside the bottle and signed in, double-click `play-reforger-debug.command` or run
it from Terminal:

```bash
./play-reforger-debug.command
```

The launcher checks the hash of `dxgi.dll` and that no `dxgi_original.dll` exists, and then calls
the patch's `run-reforger.sh`. The game opens in a 1280x720 window.

The debug variant makes the DLL write `dxgi_hook.log` in the game folder. A healthy start leaves
these lines, in this order:

```
=== DXGI Hook DLL Loaded ===
[il] input layout fix enabled
[il] D3D12CreateDevice import patched in 1 place(s)
...
[il] device 00007fd18104de00 hooked (vtable 00000002125bebe8, 87 slots copied)
...
[il] explicit offsets: POSITION0@0 COLOR0@8 TEXCOORD0@12 TEXCOORD1@20 TEXCOORD2@28
```

How to read it:

- `patched in 0 place(s)`: the hook was not installed.
- `vtable ... not recognised, input layout fix inactive`: the vertex fix was not applied.
- No `dxgi_hook.log` at all: the game did not load the DLL, or `ENF_LOG` did not reach the
  process.

The game's own logs are in
`$BOTTLE_DIR/drive_c/users/crossover/Documents/My Games/ArmaReforger/logs/`. If `console.log`
contains "failed to provide some output" or "Couldn't build device list", the DLL is not being
loaded or the bottle is not using D3DMetal.

## Everyday use

| Launcher | What it does |
|---|---|
| `play-reforger.command` | Normal start. |
| `play-reforger-hud.command` | Same, with the Metal performance HUD (FPS, GPU, frame interval). |
| `play-reforger-debug.command` | Same, with `ENF_LOG=1` so the DLL writes `dxgi_hook.log`. |

All three open with a double-click. Steam has to be open in the bottle; if it is not,
`run-reforger.sh` opens it and waits 30 seconds.

The window size comes from `WINDOW_W` and `WINDOW_H` in `config.sh`. Options through environment
variables:

```bash
REFORGER_W=1728 REFORGER_H=972 ./play-reforger.command   # another window size, this launch only
REFORGER_DRY_RUN=1 ./play-reforger.command               # only run the checks, start nothing
```

Each session saves the launcher's output in `runs/launcher/`.

## Measuring FPS

The launchers pass `-logStats 10000` to the game, which writes FPS and frame times to
`console.log` every 10 seconds. To summarise the latest session:

```bash
./fps-stats.py          # average, lowest and highest per world
./fps-stats.py -v       # every sample as well
```

Samples that fall on a loading screen are left out.

## Undoing it

```bash
./undo.sh --game-only   # removes dxgi.dll and dxgi_hook.log from the game folder
./undo.sh               # also uninstalls the formulae in BREW_FORMULAS
```

`undo.sh` only deletes a `dxgi.dll` whose hash is the one in `config.sh`. It does not touch the
data the game creates (profile, settings and logs) or the patch clone.

## Why build the DLL instead of downloading it

A `dxgi.dll` is loaded inside the game's process, with access to everything in the bottle.
Building it from a specific commit, with verified hashes, lets you know what code is running.
That is why the guide pins the commit, checks what the DLL exports and imports, and makes the
launcher refuse to start if the file changes.

## Files

| File | What it is for |
|---|---|
| `config.example.sh` | Template for `config.sh` (bottle, DLL hash, window size, Homebrew formulae). |
| `play-reforger.command` | Launcher with the checks. |
| `play-reforger-hud.command` | Launcher with the Metal HUD. |
| `play-reforger-debug.command` | Launcher with the DLL log. |
| `fps-stats.py` | FPS summary from `console.log`. |
| `undo.sh` | Reverts the installation. |

## Credits

The patch is by [BlenderRUS](https://github.com/BlenderRUS/enfusion-d3dmetal-fix) (Apache 2.0),
based on [vec715/enfusion-dxgi-fix](https://github.com/vec715/enfusion-dxgi-fix). This repository
does not include its code or binaries; only the steps and the helper scripts.
