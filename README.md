# WPSD DMR Database — RadioID.net + Database Pribadi

Integrasi database DMR untuk WPSD. Menggabungkan database resmi RadioID.net yang diperbarui oleh WPSD dengan database pribadi dari repository ini.

## Instalasi mandiri (satu kali copy-paste)

Jalankan di terminal SSH WPSD:

```bash
curl -fsSL https://raw.githubusercontent.com/lordrayden19/DMR-Database/main/scripts/install.sh | sudo bash
```

Installer akan:
1. Memastikan perangkat memiliki WPSD hostfile service, curl, Python 3, dan systemd.
2. Mengunduh script integrasi terbaru dari GitHub.
3. Mengunduh dan memvalidasi database pribadi jika belum ada.
4. Memulihkan database resmi murni dari cache WPSD jika belum ada.
5. Memasang integrasi systemd `ExecStartPost`.
6. Membuat penanda awal agar database aktif gabungan tidak dianggap database resmi.
7. Memvalidasi dan menjalankan merge pertama secara otomatis.
8. Menampilkan perintah operasional berikutnya.

Installer tidak menimpa file database resmi murni atau database pribadi yang sudah ada. Jika cache resmi tidak tersedia, installer tidak akan mengarang sumber resmi; pulihkan file resmi murni secara manual sebelum menjalankan merge.

## Perintah sehari-hari

| Kebutuhan | Perintah |
|---|---|
| Periksa status integrasi | `sudo wpsd-dmr-status` |
| Perbarui script integrasi dari GitHub dan jalankan merge | `sudo wpsd-dmr-update` |
| Ambil database pribadi terbaru dari GitHub dan merge | `sudo update-private-db.sh` |
| Backup database | `sudo backup.sh` |

**Perbedaan update:** `wpsd-dmr-update` memperbarui script integrasi. `update-private-db.sh` mengambil data terbaru dari `user wpsd.csv`. Pembaruan database pribadi tetap manual sesuai perintah operator.

## Mekanisme database

- Kunci pencocokan: `RADIO_ID`.
- Data pribadi menang jika RADIO_ID sama.
- Data resmi yang tidak bentrok tetap dipertahankan.
- Input resmi dan pribadi menggunakan tujuh kolom.
- Output aktif `/usr/local/etc/user.csv`: tujuh kolom tanpa header, urut numerik.
- Penulisan output dilakukan secara atomik.
- Database aktif lama dicadangkan sebelum diganti.

## Pembaruan resmi otomatis WPSD

Installer memasang systemd drop-in:

```ini
[Service]
ExecStartPost=/usr/local/sbin/wpsd-hostfile-post-update
```

Setelah updater WPSD selesai dan marker `/usr/local/etc/.hostfiles-up` berubah, post-update memvalidasi hasil resmi WPSD, menyimpan snapshot resmi murni, lalu menjalankan merge dengan database pribadi. Jika marker tidak berubah, merge dilewati.

## File penting

- `/usr/local/etc/user.csv` — database aktif gabungan.
- `/usr/local/etc/stripped.csv` — symlink ke `user.csv`.
- `/usr/local/etc/private-dmr/private.csv` — database pribadi.
- `/usr/local/etc/private-dmr/radioid-original.csv` — snapshot resmi murni.
- `/usr/local/etc/private-dmr/backup/` — backup bertanggal.

## Script di repository

- [install.sh](scripts/install.sh)
- [wpsd-dmr-update](scripts/wpsd-dmr-update)
- [wpsd-dmr-status](scripts/wpsd-dmr-status)
- [wpsd-private-db-merge](scripts/wpsd-private-db-merge)
- [wpsd-hostfile-post-update](scripts/wpsd-hostfile-post-update)
- [update-private-db.sh](scripts/update-private-db.sh)
- [backup.sh](scripts/backup.sh)
- [Database pribadi user wpsd.csv](user%20wpsd.csv)
- [Panduan lengkap](petunjuk_user_wpsd.txt)

## Pemeriksaan dan batasan

Jalankan `sudo wpsd-dmr-status` untuk melihat jumlah data, validitas baris, symlink, dan status systemd.

Jangan mengedit script inti `/usr/local/sbin/wpsd-hostfile-update`. Mekanisme post-update menggunakan perubahan mtime marker `.hostfiles-up`; rebuild paksa dari cache WPSD yang tidak mengubah marker mungkin tidak terdeteksi. Karena itu, pengujian pembaruan resmi nyata tetap diperlukan pada satu perangkat sebelum menganggap alur otomatis sepenuhnya teruji atau memasangnya pada perangkat lain.

Gunakan dengan bijak.