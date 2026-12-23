<?php

declare(strict_types=1);

namespace Tickets;

use PDO;

final class TicketRepository
{
    public const STATUSES = ['open', 'pending', 'solved', 'closed'];

    public function __construct(private readonly PDO $pdo)
    {
    }

    /**
     * @param array{title: string, body: string, priority: string, requester: string, tags: list<string>} $ticket
     */
    public function create(array $ticket, string $now): int
    {
        $stmt = $this->pdo->prepare(
            'INSERT INTO tickets (title, body, priority, requester, tags, created_at)
             VALUES (:title, :body, :priority, :requester, :tags, :created_at)'
        );
        $stmt->execute([
            'title' => $ticket['title'],
            'body' => $ticket['body'],
            'priority' => $ticket['priority'],
            'requester' => $ticket['requester'],
            'tags' => implode(',', $ticket['tags']),
            'created_at' => $now,
        ]);
        return (int) $this->pdo->lastInsertId();
    }

    /** @return array<string, mixed>|null */
    public function find(int $id): ?array
    {
        $stmt = $this->pdo->prepare('SELECT * FROM tickets WHERE id = :id AND deleted_at IS NULL');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        return $row === false ? null : $row;
    }

    /** @return list<array<string, mixed>> */
    public function list(?string $status, int $limit): array
    {
        $sql = 'SELECT * FROM tickets WHERE deleted_at IS NULL';
        $params = [];
        if ($status !== null) {
            $sql .= ' AND status = :status';
            $params['status'] = $status;
        }
        $stmt = $this->pdo->prepare($sql . ' ORDER BY id LIMIT ' . $limit);
        $stmt->execute($params);
        return $stmt->fetchAll();
    }

    public function updateStatus(int $id, string $status): bool
    {
        $stmt = $this->pdo->prepare('UPDATE tickets SET status = :status WHERE id = :id AND deleted_at IS NULL');
        $stmt->execute(['status' => $status, 'id' => $id]);
        return $stmt->rowCount() === 1;
    }

    public function setShareToken(int $id, string $token): bool
    {
        $stmt = $this->pdo->prepare('UPDATE tickets SET share_token = :token WHERE id = :id AND deleted_at IS NULL');
        $stmt->execute(['token' => $token, 'id' => $id]);
        return $stmt->rowCount() === 1;
    }

    public function delete(int $id, string $now): bool
    {
        $stmt = $this->pdo->prepare('UPDATE tickets SET deleted_at = :now WHERE id = :id AND deleted_at IS NULL');
        $stmt->execute(['now' => $now, 'id' => $id]);
        return $stmt->rowCount() === 1;
    }
}
