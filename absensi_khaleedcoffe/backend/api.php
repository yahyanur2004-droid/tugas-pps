<?php
declare(strict_types=1);

require __DIR__ . '/database.php';
require __DIR__ . '/mailer.php';
date_default_timezone_set('Asia/Jakarta');
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');

function respond(int $status, array $data): never
{
    http_response_code($status);
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
    exit;
}

function body(): array
{
    try {
        $data = json_decode(file_get_contents('php://input'), true, 32, JSON_THROW_ON_ERROR);
    } catch (JsonException $e) {
        respond(400, ['error' => 'JSON tidak valid.']);
    }
    if (!is_array($data)) {
        respond(400, ['error' => 'JSON harus berupa objek.']);
    }
    return $data;
}

function text(array $data, string $key, int $max): string
{
    $value = $data[$key] ?? null;
    if (!is_string($value) || trim($value) === '' || mb_strlen(trim($value)) > $max) {
        respond(400, ['error' => "Kolom $key tidak valid."]);
    }
    return trim($value);
}

function tanggal(string $value): bool
{
    $date = DateTimeImmutable::createFromFormat('!Y-m-d', $value);
    return $date !== false && $date->format('Y-m-d') === $value;
}

function lokasiAbsensi(PDO $db, int $pegawaiId): array
{
    $query = $db->prepare(
        'SELECT a.tanggal, a.cabang_id
         FROM absensi a WHERE a.pegawai_id = ? AND a.waktu_masuk IS NOT NULL
         AND a.waktu_pulang IS NULL ORDER BY a.tanggal DESC LIMIT 1'
    );
    $query->execute([$pegawaiId]);
    $terbuka = $query->fetch();
    $query = $db->prepare(
        'SELECT j.id, j.giliran_kerja_id, j.cabang_id, g.jam_mulai
         FROM jadwal_kerja j LEFT JOIN giliran_kerja g ON g.id = j.giliran_kerja_id
         WHERE j.pegawai_id = ? AND j.tanggal = CURDATE()'
    );
    $query->execute([$pegawaiId]);
    $jadwal = $query->fetch();
    $query = $db->prepare('SELECT cabang_id FROM pegawai WHERE id = ?');
    $query->execute([$pegawaiId]);
    $cabangPegawai = $query->fetchColumn();
    $cabangId = $terbuka ? $terbuka['cabang_id'] : ($jadwal['cabang_id'] ?? $cabangPegawai);
    if ($cabangId === null || $cabangId === false) {
        throw new DomainException('Cabang absensi belum ditentukan. Hubungi admin.');
    }
    $query = $db->prepare(
        'SELECT id, nama, latitude, longitude, COALESCE(radius_absensi_meter, 100) AS radius
         FROM cabang WHERE id = ? AND aktif = 1'
    );
    $query->execute([$cabangId]);
    $cabang = $query->fetch();
    if (!$cabang || $cabang['latitude'] === null || $cabang['longitude'] === null ||
        (float)$cabang['radius'] <= 0 ||
        abs((float)$cabang['latitude']) > 90 || abs((float)$cabang['longitude']) > 180) {
        throw new DomainException('Lokasi atau radius cabang belum diatur. Hubungi admin.');
    }
    return ['cabang' => $cabang, 'jadwal' => $jadwal, 'terbuka' => $terbuka];
}

try {
    $db = database();
    $db->exec("SET time_zone = '+07:00'");
    $route = $_GET['route'] ?? '';
    $method = $_SERVER['REQUEST_METHOD'];

    if ($route === 'login' && $method === 'POST') {
        $input = body();
        $username = text($input, 'username', 100);
        $password = $input['password'] ?? null;
        if (!is_string($password) || $password === '' || strlen($password) > 72) {
            respond(400, ['error' => 'Kata sandi tidak valid.']);
        }
        $query = $db->prepare(
            'SELECT a.id, a.password_hash, a.peran FROM akun a JOIN pegawai p ON p.id = a.pegawai_id
             WHERE a.username = ? AND a.aktif = 1 AND p.aktif = 1'
        );
        $query->execute([$username]);
        $account = $query->fetch();
        if (!$account || !password_verify($password, $account['password_hash'])) {
            respond(401, ['error' => 'Username atau kata sandi salah.']);
        }
        $token = bin2hex(random_bytes(32));
        $query = $db->prepare(
            'INSERT INTO sesi_akun (akun_id, token_hash, berakhir_pada) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 12 HOUR))'
        );
        $query->execute([$account['id'], hash('sha256', $token)]);
        respond(200, ['token' => $token, 'peran' => $account['peran']]);
    }

    if ($route === 'bantuan' && $method === 'GET') {
        $query = $db->query(
            "SELECT c.id, c.nama, p.nama AS admin_nama, p.nomor_telepon AS admin_telepon
             FROM cabang c
             LEFT JOIN pegawai p ON p.id = (
                 SELECT p2.id FROM pegawai p2 JOIN akun a ON a.pegawai_id = p2.id
                 WHERE p2.cabang_id = c.id AND a.peran = 'admin' AND a.aktif = 1 AND p2.aktif = 1
                 ORDER BY p2.id LIMIT 1)
             WHERE c.aktif = 1 ORDER BY c.nama"
        );
        respond(200, ['data' => $query->fetchAll()]);
    }

    if ($route === 'lupa_sandi' && $method === 'POST') {
        $email = mb_strtolower(text(body(), 'email', 100));
        $generic = ['message' => 'Jika email terdaftar, kode OTP telah dikirim. Kode berlaku 10 menit.'];
        $query = $db->prepare(
            'SELECT a.id FROM akun a JOIN pegawai p ON p.id = a.pegawai_id
             WHERE p.email = ? AND a.aktif = 1 AND p.aktif = 1'
        );
        $query->execute([$email]);
        $akunId = $query->fetchColumn();
        if ($akunId === false) {
            respond(200, $generic);
        }
        $query = $db->prepare('SELECT dibuat_pada > DATE_SUB(NOW(), INTERVAL 60 SECOND) FROM otp_reset WHERE akun_id = ?');
        $query->execute([$akunId]);
        if ((int)$query->fetchColumn() === 1) {
            respond(429, ['error' => 'Tunggu 1 menit sebelum meminta kode baru.']);
        }
        $kode = str_pad((string)random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $query = $db->prepare(
            'INSERT INTO otp_reset (akun_id, kode_hash, berakhir_pada, percobaan, dibuat_pada)
             VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 10 MINUTE), 0, NOW())
             ON DUPLICATE KEY UPDATE kode_hash = VALUES(kode_hash), berakhir_pada = VALUES(berakhir_pada),
                                     percobaan = 0, dibuat_pada = NOW()'
        );
        $query->execute([$akunId, hash_hmac('sha256', $kode, (string)$akunId)]);
        $terkirim = kirim_email(
            $email,
            'Kode OTP reset kata sandi',
            "Kode OTP Anda: $kode\nBerlaku 10 menit. Jangan bagikan kode ini kepada siapa pun."
        );
        if (!$terkirim) {
            error_log('OTP email tidak terkirim (SMTP belum dikonfigurasi atau gagal).');
            if (getenv('OTP_DEV_LOG') === '1') {
                error_log("OTP DEV untuk $email: $kode");
            }
        }
        respond(200, $generic);
    }

    if ($route === 'reset_sandi' && $method === 'POST') {
        $input = body();
        $email = mb_strtolower(text($input, 'email', 100));
        $kode = text($input, 'kode', 6);
        $password = $input['password'] ?? null;
        if (!preg_match('/^\d{6}$/D', $kode) || !is_string($password) || strlen($password) < 6 || strlen($password) > 72) {
            respond(400, ['error' => 'Kode harus 6 digit dan kata sandi 6-72 karakter.']);
        }
        $salah = ['error' => 'Kode OTP salah atau sudah kedaluwarsa.'];
        $db->beginTransaction();
        $query = $db->prepare(
            'SELECT a.id, o.kode_hash, o.percobaan, o.berakhir_pada > NOW() AS berlaku
             FROM akun a JOIN pegawai p ON p.id = a.pegawai_id JOIN otp_reset o ON o.akun_id = a.id
             WHERE p.email = ? AND a.aktif = 1 AND p.aktif = 1 FOR UPDATE'
        );
        $query->execute([$email]);
        $otp = $query->fetch();
        if (!$otp || !(int)$otp['berlaku'] || (int)$otp['percobaan'] >= 5) {
            $db->rollBack();
            respond(400, $salah);
        }
        if (!hash_equals($otp['kode_hash'], hash_hmac('sha256', $kode, (string)$otp['id']))) {
            $db->prepare('UPDATE otp_reset SET percobaan = percobaan + 1 WHERE akun_id = ?')->execute([$otp['id']]);
            $db->commit();
            respond(400, $salah);
        }
        $db->prepare('UPDATE akun SET password_hash = ? WHERE id = ?')
            ->execute([password_hash($password, PASSWORD_DEFAULT), $otp['id']]);
        $db->prepare('DELETE FROM otp_reset WHERE akun_id = ?')->execute([$otp['id']]);
        $db->prepare('DELETE FROM sesi_akun WHERE akun_id = ?')->execute([$otp['id']]);
        $db->commit();
        respond(200, ['message' => 'Kata sandi berhasil diubah. Silakan masuk.']);
    }

    $authorization = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    if (!preg_match('/^Bearer ([a-f0-9]{64})$/D', $authorization, $matches)) {
        respond(401, ['error' => 'Silakan masuk terlebih dahulu.']);
    }
    $query = $db->prepare(
        'SELECT a.id AS akun_id, a.peran, p.id AS pegawai_id, p.cabang_id, p.nomor_pegawai, p.nama,
                p.email, p.nomor_telepon, p.posisi, p.tanggal_bergabung, c.nama AS cabang
         FROM sesi_akun s JOIN akun a ON a.id = s.akun_id
         JOIN pegawai p ON p.id = a.pegawai_id LEFT JOIN cabang c ON c.id = p.cabang_id
         WHERE s.token_hash = ? AND s.berakhir_pada > NOW() AND a.aktif = 1 AND p.aktif = 1'
    );
    $query->execute([hash('sha256', $matches[1])]);
    $user = $query->fetch();
    if (!$user) {
        respond(401, ['error' => 'Sesi berakhir. Silakan masuk kembali.']);
    }
    $pegawaiId = (int)$user['pegawai_id'];

    if ($route === 'logout' && $method === 'POST') {
        $query = $db->prepare('DELETE FROM sesi_akun WHERE token_hash = ?');
        $query->execute([hash('sha256', $matches[1])]);
        respond(200, ['message' => 'Anda telah keluar.']);
    }
    if ($route === 'profil' && $method === 'GET') {
        respond(200, ['data' => $user]);
    }
    if ($route === 'absensi' && $method === 'GET') {
        $query = $db->prepare(
            'SELECT tanggal, status, waktu_masuk, waktu_pulang, catatan FROM absensi
             WHERE pegawai_id = ? ORDER BY tanggal DESC LIMIT 365'
        );
        $query->execute([$pegawaiId]);
        respond(200, ['data' => $query->fetchAll()]);
    }
    if ($route === 'lokasi_absensi' && $method === 'GET') {
        try {
            $info = lokasiAbsensi($db, $pegawaiId);
        } catch (DomainException $e) {
            respond(422, ['error' => $e->getMessage()]);
        }
        if (!$info['terbuka']) {
            $cek = $db->prepare('SELECT 1 FROM absensi WHERE pegawai_id = ? AND tanggal = CURDATE()');
            $cek->execute([$pegawaiId]);
            if ($cek->fetchColumn()) {
                respond(409, ['error' => 'Absensi hari ini sudah tercatat.']);
            }
        }
        respond(200, ['data' => [
            'nama' => $info['cabang']['nama'],
            'latitude' => (float)$info['cabang']['latitude'],
            'longitude' => (float)$info['cabang']['longitude'],
            'radius' => (float)$info['cabang']['radius'],
            'jenis' => $info['terbuka'] ? 'pulang' : 'masuk',
            'tanggal_masuk' => $info['terbuka']['tanggal'] ?? null,
        ]]);
    }
    if ($route === 'absensi_simpan' && $method === 'POST') {
        $data = body();
        $jenis = $data['jenis'] ?? null;
        $lat = $data['latitude'] ?? null;
        $lon = $data['longitude'] ?? null;
        $akurasi = $data['akurasi'] ?? null;
        $waktu = $data['waktu_lokasi'] ?? null;
        if (!in_array($jenis, ['masuk', 'pulang'], true) ||
            (!is_int($lat) && !is_float($lat)) || !is_finite((float)$lat) || abs($lat) > 90 ||
            (!is_int($lon) && !is_float($lon)) || !is_finite((float)$lon) || abs($lon) > 180 ||
            (!is_int($akurasi) && !is_float($akurasi)) || !is_finite((float)$akurasi) ||
            $akurasi <= 0 || $akurasi > 50 || !is_int($waktu) ||
            abs(time() - $waktu) > 60 || ($data['lokasi_tiruan'] ?? null) !== false) {
            respond(422, ['error' => 'Lokasi tidak valid, terlalu lama, kurang akurat, atau terdeteksi tiruan.']);
        }
        $db->beginTransaction();
        $lock = $db->prepare('SELECT id FROM pegawai WHERE id = ? FOR UPDATE');
        $lock->execute([$pegawaiId]);
        try {
            $info = lokasiAbsensi($db, $pegawaiId);
        } catch (DomainException $e) {
            $db->rollBack();
            respond(422, ['error' => $e->getMessage()]);
        }
        $seharusnya = $info['terbuka'] ? 'pulang' : 'masuk';
        if ($jenis !== $seharusnya) {
            $db->rollBack();
            respond(409, ['error' => 'Status absensi berubah. Periksa lokasi kembali.']);
        }
        $cabang = $info['cabang'];
        $dLat = deg2rad((float)$cabang['latitude'] - $lat);
        $dLon = deg2rad((float)$cabang['longitude'] - $lon);
        $a = sin($dLat / 2) ** 2 + cos(deg2rad($lat)) *
            cos(deg2rad((float)$cabang['latitude'])) * sin($dLon / 2) ** 2;
        $jarak = 6371000 * 2 * asin(sqrt(min(1, max(0, $a))));
        if ($jarak > (float)$cabang['radius']) {
            $db->rollBack();
            respond(422, ['error' => 'Lokasi berada di luar radius cabang.']);
        }
        if ($jenis === 'masuk') {
            $cek = $db->prepare('SELECT 1 FROM absensi WHERE pegawai_id = ? AND tanggal = CURDATE()');
            $cek->execute([$pegawaiId]);
            if ($cek->fetchColumn()) {
                $db->rollBack();
                respond(409, ['error' => 'Absensi hari ini sudah tercatat.']);
            }
            $jadwal = $info['jadwal'];
            $terlambat = $jadwal && $jadwal['jam_mulai'] !== null && date('H:i:s') > $jadwal['jam_mulai'];
            $query = $db->prepare(
                'INSERT INTO absensi (pegawai_id, tanggal, jadwal_kerja_id, cabang_id, status, waktu_masuk, latitude_masuk, longitude_masuk)
                 VALUES (?, CURDATE(), ?, ?, ?, NOW(), ?, ?)'
            );
            $query->execute([$pegawaiId, $jadwal['id'] ?? null, $cabang['id'], $terlambat ? 'Terlambat' : 'Hadir', $lat, $lon]);
        } else {
            $query = $db->prepare(
                'UPDATE absensi SET waktu_pulang = NOW()
                 WHERE pegawai_id = ? AND tanggal = ? AND waktu_pulang IS NULL'
            );
            $query->execute([$pegawaiId, $info['terbuka']['tanggal']]);
        }
        $db->commit();
        respond(200, ['message' => $jenis === 'masuk' ? 'Absensi masuk berhasil disimpan.' : 'Absensi pulang berhasil disimpan.']);
    }
    if ($route === 'peringatan' && $method === 'GET') {
        $query = $db->prepare(
            'SELECT nomor_surat, tanggal_terbit, tanggal_berakhir, judul, keterangan
             FROM surat_peringatan WHERE pegawai_id = ? ORDER BY tanggal_terbit DESC'
        );
        $query->execute([$pegawaiId]);
        respond(200, ['data' => $query->fetchAll()]);
    }
    if ($route === 'jadwal' && $method === 'GET') {
        $query = $db->prepare(
            'SELECT j.id, j.tanggal, g.nama, g.jam_mulai, g.jam_selesai, c.nama AS cabang
             FROM jadwal_kerja j LEFT JOIN giliran_kerja g ON g.id = j.giliran_kerja_id
             LEFT JOIN cabang c ON c.id = j.cabang_id WHERE j.pegawai_id = ?
             ORDER BY j.tanggal DESC LIMIT 365'
        );
        $query->execute([$pegawaiId]);
        respond(200, ['data' => $query->fetchAll()]);
    }
    if ($route === 'rekan' && $method === 'GET') {
        $query = $db->prepare(
            "SELECT p.id, p.nama FROM pegawai p JOIN akun a ON a.pegawai_id = p.id
             WHERE p.id <> ? AND a.peran = 'pegawai' ORDER BY p.nama LIMIT 100"
        );
        $query->execute([$pegawaiId]);
        respond(200, ['data' => $query->fetchAll()]);
    }
    if ($route === 'giliran' && $method === 'GET') {
        $query = $db->query(
            'SELECT id, nama, jam_mulai, jam_selesai FROM giliran_kerja WHERE aktif = 1 ORDER BY nama'
        );
        respond(200, ['data' => $query->fetchAll()]);
    }
    if ($route === 'pengajuan' && $method === 'GET') {
        $query = $db->prepare(
            "SELECT id, 'Izin' AS jenis, jenis AS detail, tanggal_mulai AS tanggal, tanggal_selesai,
                    alasan, status, dibuat_pada
             FROM pengajuan_izin WHERE pegawai_id = ?
             UNION ALL
             SELECT p.id, 'Perubahan jadwal' AS jenis, g.nama AS detail, j.tanggal, j.tanggal AS tanggal_selesai,
                    p.alasan, p.status, p.dibuat_pada
             FROM pengajuan_perubahan_jadwal p JOIN jadwal_kerja j ON j.id = p.jadwal_kerja_id
             JOIN giliran_kerja g ON g.id = p.giliran_pengganti_id WHERE j.pegawai_id = ?
             ORDER BY dibuat_pada DESC"
        );
        $query->execute([$pegawaiId, $pegawaiId]);
        respond(200, ['data' => $query->fetchAll()]);
    }
    if ($route === 'sisa_cuti' && $method === 'GET') {
        $tahun = (int)date('Y');
        $query = $db->prepare('SELECT jumlah_hari FROM jatah_cuti WHERE pegawai_id = ? AND tahun = ?');
        $query->execute([$pegawaiId, $tahun]);
        $total = (float)($query->fetchColumn() ?: 12);
        $query = $db->prepare(
            "SELECT COALESCE(SUM(DATEDIFF(tanggal_selesai, tanggal_mulai) + 1), 0) FROM pengajuan_izin
             WHERE pegawai_id = ? AND jenis = 'Cuti tahunan' AND status <> 'Ditolak'
             AND YEAR(tanggal_mulai) = ?"
        );
        $query->execute([$pegawaiId, $tahun]);
        $terpakai = (float)$query->fetchColumn();
        respond(200, ['data' => [
            'tahun' => $tahun,
            'total' => $total,
            'sisa' => max(0, $total - $terpakai),
        ]]);
    }
    if ($route === 'izin' && $method === 'POST') {
        $input = body();
        $jenis = text($input, 'jenis', 50);
        $mulai = text($input, 'tanggal_mulai', 10);
        $selesai = text($input, 'tanggal_selesai', 10);
        $alasan = text($input, 'alasan', 250);
        if (!in_array($jenis, ['Izin keperluan pribadi', 'Cuti tahunan', 'Izin sakit'], true)
            || !tanggal($mulai) || !tanggal($selesai) || $selesai < $mulai) {
            respond(400, ['error' => 'Jenis izin atau tanggal tidak valid.']);
        }
        $query = $db->prepare(
            'INSERT INTO pengajuan_izin (pegawai_id, jenis, tanggal_mulai, tanggal_selesai, alasan)
             VALUES (?, ?, ?, ?, ?)'
        );
        $query->execute([$pegawaiId, $jenis, $mulai, $selesai, $alasan]);
        respond(201, ['message' => 'Pengajuan izin berhasil dikirim.', 'id' => (int)$db->lastInsertId()]);
    }
    if ($route === 'perubahan_jadwal' && $method === 'POST') {
        $input = body();
        $jadwalId = $input['jadwal_kerja_id'] ?? null;
        $giliranId = $input['giliran_pengganti_id'] ?? null;
        $alasan = text($input, 'alasan', 250);
        if (!is_int($jadwalId) || $jadwalId < 1 || !is_int($giliranId) || $giliranId < 1) {
            respond(400, ['error' => 'Jadwal atau giliran tidak valid.']);
        }
        $query = $db->prepare(
            'SELECT j.id FROM jadwal_kerja j JOIN giliran_kerja g ON g.id = ?
             WHERE j.id = ? AND j.pegawai_id = ? AND j.giliran_kerja_id IS NOT NULL
             AND g.aktif = 1 AND j.giliran_kerja_id <> g.id'
        );
        $query->execute([$giliranId, $jadwalId, $pegawaiId]);
        if (!$query->fetch()) {
            respond(400, ['error' => 'Jadwal atau giliran pengganti tidak tersedia.']);
        }
        $rekanId = $input['rekan_pegawai_id'] ?? null;
        if ($rekanId !== null) {
            $query = $db->prepare('SELECT id FROM pegawai WHERE id = ? AND id <> ?');
            $query->execute([$rekanId, $pegawaiId]);
            if (!is_int($rekanId) || !$query->fetch()) {
                respond(400, ['error' => 'Rekan tidak valid.']);
            }
        }
        $query = $db->prepare(
            'INSERT INTO pengajuan_perubahan_jadwal (jadwal_kerja_id, giliran_pengganti_id, rekan_pegawai_id, alasan)
             VALUES (?, ?, ?, ?)'
        );
        $query->execute([$jadwalId, $giliranId, $rekanId, $alasan]);
        respond(201, ['message' => 'Pengajuan perubahan jadwal berhasil dikirim.']);
    }
    if (str_starts_with((string)$route, 'admin_')) {
        if ($user['peran'] !== 'admin') {
            respond(403, ['error' => 'Hanya admin yang dapat mengakses fitur ini.']);
        }
        $cabangId = $user['cabang_id'] === null ? null : (int)$user['cabang_id'];
        $hari = date('Y-m-d');

        $semuaIzin = ['pegawai', 'jadwal', 'rekap', 'peringatan'];
        $kunciIzin = match (true) {
            str_starts_with($route, 'admin_pegawai') => 'pegawai',
            str_starts_with($route, 'admin_jadwal') => 'jadwal',
            $route === 'admin_rekap', $route === 'admin_absensi' => 'rekap',
            str_starts_with($route, 'admin_peringatan') => 'peringatan',
            default => null,
        };
        if ($kunciIzin !== null || str_starts_with($route, 'admin_pengaturan')) {
            $db->exec(
                'CREATE TABLE IF NOT EXISTS pengaturan_admin (
                   akun_id INT UNSIGNED NOT NULL PRIMARY KEY,
                   notifikasi TINYINT(1) NOT NULL DEFAULT 1,
                   izin VARCHAR(100) NOT NULL DEFAULT \'pegawai,jadwal,rekap,peringatan\'
                 ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4'
            );
            $ambil = $db->prepare('SELECT notifikasi, izin FROM pengaturan_admin WHERE akun_id = ?');
            $ambil->execute([$user['akun_id']]);
            $pengaturan = $ambil->fetch() ?: ['notifikasi' => 1, 'izin' => implode(',', $semuaIzin)];
            $izinAktif = array_values(array_intersect($semuaIzin, explode(',', (string)$pengaturan['izin'])));
            if ($kunciIzin !== null && !in_array($kunciIzin, $izinAktif, true)) {
                respond(403, ['error' => 'Akses ke menu ini dinonaktifkan di Pengaturan > Hak akses admin.']);
            }
        }

        if ($route === 'admin_pengaturan' && $method === 'GET') {
            $jam = $db->query(
                "SELECT id, nama, TIME_FORMAT(jam_mulai, '%H:%i') AS mulai, TIME_FORMAT(jam_selesai, '%H:%i') AS selesai
                 FROM giliran_kerja WHERE aktif = 1 ORDER BY jam_mulai, id"
            )->fetchAll();
            $radius = $db->prepare(
                'SELECT radius_absensi_meter FROM cabang WHERE aktif = 1 AND (? IS NULL OR id = ?) ORDER BY id LIMIT 1'
            );
            $radius->execute([$cabangId, $cabangId]);
            $nilai = $radius->fetchColumn();
            respond(200, ['data' => [
                'jam' => $jam,
                'radius' => $nilai === false || $nilai === null ? 100 : (int)round((float)$nilai),
                'notifikasi' => (bool)$pengaturan['notifikasi'],
                'izin' => $izinAktif,
            ]]);
        }
        if ($route === 'admin_pengaturan_jam' && $method === 'POST') {
            $daftar = body()['jam'] ?? null;
            if (!is_array($daftar) || count($daftar) < 1 || count($daftar) > 10) {
                respond(400, ['error' => 'Jam operasional harus berisi 1 sampai 10 jadwal.']);
            }
            $jamValid = '/^([01]\d|2[0-3]):[0-5]\d$/';
            $nama = [];
            foreach ($daftar as $item) {
                $n = is_array($item) ? trim((string)($item['nama'] ?? '')) : '';
                if ($n === '' || mb_strlen($n) > 100 || !preg_match($jamValid, (string)($item['mulai'] ?? ''))
                    || !preg_match($jamValid, (string)($item['selesai'] ?? ''))) {
                    respond(400, ['error' => 'Nama dan jam setiap jadwal harus valid.']);
                }
                $nama[] = mb_strtolower($n);
            }
            if (count(array_unique($nama)) !== count($nama)) {
                respond(400, ['error' => 'Nama jadwal tidak boleh sama.']);
            }
            try {
                $db->beginTransaction();
                $dipakai = [];
                foreach ($daftar as $item) {
                    $n = trim((string)$item['nama']);
                    $id = $item['id'] ?? null;
                    if (is_int($id) && $id > 0) {
                        $cek = $db->prepare('SELECT 1 FROM giliran_kerja WHERE id = ?');
                        $cek->execute([$id]);
                        if (!$cek->fetchColumn()) {
                            $id = null;
                        }
                    } else {
                        $id = null;
                    }
                    if ($id === null) {
                        $ada = $db->prepare('SELECT id FROM giliran_kerja WHERE nama = ?');
                        $ada->execute([$n]);
                        $id = $ada->fetchColumn() ?: null;
                    }
                    if ($id === null) {
                        $db->prepare('INSERT INTO giliran_kerja (nama, jam_mulai, jam_selesai) VALUES (?, ?, ?)')
                            ->execute([$n, $item['mulai'], $item['selesai']]);
                        $id = (int)$db->lastInsertId();
                    } else {
                        $db->prepare(
                            'UPDATE giliran_kerja SET nama = ?, jam_mulai = ?, jam_selesai = ?, aktif = 1 WHERE id = ?'
                        )->execute([$n, $item['mulai'], $item['selesai'], $id]);
                    }
                    $dipakai[] = (int)$id;
                }
                $in = implode(',', array_fill(0, count($dipakai), '?'));
                $db->prepare("UPDATE giliran_kerja SET aktif = 0 WHERE id NOT IN ($in)")->execute($dipakai);
                $db->commit();
            } catch (PDOException $e) {
                if ($db->inTransaction()) {
                    $db->rollBack();
                }
                if ($e->getCode() === '23000') {
                    respond(409, ['error' => 'Nama jadwal bentrok dengan jadwal lain.']);
                }
                throw $e;
            }
            respond(200, ['message' => 'Jam operasional disimpan.']);
        }
        if ($route === 'admin_pengaturan_radius' && $method === 'POST') {
            $radius = body()['radius'] ?? null;
            if (!is_int($radius) || $radius < 10 || $radius > 5000) {
                respond(400, ['error' => 'Radius harus antara 10 dan 5000 meter.']);
            }
            $db->prepare('UPDATE cabang SET radius_absensi_meter = ? WHERE aktif = 1 AND (? IS NULL OR id = ?)')
                ->execute([$radius, $cabangId, $cabangId]);
            respond(200, ['message' => 'Radius absensi disimpan.']);
        }
        if ($route === 'admin_pengaturan_notifikasi' && $method === 'POST') {
            $aktif = body()['aktif'] ?? null;
            if (!is_bool($aktif)) {
                respond(400, ['error' => 'Nilai notifikasi tidak valid.']);
            }
            $db->prepare(
                'INSERT INTO pengaturan_admin (akun_id, notifikasi, izin) VALUES (?, ?, ?)
                 ON DUPLICATE KEY UPDATE notifikasi = VALUES(notifikasi)'
            )->execute([$user['akun_id'], (int)$aktif, implode(',', $izinAktif)]);
            respond(200, ['message' => 'Notifikasi disimpan.']);
        }
        if ($route === 'admin_pengaturan_izin' && $method === 'POST') {
            $izin = body()['izin'] ?? null;
            if (!is_array($izin) || array_diff($izin, $semuaIzin) !== []) {
                respond(400, ['error' => 'Hak akses tidak valid.']);
            }
            $db->prepare(
                'INSERT INTO pengaturan_admin (akun_id, notifikasi, izin) VALUES (?, ?, ?)
                 ON DUPLICATE KEY UPDATE izin = VALUES(izin)'
            )->execute([$user['akun_id'], (int)$pengaturan['notifikasi'], implode(',', array_values(array_intersect($semuaIzin, $izin)))]);
            respond(200, ['message' => 'Hak akses disimpan.']);
        }
        if ($route === 'admin_ubah_sandi' && $method === 'POST') {
            $input = body();
            $lama = $input['lama'] ?? null;
            $baru = $input['baru'] ?? null;
            if (!is_string($lama) || $lama === '' || !is_string($baru) || strlen($baru) < 8 || strlen($baru) > 72) {
                respond(400, ['error' => 'Kata sandi baru minimal 8 karakter.']);
            }
            $hash = $db->prepare('SELECT password_hash FROM akun WHERE id = ?');
            $hash->execute([$user['akun_id']]);
            if (!password_verify($lama, (string)$hash->fetchColumn())) {
                respond(400, ['error' => 'Kata sandi saat ini salah.']);
            }
            if ($lama === $baru) {
                respond(400, ['error' => 'Kata sandi baru harus berbeda.']);
            }
            $db->prepare('UPDATE akun SET password_hash = ? WHERE id = ?')
                ->execute([password_hash($baru, PASSWORD_DEFAULT), $user['akun_id']]);
            $db->prepare('DELETE FROM sesi_akun WHERE akun_id = ? AND token_hash <> ?')
                ->execute([$user['akun_id'], hash('sha256', $matches[1])]);
            respond(200, ['message' => 'Kata sandi berhasil diubah.']);
        }
        if ($route === 'admin_dashboard' && $method === 'GET') {
            $query = $db->prepare(
                'SELECT COUNT(*) FROM pegawai p WHERE p.aktif = 1 AND (? IS NULL OR p.cabang_id = ?)'
            );
            $query->execute([$cabangId, $cabangId]);
            $total = (int)$query->fetchColumn();

            $query = $db->prepare(
                "SELECT COUNT(*) FROM absensi a JOIN pegawai p ON p.id = a.pegawai_id
                 WHERE a.tanggal = ? AND a.status IN ('Hadir', 'Terlambat') AND (? IS NULL OR p.cabang_id = ?)"
            );
            $query->execute([$hari, $cabangId, $cabangId]);
            $hadir = (int)$query->fetchColumn();

            $query = $db->prepare(
                'SELECT g.id, g.nama, g.jam_mulai, g.jam_selesai, COUNT(j.id) AS jumlah
                 FROM giliran_kerja g
                 LEFT JOIN jadwal_kerja j ON j.giliran_kerja_id = g.id AND j.tanggal = ?
                      AND (? IS NULL OR j.cabang_id = ?)
                 WHERE g.aktif = 1 GROUP BY g.id, g.nama, g.jam_mulai, g.jam_selesai ORDER BY g.jam_mulai'
            );
            $query->execute([$hari, $cabangId, $cabangId]);
            $giliran = $query->fetchAll();

            $query = $db->prepare(
                "SELECT x.id, x.kode, x.nama, x.detail, x.tanggal, x.alasan, x.dibuat_pada FROM (
                    SELECT i.id, 'izin' AS kode, p.nama, i.jenis AS detail, i.tanggal_mulai AS tanggal,
                           i.alasan, i.dibuat_pada
                    FROM pengajuan_izin i JOIN pegawai p ON p.id = i.pegawai_id
                    WHERE i.status = 'Menunggu' AND (? IS NULL OR p.cabang_id = ?)
                    UNION ALL
                    SELECT u.id, 'perubahan_jadwal', p.nama, CONCAT('Ganti ke ', g.nama), j.tanggal,
                           u.alasan, u.dibuat_pada
                    FROM pengajuan_perubahan_jadwal u JOIN jadwal_kerja j ON j.id = u.jadwal_kerja_id
                    JOIN pegawai p ON p.id = j.pegawai_id JOIN giliran_kerja g ON g.id = u.giliran_pengganti_id
                    WHERE u.status = 'Menunggu' AND (? IS NULL OR p.cabang_id = ?)
                 ) x ORDER BY x.dibuat_pada DESC"
            );
            $query->execute([$cabangId, $cabangId, $cabangId, $cabangId]);
            $pengajuan = $query->fetchAll();

            $query = $db->prepare(
                'SELECT p.nama, g.nama AS giliran, g.jam_mulai, c.nama AS cabang, a.status, a.waktu_masuk
                 FROM jadwal_kerja j JOIN pegawai p ON p.id = j.pegawai_id
                 JOIN giliran_kerja g ON g.id = j.giliran_kerja_id
                 LEFT JOIN cabang c ON c.id = j.cabang_id
                 LEFT JOIN absensi a ON a.pegawai_id = j.pegawai_id AND a.tanggal = j.tanggal
                 WHERE j.tanggal = ? AND (? IS NULL OR j.cabang_id = ?)
                 ORDER BY g.jam_mulai, p.nama LIMIT 200'
            );
            $query->execute([$hari, $cabangId, $cabangId]);
            $kehadiran = $query->fetchAll();

            $namaCabang = null;
            if ($cabangId !== null) {
                $query = $db->prepare('SELECT nama FROM cabang WHERE id = ?');
                $query->execute([$cabangId]);
                $namaCabang = $query->fetchColumn() ?: null;
            }
            respond(200, ['data' => [
                'nama' => $user['nama'],
                'cabang' => $namaCabang,
                'tanggal' => $hari,
                'statistik' => [
                    'total_pegawai' => $total,
                    'hadir' => $hadir,
                    'shift_aktif' => count($giliran),
                    'pengajuan' => count($pengajuan),
                ],
                'giliran' => $giliran,
                'kehadiran' => $kehadiran,
                'pengajuan' => array_slice($pengajuan, 0, 5),
            ]]);
        }

        if ($route === 'admin_keputusan' && $method === 'POST') {
            $input = body();
            $kode = text($input, 'jenis', 20);
            $keputusan = text($input, 'keputusan', 10);
            $id = $input['id'] ?? null;
            if (!in_array($kode, ['izin', 'perubahan_jadwal'], true)
                || !in_array($keputusan, ['Disetujui', 'Ditolak'], true) || !is_int($id) || $id < 1) {
                respond(400, ['error' => 'Keputusan tidak valid.']);
            }
            $db->beginTransaction();
            if ($kode === 'izin') {
                $query = $db->prepare(
                    "SELECT i.id FROM pengajuan_izin i JOIN pegawai p ON p.id = i.pegawai_id
                     WHERE i.id = ? AND i.status = 'Menunggu' AND (? IS NULL OR p.cabang_id = ?) FOR UPDATE"
                );
                $query->execute([$id, $cabangId, $cabangId]);
                if (!$query->fetch()) {
                    $db->rollBack();
                    respond(404, ['error' => 'Pengajuan tidak ditemukan atau sudah diputuskan.']);
                }
                $db->prepare(
                    'UPDATE pengajuan_izin SET status = ?, diputuskan_oleh = ?, waktu_keputusan = NOW() WHERE id = ?'
                )->execute([$keputusan, $user['akun_id'], $id]);
            } else {
                $query = $db->prepare(
                    "SELECT u.id, u.jadwal_kerja_id, u.giliran_pengganti_id
                     FROM pengajuan_perubahan_jadwal u JOIN jadwal_kerja j ON j.id = u.jadwal_kerja_id
                     JOIN pegawai p ON p.id = j.pegawai_id
                     WHERE u.id = ? AND u.status = 'Menunggu' AND (? IS NULL OR p.cabang_id = ?) FOR UPDATE"
                );
                $query->execute([$id, $cabangId, $cabangId]);
                $pengajuan = $query->fetch();
                if (!$pengajuan) {
                    $db->rollBack();
                    respond(404, ['error' => 'Pengajuan tidak ditemukan atau sudah diputuskan.']);
                }
                $db->prepare(
                    'UPDATE pengajuan_perubahan_jadwal SET status = ?, diputuskan_oleh = ?, waktu_keputusan = NOW()
                     WHERE id = ?'
                )->execute([$keputusan, $user['akun_id'], $id]);
                if ($keputusan === 'Disetujui') {
                    $db->prepare('UPDATE jadwal_kerja SET giliran_kerja_id = ? WHERE id = ?')
                        ->execute([$pengajuan['giliran_pengganti_id'], $pengajuan['jadwal_kerja_id']]);
                }
            }
            $db->commit();
            respond(200, ['message' => "Pengajuan $keputusan."]);
        }

        if ($route === 'admin_pegawai' && $method === 'GET') {
            $query = $db->prepare(
                'SELECT p.nomor_pegawai, p.nama, p.posisi, p.nomor_telepon, c.nama AS cabang
                 FROM pegawai p LEFT JOIN cabang c ON c.id = p.cabang_id
                 WHERE p.aktif = 1 AND (? IS NULL OR p.cabang_id = ?) ORDER BY p.nama LIMIT 500'
            );
            $query->execute([$cabangId, $cabangId]);
            respond(200, ['data' => $query->fetchAll()]);
        }
        if ($route === 'admin_absensi' && $method === 'GET') {
            $query = $db->prepare(
                'SELECT p.nama, a.tanggal, a.status, a.waktu_masuk, a.waktu_pulang, a.catatan
                 FROM absensi a JOIN pegawai p ON p.id = a.pegawai_id
                 WHERE (? IS NULL OR p.cabang_id = ?) ORDER BY a.tanggal DESC, p.nama LIMIT 200'
            );
            $query->execute([$cabangId, $cabangId]);
            respond(200, ['data' => $query->fetchAll()]);
        }
        if ($route === 'admin_pegawai_data' && $method === 'POST') {
            $pilih = body()['cabang_id'] ?? null;
            if ($cabangId === null && is_int($pilih) && $pilih > 0) {
                $cabangId = $pilih;
            }
            $urutan = [];
            foreach ($db->query('SELECT id FROM giliran_kerja WHERE aktif = 1 ORDER BY jam_mulai')->fetchAll() as $i => $g) {
                $urutan[(int)$g['id']] = $i + 1;
            }
            $query = $db->prepare(
                "SELECT p.id, p.nomor_pegawai, p.nama, p.posisi, p.nomor_telepon, p.cabang_id, c.nama AS cabang,
                        j.giliran_kerja_id,
                        EXISTS(SELECT 1 FROM pengajuan_izin i WHERE i.pegawai_id = p.id AND i.status = 'Disetujui'
                               AND ? BETWEEN i.tanggal_mulai AND i.tanggal_selesai) AS cuti
                 FROM pegawai p LEFT JOIN cabang c ON c.id = p.cabang_id
                 LEFT JOIN jadwal_kerja j ON j.pegawai_id = p.id AND j.tanggal = ?
                 WHERE p.aktif = 1 AND (? IS NULL OR p.cabang_id = ?) ORDER BY p.nama LIMIT 500"
            );
            $query->execute([$hari, $hari, $cabangId, $cabangId]);
            $pegawai = $query->fetchAll();
            foreach ($pegawai as &$p) {
                $p['shift'] = $urutan[(int)$p['giliran_kerja_id']] ?? null;
                $p['cuti'] = (bool)$p['cuti'];
                unset($p['giliran_kerja_id']);
            }
            unset($p);
            $daftar = $db->prepare('SELECT id, nama FROM cabang WHERE (? IS NULL OR id = ?) ORDER BY nama');
            $daftar->execute([$user['cabang_id'], $user['cabang_id']]);
            respond(200, ['data' => ['pegawai' => $pegawai, 'cabang' => $daftar->fetchAll()]]);
        }
        if ($route === 'admin_pegawai_simpan' && $method === 'POST') {
            $input = body();
            $id = $input['id'] ?? null;
            $nomor = $id === null && trim((string)($input['nomor_pegawai'] ?? '')) === ''
                ? 'PGW' . date('ymd') . strtoupper(bin2hex(random_bytes(2)))
                : text($input, 'nomor_pegawai', 50);
            $nama = text($input, 'nama', 100);
            $email = null;
            $kataSandi = null;
            if ($id === null && trim((string)($input['email'] ?? '')) !== '') {
                $email = strtolower(text($input, 'email', 100));
                $kataSandi = $input['password'] ?? null;
                if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
                    respond(400, ['error' => 'Format email tidak valid.']);
                }
                if (!is_string($kataSandi) || strlen($kataSandi) < 8 || strlen($kataSandi) > 72) {
                    respond(400, ['error' => 'Password sementara minimal 8 karakter.']);
                }
            }
            $posisi = isset($input['posisi']) && trim((string)$input['posisi']) !== '' ? text($input, 'posisi', 100) : null;
            $telepon = isset($input['nomor_telepon']) && trim((string)$input['nomor_telepon']) !== ''
                ? text($input, 'nomor_telepon', 30) : null;
            $cabangBaru = $cabangId ?? (is_int($input['cabang_id'] ?? null) ? $input['cabang_id'] : null);
            if ($id !== null && (!is_int($id) || $id < 1)) {
                respond(400, ['error' => 'ID pegawai tidak valid.']);
            }
            $foto = null;
            if ($id === null && isset($input['foto_wajah']) && $input['foto_wajah'] !== '') {
                $foto = is_string($input['foto_wajah']) ? base64_decode($input['foto_wajah'], true) : false;
                $jpeg = $foto !== false && str_starts_with($foto, "\xFF\xD8\xFF");
                $png = $foto !== false && str_starts_with($foto, "\x89PNG");
                if (!$jpeg && !$png) {
                    respond(400, ['error' => 'Foto wajah tidak valid (harus JPG atau PNG).']);
                }
                if (strlen($foto) > 2 * 1024 * 1024) {
                    respond(400, ['error' => 'Foto wajah terlalu besar (maksimal 2 MB).']);
                }
                $ada = $db->query(
                    "SELECT COUNT(*) FROM information_schema.COLUMNS
                     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'pegawai' AND COLUMN_NAME = 'foto_wajah'"
                )->fetchColumn();
                if ((int)$ada === 0) {
                    $db->exec('ALTER TABLE pegawai ADD COLUMN foto_wajah MEDIUMBLOB NULL');
                }
            }
            try {
                if ($id === null) {
                    $db->beginTransaction();
                    $db->prepare(
                        'INSERT INTO pegawai (nomor_pegawai, nama, email, posisi, nomor_telepon, cabang_id, tanggal_bergabung)
                         VALUES (?, ?, ?, ?, ?, ?, CURDATE())'
                    )->execute([$nomor, $nama, $email, $posisi, $telepon, $cabangBaru]);
                    $pegawaiBaru = (int)$db->lastInsertId();
                    if ($foto !== null) {
                        $db->prepare('UPDATE pegawai SET foto_wajah = ? WHERE id = ?')->execute([$foto, $pegawaiBaru]);
                    }
                    if ($email !== null) {
                        $db->prepare(
                            "INSERT INTO akun (pegawai_id, username, password_hash, peran) VALUES (?, ?, ?, 'pegawai')"
                        )->execute([$pegawaiBaru, $email, password_hash($kataSandi, PASSWORD_DEFAULT)]);
                    }
                    $db->commit();
                } else {
                    $ubah = $db->prepare(
                        'UPDATE pegawai SET nomor_pegawai = ?, nama = ?, posisi = ?, nomor_telepon = ?, cabang_id = ?
                         WHERE id = ? AND aktif = 1 AND (? IS NULL OR cabang_id = ?)'
                    );
                    $ubah->execute([$nomor, $nama, $posisi, $telepon, $cabangBaru, $id, $cabangId, $cabangId]);
                }
            } catch (PDOException $e) {
                if ($db->inTransaction()) {
                    $db->rollBack();
                }
                if ($e->getCode() === '23000') {
                    respond(409, ['error' => 'Nomor pegawai, email, atau cabang tidak valid / sudah dipakai.']);
                }
                throw $e;
            }
            respond(200, ['message' => 'Data pegawai disimpan.']);
        }
        if ($route === 'admin_pegawai_hapus' && $method === 'POST') {
            $id = body()['id'] ?? null;
            if (!is_int($id) || $id < 1) {
                respond(400, ['error' => 'ID pegawai tidak valid.']);
            }
            if ($id === (int)$user['pegawai_id']) {
                respond(400, ['error' => 'Anda tidak dapat menghapus akun sendiri.']);
            }
            $db->beginTransaction();
            $query = $db->prepare('UPDATE pegawai SET aktif = 0 WHERE id = ? AND aktif = 1 AND (? IS NULL OR cabang_id = ?)');
            $query->execute([$id, $cabangId, $cabangId]);
            if ($query->rowCount() !== 1) {
                $db->rollBack();
                respond(404, ['error' => 'Pegawai tidak ditemukan.']);
            }
            $db->prepare('UPDATE akun SET aktif = 0 WHERE pegawai_id = ?')->execute([$id]);
            $db->prepare('DELETE s FROM sesi_akun s JOIN akun a ON a.id = s.akun_id WHERE a.pegawai_id = ?')->execute([$id]);
            $db->prepare('DELETE FROM jadwal_kerja WHERE pegawai_id = ? AND tanggal >= ?')->execute([$id, $hari]);
            $db->commit();
            respond(200, ['message' => 'Pegawai dinonaktifkan.']);
        }
        if ($route === 'admin_rekap' && $method === 'POST') {
            $input = body();
            $bulan = text($input, 'bulan', 7);
            if (!preg_match('/^\d{4}-(0[1-9]|1[0-2])$/', $bulan)) {
                respond(400, ['error' => 'Bulan tidak valid.']);
            }
            $pilih = $input['cabang_id'] ?? null;
            if ($cabangId === null && is_int($pilih) && $pilih > 0) {
                $cabangId = $pilih;
            }
            $awal = "$bulan-01";
            $akhir = date('Y-m-t', strtotime($awal));
            $jumlahHari = (int)date('t', strtotime($awal));

            $query = $db->prepare(
                'SELECT p.id, p.nama, p.posisi, c.nama AS cabang FROM pegawai p
                 LEFT JOIN cabang c ON c.id = p.cabang_id
                 WHERE p.aktif = 1 AND (? IS NULL OR p.cabang_id = ?) ORDER BY p.nama LIMIT 500'
            );
            $query->execute([$cabangId, $cabangId]);
            $pegawai = $query->fetchAll();

            $absen = [];
            $query = $db->prepare(
                'SELECT a.pegawai_id, a.tanggal, a.status FROM absensi a JOIN pegawai p ON p.id = a.pegawai_id
                 WHERE a.tanggal BETWEEN ? AND ? AND (? IS NULL OR p.cabang_id = ?)'
            );
            $query->execute([$awal, $akhir, $cabangId, $cabangId]);
            foreach ($query->fetchAll() as $r) {
                $absen[(int)$r['pegawai_id']][$r['tanggal']] = $r['status'];
            }
            $jadwal = [];
            $query = $db->prepare(
                'SELECT j.pegawai_id, j.tanggal FROM jadwal_kerja j JOIN pegawai p ON p.id = j.pegawai_id
                 WHERE j.tanggal BETWEEN ? AND ? AND j.giliran_kerja_id IS NOT NULL AND (? IS NULL OR p.cabang_id = ?)'
            );
            $query->execute([$awal, $akhir, $cabangId, $cabangId]);
            foreach ($query->fetchAll() as $r) {
                $jadwal[(int)$r['pegawai_id']][$r['tanggal']] = true;
            }
            $izin = [];
            $query = $db->prepare(
                "SELECT i.pegawai_id, i.tanggal_mulai, i.tanggal_selesai FROM pengajuan_izin i
                 JOIN pegawai p ON p.id = i.pegawai_id
                 WHERE i.status = 'Disetujui' AND i.tanggal_mulai <= ? AND i.tanggal_selesai >= ?
                 AND (? IS NULL OR p.cabang_id = ?)"
            );
            $query->execute([$akhir, $awal, $cabangId, $cabangId]);
            foreach ($query->fetchAll() as $r) {
                $izin[(int)$r['pegawai_id']][] = [$r['tanggal_mulai'], $r['tanggal_selesai']];
            }

            $kode = ['Hadir' => 'hadir', 'Terlambat' => 'terlambat', 'Izin' => 'izin'];
            foreach ($pegawai as &$p) {
                $id = (int)$p['id'];
                $hariKe = [];
                for ($d = 1; $d <= $jumlahHari; $d++) {
                    $tgl = sprintf('%s-%02d', $bulan, $d);
                    $status = $absen[$id][$tgl] ?? null;
                    if ($status !== null) {
                        $hariKe[] = $kode[$status] ?? 'hadir';
                        continue;
                    }
                    $cuti = false;
                    foreach ($izin[$id] ?? [] as [$mulai, $selesai]) {
                        if ($tgl >= $mulai && $tgl <= $selesai) {
                            $cuti = true;
                        }
                    }
                    if ($cuti) {
                        $hariKe[] = 'izin';
                    } elseif (!isset($jadwal[$id][$tgl])) {
                        $hariKe[] = 'libur';
                    } elseif ($tgl < $hari) {
                        $hariKe[] = 'alfa';
                    } else {
                        $hariKe[] = '';
                    }
                }
                $p['hari'] = $hariKe;
            }
            unset($p);
            $daftar = $db->prepare('SELECT id, nama FROM cabang WHERE (? IS NULL OR id = ?) ORDER BY nama');
            $daftar->execute([$user['cabang_id'], $user['cabang_id']]);
            respond(200, ['data' => [
                'jumlah_hari' => $jumlahHari,
                'pegawai' => $pegawai,
                'cabang' => $daftar->fetchAll(),
            ]]);
        }
        if ($route === 'admin_jadwal_hari' && $method === 'POST') {
            $input = body();
            $tanggal = text($input, 'tanggal', 10);
            $pilihCabang = $input['cabang_id'] ?? null;
            if ($cabangId === null && is_int($pilihCabang) && $pilihCabang > 0) {
                $cabangId = $pilihCabang;
            }
            if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $tanggal) || !strtotime($tanggal)) {
                respond(400, ['error' => 'Tanggal tidak valid.']);
            }
            $giliran = $db->query(
                'SELECT id, nama, jam_mulai, jam_selesai FROM giliran_kerja WHERE aktif = 1 ORDER BY jam_mulai'
            )->fetchAll();
            $query = $db->prepare(
                'SELECT j.giliran_kerja_id, p.id, p.nama FROM jadwal_kerja j JOIN pegawai p ON p.id = j.pegawai_id
                 WHERE j.tanggal = ? AND j.giliran_kerja_id IS NOT NULL AND (? IS NULL OR p.cabang_id = ?)
                 ORDER BY p.nama'
            );
            $query->execute([$tanggal, $cabangId, $cabangId]);
            $anggota = [];
            foreach ($query->fetchAll() as $row) {
                $anggota[(int)$row['giliran_kerja_id']][] = ['id' => (int)$row['id'], 'nama' => $row['nama']];
            }
            foreach ($giliran as &$g) {
                $g['anggota'] = $anggota[(int)$g['id']] ?? [];
            }
            unset($g);
            $query = $db->prepare(
                'SELECT id, nama, posisi, nomor_pegawai FROM pegawai WHERE aktif = 1 AND (? IS NULL OR cabang_id = ?) ORDER BY nama'
            );
            $query->execute([$cabangId, $cabangId]);
            $cabangDaftar = $db->prepare('SELECT id, nama FROM cabang WHERE (? IS NULL OR id = ?) ORDER BY nama');
            $cabangDaftar->execute([$user['cabang_id'], $user['cabang_id']]);
            respond(200, ['data' => [
                'giliran' => $giliran,
                'pegawai' => $query->fetchAll(),
                'cabang' => $cabangDaftar->fetchAll(),
            ]]);
        }
        if ($route === 'admin_jadwal_atur' && $method === 'POST') {
            $input = body();
            $tanggal = text($input, 'tanggal', 10);
            $giliranId = $input['giliran_id'] ?? null;
            $pilihCabang = $input['cabang_id'] ?? null;
            if ($cabangId === null && is_int($pilihCabang) && $pilihCabang > 0) {
                $cabangId = $pilihCabang;
            }
            $ids = $input['pegawai_ids'] ?? null;
            if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $tanggal) || !strtotime($tanggal)
                || !is_int($giliranId) || !is_array($ids) || count($ids) > 200) {
                respond(400, ['error' => 'Data jadwal tidak valid.']);
            }
            foreach ($ids as $id) {
                if (!is_int($id) || $id < 1) {
                    respond(400, ['error' => 'Data jadwal tidak valid.']);
                }
            }
            $ids = array_values(array_unique($ids));
            $query = $db->prepare('SELECT id FROM giliran_kerja WHERE id = ? AND aktif = 1');
            $query->execute([$giliranId]);
            if (!$query->fetch()) {
                respond(404, ['error' => 'Shift tidak ditemukan.']);
            }
            $db->beginTransaction();
            $valid = [];
            if ($ids) {
                $in = implode(',', array_fill(0, count($ids), '?'));
                $query = $db->prepare(
                    "SELECT id, cabang_id FROM pegawai WHERE aktif = 1 AND id IN ($in) AND (? IS NULL OR cabang_id = ?)"
                );
                $query->execute([...$ids, $cabangId, $cabangId]);
                $valid = $query->fetchAll();
                if (count($valid) !== count($ids)) {
                    $db->rollBack();
                    respond(400, ['error' => 'Ada pegawai yang tidak valid.']);
                }
            }
            $query = $db->prepare(
                'SELECT j.id, j.pegawai_id FROM jadwal_kerja j JOIN pegawai p ON p.id = j.pegawai_id
                 WHERE j.tanggal = ? AND j.giliran_kerja_id = ? AND (? IS NULL OR p.cabang_id = ?)'
            );
            $query->execute([$tanggal, $giliranId, $cabangId, $cabangId]);
            foreach ($query->fetchAll() as $row) {
                if (!in_array((int)$row['pegawai_id'], $ids, true)) {
                    $db->prepare('DELETE FROM jadwal_kerja WHERE id = ?')->execute([$row['id']]);
                }
            }
            $simpan = $db->prepare(
                'INSERT INTO jadwal_kerja (pegawai_id, tanggal, giliran_kerja_id, cabang_id) VALUES (?, ?, ?, ?)
                 ON DUPLICATE KEY UPDATE giliran_kerja_id = VALUES(giliran_kerja_id), cabang_id = VALUES(cabang_id)'
            );
            foreach ($valid as $p) {
                $simpan->execute([$p['id'], $tanggal, $giliranId, $p['cabang_id']]);
            }
            $db->commit();
            respond(200, ['message' => 'Anggota shift disimpan.']);
        }
        if ($route === 'admin_jadwal' && $method === 'GET') {
            $query = $db->prepare(
                'SELECT p.nama, j.tanggal, g.nama AS giliran, g.jam_mulai, g.jam_selesai
                 FROM jadwal_kerja j JOIN pegawai p ON p.id = j.pegawai_id
                 LEFT JOIN giliran_kerja g ON g.id = j.giliran_kerja_id
                 WHERE j.tanggal >= ? AND (? IS NULL OR p.cabang_id = ?)
                 ORDER BY j.tanggal, g.jam_mulai, p.nama LIMIT 200'
            );
            $query->execute([$hari, $cabangId, $cabangId]);
            respond(200, ['data' => $query->fetchAll()]);
        }
        if ($route === 'admin_peringatan' && $method === 'GET') {
            $query = $db->prepare(
                'SELECT s.id, p.nama, s.nomor_surat, s.tanggal_terbit, s.tanggal_berakhir, s.judul, s.keterangan,
                        (s.tanggal_berakhir IS NULL OR s.tanggal_berakhir >= ?) AS aktif
                 FROM surat_peringatan s JOIN pegawai p ON p.id = s.pegawai_id
                 WHERE (? IS NULL OR p.cabang_id = ?) ORDER BY s.tanggal_terbit DESC, s.id DESC LIMIT 200'
            );
            $query->execute([$hari, $cabangId, $cabangId]);
            $pegawai = $db->prepare(
                'SELECT id, nama, nomor_pegawai FROM pegawai
                 WHERE aktif = 1 AND (? IS NULL OR cabang_id = ?) ORDER BY nama'
            );
            $pegawai->execute([$cabangId, $cabangId]);
            respond(200, ['data' => $query->fetchAll(), 'pegawai' => $pegawai->fetchAll()]);
        }
        if ($route === 'admin_peringatan_simpan' && $method === 'POST') {
            $data = body();
            $pegawaiId = $data['pegawai_id'] ?? null;
            if (!is_int($pegawaiId) || $pegawaiId < 1) {
                respond(400, ['error' => 'Pilih pegawai.']);
            }
            $judul = text($data, 'judul', 150);
            $alasan = isset($data['keterangan']) && is_string($data['keterangan'])
                ? mb_substr(trim($data['keterangan']), 0, 1000) : '';
            $berakhir = $data['tanggal_berakhir'] ?? null;
            if ($berakhir !== null && (!is_string($berakhir) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $berakhir))) {
                respond(400, ['error' => 'Tanggal berakhir tidak valid.']);
            }
            if ($berakhir !== null && $berakhir < $hari) {
                respond(400, ['error' => 'Tanggal berakhir tidak boleh sebelum hari ini.']);
            }
            $cek = $db->prepare('SELECT 1 FROM pegawai WHERE id = ? AND aktif = 1 AND (? IS NULL OR cabang_id = ?)');
            $cek->execute([$pegawaiId, $cabangId, $cabangId]);
            if (!$cek->fetchColumn()) {
                respond(404, ['error' => 'Pegawai tidak ditemukan.']);
            }
            $nomor = 'SP/' . date('Ymd') . '/' . strtoupper(bin2hex(random_bytes(3)));
            $db->prepare(
                'INSERT INTO surat_peringatan
                 (pegawai_id, nomor_surat, tanggal_terbit, tanggal_berakhir, judul, keterangan, diterbitkan_oleh)
                 VALUES (?, ?, ?, ?, ?, ?, ?)'
            )->execute([$pegawaiId, $nomor, $hari, $berakhir, $judul, $alasan === '' ? null : $alasan, $user['akun_id']]);
            respond(201, ['message' => 'Surat peringatan diterbitkan.']);
        }
    }

    respond(404, ['error' => 'Endpoint tidak ditemukan.']);
} catch (Throwable $e) {
    error_log('API error: ' . $e->getMessage());
    respond(500, ['error' => 'Terjadi kesalahan server. Periksa log backend.']);
}
