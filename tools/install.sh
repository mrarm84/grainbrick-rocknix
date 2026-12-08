#!/bin/bash
# Installs the ROCKNIX launcher + bundled arecord/aplay onto a ROCKNIX SD card
# that already has GrainBrick (grainbrick-beta2/) in roms/ports.
# Run on macOS with: sudo bash tools/install.sh
set -u
source "$(dirname "$0")/common.sh"
exec > >(tee "$OUT/install.log") 2>&1

echo "== 1. Checking the Linux partition"
"$E2FSCK" -p "$DEV"; rc=$?
echo "e2fsck exit code: $rc"
[ $rc -ge 4 ] && { echo "Filesystem has errors e2fsck could not fix automatically - stopping, nothing written"; exit 1; }

find_ports || { echo "grainbrick-beta2 not found in roms/ports - stopping"; exit 1; }
APP="$PORTS/grainbrick-beta2"
echo "== 2. Found GrainBrick at $APP"

mkdir -p "$OUT/backup"
LAUNCHER=""
while IFS= read -r name; do
  dfs "dump \"$PORTS/$name\" \"$OUT/backup/$name\"" >/dev/null
  if grep -q grainbrick-beta2 "$OUT/backup/$name" 2>/dev/null; then LAUNCHER="$name"; else rm -f "$OUT/backup/$name"; fi
done < <(dfs "ls -p $PORTS" | awk -F/ '$6 ~ /\.sh$/ {print $6}')
LAUNCHER="${LAUNCHER:-GrainBrick.sh}"
echo "Launcher: $PORTS/$LAUNCHER (any old copy backed up to $OUT/backup/)"

dfs "dump $APP/grainbrick.log $OUT/grainbrick.log.old" >/dev/null
[ -s "$OUT/grainbrick.log.old" ] && echo "Old log saved: $OUT/grainbrick.log.old"

echo "== 3. Writing files"
CMDS="$OUT/.debugfs-cmds"
cat > "$CMDS" <<EOF
cd $PORTS
rm "$LAUNCHER"
write "$REPO/GrainBrick.sh" "$LAUNCHER"
sif "$LAUNCHER" mode 0100755
cd $APP
mkdir bin
cd bin
rm arecord
rm aplay
write "$REPO/bin/arecord" arecord
write "$REPO/bin/aplay" aplay
sif arecord mode 0100755
sif aplay mode 0100755
EOF
"$DEBUGFS" -w -f "$CMDS" "$DEV"
rm -f "$CMDS"

echo "== 4. Verifying"
dfs "ls -l $PORTS" | grep -F "$LAUNCHER"
dfs "ls -l $APP/bin"
dfs "dump \"$PORTS/$LAUNCHER\" $OUT/.verify.sh" >/dev/null
cmp "$OUT/.verify.sh" "$REPO/GrainBrick.sh" && echo "Launcher written correctly"; rm -f "$OUT/.verify.sh"
"$E2FSCK" -n "$DEV" && echo "Filesystem clean"
chown -R "$OWNER" "$OUT"
sync
diskutil eject "/dev/$DISK" && echo "== Done. Card ejected - put it back in the device."
