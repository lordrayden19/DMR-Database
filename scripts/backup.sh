#!/usr/bin/env bash
set -Eeuo pipefail
if [[ "$EUID" -ne 0 ]]; then
  echo "Jalankan: sudo $0" >&2
  exit 1
fi
BASE="/usr/local/etc"
DIR="$BASE/private-dmr/backup"
STAMP="$(date +%Y%m%d-%H%M%S)"
mkdir -p "$DIR"
backup_one() {
  local source="$1" name="$2"
  if [[ -f "$source" ]]; then
    cp -a "$source" "$DIR/${name}.$STAMP.csv"
    echo "Backup: $DIR/${name}.$STAMP.csv"
  else
    echo "Lewati (tidak ditemukan): $source"
  fi
}
backup_one "$BASE/user.csv" "user-active"
backup_one "$BASE/private-dmr/private.csv" "private"
backup_one "$BASE/private-dmr/radioid-original.csv" "radioid-original"
