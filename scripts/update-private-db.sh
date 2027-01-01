#!/usr/bin/env bash
set -Eeuo pipefail

URL="https://raw.githubusercontent.com/lordrayden19/DMR-Database/refs/heads/main/user%20wpsd.csv"
DIR="/usr/local/etc/private-dmr"
TARGET="$DIR/private.csv"
MERGE="/usr/local/sbin/wpsd-private-db-merge"

if [[ "$EUID" -ne 0 ]]; then
  echo "Jalankan: sudo $0" >&2
  exit 1
fi
command -v curl >/dev/null || { echo "curl belum terpasang" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 belum terpasang" >&2; exit 1; }
[[ -x "$MERGE" ]] || { echo "Script merge belum terpasang: $MERGE" >&2; exit 1; }
[[ -s "$DIR/radioid-original.csv" ]] || { echo "Backup resmi murni belum tersedia: $DIR/radioid-original.csv" >&2; exit 1; }

mkdir -p "$DIR"
TMP="$(mktemp "$DIR/private.csv.XXXXXX")"
OLD="$(mktemp "$DIR/private-old.XXXXXX")"
HAD_OLD=0
cleanup() { rm -f "$TMP" "$OLD"; }
trap cleanup EXIT

curl --fail --location --silent --show-error "$URL" -o "$TMP"
python3 - "$TMP" <<'PY'
import csv, sys
expected = ["RADIO_ID","CALLSIGN","FIRST_NAME","LAST_NAME","CITY","STATE","COUNTRY"]
seen = set()
with open(sys.argv[1], newline="", encoding="utf-8-sig") as stream:
    reader = csv.DictReader(stream)
    if reader.fieldnames != expected:
        raise SystemExit("Header CSV pribadi tidak sesuai")
    count = 0
    for row in reader:
        rid = (row.get("RADIO_ID") or "").strip()
        if not rid.isdigit() or rid in seen:
            raise SystemExit(f"RADIO_ID tidak valid/duplikat: {rid}")
        seen.add(rid)
        count += 1
if count == 0:
    raise SystemExit("Database pribadi kosong")
print(f"Validasi CSV berhasil: {count} data")
PY

if [[ -f "$TARGET" ]]; then
  cp -a "$TARGET" "$OLD"
  HAD_OLD=1
fi
install -m 0644 "$TMP" "$TARGET"
if ! "$MERGE"; then
  echo "Merge gagal. Mengembalikan database pribadi sebelumnya." >&2
  if [[ "$HAD_OLD" -eq 1 ]]; then
    install -m 0644 "$OLD" "$TARGET"
  else
    rm -f "$TARGET"
  fi
  exit 1
fi
echo "Database pribadi berhasil diperbarui dan digabungkan."
