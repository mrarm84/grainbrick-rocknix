#!/bin/bash
# Read-only: copies GrainBrick's log from the ROCKNIX card to out/grainbrick.log, then ejects.
# Run on macOS with: sudo bash tools/getlog.sh
source "$(dirname "$0")/common.sh"
find_ports || { echo "grainbrick-beta2 not found in roms/ports"; exit 1; }
rm -f "$OUT/grainbrick.log"
dfs "dump $PORTS/grainbrick-beta2/grainbrick.log $OUT/grainbrick.log" >/dev/null
chown -R "$OWNER" "$OUT"
[ -s "$OUT/grainbrick.log" ] && echo "Log copied: $OUT/grainbrick.log ($(wc -l < "$OUT/grainbrick.log") lines)" || echo "Log not found"
diskutil eject "/dev/$DISK"
