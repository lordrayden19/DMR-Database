Folder untuk menyimpan data DMR IDs dari beberapa server:
- K2PI
- KRAP DMR
- KOPDARMOBILE
- TombolPTT

Silakan dipergunakan dengan bijak.

---

# WPSD DMR Database — RadioID.net + Database Pribadi

Dokumentasi dan script untuk menggabungkan database resmi RadioID.net yang dikelola WPSD dengan database pribadi dari repositori ini.

## Script siap klik

| File | Kegunaan |
|---|---|
| [install.sh](scripts/install.sh) | Memasang script dan integrasi systemd |
| [wpsd-private-db-merge](scripts/wpsd-private-db-merge) | Menggabungkan database resmi dan pribadi |
| [wpsd-hostfile-post-update](scripts/wpsd-hostfile-post-update) | Post-update setelah updater WPSD |
| [update-private-db.sh](scripts/update-private-db.sh) | Memperbarui database pribadi secara manual |
| [backup.sh](scripts/backup.sh) | Membuat backup database |
| [user wpsd.csv](user%20wpsd.csv) | Sumber database pribadi |
| [Petunjuk lengkap](petunjuk_user_wpsd.txt) | Panduan instalasi dan pemeriksaan |

## Instalasi awal

Unduh installer dan jalankan:

```bash
curl -fsSL https://raw.githubusercontent.com/lordrayden19/DMR-Database/main/scripts/install.sh -o install.sh
sudo bash install.sh
```

**Penting:** installer mencoba memulihkan database resmi murni dari cache `/usr/local/etc/.hostfiles-cache/wpsd-hostfiles.tar.bz2` bila tersedia. Jika cache tidak ada, pulihkan file resmi secara manual ke `/usr/local/etc/private-dmr/radioid-original.csv`. Jangan memakai `user.csv` yang sudah berisi hasil gabungan sebagai backup resmi.

Setelah backup resmi murni tersedia:

```bash
sudo /usr/local/sbin/wpsd-private-db-merge
```

## Operasional

Perbarui database pribadi:

```bash
sudo /usr/local/sbin/update-private-db.sh
```

Buat backup:

```bash
sudo /usr/local/sbin/backup.sh
```

## Mekanisme

- Kunci pencocokan: `RADIO_ID`.
- Data pribadi menang jika ID sama.
- Data resmi yang tidak bentrok tetap dipertahankan.
- File input mempunyai header tujuh kolom.
- Post-update menerima file WPSD tanpa header maupun dengan header.
- Output `/usr/local/etc/user.csv`: tujuh kolom, tanpa header, urut numerik.
- Penulisan file output dilakukan secara atomik dan versi aktif sebelumnya dicadangkan.

## Batasan

Post-update menggunakan perubahan mtime `/usr/local/etc/.hostfiles-up` sebagai penanda pembaruan. Rebuild paksa dari cache WPSD yang tidak mengubah marker mungkin tidak terdeteksi. Uji pembaruan resmi nyata pada satu perangkat sebelum memasang pada perangkat lain.
