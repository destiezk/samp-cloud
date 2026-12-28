#!/usr/bin/env bash
# Main Selkies 2.3.2 Kiosk session launcher (Xvfb + PulseAudio + NVENC WebSocket streamer)
set -euo pipefail

export HOME="${HOME:-/home/gamer}"
export USER="${USER:-gamer}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/xdg-gamer}"
export DISPLAY=:1
export VGL_DISPLAY="${VGL_DISPLAY:-egl}"

SAMP_WIDTH="${SAMP_WIDTH:-1280}"
SAMP_HEIGHT="${SAMP_HEIGHT:-720}"
SAMP_FRAMERATE="${SAMP_FRAMERATE:-120,8-240}"
SAMP_BITRATE="${SAMP_BITRATE:-8000,500-25000}"
SAMP_DRI_NODE="${SAMP_DRI_NODE:-/dev/dri/renderD129}"
SAMP_ENCODER="${SAMP_ENCODER:-h264enc}"
SAMP_PORT="${SAMP_PORT:-8080}"
SAMP_HTTPS_PORT="${SAMP_HTTPS_PORT:-8443}"
SAMP_ENABLE_HTTPS="${SAMP_ENABLE_HTTPS:-true}"
SAMP_ENABLE_BASIC_AUTH="${SAMP_ENABLE_BASIC_AUTH:-true}"
SAMP_UI_TITLE="${SAMP_UI_TITLE:-SA-MP Cloud}"

mkdir -p "$XDG_RUNTIME_DIR" "$HOME/games"
chmod 700 "$XDG_RUNTIME_DIR"

# Clean any leftover Wine or X11 sockets from previous runs
WINEPREFIX="${WINEPREFIX:-$HOME/.wine-samp}" wineserver -k 2>/dev/null || true
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1

# Start Xvfb (bundled with Selkies, supports RandR)
/opt/selkies/libexec/selkies/Xvfb :1 -screen 0 "${SAMP_WIDTH}x${SAMP_HEIGHT}x24" \
  +extension GLX +extension RANDR +render -noreset -ac &
XVFB_PID=$!

for _ in $(seq 1 30); do
  [ -S /tmp/.X11-unix/X1 ] && break
  sleep 0.2
done

# Configure GTA SA video modes + 1:1 mouse acceleration
/usr/local/bin/add-samp-modes.sh

# Start local PulseAudio with virtual null sink for game audio -> Selkies Opus capture
unset PULSE_SERVER
pulseaudio --kill 2>/dev/null || true
pulseaudio --daemonize=yes --exit-idle-time=-1 --disallow-exit --log-target=stderr || true
export PULSE_SERVER="unix:$XDG_RUNTIME_DIR/pulse/native"
for _ in $(seq 20); do
  [ -S "$XDG_RUNTIME_DIR/pulse/native" ] && break
  sleep 0.2
done
pactl load-module module-null-sink sink_name=output \
  sink_properties=device.description="Virtual_Output" 2>/dev/null || true
pactl set-default-sink output 2>/dev/null || true

cleanup() {
  WINEPREFIX="${WINEPREFIX:-$HOME/.wine-samp}" wineserver -k 2>/dev/null || true
  kill "$XVFB_PID" 2>/dev/null || true
  unset PULSE_SERVER
  pulseaudio --kill 2>/dev/null || true
}
trap cleanup EXIT INT TERM

HTTPS_ARGS=()
if [ "$SAMP_ENABLE_HTTPS" = "true" ]; then
  HTTPS_ARGS=(
    --enable-https=true
    --https-port="$SAMP_HTTPS_PORT"
    --https-cert=/etc/selkies/cert.pem
    --https-key=/etc/selkies/key.pem
  )
fi

DRI_ARGS=()
if [ -e "$SAMP_DRI_NODE" ]; then
  DRI_ARGS=(--encode-dri="$SAMP_DRI_NODE")
fi

exec /opt/selkies/bin/selkies \
  --public \
  --port "$SAMP_PORT" \
  "${HTTPS_ARGS[@]}" \
  --mode websockets \
  --enable-dual-mode=true \
  --wm=true \
  --desktop="false|locked" \
  --wm-maximize="true|locked" \
  --wm-decorations=false \
  --wm-menus=false \
  --wm-keybinds=false \
  --app-restart=true \
  --enable-resize=false \
  --manual-resolution=true \
  --manual-width="$SAMP_WIDTH" \
  --manual-height="$SAMP_HEIGHT" \
  --use-css-scaling=true \
  "${DRI_ARGS[@]}" \
  --encoder="$SAMP_ENCODER" \
  --framerate="$SAMP_FRAMERATE" \
  --video-bitrate="$SAMP_BITRATE" \
  --raw-pointer-motion=false \
  --audio-enabled=true \
  --audio-device-name=output.monitor \
  --file-transfers=none \
  --printing-enabled=false \
  --ui-sidebar-show-files=false \
  --ui-sidebar-show-apps=false \
  --ui-sidebar-show-sharing=false \
  --ui-sidebar-show-webcam=false \
  --ui-sidebar-show-gaming-mode=true \
  --ui-sidebar-show-fullscreen=true \
  --ui-title="$SAMP_UI_TITLE" \
  --enable-basic-auth="$SAMP_ENABLE_BASIC_AUTH"
