<?php

declare(strict_types=1);

namespace Tickets\Tests;

use PHPUnit\Framework\TestCase;
use Tickets\Database;
use Tickets\TicketRepository;

final class TicketRepositoryTest extends TestCase
{
    private TicketRepository $tickets;

    protected function setUp(): void
    {
        $this->tickets = new TicketRepository(Database::connect(':memory:'));
    }

    private function add(string $title): int
    {
        return $this->tickets->create([
            'title' => $title,
            'body' => '',
            'priority' => 'normal',
            'requester' => 'ada@example.com',
            'tags' => ['network', 'vpn'],
        ], '2026-03-02T09:00:00Z');
    }

    public function testStoresAndFindsATicket(): void
    {
        $id = $this->add('VPN drops');
        $row = $this->tickets->find($id);
        self::assertNotNull($row);
        self::assertSame('VPN drops', $row['title']);
        self::assertSame('network,vpn', $row['tags']);
        self::assertSame('open', $row['status']);
        self::assertNull($this->tickets->find($id + 1));
    }

    public function testListsByStatusInIdOrder(): void
    {
        $a = $this->add('One');
        $b = $this->add('Two');
        $c = $this->add('Three');
        $this->tickets->updateStatus($b, 'pending');
        self::assertSame([$a, $b, $c], array_column($this->tickets->list(null, 10), 'id'));
        self::assertSame([$b], array_column($this->tickets->list('pending', 10), 'id'));
        self::assertSame([$a], array_column($this->tickets->list(null, 1), 'id'));
    }

    public function testDeletedTicketsAreHidden(): void
    {
        $id = $this->add('Old request');
        self::assertTrue($this->tickets->delete($id, '2026-03-03T10:00:00Z'));
        self::assertNull($this->tickets->find($id));
        self::assertSame([], $this->tickets->list(null, 10));
        self::assertFalse($this->tickets->delete($id, '2026-03-03T10:00:00Z'));
        self::assertFalse($this->tickets->updateStatus($id, 'closed'));
    }
}
