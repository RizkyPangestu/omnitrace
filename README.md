# OmniTrace

Aplikasi web pengajuan investigasi berbasis sumber publik. Halaman HTML/CSS mengikuti prototipe OMNITRACE BIFEST. PHP menangani formulir, autentikasi, dan otorisasi per kasus, dengan MySQL dan InnoDB untuk penyimpanan. Folder `views/` berisi template HTML. Dokumen root server adalah `public/`.

## Siapkan database MySQL

Gunakan PHP 8.2 atau lebih baru dengan `pdo_mysql` dan dukungan Argon2id, serta MySQL 8.0.16+ atau MariaDB 10.4+ untuk XAMPP. Mulai layanan MySQL di XAMPP, lalu jalankan perintah SQL berikut di phpMyAdmin atau klien MySQL dengan akun administrator. Ganti contoh kata sandi sebelum menjalankan SQL.

```sql
CREATE DATABASE omnitrace CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
CREATE USER 'omnitrace'@'127.0.0.1' IDENTIFIED BY 'GANTI_DENGAN_PASSWORD_KAMU';
GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, REFERENCES
ON omnitrace.* TO 'omnitrace'@'127.0.0.1';
```

PHP membaca konfigurasi dari environment. Isi nama database, user, dan port sesuai instalasi bila berbeda dari nilai bawaan.

| Variabel | Nilai bawaan |
| --- | --- |
| `OMNITRACE_DB_HOST` | `127.0.0.1` |
| `OMNITRACE_DB_PORT` | `3306` |
| `OMNITRACE_DB_NAME` | `omnitrace` |
| `OMNITRACE_DB_USER` | `omnitrace` |
| `OMNITRACE_DB_PASSWORD` | Kata sandi akun database yang kamu buat |
| `OMNITRACE_DB_SSL_CA` | Opsional. Path sertifikat CA untuk koneksi MySQL yang memakai TLS dan verifikasi server |

## Jalankan untuk demo lokal

Dari folder proyek, masukkan password MySQL melalui prompt dan jalankan setup.

```bash
php -r 'var_dump(PDO::getAvailableDrivers(), password_algos());'
read -rs -p "Password MySQL: " OMNITRACE_DB_PASSWORD
printf '\n'
export OMNITRACE_DB_PASSWORD
php bin/omnitrace.php init-db
php bin/omnitrace.php create-staff admin admin@example.org "Demo Admin"
php bin/omnitrace.php create-staff analyst analyst@example.org "Demo Analyst"
php -d post_max_size=3M -d upload_max_filesize=2M -S 127.0.0.1:5000 -t public dev-router.php
```

`init-db` membuat tabel dari [schema.sql](schema.sql) di database yang telah dibuat. Kalau kamu mengimpor `schema.sql` langsung lewat tab **Import** pada database `omnitrace` di phpMyAdmin, kamu bisa lanjut ke pembuatan akun staf.

### Windows dengan XAMPP

Simpan folder proyek di luar `xampp/htdocs/`, misalnya `C:\OmniTrace`. Dari PowerShell, gunakan PHP XAMPP. Sesuaikan path sesuai instalasi dan aktifkan ekstensi `pdo_mysql` di `php.ini` CLI jika perlu.

```powershell
$php = "C:\xampp\php\php.exe"
& $php -r 'var_dump(PDO::getAvailableDrivers(), password_algos());'
$db = Get-Credential -UserName "omnitrace" -Message "Masukkan password akun MySQL OmniTrace"
$env:OMNITRACE_DB_USER = $db.UserName
$env:OMNITRACE_DB_PASSWORD = $db.GetNetworkCredential().Password
& $php bin/omnitrace.php init-db
$admin = Get-Credential -UserName "admin@example.org" -Message "Tentukan password akun admin OmniTrace"
$admin.GetNetworkCredential().Password | & $php bin/omnitrace.php create-staff admin admin@example.org "Demo Admin" --password-stdin
$analyst = Get-Credential -UserName "analyst@example.org" -Message "Tentukan password akun analis OmniTrace"
$analyst.GetNetworkCredential().Password | & $php bin/omnitrace.php create-staff analyst analyst@example.org "Demo Analyst" --password-stdin
```

Setelah database siap, jalankan perintah ini dari folder proyek di CMD atau PowerShell yang sudah punya variabel `OMNITRACE_DB_*` untuk database tersebut.

```bat
.\bin\start-local.cmd
```

Peluncur menjalankan server PHP lokal di `127.0.0.1:5000`. Biarkan jendela terminal terbuka selama memakai aplikasi.

Buka [OmniTrace](http://127.0.0.1:5000/) lewat HTTP. Aplikasi menerima permintaan dari komputer yang sama ke alamat loopback. Buat akun klien melalui **Create an account**. Gunakan profil browser terpisah atau logout sebelum berpindah peran. PHP menyimpan file sesi di `var/sessions/`, di luar dokumen root.

## Impor data dari versi sebelumnya

Untuk database yang pernah dipakai di versi SQLite, cadangkan berkas lama lalu isi konfigurasi MySQL untuk database tujuan. Inisialisasi tabel dan impor sebelum membuat akun atau membuka aplikasi. Impor memerlukan `pdo_sqlite` hanya selama perintah ini.

```bash
php bin/omnitrace.php init-db
php bin/omnitrace.php import-sqlite "path/ke/omni.sqlite3"
```

Impor memindahkan akun, kasus, bukti dan lampiran, laporan, serta riwayat ke database MySQL kosong dalam satu transaksi. Akun dengan hash Argon2id bisa masuk memakai kata sandinya. Pengguna masuk ulang dan meminta kode reset baru jika diperlukan. Akun yang masih memiliki hash scrypt dari versi awal perlu reset kata sandi sekali.

## Alur demo

1. Klien masuk, memilih **Request investigation**, mengisi tujuan, mengonfirmasi kewenangan, lalu mengirim brief.
2. Admin memilih **Approve and assign** untuk menugaskan analis. Admin juga dapat menolak dengan alasan.
3. Analis menambahkan catatan bukti dan lampiran jika diperlukan, lalu memilih **Submit for review** pada laporan.
4. Admin meninjau laporan dan memilih **Publish report** atau **Request revision**. Analis dapat memperbaiki dan mengirim ulang laporan.
5. Klien pemilik membuka kasusnya dan mengunduh laporan terbit.

Untuk reset kata sandi, operator memverifikasi pemilik akun lalu menjalankan perintah berikut. Bagikan kode melalui kanal privat. Pengguna memasukkan kode pada **Forgot password?** dalam 15 menit.

```bash
php bin/omnitrace.php issue-reset client@example.org
```

## Batas akses demo lokal

Server demo mendengarkan di `127.0.0.1`. PHP memeriksa host dan IP koneksi sebelum membuka sesi. `public/` harus menjadi dokumen root agar file konfigurasi, template, dan sesi tetap berada di luar direktori yang dilayani web server.

Gunakan `OMNITRACE_DATA_DIR` jika perlu memindahkan file sesi ke direktori privat di luar dokumen root. Akun database untuk menjalankan aplikasi memerlukan hak `SELECT`, `INSERT`, `UPDATE`, dan `DELETE`.

Aplikasi menyimpan URL sumber sebagai teks dan memeriksa batas ukuran, tipe berkas, serta awalan berkas lampiran. Gunakan data fiktif untuk demo dan pertukaran kode.

## Laporan tugas

- [Dokumentasi OmniTrace](Laporan/01-Dokumentasi-OmniTrace.docx)
- [Panduan fungsi dan lokasi kode](Laporan/Panduan-Fungsi-OmniTrace.md)
- [Draf code review kelompok pasangan](Laporan/02-Draf-Code-Review-Kelompok-Pasangan.docx). Temuan dan bukti per temuan membutuhkan source code kelompok pasangan.
