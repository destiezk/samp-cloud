#!/usr/bin/env bash
# Openbox/Selkies WM autostart: launches SA-MP under VirtualGL (NVIDIA EGL) + Wine 32-bit.
set -euo pipefail

export WINEPREFIX="${WINEPREFIX:-/home/gamer/.wine-samp}"
export WINEARCH=win32
export WINEDLLOVERRIDES="mscoree,mshtml="
export VGL_DISPLAY="${VGL_DISPLAY:-egl}"

# Unlock OpenGL VSync so in-game FPS is unrestricted
export __GL_SYNC_TO_VBLANK=0
export vblank_mode=0

GAME_DIR="${SAMP_GAME_DIR:-/home/gamer/games/gtasa}"
cd "$GAME_DIR"

if [ -n "${SAMP_DIRECT_SERVER:-}" ]; then
  # Optional: launch directly into a specific SA-MP server (e.g. 1.2.3.4:7777)
  HOST="${SAMP_DIRECT_SERVER%:*}"
  PORT="${SAMP_DIRECT_SERVER#*:}"
  NICK="${SAMP_NICKNAME:-Player}"
  exec vglrun -d "$VGL_DISPLAY" wine gta_sa.exe -c -n "$NICK" -h "$HOST" -p "$PORT"
fi

exec vglrun -d "$VGL_DISPLAY" wine samp.exe
