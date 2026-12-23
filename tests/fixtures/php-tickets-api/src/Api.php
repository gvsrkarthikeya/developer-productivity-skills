<?php

declare(strict_types=1);

namespace Tickets;

use PDO;
use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;
use Psr\Http\Server\RequestHandlerInterface as Handler;
use Slim\App;
use Slim\Factory\AppFactory;
use Slim\Psr7\Response as Psr7Response;
use Slim\Routing\RouteCollectorProxy;

final class Api
{
    public static function create(Config $config, PDO $pdo, ?\Closure $now = null): App
    {
        $tickets = new TicketRepository($pdo);
        $controller = new TicketController(
            $tickets,
            new ShareLinks($tickets, $config->publicUrl),
            new TicketView(dirname(__DIR__) . '/templates'),
            $config,
            $now ?? static fn (): string => gmdate('Y-m-d\TH:i:s\Z'),
        );

        $app = AppFactory::create();
        $app->addRoutingMiddleware();
        $app->addErrorMiddleware(false, true, false);

        $app->get('/health', static fn (Request $request, Response $response): Response
            => Json::write($response, 200, ['status' => 'ok']));
        $app->get('/shared/tickets/{id:[0-9]+}', [$controller, 'shared']);

        $app->group('', static function (RouteCollectorProxy $group) use ($controller): void {
            $group->get('/tickets', [$controller, 'list']);
            $group->post('/tickets', [$controller, 'create']);
            $group->get('/tickets/{id:[0-9]+}', [$controller, 'show']);
            $group->patch('/tickets/{id:[0-9]+}', [$controller, 'update']);
            $group->delete('/tickets/{id:[0-9]+}', [$controller, 'delete']);
            $group->post('/tickets/{id:[0-9]+}/share', [$controller, 'share']);
            $group->delete('/tickets/{id:[0-9]+}/share', [$controller, 'unshare']);
        })->add(static function (Request $request, Handler $handler) use ($config): Response {
            $given = $request->getHeaderLine('X-Api-Key');
            if ($given === '' || !hash_equals($config->apiKey, $given)) {
                return Json::error(new Psr7Response(), 401, 'missing or invalid API key');
            }
            return $handler->handle($request);
        });

        return $app;
    }
}
