-- Impor sekali ke database khaleed_coffe setelah database_mysql.sql.
CREATE TABLE sesi_akun (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  akun_id INT UNSIGNED NOT NULL,
  token_hash CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  berakhir_pada DATETIME NOT NULL,
  dibuat_pada DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_sesi_token (token_hash),
  KEY idx_sesi_akun (akun_id),
  CONSTRAINT fk_sesi_akun FOREIGN KEY (akun_id) REFERENCES akun (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
