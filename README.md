# WPSD DMR Database — RadioID.net + Database Pribadi

Integrasi database DMR untuk WPSD. Menggabungkan database resmi RadioID.net yang diperbarui oleh WPSD dengan database pribadi dari repository ini.

## Instalasi perangkat baru (satu kali copy-paste)

Jalankan di terminal SSH WPSD:

```bash
curl -fsSL https://raw.githubusercontent.com/lordrayden19/DMR-Database/main/scripts/install.sh | sudo bash
```

Installer akan:
1. Memeriksa kebutuhan WPSD, curl, Python 3, dan systemd.
2. Mengunduh dan memasang script integrasi terbaru dari GitHub.
3. Mengunduh serta memvalidasi database pribadi jika belum tersedia.
4. Memulihkan database resmi murni dari cache WPSD jika belum tersedia.
5. Mengunduh `DMRIds.dat` dan memasangnya di `/root/DMRIds_custom.dat` serta `/usr/local/etc/DMRIds_custom.dat`.
6. Memasang integrasi systemd `ExecStartPost`.
7. Menjalankan validasi dan merge pertama secara otomatis.

Installer tidak menimpa file database resmi murni atau database pribadi yang sudah ada. File `DMRIds_custom.dat` akan diperbarui dari `DMRIds.dat` di GitHub pada kedua lokasi tujuan.

## Perintah utama sehari-hari

**Untuk memperbarui script integrasi sekaligus mengambil database pribadi terbaru dan menggabungkannya, cukup jalankan satu perintah:**

```bash
sudo wpsd-dmr-update
```

Perintah tersebut akan:
1. Mengunduh versi terbaru seluruh script integrasi dari GitHub.
2. Memvalidasi script dan memasangnya.
3. Memperbarui konfigurasi systemd.
4. Mengambil `user wpsd.csv` terbaru dari repository.
5. Memvalidasi database pribadi.
6. Mengunduh `DMRIds.dat` terbaru dari GitHub dan memasangnya sebagai `/root/DMRIds_custom.dat` serta `/usr/local/etc/DMRIds_custom.dat`.
7. Menggabungkan database pribadi dengan snapshot database resmi WPSD.
8. Menampilkan hasil pembaruan.

Perintah tambahan (opsional):

| Kebutuhan | Perintah |
|---|---|
| Periksa status integrasi | `sudo wpsd-dmr-status` |
| Hanya perbarui database pribadi | `sudo update-private-db.sh` |
| Backup database | `sudo backup.sh` |

## Database DMRIds custom

Pada instalasi baru maupun setiap menjalankan `sudo wpsd-dmr-update`, file `DMRIds.dat` dari repository akan diunduh dan disalin ke dua lokasi berikut:

- `/root/DMRIds_custom.dat`
- `/usr/local/etc/DMRIds_custom.dat`

Kedua file diperbarui dari sumber GitHub yang sama agar isinya konsisten. Tidak perlu menjalankan dua perintah `wget` secara terpisah.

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

Jangan mengedit script inti `/usr/local/sbin/wpsd-hostfile-update`. Mekanisme post-update menggunakan perubahan mtime marker `.hostfiles-up`; rebuild paksa dari cache WPSD yang tidak mengubah marker mungkin tidak terdeteksi. Pengujian pembaruan resmi nyata tetap diperlukan pada satu perangkat sebelum menganggap alur otomatis sepenuhnya teruji.

Gunakan dengan bijak.
