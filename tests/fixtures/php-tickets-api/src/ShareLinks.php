<?php

declare(strict_types=1);

namespace Tickets;

final class ShareLinks
{
    public const NOT_SHARED = '0';

    public function __construct(
        private readonly TicketRepository $tickets,
        private readonly string $publicUrl,
    ) {
    }

    /** @return array{token: string, url: string}|null */
    public function share(int $id): ?array
    {
        $token = bin2hex(random_bytes(16));
        if (!$this->tickets->setShareToken($id, $token)) {
            return null;
        }
        return ['token' => $token, 'url' => $this->url($id, $token)];
    }

    public function revoke(int $id): bool
    {
        return $this->tickets->setShareToken($id, self::NOT_SHARED);
    }

    /** @return array<string, mixed>|null the ticket the token opens */
    public function open(int $id, string $token): ?array
    {
        if (!$token) {
            return null;
        }
        $ticket = $this->tickets->find($id);
        if ($ticket === null || $ticket['share_token'] != $token) {
            return null;
        }
        return $ticket;
    }

    public function url(int $id, string $token): string
    {
        return $this->publicUrl . '/shared/tickets/' . $id . '?token=' . rawurlencode($token);
    }
}
