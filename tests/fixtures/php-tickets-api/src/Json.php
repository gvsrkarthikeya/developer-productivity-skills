<?php

declare(strict_types=1);

namespace Tickets;

use Psr\Http\Message\ResponseInterface as Response;

final class Json
{
    public static function write(Response $response, int $status, mixed $data): Response
    {
        $response->getBody()->write(json_encode($data, JSON_THROW_ON_ERROR | JSON_UNESCAPED_SLASHES));
        return $response->withStatus($status)->withHeader('Content-Type', 'application/json');
    }

    /** @param array<string, string> $details */
    public static function error(Response $response, int $status, string $message, array $details = []): Response
    {
        $data = ['error' => $message];
        if ($details !== []) {
            $data['details'] = $details;
        }
        return self::write($response, $status, $data);
    }
}
