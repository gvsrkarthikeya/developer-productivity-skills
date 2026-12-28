<?php

declare(strict_types=1);

use Tickets\Api;
use Tickets\Config;
use Tickets\Database;

require dirname(__DIR__) . '/vendor/autoload.php';

$root = dirname(__DIR__);
$config = Config::fromFile(getenv('TICKETS_CONFIG') ?: $root . '/config/tickets.json');
$database = str_starts_with($config->database, '/') ? $config->database : $root . '/' . $config->database;

Api::create($config, Database::connect($database))->run();
