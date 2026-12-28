<?php

declare(strict_types=1);

namespace Tickets;

use InvalidArgumentException;

final class Config
{
    public function __construct(
        public readonly string $apiKey,
        public readonly string $database,
        public readonly string $publicUrl,
        public readonly int $pageSize = 50,
    ) {
        if (strlen($apiKey) < 16) {
            throw new InvalidArgumentException('api_key must be at least 16 characters');
        }
        if ($pageSize < 1 || $pageSize > 500) {
            throw new InvalidArgumentException('page_size must be between 1 and 500');
        }
    }

    public static function fromFile(string $path): self
    {
        $text = @file_get_contents($path);
        if ($text === false) {
            throw new InvalidArgumentException("cannot read $path");
        }
        return self::fromArray(json_decode($text, true, 512, JSON_THROW_ON_ERROR));
    }

    /** @param array<string, mixed> $data */
    public static function fromArray(array $data): self
    {
        foreach (['api_key', 'database', 'public_url'] as $key) {
            if (!isset($data[$key]) || !is_string($data[$key]) || $data[$key] === '') {
                throw new InvalidArgumentException("$key is required");
            }
        }
        return new self(
            $data['api_key'],
            $data['database'],
            rtrim($data['public_url'], '/'),
            (int) ($data['page_size'] ?? 50),
        );
    }
}
