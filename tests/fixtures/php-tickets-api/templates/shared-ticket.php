<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <title>Ticket #<?= $e($ticket['id']) ?></title>
</head>
<body>
    <h1><?= $e($ticket['title']) ?></h1>
    <p>Status: <?= $e($ticket['status']) ?> &middot; Priority: <?= $e($ticket['priority']) ?></p>
    <p>Opened by <?= $e($ticket['requester']) ?> on <?= $e(substr($ticket['created_at'], 0, 10)) ?></p>
    <pre><?= $e($ticket['body']) ?></pre>
</body>
</html>
