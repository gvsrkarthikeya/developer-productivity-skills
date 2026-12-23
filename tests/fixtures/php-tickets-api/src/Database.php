<?php

declare(strict_types=1);

namespace Tickets;

use PDO;

final class Database
{
    public static function connect(string $path): PDO
    {
        if ($path !== ':memory:' && !is_dir(dirname($path))) {
            mkdir(dirname($path), 0775, true);
        }
        $pdo = new PDO('sqlite:' . $path, null, null, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]);
        $pdo->exec(
            "CREATE TABLE IF NOT EXISTS tickets (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                body TEXT NOT NULL DEFAULT '',
                priority TEXT NOT NULL DEFAULT 'normal',
                status TEXT NOT NULL DEFAULT 'open',
                requester TEXT NOT NULL,
                tags TEXT NOT NULL DEFAULT '',
                share_token TEXT NOT NULL DEFAULT '0',
                created_at TEXT NOT NULL,
                deleted_at TEXT
            )"
        );
        return $pdo;
    }
}
