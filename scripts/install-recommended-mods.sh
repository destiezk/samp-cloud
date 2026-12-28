#!/usr/bin/env bash
# Download and configure recommended open-source GitHub ASI fixes for GTA SA + SA-MP:
#  1. GTASA.WidescreenFix (auto-boots in native 1280x720, fixes 16:9 HUD/aspect ratio)
#  2. SilentPatchSA       (fixes GTA SA mouse, Y-axis, and high-FPS engine bugs)
#  3. PreciseFramerateLimiter (SA-MP 0.3.7 compatible FPS unlocker, /fpslimit 0)
set -euo pipefail

GAME_DIR="${SAMP_GAME_DIR:-/home/gamer/games/gtasa}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if [ ! -d "$GAME_DIR" ]; then
  echo "ERROR: $GAME_DIR does not exist."
  exit 1
fi

echo "==> Installing GTASA.WidescreenFix..."
curl -fsSL -o "$TMP_DIR/wsf.zip" \
  "https://github.com/ThirteenAG/WidescreenFixesPack/releases/download/gtasa/GTASA.WidescreenFix.zip"
unzip -qo "$TMP_DIR/wsf.zip" -d "$TMP_DIR/wsf"
cp "$TMP_DIR/wsf/scripts/GTASA.WidescreenFix.asi" "$GAME_DIR/"
cp "$TMP_DIR/wsf/scripts/GTASA.WidescreenFix.ini" "$GAME_DIR/"
# Keep SMAA off for clean SA-MP rendering and unlock menu FPS
sed -i 's/^SMAA = 1/SMAA = 0/; s/^MenuFrameLimit = .*/MenuFrameLimit = 0/' "$GAME_DIR/GTASA.WidescreenFix.ini"

# Install Ultimate ASI Loader (vorbisFile.dll) ONLY if the game directory lacks an ASI loader
if [ ! -f "$GAME_DIR/vorbisHooked.dll" ] && [ ! -f "$GAME_DIR/dinput8.dll" ]; then
  echo "==> No ASI loader detected; installing bundled vorbisFile.dll..."
  cp "$TMP_DIR/wsf/vorbisFile.dll" "$GAME_DIR/"
fi

echo "==> Installing SilentPatchSA (1.1-BUILD34.1-SA)..."
curl -fsSL -o "$TMP_DIR/sp.zip" \
  "https://github.com/CookiePLMonster/SilentPatch/releases/download/1.1-BUILD34.1-SA/SilentPatchSA.zip"
unzip -qo "$TMP_DIR/sp.zip" -d "$TMP_DIR/sp"
cp "$TMP_DIR/sp/SilentPatchSA.asi" "$TMP_DIR/sp/SilentPatchSA.ini" "$GAME_DIR/"

# Disable standalone Y-Axis fix if present (SilentPatchSA already includes it)
if [ -f "$GAME_DIR/Y-Axis_Sensitivity_Fix_gta3vcsa.asi" ]; then
  mv "$GAME_DIR/Y-Axis_Sensitivity_Fix_gta3vcsa.asi" "$GAME_DIR/Y-Axis_Sensitivity_Fix_gta3vcsa.asi.disabled"
fi

echo "==> Installing PreciseFramerateLimiter (v2.0.2, unlimited FPS)..."
curl -fsSL -o "$TMP_DIR/fps.zip" \
  "https://github.com/ZantetsukenGT/gtasa-precise-fps-limiter/releases/download/v2.0.2/PreciseFramerateLimiter.zip"
unzip -qo "$TMP_DIR/fps.zip" -d "$TMP_DIR/fps"
cp "$TMP_DIR/fps/PreciseFramerateLimiter.asi" "$GAME_DIR/"
printf '0' > "$GAME_DIR/PreciseFramerateLimiter.cfg"

# Avoid conflict with WindowedMode.asi (known deadlock with samp.dll dialogs)
rm -f "$GAME_DIR/III.VC.SA.WindowedMode.asi" "$GAME_DIR/III.VC.SA.WindowedMode.cfg"

if id gamer >/dev/null 2>&1; then
  chown -R gamer:gamer "$GAME_DIR"
fi

echo "==> Mods installed cleanly in $GAME_DIR!"
