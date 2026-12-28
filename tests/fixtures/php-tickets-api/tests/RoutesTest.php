<?php

declare(strict_types=1);

namespace Tickets\Tests;

use PHPUnit\Framework\TestCase;
use Psr\Http\Message\ResponseInterface;
use Slim\App;
use Slim\Psr7\Factory\ServerRequestFactory;
use Tickets\Api;
use Tickets\Config;
use Tickets\Database;

final class RoutesTest extends TestCase
{
    private const KEY = 'test-key-0123456789';
    private App $app;

    protected function setUp(): void
    {
        $config = new Config(self::KEY, ':memory:', 'https://help.example.test', 10);
        $this->app = Api::create($config, Database::connect(':memory:'), static fn (): string => '2026-03-02T09:00:00Z');
    }

    /** @param array<string, mixed>|null $body */
    private function call(string $method, string $uri, ?array $body = null, ?string $key = self::KEY): ResponseInterface
    {
        $request = (new ServerRequestFactory())->createServerRequest($method, $uri);
        parse_str((string) parse_url($uri, PHP_URL_QUERY), $query);
        $request = $request->withQueryParams($query);
        if ($key !== null) {
            $request = $request->withHeader('X-Api-Key', $key);
        }
        if ($body !== null) {
            $request->getBody()->write(json_encode($body, JSON_THROW_ON_ERROR));
            $request = $request->withHeader('Content-Type', 'application/json');
        }
        return $this->app->handle($request);
    }

    /** @return array<string, mixed> */
    private function json(ResponseInterface $response): array
    {
        return json_decode((string) $response->getBody(), true, 512, JSON_THROW_ON_ERROR);
    }

    private function newTicket(string $title = 'Printer offline'): int
    {
        $response = $this->call('POST', '/tickets', [
            'title' => $title,
            'body' => 'The second floor printer does not respond.',
            'priority' => 'high',
            'requester' => 'Ada@Example.com',
            'tags' => ['printer'],
        ]);
        self::assertSame(201, $response->getStatusCode());
        return $this->json($response)['id'];
    }

    public function testHealthNeedsNoKey(): void
    {
        $response = $this->call('GET', '/health', null, null);
        self::assertSame(200, $response->getStatusCode());
        self::assertSame(['status' => 'ok'], $this->json($response));
    }

    public function testTicketsNeedTheApiKey(): void
    {
        self::assertSame(401, $this->call('GET', '/tickets', null, null)->getStatusCode());
        $response = $this->call('GET', '/tickets', null, 'wrong-key');
        self::assertSame(401, $response->getStatusCode());
        self::assertSame(['error' => 'missing or invalid API key'], $this->json($response));
    }

    public function testCreatesAndShowsATicket(): void
    {
        $response = $this->call('POST', '/tickets', ['title' => 'VPN drops', 'requester' => 'grace@example.com']);
        self::assertSame(201, $response->getStatusCode());
        self::assertSame('/tickets/1', $response->getHeaderLine('Location'));

        $ticket = $this->json($this->call('GET', '/tickets/1'));
        self::assertSame([
            'id' => 1,
            'title' => 'VPN drops',
            'body' => '',
            'priority' => 'normal',
            'status' => 'open',
            'requester' => 'grace@example.com',
            'tags' => [],
            'shared' => false,
            'created_at' => '2026-03-02T09:00:00Z',
        ], $ticket);
    }

    public function testRejectsAnInvalidTicket(): void
    {
        $response = $this->call('POST', '/tickets', ['title' => 'x', 'requester' => 'grace@example.com']);
        self::assertSame(400, $response->getStatusCode());
        self::assertSame('invalid ticket', $this->json($response)['error']);
        self::assertArrayHasKey('title', $this->json($response)['details']);
    }

    public function testListsUpdatesAndDeletesTickets(): void
    {
        $first = $this->newTicket('Printer offline');
        $second = $this->newTicket('Laptop battery');
        self::assertSame(200, $this->call('PATCH', "/tickets/$second", ['status' => 'solved'])->getStatusCode());

        $solved = $this->json($this->call('GET', '/tickets?status=solved'));
        self::assertSame([$second], array_column($solved, 'id'));
        self::assertSame(400, $this->call('GET', '/tickets?status=lost')->getStatusCode());

        self::assertSame(204, $this->call('DELETE', "/tickets/$first")->getStatusCode());
        self::assertSame(404, $this->call('GET', "/tickets/$first")->getStatusCode());
        self::assertSame([$second], array_column($this->json($this->call('GET', '/tickets')), 'id'));
    }

    public function testSharesATicketThroughAPublicLink(): void
    {
        $id = $this->newTicket('Printer offline');
        $link = $this->json($this->call('POST', "/tickets/$id/share"));
        self::assertSame("https://help.example.test/shared/tickets/$id?token={$link['token']}", $link['url']);

        $page = $this->call('GET', "/shared/tickets/$id?token={$link['token']}", null, null);
        self::assertSame(200, $page->getStatusCode());
        self::assertStringContainsString('<h1>Printer offline</h1>', (string) $page->getBody());
        self::assertStringContainsString('Opened by ada@example.com on 2026-03-02', (string) $page->getBody());
        self::assertTrue($this->json($this->call('GET', "/tickets/$id"))['shared']);

        self::assertSame(404, $this->call('GET', "/shared/tickets/$id?token=nope", null, null)->getStatusCode());
        self::assertSame(204, $this->call('DELETE', "/tickets/$id/share")->getStatusCode());
        self::assertSame(404, $this->call('GET', "/shared/tickets/$id?token={$link['token']}", null, null)->getStatusCode());
    }
}
