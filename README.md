# GrainBrick on ROCKNIX (R36S / RK3326)

A ROCKNIX launcher and helper files for running **GrainBrick BETA 2.0**, the experimental granular sound instrument, on ROCKNIX handhelds. It was set up on an R36S clone (RK3326).

GrainBrick itself is **not included**: its application code isn't open source. Download the official release here:
<https://github.com/Sidspirit/GrainBrick/releases/tag/v2.0.0-beta.2-muos>

That release targets muOS on the Anbernic RG35XX Plus. This repo adapts it to ROCKNIX.

## What's here

| Path | What it is |
|---|---|
| `GrainBrick.sh` | ROCKNIX launcher for PortMaster's Python 3.11 runtime and the system SDL2, with PipeWire/ALSA audio |
| `bin/arecord`, `bin/aplay` | ARM64 ALSA recording and playback tools. GrainBrick needs `arecord` for USB input; these copies are used only when the system has none |
| `tools/` | macOS scripts that read and write the card's ext4 partition with `debugfs` |

On every start, the launcher also writes **audio diagnostics** to `grainbrick-beta2/grainbrick.log`: sound cards, USB devices, the OTG role/mode, loaded `snd` modules, which processes hold `/dev/snd`, and recent USB/audio `dmesg` lines.

## Install on the device

1. Install **Python 3.11** through PortMaster (Runtime Manager).
2. Copy `grainbrick-beta2/` from the official release to `roms/ports/`.
3. Copy `GrainBrick.sh` to `roms/ports/`, and `bin/` to `roms/ports/grainbrick-beta2/bin/`. Make all three files executable.
4. Refresh the game list, then start **GrainBrick** from Ports.

## Install from a Mac (card in the reader)

macOS can't write ext4, so the tools use `debugfs` from e2fsprogs. Build it once:

```sh
mkdir -p ~/e2fs && cd ~/e2fs
curl -sLO https://mirrors.edge.kernel.org/pub/linux/kernel/people/tytso/e2fsprogs/v1.47.1/e2fsprogs-1.47.1.tar.gz
tar xzf e2fsprogs-1.47.1.tar.gz && cd e2fsprogs-1.47.1
./configure --disable-nls --disable-fuse2fs && make -j8 libs && make -C debugfs && make -C e2fsck
```

Then, from this repo:

```sh
sudo bash tools/list.sh      # read-only: shows the card's folders
sudo bash tools/install.sh   # checks the filesystem, backs up, installs launcher + bin/, ejects
sudo bash tools/getlog.sh    # read-only: copies grainbrick.log to out/, ejects
```

By default the scripts expect the card at `disk2` and the tools in `~/e2fs/e2fsprogs-1.47.1`. To change either, set `DISK=disk3` or `E2FSPROGS=/path` and run with `sudo -E`. Each script checks that the card's first partition is labeled `ROCKNIX` and stops if it isn't. Output goes to `out/`, which git ignores.

## USB audio input: troubleshooting

GrainBrick's REC screen only lists cards that the kernel reports as `USB-Audio`.

- **No devices listed:** the OTG port isn't in host mode, or nothing was detected. Turn off any USB gadget mode (MTP/network) in the ROCKNIX settings. Plug the dongle into the OTG port before you turn the device on. Then check the `usb role/mode` and `usb devices` sections in `grainbrick.log`.
- **Device listed, but recording fails:** check that `arecord:` in the log isn't `MISSING`. Check that no other process (PipeWire/WirePlumber) holds the USB card under `who holds /dev/snd`.
- **Silence from a headset dongle:** many dongles need a 4-pole TRRS microphone plug.

## Third-party

`bin/arecord` and `bin/aplay` are unmodified binaries from Debian bookworm's `alsa-utils` 1.2.8 (arm64), licensed GPL-2.0-or-later. See `bin/NOTICE`.
