<?php
declare(strict_types=1);

/**
 * Kirim email via SMTP (env: SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD,
 * SMTP_SECURE=ssl|tls|none, MAIL_FROM). Tanpa SMTP_HOST, email tidak dikirim;
 * jika OTP_DEV_LOG=1 kode ditulis ke log server (khusus pengembangan).
 */
function kirim_email(string $to, string $subject, string $body): bool
{
    $host = getenv('SMTP_HOST') ?: '';
    if ($host === '') {
        return false;
    }
    $port = (int)(getenv('SMTP_PORT') ?: 587);
    $secure = getenv('SMTP_SECURE') ?: ($port === 465 ? 'ssl' : 'tls');
    $user = getenv('SMTP_USER') ?: '';
    $pass = getenv('SMTP_PASSWORD') ?: '';
    $from = getenv('MAIL_FROM') ?: $user;
    if (!filter_var($from, FILTER_VALIDATE_EMAIL) || !filter_var($to, FILTER_VALIDATE_EMAIL)) {
        return false;
    }

    $socket = @stream_socket_client(
        ($secure === 'ssl' ? 'ssl://' : 'tcp://') . "$host:$port",
        $errno,
        $errstr,
        10
    );
    if (!$socket) {
        return false;
    }
    stream_set_timeout($socket, 10);

    $read = function () use ($socket): string {
        $response = '';
        while (($line = fgets($socket, 515)) !== false) {
            $response .= $line;
            if (strlen($line) < 4 || $line[3] === ' ') {
                break;
            }
        }
        return $response;
    };
    $send = function (string $command, string $expect) use ($socket, $read): bool {
        fwrite($socket, $command . "\r\n");
        return str_starts_with($read(), $expect);
    };

    try {
        if (!str_starts_with($read(), '220') || !$send('EHLO localhost', '250')) {
            return false;
        }
        if ($secure === 'tls') {
            if (!$send('STARTTLS', '220') || !stream_socket_enable_crypto($socket, true, STREAM_CRYPTO_METHOD_TLS_CLIENT)) {
                return false;
            }
            if (!$send('EHLO localhost', '250')) {
                return false;
            }
        }
        if ($user !== '') {
            if (!$send('AUTH LOGIN', '334') || !$send(base64_encode($user), '334') || !$send(base64_encode($pass), '235')) {
                return false;
            }
        }
        if (!$send("MAIL FROM:<$from>", '250') || !$send("RCPT TO:<$to>", '250') || !$send('DATA', '354')) {
            return false;
        }
        $message = "From: Toko Kopi Khaleed <$from>\r\nTo: <$to>\r\n"
            . 'Subject: =?UTF-8?B?' . base64_encode($subject) . "?=\r\n"
            . "MIME-Version: 1.0\r\nContent-Type: text/plain; charset=UTF-8\r\n"
            . "Content-Transfer-Encoding: base64\r\n\r\n"
            . chunk_split(base64_encode($body));
        fwrite($socket, $message . "\r\n.\r\n");
        $ok = str_starts_with($read(), '250');
        $send('QUIT', '221');
        return $ok;
    } finally {
        fclose($socket);
    }
}
