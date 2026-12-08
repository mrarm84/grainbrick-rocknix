# Shared settings for the macOS card tools. Sourced by the other scripts.
# Override with env vars: DISK=disk3 E2FSPROGS=/path/to/e2fsprogs-1.47.1 sudo -E bash tools/install.sh
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
USER_HOME=$(eval echo "~${SUDO_USER:-$USER}")
E2="${E2FSPROGS:-$USER_HOME/e2fs/e2fsprogs-1.47.1}"
DEBUGFS="$E2/debugfs/debugfs"
E2FSCK="$E2/e2fsck/e2fsck"
DISK="${DISK:-disk2}"
DEV="/dev/${DISK}s2"
OUT="$REPO/out"
OWNER=$(stat -f %u "$REPO")
mkdir -p "$OUT"

[ "$(id -u)" = 0 ] || { echo "Run with sudo"; exit 1; }
[ -x "$DEBUGFS" ] || { echo "debugfs not found at $DEBUGFS (see README: build e2fsprogs)"; exit 1; }
diskutil info "/dev/${DISK}s1" | grep -q "Volume Name: *ROCKNIX" || { echo "ROCKNIX card not found at $DISK - stopping"; exit 1; }
diskutil info "$DEV" | grep -q "Linux" || { echo "$DEV is not the Linux partition - stopping"; exit 1; }

dfs() { "$DEBUGFS" -R "$1" "$DEV" 2>/dev/null; }

find_ports() {
  PORTS=""
  for p in /games-internal/roms/ports /roms/ports /ports; do
    dfs "ls $p" | grep -q grainbrick-beta2 && { PORTS=$p; return 0; }
  done
  return 1
}
