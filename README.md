# Ubuntu 24.04 Device Tree & Desktop Config — Samsung SM-T385 (`gta2slte`)

Device configs, dual-boot tools, desktop integration scripts, and the 1-tap **Vào Ubuntu** Android switcher app for running **Ubuntu 24.04 (Noble) ARM64 Desktop** on **Samsung Galaxy Tab A 8.0 (2017) LTE (`SM-T385` / `gta2slte`)**.

Companion repositories:
- Kernel & DTS: [`ubuntu_kernel_samsung_msm8937`](https://github.com/Ducthinh2014123/ubuntu_kernel_samsung_msm8937) (`ubuntu-24.04` branch)
- Firmware extractor & tools: [`ubuntu_vendor_samsung_gta2slte`](https://github.com/Ducthinh2014123/ubuntu_vendor_samsung_gta2slte) (`ubuntu-24.04` branch)

## Contents

- `boot/extlinux.conf.example` — lowercase `lk2nd`-compatible `extlinux.conf` (placed on internal `cache` partition so `lk2nd` self-boots Ubuntu from microSD without a PC)
- `audio/HiFi.conf` — PipeWire/ALSA UCM config for the `NXP TFA9890` bottom loudspeaker (requires `qcom,sd-lines = <0>;` in the kernel DTS)
- `scripts/`
  - `build_ubuntu_sdcard.sh` — builds the 6 GB bootable Ubuntu 24.04 ARM64 microSD image
  - `fix_sdcard_desktop.sh` — enables LightDM autologin, `onboard`, and MAC-based USB NCM SSH (`10.15.19.82`)
  - `t385-rotate` & `t385-autorotate.py` — `lis2hh12` auto-rotation synced with `DSI-1`, `pointer:stmfts`, and `onboard`
  - `toggle-kbd` — DBus toggle script for `onboard`
  - `to-android` — 1-tap switch back to LineageOS (`param` byte `0x00` = `0x01`)
- `patches/onboard-python312-fix.md` — fix for `onboard` Python 3.12 keypress crash & `gir1.2-atspi-2.0` segfault on Ubuntu 24.04 ARM64
- `apps/VaoUbuntu/` — minimal Android app (`com.t385.vaoubuntu`) that sets `param` byte `0x00` = `0x02` via root and reboots straight into Ubuntu 24.04
