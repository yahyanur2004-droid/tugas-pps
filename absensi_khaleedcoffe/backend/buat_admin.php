<?php
declare(strict_types=1);

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require __DIR__ . '/database.php';

function input(string $prompt): string
{
    fwrite(STDOUT, $prompt);
    $value = fgets(STDIN);
    if ($value === false) {
        throw new RuntimeException('Input tidak tersedia.');
    }
    return trim($value);
}

try {
    $db = database();
    $id = input('ID pegawai yang sudah ada: ');
    $username = input('Username administrator: ');
    fwrite(STDOUT, "Kata sandi akan terlihat saat diketik. Gunakan terminal pribadi.\n");
    $password = input('Kata sandi administrator (minimal 12 karakter): ');
    if (!ctype_digit($id) || (int)$id < 1 || $username === '' ||
        strlen($username) > 100 || strlen($password) < 12 || strlen($password) > 72) {
        throw new InvalidArgumentException('Input tidak valid.');
    }
    if ((int)$db->query("SELECT COUNT(*) FROM akun WHERE peran = 'admin'")->fetchColumn() !== 0) {
        throw new RuntimeException('Administrator sudah ada; pembuatan awal dibatalkan.');
    }
    $query = $db->prepare(
        "INSERT INTO akun (pegawai_id, username, password_hash, peran) VALUES (?, ?, ?, 'admin')"
    );
    $query->execute([(int)$id, $username, password_hash($password, PASSWORD_DEFAULT)]);
    fwrite(STDOUT, "Administrator berhasil dibuat.\n");
} catch (Throwable $e) {
    fwrite(STDERR, "Gagal membuat administrator: " . $e->getMessage() . "\n");
    exit(1);
}
