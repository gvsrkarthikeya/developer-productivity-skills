<?php

declare(strict_types=1);

namespace Tickets;

use Closure;
use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;

final class TicketController
{
    /** @param Closure(): string $now */
    public function __construct(
        private readonly TicketRepository $tickets,
        private readonly ShareLinks $links,
        private readonly TicketView $view,
        private readonly Config $config,
        private readonly Closure $now,
    ) {
    }

    public function list(Request $request, Response $response): Response
    {
        $params = $request->getQueryParams();
        $status = $params['status'] ?? null;
        if ($status !== null && !in_array($status, TicketRepository::STATUSES, true)) {
            return Json::error($response, 400, 'unknown status');
        }
        $limit = filter_var($params['limit'] ?? $this->config->pageSize, FILTER_VALIDATE_INT, [
            'options' => ['min_range' => 1, 'max_range' => $this->config->pageSize],
        ]);
        if ($limit === false) {
            return Json::error($response, 400, 'limit must be between 1 and ' . $this->config->pageSize);
        }
        $rows = $this->tickets->list($status, $limit);
        return Json::write($response, 200, array_map(TicketView::toArray(...), $rows));
    }

    public function create(Request $request, Response $response): Response
    {
        $input = json_decode((string) $request->getBody(), true);
        $validator = new TicketValidator();
        $ticket = $validator->validate($input);
        if ($ticket === null) {
            return Json::error($response, 400, 'invalid ticket', $validator->errors());
        }
        $id = $this->tickets->create($ticket, ($this->now)());
        return Json::write($response, 201, TicketView::toArray($this->tickets->find($id) ?? []))
            ->withHeader('Location', '/tickets/' . $id);
    }

    /** @param array{id: string} $args */
    public function show(Request $request, Response $response, array $args): Response
    {
        $row = $this->tickets->find((int) $args['id']);
        if ($row === null) {
            return Json::error($response, 404, 'ticket not found');
        }
        return Json::write($response, 200, TicketView::toArray($row));
    }

    /** @param array{id: string} $args */
    public function update(Request $request, Response $response, array $args): Response
    {
        $input = json_decode((string) $request->getBody(), true);
        $status = is_array($input) ? ($input['status'] ?? null) : null;
        if (!in_array($status, TicketRepository::STATUSES, true)) {
            return Json::error($response, 400, 'unknown status');
        }
        if (!$this->tickets->updateStatus((int) $args['id'], $status)) {
            return Json::error($response, 404, 'ticket not found');
        }
        return $this->show($request, $response, $args);
    }

    /** @param array{id: string} $args */
    public function delete(Request $request, Response $response, array $args): Response
    {
        if (!$this->tickets->delete((int) $args['id'], ($this->now)())) {
            return Json::error($response, 404, 'ticket not found');
        }
        return $response->withStatus(204);
    }

    /** @param array{id: string} $args */
    public function share(Request $request, Response $response, array $args): Response
    {
        $link = $this->links->share((int) $args['id']);
        if ($link === null) {
            return Json::error($response, 404, 'ticket not found');
        }
        return Json::write($response, 201, $link);
    }

    /** @param array{id: string} $args */
    public function unshare(Request $request, Response $response, array $args): Response
    {
        if (!$this->links->revoke((int) $args['id'])) {
            return Json::error($response, 404, 'ticket not found');
        }
        return $response->withStatus(204);
    }

    /** @param array{id: string} $args */
    public function shared(Request $request, Response $response, array $args): Response
    {
        $token = (string) ($request->getQueryParams()['token'] ?? '');
        $row = $this->links->open((int) $args['id'], $token);
        if ($row === null) {
            return Json::error($response, 404, 'ticket not found');
        }
        $response->getBody()->write($this->view->render('shared-ticket', $row));
        return $response->withHeader('Content-Type', 'text/html; charset=utf-8');
    }
}
