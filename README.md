# SA-MP Cloud — Run Original GTA: San Andreas & SA-MP 0.3.7 in Your Browser

![SA-MP](https://img.shields.io/badge/SA--MP-0.3.7-F59E0B)
![NVIDIA NVENC](https://img.shields.io/badge/GPU-NVIDIA%20NVENC%20%2B%20VirtualGL-76B900?logo=nvidia&logoColor=white)
![Proxmox LXC](https://img.shields.io/badge/Deploy-Proxmox%20LXC%20%2F%20Docker-E57000?logo=proxmox&logoColor=white)
![Cloudflare](https://img.shields.io/badge/Proxy-Cloudflare%20WebSockets-F38020?logo=cloudflare&logoColor=white)

Stream the **real Windows `gta_sa.exe` + SA-MP 0.3.7 client** from a Linux GPU server / Proxmox LXC directly into any modern browser — in **locked Kiosk mode** (no desktop, no file browser, only SA-MP), with **NVIDIA NVENC hardware encoding**, **VirtualGL GPU rendering**, **up to 240 FPS**, **Opus audio**, and **full Cloudflare Proxy (orange cloud) support** over plain HTTPS/WebSockets (no UDP/TURN ports required).

> **Disclaimer:** No GTA San Andreas or SA-MP game files are included in this repository. You must provide your own legal copy of **GTA San Andreas 1.0 US** and **SA-MP 0.3.7**. This project is unaffiliated with Rockstar Games, Take-Two Interactive, SA-MP, or open.mp.

---

## Architecture

```text
┌────────────────────────────┐   HTTPS / WSS (443)   ┌────────────────────────────┐
│          Browser           │ ────────────────────► │       Reverse Proxy        │
│ Chrome / Brave / Edge      │  Cloudflare Proxy OK  │   NPM / Caddy / Nginx      │
│ WebCodecs + Opus + Gaming  │ ◄──────────────────── │                            │
└────────────────────────────┘                       └─────────────┬──────────────┘
                                                                   │
┌──────────────────── Linux Host / Proxmox LXC (NVIDIA GPU) ───────┼──────────────┐
│                                                                  ▼              │
│   ┌───────────────────────────┐                    ┌────────────────────────┐   │
│   │   PulseAudio Null Sink    │ ─────────────────► │   Selkies 2.3.2 Kiosk  │   │
│   └─────────────▲─────────────┘                    │ NVENC H.264/H.265      │   │
│                 │                                  │ 8-240 FPS · WebSockets │   │
│   ┌─────────────┴─────────────┐                    └───────────▲────────────┘   │
│   │        Wine 32-bit        │                                │                │
│   │   samp.exe -> gta_sa.exe  │ ◄──────────────────────────────┘                │
│   └─────────────┬─────────────┘     Xvfb (1280x720) + VirtualGL EGL             │
└─────────────────┼───────────────────────────────────────────────────────────────┘
                  │ UDP 7777
                  ▼
┌────────────────────────────────────┐
│    Any SA-MP / open.mp Server      │
└────────────────────────────────────┘
```

### Why this approach?
- **100% SA-MP compatibility:** Runs the actual Windows `gta_sa.exe` + `samp.dll` (all servers, dialogs, audio streams, ASI plugins, CLEO mods work).
- **Works behind corporate firewalls & Cloudflare Proxy:** Uses Selkies 2.3.2's **WebSocket + WebCodecs** transport on port `443` — no UDP ports, no STUN/TURN server needed.
- **Locked Kiosk Mode:** Players only see SA-MP / GTA SA (`--desktop=false|locked`, `--wm-maximize=true|locked`, `--wm-menus=false`, `--file-transfers=none`). Closing SA-MP automatically restarts it.
- **Shared GPU friendly:** Tested on an **NVIDIA Quadro P400 (2 GB VRAM)** inside an unprivileged Proxmox LXC sharing the GPU concurrently with Jellyfin (~530 MiB VRAM while playing, ~0% / 5 MiB when idle).

---

## Features & Hard-Won Fixes Included

This setup solves the classic Linux / Xvfb / Wine / SA-MP cloud-gaming pitfalls out of the box:

| Problem | Root Cause | Fix Included |
|---|---|---|
| `Cannot find 800x600x32 video mode` | Headless `Xvfb` doesn't advertise standard 60 Hz modes | [`add-samp-modes.sh`](scripts/add-samp-modes.sh) adds `800x600_60` and `1280x720_60` via `xrandr` |
| Mouse clicks miss SA-MP Spawn/menu buttons | GTA SA switches X11 to 800×600 while streamer maps 1920×1080 | Locked `1280x720` Selkies + CSS scaling + `GTASA.WidescreenFix.asi` (native 1280×720) |
| Wild camera spinning & cursor centering | Wine's `MouseWarpOverride` fights Selkies Gaming Mode + Xvfb's `2/1` mouse accel + Chromium raw pointer spikes | `MouseWarpOverride=disable`, `GrabPointer=N`, `xset m 1/1 0`, `--raw-pointer-motion=false`, `SilentPatchSA.asi` |
| Game freezes on SA-MP login dialog | `III.VC.SA.WindowedMode.asi` v3 deadlocks with `samp.dll` D3D9 hooks | Uses native `GTASA.WidescreenFix.asi` (`SMAA=0`) instead of `WindowedMode.asi` |
| Stuck at 25 / 60 / 90 FPS | GTA Frame Limiter + VSync + SA-MP `/fpslimit` + Selkies 60 FPS cap | `__GL_SYNC_TO_VBLANK=0`, `PreciseFramerateLimiter.asi` (`/fpslimit 0`), Selkies `8–240 FPS` |

---

## Quick Start — Option A: Proxmox VE Unprivileged LXC (Recommended)

### 1. Create a Debian 12 LXC with NVIDIA GPU passthrough
Find your NVIDIA DRM card/render nodes on the Proxmox host:
```bash
ls -l /dev/dri/by-path/
```
Create the container (adjust `147`, storage, and `card1`/`renderD129` for your host):
```bash
pct create 147 local:vztmpl/debian-12-standard_12.12-1_amd64.tar.zst \
  --hostname samp-cloud \
  --rootfs local-lvm:16 \
  --cores 3 \
  --memory 4096 \
  --swap 1024 \
  --net0 name=eth0,bridge=vmbr0,gw=192.168.0.1,ip=192.168.0.107/24 \
  --unprivileged 1 \
  --features nesting=1,keyctl=1 \
  --dev0 /dev/nvidia0,mode=0666 \
  --dev1 /dev/nvidiactl,mode=0666 \
  --dev2 /dev/nvidia-modeset,mode=0666 \
  --dev3 /dev/nvidia-uvm,mode=0666 \
  --dev4 /dev/nvidia-uvm-tools,mode=0666 \
  --dev5 /dev/dri/card1,mode=0666 \
  --dev6 /dev/dri/renderD129,mode=0666

pct start 147
```

### 2. Push your host's matching NVIDIA `.run` installer into the LXC's RAM
Using `/dev/shm` avoids wasting SSD space:
```bash
pct push 147 /root/NVIDIA-Linux-x86_64-<HOST_VERSION>.run /dev/shm/nvidia.run
```

### 3. Run the automated setup inside the LXC
```bash
pct enter 147
git clone https://github.com/destiezk/samp-cloud.git /opt/samp-cloud
cd /opt/samp-cloud
./scripts/install-lxc-interior.sh /dev/shm/nvidia.run
rm -f /dev/shm/nvidia.run
```
Verify GPU acceleration:
```bash
nvidia-smi
```

### 4. Add your GTA San Andreas 1.0 US + SA-MP 0.3.7 files
Copy your game folder into `/home/gamer/games/gtasa/` (must contain `gta_sa.exe`, `samp.exe`, `samp.dll`, `models/`, `audio/`, `data/`, etc.), then initialize Wine and install the recommended open-source ASI fixes:
```bash
chown -R gamer:gamer /home/gamer/games/gtasa
sudo -u gamer /opt/samp-cloud/scripts/setup-wine-samp.sh
/opt/samp-cloud/scripts/install-recommended-mods.sh
```

*(Optional)* If you use `sensfix.asi`, copy [`config/sensfix.ini.example`](config/sensfix.ini.example) to `/home/gamer/games/gtasa/sensfix.ini` for tuned 1:1 sensitivity.

### 5. Start the service
```bash
systemctl start samp-cloud.service
```
Open `https://<LXC_IP>:8443/` in Chrome/Brave/Edge (credentials were printed during step 3 and stored in `/etc/selkies/auth.env`).

---

## Quick Start — Option B: Docker + NVIDIA Container Toolkit

Requires [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html) on the host.

1. Place your GTA SA 1.0 US + SA-MP 0.3.7 files in `docker/gtasa/`.
2. Edit `SELKIES_BASIC_AUTH_PASSWORD` and `SAMP_DRI_NODE` in [`docker/docker-compose.yml`](docker/docker-compose.yml).
3. Start:
```bash
cd docker
docker compose up -d --build
```
4. Open `https://<HOST_IP>:8443/`.

---

## Reverse Proxy + Cloudflare Proxy (Orange Cloud)

Because Selkies 2.3.2 streams video (WebCodecs), audio (Opus), and input over a single **WebSocket** connection, it works smoothly behind **Cloudflare Proxy (`proxied=true`)** — ideal for playing from networks that block UDP or non-443 ports.

### Nginx Proxy Manager (NPM)
- **Domain:** `samp.example.com`
- **Scheme:** `https`
- **Forward Hostname / IP:** `<LXC_IP>` (e.g. `192.168.0.107`)
- **Forward Port:** `8443`
- **Websockets Support:** **ON**
- **SSL:** Let's Encrypt certificate + **Force SSL**

### Cloudflare DNS
- Create a `CNAME` (or `A`) record for `samp.example.com` with **Proxy status: Proxied (orange cloud)**.
- Always keep `SAMP_ENABLE_BASIC_AUTH=true` (or Cloudflare Access) enabled before exposing to the internet!

---

## In-Game Tips

1. **Mouse Camera (Important!):** After spawning, open the left Selkies sidebar (`>`) and enable **Gaming Mode** (Pointer Lock), then click inside the game window. Press `ESC` to release the pointer.
2. **FPS Slider:** Open **Video Settings → Frames per second** in the Selkies sidebar to adjust stream FPS up to **240 FPS** (60–120 FPS is the best balance for low bandwidth / shared GPUs).
3. **In-Game FPS Unlocker:** Turn **Frame Limiter OFF** in GTA Display Setup, and optionally type `/fpslimit 0` in SA-MP chat.
4. **Idle Power / Shared GPU Tip:** Use `/q` to exit `gta_sa.exe` back to `samp.exe` when done playing. With only `samp.exe` open and no browser connected, GPU usage drops to **0%**.

---

## Credits & Open-Source Components

- [Selkies](https://github.com/selkies-project/selkies) — WebCodecs/WebRTC streaming engine & Kiosk WM
- [VirtualGL](https://github.com/VirtualGL/virtualgl) — Headless NVIDIA EGL OpenGL acceleration
- [Wine](https://www.winehq.org/) — Windows compatibility layer
- [SilentPatchSA](https://github.com/CookiePLMonster/SilentPatch) by CookiePLMonster
- [GTASA.WidescreenFix](https://github.com/ThirteenAG/WidescreenFixesPack) by ThirteenAG
- [PreciseFramerateLimiter](https://github.com/ZantetsukenGT/gtasa-precise-fps-limiter) by ZantetsukenGT
