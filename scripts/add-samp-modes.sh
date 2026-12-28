#!/usr/bin/env bash
# Configure standard 60Hz video modes required by GTA: San Andreas on headless Xvfb,
# and disable X11 mouse acceleration so Gaming Mode (Pointer Lock) is 1:1 linear.
set -euo pipefail

export DISPLAY="${DISPLAY:-:1}"
TARGET_W="${SAMP_WIDTH:-1280}"
TARGET_H="${SAMP_HEIGHT:-720}"

# GTA SA 1.0 checks specifically for 800x600x32 on startup; add 800x600 + 1280x720
xrandr --newmode "800x600_60"   38.25  800  832  912 1024  600  603  607  624 -hsync +vsync 2>/dev/null || true
xrandr --newmode "1280x720_60"  74.50 1280 1344 1472 1664  720  723  728  748 -hsync +vsync 2>/dev/null || true
xrandr --newmode "1920x1080_60" 173.00 1920 2048 2248 2576 1080 1083 1088 1120 -hsync +vsync 2>/dev/null || true

xrandr --addmode screen "800x600_60" 2>/dev/null || true
xrandr --addmode screen "1280x720_60" 2>/dev/null || true
if [ "${TARGET_W}x${TARGET_H}" = "1920x1080" ]; then
  xrandr --addmode screen "1920x1080_60" 2>/dev/null || true
fi

xrandr --output screen --mode "${TARGET_W}x${TARGET_H}_60" 2>/dev/null || true

# Disable Xvfb default 2/1 mouse acceleration and screensaver blanking
xset m 1/1 0 s off -dpms 2>/dev/null || true
