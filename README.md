# Ubuntu 24.04 Server Device Config & Triple-Boot Tools — Samsung SM-T385 (`gta2slte`)

Device configs, triple-boot switcher scripts, and image builder for running **Ubuntu 24.04 (Noble) ARM64 Server** (`gta2slte-server`, ~179 MB RAM idle, ~569 MB disk) alongside **Ubuntu 24.04 Desktop** and **LineageOS 24.0** on **Samsung Galaxy Tab A 8.0 (2017) LTE (`SM-T385` / `gta2slte`)**.

Companion repositories (`ubuntu-24.04-kde-mobile` branch):
- Kernel & DTS: [`ubuntu_kernel_samsung_msm8937`](https://github.com/Ducthinh2014123/ubuntu_kernel_samsung_msm8937) (`ubuntu-24.04-kde-mobile` branch)
- Firmware extractor & tools: [`ubuntu_vendor_samsung_gta2slte`](https://github.com/Ducthinh2014123/ubuntu_vendor_samsung_gta2slte) (`ubuntu-24.04-kde-mobile` branch)
- Release patches: [`ubuntu_patches_samsung_gta2slte`](https://github.com/Ducthinh2014123/ubuntu_patches_samsung_gta2slte) (`ubuntu-24.04-kde-mobile` branch)

## Contents

- `boot/extlinux.conf.example` — lowercase `lk2nd`-compatible `extlinux.conf` for Desktop (`mmcblk1p2`)
- `boot/extlinux.conf.kde.example` — lowercase `lk2nd`-compatible `extlinux.conf` for KDE Plasma (`root=LABEL=kde-root`)
- `boot/extlinux.conf.gnome.example` — lowercase `lk2nd`-compatible `extlinux.conf` for GNOME (`root=LABEL=gnome-root`)
- `boot/extlinux.conf.server.example` — lowercase `lk2nd`-compatible `extlinux.conf` for Server (`root=LABEL=server-root`, `mmcblk1p3`)
- `audio/HiFi.conf` & `audio/gta2slte.conf` — PipeWire/ALSA UCM2 config for the `NXP TFA9890` bottom loudspeaker (requires `qcom,sd-lines = <0>;` in the kernel DTS)
- `scripts/`
  - `pack_ubuntu_kde_mobile_img.sh` — packs the 3.6 GB Ubuntu 24.04 **Plasma Mobile** Wayland image (`plasma-mobile`, `kwin-wayland`, `maliit-keyboard`, PipeWire UCM2, `SM5703 GPIO 129` 1.0A charging)
  - `pack_ubuntu_lxqt_img.sh` — packs the 3.2 GB minimal Ubuntu 24.04 **LXQt** image (`LightDM` autologin `lxqt`, `openbox`, `t385-autorotate.py`, PipeWire UCM2, `SM5703 GPIO 129` 1.0A charging)
  - `build_ubuntu_phosh_img.sh` & `pack_ubuntu_phosh_img.sh` — builds/packs the 3.2 GB minimal Ubuntu 24.04 **Phosh** Wayland tablet image (`phosh.service`, `WLR_RENDERER=gles2` Adreno 306 GPU, `GSK_RENDERER=cairo`, `phosh-osk-stub`, PipeWire UCM2, `SM5703 GPIO 129` 1.0A charging)
  - `build_ubuntu_kde_sdcard.sh` — builds the 4 GB minimal Ubuntu 24.04 **KDE Plasma** microSD image (includes `sd0.dtb`, `apnhlos`+`modem` firmware links, `SM5703 GPIO 129` charging fix, `LightDM`, `zram` 75%, PipeWire, `wcn36xx`, USB SSH `10.15.19.82`)
  - `build_ubuntu_gnome_sdcard.sh` — builds the 4 GB minimal Ubuntu 24.04 **GNOME** microSD image (`gnome-shell`, `gnome-session`, `gnome-control-center`, `gnome-terminal`, `nautilus`, `lightdm`, `zram-tools`, PipeWire, `wcn36xx`, USB SSH `10.15.19.82`)
  - `build_ubuntu_server_sdcard.sh` — builds the 2 GB minimal headless Ubuntu 24.04 Server microSD image (`openssh-server`, `avahi-daemon`, `wcn36xx`, `htop`, `tmux`, `git`, `ufw`, `zram-tools`, MAC-matching USB SSH `10.15.19.82`)
  - `build_ubuntu_sdcard.sh` — builds the 6 GB bootable Ubuntu 24.04 Desktop microSD image
  - `fix_sdcard_desktop.sh` — enables LightDM autologin, `onboard`, and MAC-based USB NCM SSH (`10.15.19.82`)
  - `t385-charger-enable.sh` — pulls `SM5703 nCHGEN` (TLMM GPIO 129) LOW to enable real hardware charging (`STATUS3=0x03`) and triggers `UPower` updates (⚡ icon on GNOME/XFCE/Server)
  - `otg-on` / `otg-off` — toggles `SM5703 OperationMode = 7` (`0x57` 5V OTG boost) vs `0x55` charging mode (use with `dr_mode = "host"` DTB)
  - `to-kde` — switches `cache/extlinux/extlinux.conf` to KDE Plasma and reboots (POSIX `'\002'`)
  - `to-gnome` — switches `cache/extlinux/extlinux.conf` to GNOME and reboots (POSIX `'\002'`)
  - `to-server` — switches `cache/extlinux/extlinux.conf` to Server and reboots
  - `to-desktop` — switches `cache/extlinux/extlinux.conf` back to Desktop and reboots
  - `to-android` — 1-tap switch back to LineageOS (`param` byte `0x00` = `0x01`)
  - `t385-rotate` & `t385-autorotate.py` — `lis2hh12` auto-rotation synced with `DSI-1`, `pointer:stmfts`, and `onboard`
  - `toggle-kbd` — DBus toggle script for `onboard`
- `patches/onboard-python312-fix.md` — fix for `onboard` Python 3.12 keypress crash & `gir1.2-atspi-2.0` segfault on Ubuntu 24.04 ARM64
- `apps/VaoUbuntu/` — minimal Android app (`com.t385.vaoubuntu`) that sets `param` byte `0x00` = `0x02` via root and reboots straight into Ubuntu 24.04

## Triple-Boot Layout (Single microSD Card)

- **LineageOS 24.0** — internal eMMC (`boot` / `mmcblk0p23`)
- **Ubuntu 24.04 Desktop** — microSD `p2` (`LABEL=ubuntu-root`)
- **Ubuntu 24.04 Server** — microSD `p3` (`LABEL=server-root`)

Switching:
- Android → Ubuntu: tap **Vào Ubuntu** (`param[0]=0x02`)
- Desktop → Server: `sudo to-server`
- Server → Desktop: `sudo to-desktop`
- Ubuntu (Desktop or Server) → Android: `sudo to-android` (`param[0]=0x01`)
