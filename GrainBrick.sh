#!/bin/bash
# GrainBrick BETA 2.0 - ROCKNIX launcher (R36S / RK3326)
# Adapted from the muOS launcher in Sidspirit/GrainBrick v2.0.0-beta.2-muos,
# runtime handling follows official PortMaster python_3.11 ports.

APPDIR=""
for d in /storage/roms/ports/grainbrick-beta2 /roms/ports/grainbrick-beta2; do
  if [ -f "$d/main.py" ]; then APPDIR="$d"; break; fi
done
[ -z "$APPDIR" ] && { echo "GrainBrick: grainbrick-beta2/main.py not found" >&2; exit 1; }

LOGFILE="$APPDIR/grainbrick.log"
echo "=== Starting GrainBrick at $(date) ===" > "$LOGFILE"

# PortMaster: prefer ROCKNIX's own install, fall back to the copy in ports
controlfolder=""
for d in "${XDG_DATA_HOME:-/storage/.config}/PortMaster" /storage/.config/PortMaster \
         /storage/roms/ports/PortMaster /roms/ports/PortMaster; do
  if [ -f "$d/control.txt" ]; then controlfolder="$d"; break; fi
done
echo "PortMaster: ${controlfolder:-not found}" >> "$LOGFILE"
if [ -n "$controlfolder" ]; then
  source "$controlfolder/control.txt"
  [ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
  get_controls 2>/dev/null
fi

# Python 3.11 runtime (exact file name, both PortMaster locations)
PYTHON_SQUASH=""
for f in "$controlfolder/libs/python_3.11.squashfs" /storage/.config/PortMaster/libs/python_3.11.squashfs \
         /storage/roms/ports/PortMaster/libs/python_3.11.squashfs; do
  if [ -f "$f" ]; then PYTHON_SQUASH="$f"; break; fi
done
echo "Python runtime: ${PYTHON_SQUASH:-not found}" >> "$LOGFILE"
[ -z "$PYTHON_SQUASH" ] && { echo "ERROR: python_3.11.squashfs missing" >> "$LOGFILE"; exit 1; }

PYTHON_DIR="$HOME/python_3.11"
mkdir -p "$PYTHON_DIR"
$ESUDO umount "$PYTHON_DIR" 2>/dev/null
$ESUDO mount "$PYTHON_SQUASH" "$PYTHON_DIR" >> "$LOGFILE" 2>&1 || \
  $ESUDO mount -o loop "$PYTHON_SQUASH" "$PYTHON_DIR" >> "$LOGFILE" 2>&1
PY="$PYTHON_DIR/bin/python3"
[ -x "$PY" ] || { echo "ERROR: $PY not available after mount" >> "$LOGFILE"; ls -la "$PYTHON_DIR" >> "$LOGFILE" 2>&1; exit 1; }
export PYTHONHOME="$PYTHON_DIR"
export LD_LIBRARY_PATH="$PYTHON_DIR/libs:$PYTHON_DIR/lib:$LD_LIBRARY_PATH"
"$PY" --version >> "$LOGFILE" 2>&1

cd "$APPDIR" || exit 1
export PYTHONPATH="$APPDIR/_vendor:$APPDIR"

# Use the system SDL2 instead of the one bundled with pygame-ce
mkdir -p /tmp/grainbrick_libs
SYS_SDL2=""
for f in /usr/lib/libSDL2-2.0.so.0 /usr/lib/glesonly/libSDL2-2.0.so.0; do
  [ -e "$f" ] && { SYS_SDL2="$f"; break; }
done
[ -z "$SYS_SDL2" ] && SYS_SDL2=$(find /usr/lib -name "libSDL2-2.0.so.0*" 2>/dev/null | head -n 1)
echo "System SDL2: ${SYS_SDL2:-not found}" >> "$LOGFILE"
[ -n "$SYS_SDL2" ] && ln -sf "$SYS_SDL2" /tmp/grainbrick_libs/libSDL2-2-fe31f983.0.so.0.2800.5
export LD_LIBRARY_PATH="/tmp/grainbrick_libs:$APPDIR/_vendor/syslibs:$LD_LIBRARY_PATH"

# arecord/aplay: use the system ones, fall back to the copies bundled in bin/
if ! command -v arecord >/dev/null 2>&1 && [ -x "$APPDIR/bin/arecord" ]; then
  export PATH="$APPDIR/bin:$PATH"
fi

# Audio diagnostics (USB input troubleshooting)
{
  echo "--- audio diagnostics ---"
  echo "arecord: $(command -v arecord || echo MISSING)"
  arecord --version 2>&1 | head -n 1
  echo "--- /proc/asound/cards"; cat /proc/asound/cards 2>&1
  echo "--- arecord -l"; arecord -l 2>&1
  echo "--- usb devices"
  for d in /sys/bus/usb/devices/*; do
    [ -f "$d/idVendor" ] && echo "$(basename "$d") $(cat "$d/idVendor"):$(cat "$d/idProduct") $(cat "$d/manufacturer" 2>/dev/null) $(cat "$d/product" 2>/dev/null)"
  done
  echo "--- usb role/mode"
  cat /sys/class/usb_role/*/role 2>/dev/null
  cat /sys/devices/platform/*usb*/*/dr_mode 2>/dev/null
  echo "--- snd modules"; grep -i snd /proc/modules 2>&1
  echo "--- who holds /dev/snd"
  for p in /proc/[0-9]*; do
    ls -l "$p/fd" 2>/dev/null | grep -q /dev/snd && echo "$(basename "$p") $(cat "$p/comm")"
  done
  echo "--- dmesg (usb/audio)"; dmesg 2>/dev/null | grep -iE "usb|audio|snd" | tail -n 40
  echo "--- end diagnostics ---"
} >> "$LOGFILE" 2>&1

export SDL_GAMECONTROLLERCONFIG="${sdl_controllerconfig:-$SDL_GAMECONTROLLERCONFIG}"
export SDL_AUDIODRIVER=pipewire,alsa

"$PY" "$APPDIR/main.py" >> "$LOGFILE" 2>&1
echo "exit code: $?" >> "$LOGFILE"

$ESUDO umount "$PYTHON_DIR" 2>/dev/null
command -v pm_finish >/dev/null 2>&1 && pm_finish
