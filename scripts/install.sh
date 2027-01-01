#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$EUID" -ne 0 ]]; then
  echo "Jalankan: sudo bash install.sh" >&2
  exit 1
fi

BASE_URL="https://raw.githubusercontent.com/lordrayden19/DMR-Database/main"
BIN="/usr/local/sbin"
ETC="/usr/local/etc"
PRIVATE="$ETC/private-dmr"
DROPIN="/etc/systemd/system/wpsd-hostfile-update.service.d"
FILES=(wpsd-private-db-merge wpsd-hostfile-post-update update-private-db.sh backup.sh wpsd-dmr-update wpsd-dmr-status)

command -v curl >/dev/null || { echo "curl belum terpasang" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 belum terpasang" >&2; exit 1; }
command -v systemctl >/dev/null || { echo "systemd tidak ditemukan" >&2; exit 1; }
systemctl cat wpsd-hostfile-update.service >/dev/null 2>&1 || {
  echo "Unit wpsd-hostfile-update.service tidak ditemukan. Batal." >&2
  exit 1
}

mkdir -p "$BIN" "$PRIVATE/backup" "$PRIVATE/recovery" "$DROPIN"
TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

echo "Mengunduh script integrasi terbaru dari GitHub..."
for name in "${FILES[@]}"; do
  curl --fail --location --silent --show-error "$BASE_URL/scripts/$name" -o "$TMPDIR/$name"
  [[ -s "$TMPDIR/$name" ]] || { echo "File kosong: $name" >&2; exit 1; }
done
python3 -m py_compile "$TMPDIR/wpsd-private-db-merge" "$TMPDIR/wpsd-hostfile-post-update" "$TMPDIR/wpsd-dmr-status"

# Unduh database pribadi bila belum tersedia. File lama tidak ditimpa.
if [[ ! -s "$PRIVATE/private.csv" ]]; then
  echo "Mengunduh database pribadi..."
  curl --fail --location --silent --show-error \
    "https://raw.githubusercontent.com/lordrayden19/DMR-Database/main/user%20wpsd.csv" \
    -o "$TMPDIR/private.csv"
  python3 - "$TMPDIR/private.csv" <<'PY'
import csv, sys
expected = ["RADIO_ID","CALLSIGN","FIRST_NAME","LAST_NAME","CITY","STATE","COUNTRY"]
seen = set()
with open(sys.argv[1], newline="", encoding="utf-8-sig") as stream:
    reader = csv.DictReader(stream)
    if reader.fieldnames != expected:
        raise SystemExit("Header CSV pribadi tidak sesuai")
    for row in reader:
        rid = (row.get("RADIO_ID") or "").strip()
        if not rid.isdigit() or rid in seen:
            raise SystemExit(f"RADIO_ID tidak valid/duplikat: {rid}")
        seen.add(rid)
if not seen:
    raise SystemExit("Database pribadi kosong")
print(f"CSV pribadi valid: {len(seen)} data")
PY
  install -m 0644 "$TMPDIR/private.csv" "$PRIVATE/private.csv"
fi

# Pulihkan database resmi murni dari cache WPSD jika belum tersedia.
if [[ ! -s "$PRIVATE/radioid-original.csv" ]]; then
  CACHE="$ETC/.hostfiles-cache/wpsd-hostfiles.tar.bz2"
  if [[ -f "$CACHE" ]]; then
    echo "Memulihkan database resmi murni dari cache WPSD..."
    python3 - "$CACHE" "$PRIVATE/radioid-original.csv" <<'PY'
import bz2, csv, os, sys, tarfile, tempfile
archive_path, destination = sys.argv[1], sys.argv[2]
header = ["RADIO_ID", "CALLSIGN", "FIRST_NAME", "LAST_NAME", "CITY", "STATE", "COUNTRY"]
with tarfile.open(archive_path, "r:bz2") as archive:
    candidates = [m for m in archive.getmembers() if m.isfile() and os.path.basename(m.name) == "user.csv.bz2"]
    if not candidates:
        raise SystemExit("Cache tidak berisi user.csv.bz2")
    source = archive.extractfile(candidates[0])
    if source is None:
        raise SystemExit("Tidak dapat membaca user.csv.bz2 dari cache")
    raw = bz2.decompress(source.read()).decode("utf-8-sig")
rows = list(csv.reader(raw.splitlines()))
if not rows or rows[0] != header:
    raise SystemExit("Header cache database resmi tidak sesuai")
seen = set()
for number, row in enumerate(rows[1:], start=2):
    if len(row) != 7 or not row[0].strip().isdigit():
        raise SystemExit(f"Baris cache tidak valid: {number}")
    rid = row[0].strip()
    if rid in seen:
        raise SystemExit(f"RADIO_ID duplikat dalam cache: {rid}")
    seen.add(rid)
if not seen:
    raise SystemExit("Database resmi dalam cache kosong")
directory = os.path.dirname(destination)
fd, temp_path = tempfile.mkstemp(prefix=".radioid-recovery-", dir=directory)
try:
    with os.fdopen(fd, "w", newline="", encoding="utf-8") as output:
        csv.writer(output).writerows(rows)
        output.flush()
        os.fsync(output.fileno())
    os.chmod(temp_path, 0o644)
    os.replace(temp_path, destination)
except Exception:
    if os.path.exists(temp_path):
        os.unlink(temp_path)
    raise
print(f"Pemulihan database resmi berhasil: {len(seen)} data.")
PY
  else
    echo "PERHATIAN: cache WPSD tidak ditemukan."
    echo "Pulihkan database resmi murni ke $PRIVATE/radioid-original.csv sebelum merge."
  fi
fi

# Unduh DMRIds.dat dan pasang di kedua lokasi yang digunakan WPSD.
echo "Mengunduh DMRIds.dat..."
curl --fail --location --silent --show-error \
  "$BASE_URL/DMRIds.dat" -o "$TMPDIR/DMRIds_custom.dat"
[[ -s "$TMPDIR/DMRIds_custom.dat" ]] || { echo "DMRIds.dat kosong atau gagal diunduh" >&2; exit 1; }
install -m 0644 "$TMPDIR/DMRIds_custom.dat" /root/DMRIds_custom.dat
install -m 0644 "$TMPDIR/DMRIds_custom.dat" "$ETC/DMRIds_custom.dat"

# Pasang script setelah semua unduhan dan validasi awal selesai.
for name in "${FILES[@]}"; do
  install -m 0755 "$TMPDIR/$name" "$BIN/$name"
done

cat > "$DROPIN/override.conf" <<'EOF'
[Service]
ExecStartPost=/usr/local/sbin/wpsd-hostfile-post-update
EOF

# Tandai marker awal agar user.csv aktif yang sudah tergabung tidak dianggap sumber resmi.
if [[ -f "$ETC/.hostfiles-up" && ! -f "$PRIVATE/last-hostfile-update" ]]; then
  python3 - "$ETC/.hostfiles-up" "$PRIVATE/last-hostfile-update" <<'PY'
import os, sys
with open(sys.argv[2], "w", encoding="ascii") as stream:
    stream.write(str(os.stat(sys.argv[1]).st_mtime_ns))
PY
fi

systemctl daemon-reload
echo "Integrasi systemd dipasang."

# Merge otomatis hanya jika kedua sumber sudah tersedia; script merge memvalidasi keduanya.
if [[ -s "$PRIVATE/radioid-original.csv" && -s "$PRIVATE/private.csv" ]]; then
  echo "Menjalankan validasi dan penggabungan database pertama..."
  "$BIN/wpsd-private-db-merge"
else
  echo "MERGE DILEWATI: database resmi murni atau database pribadi belum tersedia."
  echo "Lengkapi sumber database, lalu jalankan: sudo wpsd-private-db-merge"
fi

echo
echo "INSTALASI SELESAI"
echo "Periksa status : sudo wpsd-dmr-status"
echo "Update script  : sudo wpsd-dmr-update"
echo "Update database: sudo update-private-db.sh"
echo "Backup         : sudo backup.sh"
echo "Timer WPSD     : sudo systemctl status wpsd-hostfile-update.timer --no-pager"
