<?php

declare(strict_types=1);

namespace Tickets\Tests;

use InvalidArgumentException;
use PHPUnit\Framework\TestCase;
use Tickets\Config;

final class ConfigTest extends TestCase
{
    public function testReadsSettingsWithDefaults(): void
    {
        $config = Config::fromArray([
            'api_key' => 'test-key-0123456789',
            'database' => 'var/test.sqlite',
            'public_url' => 'https://help.example.test/',
        ]);
        self::assertSame('var/test.sqlite', $config->database);
        self::assertSame('https://help.example.test', $config->publicUrl);
        self::assertSame(50, $config->pageSize);
    }

    public function testRejectsAShortApiKey(): void
    {
        $this->expectException(InvalidArgumentException::class);
        Config::fromArray(['api_key' => 'short', 'database' => 'x', 'public_url' => 'https://x.test']);
    }

    public function testRejectsAMissingDatabase(): void
    {
        $this->expectExceptionMessage('database is required');
        Config::fromArray(['api_key' => 'test-key-0123456789', 'public_url' => 'https://x.test']);
    }
}
