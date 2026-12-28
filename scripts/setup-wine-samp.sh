#!/usr/bin/env bash
# Initialize 32-bit Wine prefix and apply SA-MP + DirectInput mouse + WineD3D registry tweaks.
# Run as the 'gamer' user (or with sudo -u gamer).
set -euo pipefail

export WINEPREFIX="${WINEPREFIX:-/home/gamer/.wine-samp}"
export WINEARCH=win32
export WINEDLLOVERRIDES="mscoree,mshtml="
GAME_DIR="${SAMP_GAME_DIR:-/home/gamer/games/gtasa}"

if [ ! -f "$GAME_DIR/gta_sa.exe" ] || [ ! -f "$GAME_DIR/samp.exe" ]; then
  echo "ERROR: Place your GTA San Andreas 1.0 US + SA-MP 0.3.7 files in $GAME_DIR first."
  exit 1
fi

echo "==> Initializing 32-bit Wine prefix at $WINEPREFIX..."
wineboot --init || true
sleep 2

ln -sfn "$GAME_DIR" "$WINEPREFIX/drive_c/gtasa"
mkdir -p "$WINEPREFIX/drive_c/windows/Fonts"
cp -f "$GAME_DIR"/*.ttf "$WINEPREFIX/drive_c/windows/Fonts/" 2>/dev/null || true

echo "==> Writing SA-MP registry keys..."
wine reg add 'HKCU\Software\SAMP' /v gta_sa_exe /t REG_SZ /d 'C:\gtasa\gta_sa.exe' /f
wine reg add 'HKCU\Software\SAMP' /v PlayerName /t REG_SZ /d "${SAMP_NICKNAME:-Player}" /f

echo "==> Applying WineD3D (OpenGL + VirtualGL) settings..."
wine reg add 'HKCU\Software\Wine\Direct3D' /v renderer /t REG_SZ /d 'gl' /f
wine reg add 'HKCU\Software\Wine\Direct3D' /v VideoMemorySize /t REG_SZ /d '1024' /f
wine reg add 'HKCU\Software\Wine\Direct3D' /v DirectDrawRenderer /t REG_SZ /d 'opengl' /f
wine reg add 'HKCU\Software\Wine\Direct3D' /v OffscreenRenderingMode /t REG_SZ /d 'fbo' /f
wine reg add 'HKCU\Software\Wine\Direct3D' /v csmt /t REG_DWORD /d 1 /f

echo "==> Applying DirectInput / X11 mouse fixes for Selkies Gaming Mode..."
# Critical: disable Wine pointer warping & grab so Wine never fights Selkies Pointer Lock
wine reg add 'HKCU\Software\Wine\DirectInput' /v MouseWarpOverride /t REG_SZ /d 'disable' /f
wine reg add 'HKCU\Software\Wine\X11 Driver' /v GrabPointer /t REG_SZ /d 'N' /f
wine reg add 'HKCU\Software\Wine\X11 Driver' /v Decorated /t REG_SZ /d 'Y' /f
wine reg add 'HKCU\Software\Wine\X11 Driver' /v Managed /t REG_SZ /d 'Y' /f

wineserver -k 2>/dev/null || true
echo "==> Done! Wine prefix is ready."
