<?php

declare(strict_types=1);

namespace Tickets;

final class TicketValidator
{
    public const PRIORITIES = ['low', 'normal', 'high', 'urgent'];
    private const MAX_TAGS = 5;

    /** @var array<string, string> */
    private array $errors = [];

    /**
     * Checks a new ticket and returns it normalized, or null when it is invalid
     * (see errors()).
     *
     * @return array{title: string, body: string, priority: string, requester: string, tags: list<string>}|null
     */
    public function validate(mixed $input): ?array
    {
        $this->errors = [];
        if (!is_array($input) || array_is_list($input)) {
            $this->errors['body'] = 'must be a JSON object';
            return null;
        }

        $title = is_string($input['title'] ?? null) ? trim($input['title']) : '';
        $length = mb_strlen($title);
        if ($length < 3 || $length > 120) {
            $this->errors['title'] = 'must be 3 to 120 characters';
        }

        $body = $input['body'] ?? '';
        if (!is_string($body)) {
            $this->errors['body'] = 'must be a string';
        } elseif (strlen($body) > 5000) {
            $this->errors['body'] = 'must be at most 5000 bytes';
        }

        $priority = $input['priority'] ?? 'normal';
        if (!in_array($priority, self::PRIORITIES, true)) {
            $this->errors['priority'] = 'must be one of ' . implode(', ', self::PRIORITIES);
        }

        $requester = is_string($input['requester'] ?? null) ? strtolower(trim($input['requester'])) : '';
        if (filter_var($requester, FILTER_VALIDATE_EMAIL) === false) {
            $this->errors['requester'] = 'must be an email address';
        }

        $tags = $input['tags'] ?? [];
        if (!is_array($tags) || !array_is_list($tags)) {
            $this->errors['tags'] = 'must be a list';
            $tags = [];
        }
        $clean = [];
        foreach ($tags as $tag) {
            if (!is_string($tag) || preg_match('/^[a-z0-9-]{1,20}$/', $tag) !== 1) {
                $this->errors['tags'] = 'each tag must be 1 to 20 of a-z, 0-9 and -';
                break;
            }
            $clean[$tag] = true;
        }
        if (count($clean) > self::MAX_TAGS) {
            $this->errors['tags'] = 'at most ' . self::MAX_TAGS . ' tags';
        }

        if ($this->errors !== []) {
            return null;
        }
        return [
            'title' => $title,
            'body' => $body,
            'priority' => $priority,
            'requester' => $requester,
            'tags' => array_keys($clean),
        ];
    }

    /** @return array<string, string> */
    public function errors(): array
    {
        return $this->errors;
    }
}
