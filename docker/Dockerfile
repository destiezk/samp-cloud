FROM debian:bookworm-slim

ARG VGL_VERSION=3.1.5
ARG SELKIES_VERSION=2.3.2
ENV DEBIAN_FRONTEND=noninteractive

RUN dpkg --add-architecture i386 && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
      ca-certificates curl unzip openssl locales procps \
      libc6:i386 libglvnd0 libglvnd0:i386 libgl1 libgl1:i386 libglx0 libglx0:i386 \
      libegl1 libegl1:i386 libgles2 libgles2:i386 libvulkan1 libvulkan1:i386 \
      mesa-utils xvfb x11-utils x11-xserver-utils xdotool xclip openbox dbus-x11 \
      pulseaudio pulseaudio-utils libpulse0 libpulse0:i386 \
      libglu1-mesa libglu1-mesa:i386 libxv1 libxv1:i386 libxtst6 libxtst6:i386 \
      libxext6:i386 libx11-6:i386 libxcb1:i386 libxrandr2 libxrandr2:i386 \
      libxfixes3 libxfixes3:i386 libxi6 libxi6:i386 libfreetype6:i386 \
      wine wine32 wine64 libwine libwine:i386 fonts-wine winbind && \
    sed -i 's/# en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && \
    locale-gen en_US.UTF-8 && \
    curl -fsSL -o /tmp/vgl.deb "https://github.com/VirtualGL/virtualgl/releases/download/${VGL_VERSION}/virtualgl_${VGL_VERSION}_amd64.deb" && \
    curl -fsSL -o /tmp/vgl32.deb "https://github.com/VirtualGL/virtualgl/releases/download/${VGL_VERSION}/virtualgl32_${VGL_VERSION}_amd64.deb" && \
    (dpkg -i /tmp/vgl.deb /tmp/vgl32.deb || apt-get -f install -y) && \
    curl -fsSL -o /tmp/selkies.deb "https://github.com/selkies-project/selkies/releases/download/${SELKIES_VERSION}/selkies-${SELKIES_VERSION}-amd64.deb" && \
    (dpkg -i /tmp/selkies.deb || apt-get -f install -y) && \
    rm -f /tmp/*.deb && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash -G video,audio gamer && \
    mkdir -p /home/gamer/games/gtasa /etc/selkies && \
    openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
      -keyout /etc/selkies/key.pem -out /etc/selkies/cert.pem \
      -subj "/CN=samp-cloud" 2>/dev/null && \
    chown -R gamer:gamer /home/gamer /etc/selkies && \
    chmod 600 /etc/selkies/key.pem

COPY scripts/samp-cloud-session.sh /usr/local/bin/samp-cloud-session.sh
COPY scripts/add-samp-modes.sh /usr/local/bin/add-samp-modes.sh
COPY scripts/openbox-autostart.sh /etc/xdg/openbox/autostart
COPY scripts/setup-wine-samp.sh /usr/local/bin/setup-wine-samp.sh
COPY scripts/install-recommended-mods.sh /usr/local/bin/install-recommended-mods.sh
RUN chmod +x /usr/local/bin/samp-cloud-session.sh /usr/local/bin/add-samp-modes.sh \
      /etc/xdg/openbox/autostart /usr/local/bin/setup-wine-samp.sh \
      /usr/local/bin/install-recommended-mods.sh

USER gamer
WORKDIR /home/gamer
EXPOSE 8080 8443

ENTRYPOINT ["/bin/bash", "-c", "if [ ! -d /home/gamer/.wine-samp ]; then /usr/local/bin/setup-wine-samp.sh; fi && exec /usr/local/bin/samp-cloud-session.sh"]
