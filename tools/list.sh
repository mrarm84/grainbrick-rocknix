#!/bin/bash
# Read-only: lists the main folders on the ROCKNIX card's Linux partition (saved to out/listing.txt).
# Run on macOS with: sudo bash tools/list.sh
source "$(dirname "$0")/common.sh"
{ for p in / /roms /roms/ports /games-internal/roms /games-internal/roms/ports /.config; do
  echo "=== $p"; dfs "ls $p"
done; } 2>&1 | tee "$OUT/listing.txt"
chown -R "$OWNER" "$OUT"
