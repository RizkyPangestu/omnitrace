# OmniTrace

Aplikasi web pengajuan investigasi berbasis sumber publik. Halaman HTML/CSS mengikuti prototipe OMNITRACE BIFEST. PHP menangani formulir, autentikasi, dan otorisasi per kasus, dengan MySQL dan InnoDB untuk penyimpanan. `index.php` di folder utama menangani permintaan, `views/` berisi template HTML, dan `static/` berisi CSS.

## Siapkan database MySQL

Gunakan PHP 8.2 atau lebih baru dengan `pdo_mysql` dan dukungan Argon2id, serta MySQL 8.0.16+ atau MariaDB 10.4+ untuk XAMPP. Mulai layanan MySQL di XAMPP, lalu jalankan perintah ini di phpMyAdmin atau klien MySQL dengan akun administrator.

```sql
CREATE DATABASE IF NOT EXISTS omnitrace CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
```

Konfigurasi bawaan mengikuti XAMPP lokal. Jika akun MySQL kamu memakai kata sandi atau pengaturan lain, isi variabel environment yang sesuai di terminal sebelum menjalankan aplikasi.

| Variabel | Nilai bawaan |
| --- | --- |
| `OMNITRACE_DB_HOST` | `localhost` |
| `OMNITRACE_DB_PORT` | `3306` |
| `OMNITRACE_DB_NAME` | `omnitrace` |
| `OMNITRACE_DB_USER` | `root` |
| `OMNITRACE_DB_PASSWORD` | Kosong (`''`) |
| `OMNITRACE_DB_SSL_CA` | Opsional. Path sertifikat CA untuk koneksi MySQL yang memakai TLS dan verifikasi server |

## Jalankan untuk demo lokal

Dari folder proyek, jalankan setup. Di Linux dan macOS, PHP biasanya memakai socket MySQL untuk host `localhost`. Jika server lokal menerima koneksi lewat TCP pada port khusus, atur `OMNITRACE_DB_HOST=127.0.0.1` dan isi `OMNITRACE_DB_PORT`.

```bash
php -r 'var_dump(PDO::getAvailableDrivers(), password_algos());'
php bin/omnitrace.php init-db
php bin/omnitrace.php create-staff admin admin@example.org "Demo Admin"
php bin/omnitrace.php create-staff analyst analyst@example.org "Demo Analyst"
php -d post_max_size=3M -d upload_max_filesize=2M -S 127.0.0.1:5000 -t static dev-router.php
```

`init-db` membuat tabel dari [schema.sql](schema.sql) di database yang telah dibuat. Kalau kamu mengimpor `schema.sql` langsung lewat tab **Import** pada database `omnitrace` di phpMyAdmin, kamu bisa lanjut ke pembuatan akun staf.

### Windows dengan XAMPP

Dari PowerShell, gunakan PHP XAMPP. Sesuaikan path sesuai instalasi dan aktifkan ekstensi `pdo_mysql` di `php.ini` CLI jika perlu.

```powershell
$php = "C:\xampp\php\php.exe"
& $php -r 'var_dump(PDO::getAvailableDrivers(), password_algos());'
& $php bin/omnitrace.php init-db
$admin = Get-Credential -UserName "admin@example.org" -Message "Tentukan password akun admin OmniTrace"
$admin.GetNetworkCredential().Password | & $php bin/omnitrace.php create-staff admin admin@example.org "Demo Admin" --password-stdin
$analyst = Get-Credential -UserName "analyst@example.org" -Message "Tentukan password akun analis OmniTrace"
$analyst.GetNetworkCredential().Password | & $php bin/omnitrace.php create-staff analyst analyst@example.org "Demo Analyst" --password-stdin
```

Setelah database siap, letakkan folder proyek di `C:\xampp\htdocs\omnitrace` dengan `index.php` dan `.htaccess` langsung di dalamnya. Nyalakan Apache dan MySQL di XAMPP, lalu buka [OmniTrace di Apache](http://localhost/omnitrace/). Apache memerlukan `mod_rewrite` dan `AllowOverride All` untuk folder proyek.

Jika memakai server PHP bawaan, simpan folder proyek di luar `htdocs`, lalu jalankan perintah ini dari CMD atau PowerShell di folder proyek.

```bat
.\bin\start-local.cmd
```

Peluncur menjalankan server PHP lokal di `127.0.0.1:5000`. Biarkan jendela terminal terbuka selama memakai aplikasi.

Buka [OmniTrace di server PHP](http://127.0.0.1:5000/) lewat HTTP. Buat akun klien melalui **Create an account**. Gunakan profil browser terpisah atau logout sebelum berpindah peran.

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

PHP memeriksa host dan IP koneksi sebelum membuka sesi. Pada Apache, `.htaccess` membatasi akses ke komputer lokal dan meneruskan rute ke `index.php`. Apache hanya melayani `index.php` dan CSS yang terdaftar langsung. Pada server PHP bawaan, `static/` menjadi dokumen root dan `dev-router.php` meneruskan rute ke `index.php`.

PHP menyimpan sesi di direktori privat OmniTrace di dalam folder sementara sistem. `OMNITRACE_DATA_DIR` dapat mengarah ke lokasi privat lain di luar dokumen root. Akun database untuk menjalankan aplikasi memerlukan hak `SELECT`, `INSERT`, `UPDATE`, dan `DELETE`.

Aplikasi menyimpan URL sumber sebagai teks dan memeriksa batas ukuran, tipe berkas, serta awalan berkas lampiran. Gunakan data fiktif untuk demo dan pertukaran kode.

## Laporan tugas

- [Dokumentasi OmniTrace](Laporan/01-Dokumentasi-OmniTrace.docx)
- [Panduan fungsi dan lokasi kode](Laporan/Panduan-Fungsi-OmniTrace.md)
- [Draf code review kelompok pasangan](Laporan/02-Draf-Code-Review-Kelompok-Pasangan.docx). Temuan dan bukti per temuan membutuhkan source code kelompok pasangan.
