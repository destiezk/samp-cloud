#!/usr/bin/env bash
# Full setup script to run INSIDE a Debian 12 LXC container (with NVIDIA devices passed through).
# Usage:
#   sudo ./scripts/install-lxc-interior.sh [/path/to/NVIDIA-Linux-x86_64-*.run]
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root."
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
NVIDIA_RUN="${1:-}"
VGL_VERSION="3.1.5"
SELKIES_VERSION="2.3.2"

export DEBIAN_FRONTEND=noninteractive

echo "==> Enabling i386 architecture & installing base/graphics/Wine packages..."
dpkg --add-architecture i386
apt-get update
apt-get install -y --no-install-recommends \
  ca-certificates curl wget gnupg2 xz-utils bzip2 unzip p7zip-full unar innoextract cabextract \
  sudo locales procps iproute2 openssl \
  libc6:i386 libglvnd0 libglvnd0:i386 libgl1 libgl1:i386 libglx0 libglx0:i386 \
  libegl1 libegl1:i386 libgles2 libgles2:i386 libvulkan1 libvulkan1:i386 \
  mesa-utils mesa-utils-bin vulkan-tools \
  xvfb x11-utils x11-xserver-utils xdotool xclip openbox dbus-x11 \
  pulseaudio pulseaudio-utils libpulse0 libpulse0:i386 \
  libglu1-mesa libglu1-mesa:i386 libxv1 libxv1:i386 libxtst6 libxtst6:i386 \
  libxext6:i386 libx11-6:i386 libxcb1:i386 libxrandr2 libxrandr2:i386 \
  libxfixes3 libxfixes3:i386 libxi6 libxi6:i386 libfreetype6:i386 \
  wine wine32 wine64 libwine libwine:i386 fonts-wine winbind

sed -i 's/# en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen
locale-gen en_US.UTF-8

if [ -n "$NVIDIA_RUN" ] && [ -f "$NVIDIA_RUN" ]; then
  echo "==> Installing NVIDIA userspace driver (64-bit + 32-bit, no kernel module)..."
  chmod +x "$NVIDIA_RUN"
  "$NVIDIA_RUN" --no-kernel-module --silent --install-compat32-libs \
    --compat32-libdir=lib/i386-linux-gnu \
    --no-questions --no-backup --no-nouveau-check --no-x-check --no-dkms
  ldconfig
  nvidia-smi
else
  echo "==> Skipping NVIDIA .run install (pass path to matching host .run installer if needed)."
fi

echo "==> Installing VirtualGL ${VGL_VERSION} (amd64 + 32-bit compat)..."
curl -fsSL -o /tmp/vgl.deb "https://github.com/VirtualGL/virtualgl/releases/download/${VGL_VERSION}/virtualgl_${VGL_VERSION}_amd64.deb"
curl -fsSL -o /tmp/vgl32.deb "https://github.com/VirtualGL/virtualgl/releases/download/${VGL_VERSION}/virtualgl32_${VGL_VERSION}_amd64.deb"
dpkg -i /tmp/vgl.deb /tmp/vgl32.deb || apt-get -f install -y
rm -f /tmp/vgl.deb /tmp/vgl32.deb

echo "==> Installing Selkies ${SELKIES_VERSION}..."
curl -fsSL -o /tmp/selkies.deb "https://github.com/selkies-project/selkies/releases/download/${SELKIES_VERSION}/selkies-${SELKIES_VERSION}-amd64.deb"
dpkg -i /tmp/selkies.deb || apt-get -f install -y
rm -f /tmp/selkies.deb

echo "==> Creating 'gamer' user & installing session scripts..."
id gamer >/dev/null 2>&1 || useradd -m -s /bin/bash -G video,audio gamer
mkdir -p /home/gamer/games/gtasa /etc/selkies
chown -R gamer:gamer /home/gamer

install -m 0755 "$REPO_DIR/scripts/samp-cloud-session.sh" /usr/local/bin/samp-cloud-session.sh
install -m 0755 "$REPO_DIR/scripts/add-samp-modes.sh" /usr/local/bin/add-samp-modes.sh
install -m 0755 "$REPO_DIR/scripts/openbox-autostart.sh" /etc/xdg/openbox/autostart
install -m 0644 "$REPO_DIR/systemd/samp-cloud.service" /etc/systemd/system/samp-cloud.service

if [ ! -f /etc/selkies/cert.pem ]; then
  echo "==> Generating self-signed TLS certificate for LAN/NPM HTTPS..."
  LOCAL_IP="$(hostname -I | awk '{print $1}')"
  openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
    -keyout /etc/selkies/key.pem \
    -out /etc/selkies/cert.pem \
    -subj "/CN=${LOCAL_IP:-samp-cloud}" \
    -addext "subjectAltName=IP:${LOCAL_IP:-127.0.0.1},DNS:samp-cloud" 2>/dev/null
fi

if [ ! -f /etc/selkies/auth.env ]; then
  PASS="$(openssl rand -base64 12 | tr -dc 'A-Za-z0-9' | head -c 14)"
  cat > /etc/selkies/auth.env << EOF
SELKIES_BASIC_AUTH_USER=player
SELKIES_BASIC_AUTH_PASSWORD=${PASS}
EOF
  echo "==> Generated Basic Auth credentials in /etc/selkies/auth.env (user: player, password: ${PASS})"
fi

chown -R gamer:gamer /etc/selkies
chmod 600 /etc/selkies/key.pem /etc/selkies/auth.env

apt-get clean
rm -rf /var/lib/apt/lists/*
systemctl daemon-reload
systemctl enable samp-cloud.service

echo ""
echo "Setup complete! Next steps:"
echo "  1. Copy your GTA San Andreas 1.0 US + SA-MP 0.3.7 files into /home/gamer/games/gtasa/"
echo "  2. Run: sudo -u gamer $REPO_DIR/scripts/setup-wine-samp.sh"
echo "  3. Optional (recommended): sudo $REPO_DIR/scripts/install-recommended-mods.sh"
echo "  4. Start: sudo systemctl start samp-cloud.service"
