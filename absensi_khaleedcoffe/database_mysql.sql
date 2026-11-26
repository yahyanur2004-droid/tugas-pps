-- Struktur awal database karyawan untuk MySQL/MariaDB di XAMPP.
-- Pilih database khaleed_coffe di phpMyAdmin sebelum mengimpor berkas ini.
-- Tidak ada data contoh, akun, atau kata sandi yang dibuat.
-- Jika tabel dengan nama yang sama sudah ada, hentikan impor dan periksa dahulu.

CREATE TABLE cabang (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nama VARCHAR(100) NOT NULL,
  alamat VARCHAR(255) NULL,
  latitude DECIMAL(10, 7) NULL,
  longitude DECIMAL(10, 7) NULL,
  radius_absensi_meter DECIMAL(8, 2) NULL,
  aktif BOOLEAN NOT NULL DEFAULT TRUE,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pegawai (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nomor_pegawai VARCHAR(50) NOT NULL,
  nama VARCHAR(100) NOT NULL,
  email VARCHAR(100) NULL,
  nomor_telepon VARCHAR(30) NULL,
  posisi VARCHAR(100) NULL,
  cabang_id INT UNSIGNED NULL,
  tanggal_bergabung DATE NULL,
  foto_wajah MEDIUMBLOB NULL,
  aktif BOOLEAN NOT NULL DEFAULT TRUE,
  dibuat_pada DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_pegawai_nomor (nomor_pegawai),
  UNIQUE KEY uq_pegawai_email (email),
  CONSTRAINT fk_pegawai_cabang FOREIGN KEY (cabang_id) REFERENCES cabang (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE akun (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pegawai_id INT UNSIGNED NOT NULL,
  username VARCHAR(100) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  peran ENUM('admin', 'pegawai') NOT NULL DEFAULT 'pegawai',
  aktif BOOLEAN NOT NULL DEFAULT TRUE,
  dibuat_pada DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_akun_pegawai (pegawai_id),
  UNIQUE KEY uq_akun_username (username),
  CONSTRAINT fk_akun_pegawai FOREIGN KEY (pegawai_id) REFERENCES pegawai (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE giliran_kerja (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nama VARCHAR(100) NOT NULL,
  jam_mulai TIME NOT NULL,
  jam_selesai TIME NOT NULL,
  aktif BOOLEAN NOT NULL DEFAULT TRUE,
  PRIMARY KEY (id),
  UNIQUE KEY uq_giliran_nama (nama)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Giliran dan cabang boleh kosong untuk hari libur.
-- Jam selesai yang lebih awal dari jam mulai berarti giliran melewati tengah malam.
CREATE TABLE jadwal_kerja (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pegawai_id INT UNSIGNED NOT NULL,
  tanggal DATE NOT NULL,
  giliran_kerja_id INT UNSIGNED NULL,
  cabang_id INT UNSIGNED NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_jadwal_pegawai_tanggal (pegawai_id, tanggal),
  CONSTRAINT fk_jadwal_pegawai FOREIGN KEY (pegawai_id) REFERENCES pegawai (id),
  CONSTRAINT fk_jadwal_giliran FOREIGN KEY (giliran_kerja_id) REFERENCES giliran_kerja (id),
  CONSTRAINT fk_jadwal_cabang FOREIGN KEY (cabang_id) REFERENCES cabang (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE absensi (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pegawai_id INT UNSIGNED NOT NULL,
  tanggal DATE NOT NULL,
  jadwal_kerja_id INT UNSIGNED NULL,
  cabang_id INT UNSIGNED NULL,
  status ENUM('Hadir', 'Terlambat', 'Izin') NOT NULL,
  waktu_masuk DATETIME NULL,
  waktu_pulang DATETIME NULL,
  latitude_masuk DECIMAL(10, 7) NULL,
  longitude_masuk DECIMAL(10, 7) NULL,
  catatan VARCHAR(255) NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_absensi_pegawai_tanggal (pegawai_id, tanggal),
  CONSTRAINT fk_absensi_pegawai FOREIGN KEY (pegawai_id) REFERENCES pegawai (id),
  CONSTRAINT fk_absensi_jadwal FOREIGN KEY (jadwal_kerja_id) REFERENCES jadwal_kerja (id),
  CONSTRAINT fk_absensi_cabang FOREIGN KEY (cabang_id) REFERENCES cabang (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE jatah_cuti (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pegawai_id INT UNSIGNED NOT NULL,
  tahun SMALLINT UNSIGNED NOT NULL,
  jumlah_hari DECIMAL(5, 2) UNSIGNED NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_cuti_pegawai_tahun (pegawai_id, tahun),
  CONSTRAINT fk_cuti_pegawai FOREIGN KEY (pegawai_id) REFERENCES pegawai (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pengajuan_izin (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pegawai_id INT UNSIGNED NOT NULL,
  jenis ENUM('Izin keperluan pribadi', 'Cuti tahunan', 'Izin sakit') NOT NULL,
  tanggal_mulai DATE NOT NULL,
  tanggal_selesai DATE NOT NULL,
  alasan VARCHAR(250) NOT NULL,
  lampiran_path VARCHAR(255) NULL,
  status ENUM('Menunggu', 'Disetujui', 'Ditolak') NOT NULL DEFAULT 'Menunggu',
  diputuskan_oleh INT UNSIGNED NULL,
  waktu_keputusan DATETIME NULL,
  catatan_keputusan VARCHAR(255) NULL,
  dibuat_pada DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_izin_pegawai_status (pegawai_id, status),
  CONSTRAINT fk_izin_pegawai FOREIGN KEY (pegawai_id) REFERENCES pegawai (id),
  CONSTRAINT fk_izin_pemutus FOREIGN KEY (diputuskan_oleh) REFERENCES akun (id),
  CONSTRAINT chk_izin_tanggal CHECK (tanggal_selesai >= tanggal_mulai)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pengajuan_perubahan_jadwal (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  jadwal_kerja_id INT UNSIGNED NOT NULL,
  giliran_pengganti_id INT UNSIGNED NOT NULL,
  rekan_pegawai_id INT UNSIGNED NULL,
  alasan VARCHAR(250) NOT NULL,
  status ENUM('Menunggu', 'Disetujui', 'Ditolak') NOT NULL DEFAULT 'Menunggu',
  diputuskan_oleh INT UNSIGNED NULL,
  waktu_keputusan DATETIME NULL,
  catatan_keputusan VARCHAR(255) NULL,
  dibuat_pada DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_perubahan_jadwal_status (jadwal_kerja_id, status),
  CONSTRAINT fk_perubahan_jadwal FOREIGN KEY (jadwal_kerja_id) REFERENCES jadwal_kerja (id),
  CONSTRAINT fk_perubahan_giliran FOREIGN KEY (giliran_pengganti_id) REFERENCES giliran_kerja (id),
  CONSTRAINT fk_perubahan_rekan FOREIGN KEY (rekan_pegawai_id) REFERENCES pegawai (id),
  CONSTRAINT fk_perubahan_pemutus FOREIGN KEY (diputuskan_oleh) REFERENCES akun (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE surat_peringatan (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pegawai_id INT UNSIGNED NOT NULL,
  nomor_surat VARCHAR(100) NOT NULL,
  tanggal_terbit DATE NOT NULL,
  tanggal_berakhir DATE NULL,
  judul VARCHAR(150) NOT NULL,
  keterangan TEXT NULL,
  dokumen_path VARCHAR(255) NULL,
  diterbitkan_oleh INT UNSIGNED NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_surat_nomor (nomor_surat),
  KEY idx_surat_pegawai (pegawai_id),
  CONSTRAINT fk_surat_pegawai FOREIGN KEY (pegawai_id) REFERENCES pegawai (id),
  CONSTRAINT fk_surat_penerbit FOREIGN KEY (diterbitkan_oleh) REFERENCES akun (id),
  CONSTRAINT chk_surat_tanggal CHECK (tanggal_berakhir IS NULL OR tanggal_berakhir >= tanggal_terbit)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
