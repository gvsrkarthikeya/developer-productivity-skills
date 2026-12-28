<?php

declare(strict_types=1);

namespace Tickets;

final class TicketView
{
    public function __construct(private readonly string $templates)
    {
    }

    /**
     * @param array<string, mixed> $row
     * @return array<string, mixed>
     */
    public static function toArray(array $row): array
    {
        return [
            'id' => (int) $row['id'],
            'title' => $row['title'],
            'body' => $row['body'],
            'priority' => $row['priority'],
            'status' => $row['status'],
            'requester' => $row['requester'],
            'tags' => $row['tags'] === '' ? [] : explode(',', $row['tags']),
            'shared' => $row['share_token'] !== ShareLinks::NOT_SHARED,
            'created_at' => $row['created_at'],
        ];
    }

    /** @param array<string, mixed> $row */
    public function render(string $template, array $row): string
    {
        $ticket = self::toArray($row);
        $e = static fn (mixed $value): string => htmlspecialchars((string) $value, ENT_QUOTES);
        ob_start();
        include $this->templates . '/' . $template . '.php';
        return (string) ob_get_clean();
    }
}
