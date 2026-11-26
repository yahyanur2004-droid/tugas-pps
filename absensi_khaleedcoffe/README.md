# absensi_khaleedcoffe

A new Flutter project.

## Menyiapkan database MySQL secara manual

Berkas [database_mysql.sql](database_mysql.sql) menyediakan rancangan awal
struktur database untuk fitur aplikasi. Berkas ini tidak mengisi data dan tidak
menghubungkan aplikasi ke database secara otomatis.

1. Jalankan MySQL di XAMPP, lalu buka phpMyAdmin.
2. Pilih database `khaleed_coffe`. Pastikan database kosong; jika sudah berisi
   tabel, buat cadangan dan periksa konflik nama tabel sebelum melanjutkan.
3. Pilih **Import**, pilih `database_mysql.sql`, lalu jalankan impor.
4. Periksa apakah tabel berikut sudah muncul:
   - `cabang`: nama dan lokasi cabang serta radius absensi dalam meter.
   - `pegawai`: identitas dan informasi pekerjaan.
   - `akun`: username, hash kata sandi, dan peran admin atau pegawai.
   - `giliran_kerja` dan `jadwal_kerja`: jam giliran dan jadwal per pegawai.
   - `absensi`: riwayat hadir, terlambat, atau izin.
   - `jatah_cuti` dan `pengajuan_izin`: jatah tahunan dan pengajuan izin.
   - `pengajuan_perubahan_jadwal`: permintaan perubahan giliran dan keputusannya.
   - `surat_peringatan`: informasi dan lokasi dokumen surat.

Untuk mengisi data awal melalui tab **Insert** di phpMyAdmin, masukkan cabang
terlebih dahulu, kemudian pegawai, giliran kerja, jadwal, dan jatah cuti.
Kolom `id` dibuat otomatis; kolom yang berakhiran `_id` merujuk ke ID tabel
terkait. Untuk hari libur, kosongkan `giliran_kerja_id` pada jadwal. Giliran
yang jam selesainya lebih awal dari jam mulainya melewati tengah malam.
Status pengajuan baru secara default adalah `Menunggu`.

Jangan masukkan kata sandi biasa ke `akun.password_hash`: akun perlu dibuat
melalui backend yang melakukan hashing kata sandi dengan aman. `lampiran_path`
dan `dokumen_path` hanya menyimpan referensi file; file harus disimpan dan
dilindungi oleh backend. Sisa cuti memerlukan aturan perhitungan hari dan
persetujuan yang diterapkan backend. Waktu absensi memerlukan kesepakatan zona
waktu saat backend dibuat.

## Backend PHP dan Flutter untuk pengembangan lokal

**Belum siap produksi.** Backend ini belum memiliki pembatasan percobaan login
dan HTTPS belum dikonfigurasi di server. Gunakan
hanya data uji pada komputer dan jaringan tepercaya. Jangan gunakan akun MySQL
`root` untuk produksi. Pemindaian kamera hanya mendeteksi satu wajah dan tidak
memverifikasi identitas atau keaslian wajah.

### Absensi dan lokasi

Isi `latitude`, `longitude`, dan radius pada tabel `cabang`, lalu kaitkan
pegawai dengan cabangnya. Cabang jadwal hari ini digunakan jika ada; jika
tidak, digunakan cabang pegawai. Radius di pengaturan admin berlaku untuk
cabang terkait (100 meter jika belum diisi). Absensi masuk disimpan di tabel
`absensi`, dan absensi berikutnya mengisi waktu pulang pada catatan masuk
terakhir yang masih terbuka, termasuk jika melewati tengah malam. Catatan yang
belum ditutup harus dipulangkan sebelum absensi masuk berikutnya. Satu hari
hanya dapat memiliki satu catatan absensi. Jika ada jadwal, masuk setelah jam
mulai ditandai terlambat.

Aplikasi menolak lokasi yang ditandai tiruan dan akurasi lebih buruk dari 50
meter. Server memeriksa lokasi, radius, akurasi, dan waktu lokasi kembali.
Pemeriksaan ini **tidak membuktikan** lokasi asli: aplikasi yang dimodifikasi
dapat memalsukan data yang dikirim. Play Integrity/App Attest dan verifikasi
server belum tersedia. Gunakan hanya untuk pengujian dengan data uji, bukan
sebagai sistem anti-kecurangan yang kuat. HTTPS wajib untuk aplikasi release;
HTTP lokal hanya untuk pengujian debug pada jaringan tepercaya.

### HTTPS untuk Android

APK release memerlukan `API_URL` HTTPS dengan sertifikat yang dipercaya Android.
Siapkan hosting atau server HTTPS dengan sertifikat yang valid dan arahkan URL
langsung ke `api.php`, tanpa pengalihan. Jangan mengekspos file SQL, konfigurasi,
skrip administrasi, atau direktori database kepada publik. Jangan menggunakan
server pengembangan `php -S` untuk produksi. Simpan kredensial database di
lingkungan server, bukan di APK. Pastikan sambungan dari proxy ke PHP juga aman.

Setelah server tersedia, dari folder proyek jalankan:

```powershell
flutter build apk --release --dart-define=API_URL=https://DOMAIN_ANDA/api.php
```

Ganti `DOMAIN_ANDA` dan path dengan alamat API yang sebenarnya. Android release
menolak HTTP; Android debug masih mengizinkannya untuk pengujian lokal.
Aplikasi tidak mengikuti pengalihan API untuk mencegah pengiriman sesi ke
alamat lain. Build release saat ini masih menggunakan kunci debug; konfigurasikan
kunci penandatanganan release sendiri sebelum mendistribusikan aplikasi.
HTTPS melindungi komunikasi, tetapi tidak membuktikan keaslian lokasi GPS.

#### Uji coba Render Free

`Dockerfile` dan `render.yaml` menyiapkan backend PHP untuk Render. Direktori
publik hanya menyediakan `api.php` dan `health.txt`; file database, migrasi,
dan skrip pembuatan akun tidak disajikan oleh web server. Status `health.txt`
hanya menunjukkan web server berjalan, bukan bahwa database terhubung.

Render Free cocok untuk **data uji**, bukan absensi produksi. Layanan tidur
setelah 15 menit tidak aktif dan dapat memerlukan sekitar satu menit untuk
bangun; batas waktu aplikasi 15 detik dapat menyebabkan permintaan pertama
gagal. Koneksi SMTP keluar pada port 25, 465, dan 587 diblokir pada paket
gratis, sehingga pengiriman OTP menggunakan SMTP saat ini tidak berfungsi.
Periksa batas layanan di https://render.com/docs/free.

MySQL XAMPP dengan host `127.0.0.1` berada di laptop, bukan di server Render.
Jangan membuka MySQL laptop ke internet untuk pengujian ini. Render tidak
menyediakan MySQL gratis bawaan: siapkan MySQL daring terpisah, impor skema
dan migrasi yang diperlukan, dan gunakan akun database terbatas. Untuk data
nyata, koneksi database harus berada di jaringan privat atau menggunakan TLS
dengan verifikasi sertifikat; konfigurasi tersebut belum disiapkan di proyek.

Setelah repository dan database uji tersedia:

1. Buat layanan Docker pada Render menggunakan repository proyek. Render dapat
   membaca `render.yaml` sebagai Blueprint; pilih paket Free. Jika proyek ada
   di subdirektori repository, atur Root Directory ke folder proyek saat
   membuat layanan Docker.
2. Atur `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER` dan `DB_PASSWORD` sebagai
   environment variable di dashboard Render. Jangan memasukkan kredensial ke
   repository atau chat. Jika password database uji benar-benar kosong, gunakan
   `DB_PASSWORD_EMPTY=1` tanpa mengatur `DB_PASSWORD`.
3. Setelah deploy, periksa `https://NAMA-LAYANAN.onrender.com/health.txt` dan
   pastikan API berhasil terhubung ke database. Render menyediakan HTTPS pada
   alamat layanan; URL API adalah
   `https://NAMA-LAYANAN.onrender.com/api.php`.
4. Build APK dengan URL API sebenarnya seperti contoh di atas. Jangan gunakan
   kunci debug untuk distribusi.

### Menjalankan secara lokal

1. Pastikan `database_mysql.sql` sudah diimpor **sekali** ke database
   `khaleed_coffe`. Impor juga [backend/migration_sessions.sql](backend/migration_sessions.sql)
   sekali melalui phpMyAdmin untuk membuat tabel sesi login. Jangan impor ulang
   apabila tabel `sesi_akun` sudah ada.
2. Pada tab **Insert** tabel `pegawai`, buat setidaknya satu pegawai uji dan
   catat nilai `id` yang dibuat. Isi `nomor_pegawai` dan `nama`; kolom lain
   yang boleh kosong dapat diabaikan.
3. Buka PowerShell **di komputer Anda sendiri**, di folder proyek
   `absensi_khaleedcoffe`, lalu atur koneksi untuk sesi terminal tersebut:

   ```powershell
   $env:DB_HOST = '127.0.0.1'
   $env:DB_PORT = '3306'
   $env:DB_NAME = 'khaleed_coffe'
   $env:DB_USER = 'root'
   ```

   Jika MySQL memiliki kata sandi, jalankan:

   ```powershell
   $secret = Read-Host 'Kata sandi MySQL' -AsSecureString
   $env:DB_PASSWORD = (New-Object System.Management.Automation.PSCredential('db', $secret)).GetNetworkCredential().Password
   ```

   Jika kata sandi MySQL memang kosong, jalankan `$env:DB_PASSWORD_EMPTY = '1'`
   sebagai gantinya. Jangan gunakan kata sandi kosong untuk produksi.

   Jangan mengirim kata sandi di chat atau menyimpannya di kode. Variabel ini
   hanya berlaku di terminal tersebut.
4. Di terminal yang sama, buat administrator pertama:

   ```powershell
   & 'C:\xampp\php\php.exe' backend\buat_admin.php
   ```

   Masukkan ID pegawai, username, dan kata sandi minimal 12 karakter. Kata
   sandi akun akan terlihat saat diketik; gunakan terminal pribadi. Untuk
   membuat akun pegawai lainnya, tambahkan data pegawai melalui phpMyAdmin,
   kemudian jalankan:

   ```powershell
   & 'C:\xampp\php\php.exe' backend\buat_akun_pegawai.php
   ```

5. Tetap di terminal yang sama, jalankan backend lokal:

   ```powershell
   & 'C:\xampp\php\php.exe' -S 127.0.0.1:8080 -t backend
   ```

   Biarkan terminal ini terbuka. Jangan menaruh folder backend di lokasi yang
   dapat diakses publik atau menggunakan server pengembangan PHP untuk produksi.
6. Di terminal lain, jalankan aplikasi Windows dari folder proyek:

   ```powershell
   flutter pub get
   flutter run -d windows --dart-define=API_URL=http://127.0.0.1:8080/api.php
   ```

   Masuk dengan akun yang dibuat pada langkah 4. Untuk emulator Android,
   gunakan `--dart-define=API_URL=http://10.0.2.2:8080/api.php` sebagai ganti
   alamat Windows. HTTP hanya diperbolehkan pada build debug Android; aplikasi
   release memerlukan URL HTTPS. Pengujian ponsel fisik dan produksi memerlukan
   server HTTPS yang dapat diakses perangkat.

Aplikasi membaca profil, jadwal, riwayat absensi, pengajuan, dan peringatan
dari API. Pengajuan izin dan perubahan jadwal tersimpan melalui API; status
awalnya `Menunggu`. Giliran dan jadwal perlu diisi melalui phpMyAdmin terlebih
dahulu. Lampiran belum diimplementasikan. Status pengajuan
belum otomatis mengubah jadwal. Sesi login hanya disimpan dalam memori aplikasi
dan berlaku maksimal 12 jam.

Jika login gagal karena koneksi, pastikan MySQL dan backend aktif, tabel sesi
diimpor, serta `API_URL` sesuai perangkat. Lihat pesan di terminal backend jika
terjadi kesalahan server; jangan membagikan kata sandi atau isi data pegawai.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
