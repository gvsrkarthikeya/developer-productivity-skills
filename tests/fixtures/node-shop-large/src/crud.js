const express = require('express');

function crudRouter(name, required) {
  const router = express.Router();
  const rows = new Map();
  let nextId = 1;

  router.get('/', (req, res) => res.json([...rows.values()]));
  router.get('/:id', (req, res) => {
    const row = rows.get(Number(req.params.id));
    return row ? res.json(row) : res.status(404).json({ error: `${name} not found` });
  });
  router.post('/', (req, res) => {
    const missing = required.filter((f) => req.body[f] === undefined);
    if (missing.length) return res.status(400).json({ error: `missing: ${missing.join(', ')}` });
    const row = { id: nextId++, ...req.body };
    rows.set(row.id, row);
    res.status(201).json(row);
  });
  router.put('/:id', (req, res) => {
    const id = Number(req.params.id);
    if (!rows.has(id)) return res.status(404).json({ error: `${name} not found` });
    rows.set(id, { ...req.body, id });
    res.json(rows.get(id));
  });
  router.delete('/:id', (req, res) => {
    rows.delete(Number(req.params.id));
    res.status(204).end();
  });
  return router;
}

module.exports = { crudRouter };
