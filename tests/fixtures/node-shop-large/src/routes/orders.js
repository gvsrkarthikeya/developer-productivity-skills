const express = require('express');

const router = express.Router();
const orders = new Map();
let nextId = 1;

function validate(body) {
  const errors = [];
  if (!Number.isInteger(body.customerId)) errors.push('customerId must be an integer');
  if (!Array.isArray(body.lines) || body.lines.length === 0) errors.push('lines must be a non-empty array');
  else if (body.lines.some((l) => !l.sku || !Number.isInteger(l.qty) || l.qty < 1)) {
    errors.push('each line needs a sku and a qty of at least 1');
  }
  return errors;
}

router.get('/', (req, res) => {
  const status = req.query.status;
  const limit = Math.min(Number(req.query.limit) || 25, 100);
  let list = [...orders.values()];
  if (status) list = list.filter((o) => o.status === status);
  res.json({ orders: list.slice(0, limit), count: list.length });
});

router.get('/:id', (req, res) => {
  const order = orders.get(Number(req.params.id));
  if (!order) return res.status(404).json({ error: 'order not found' });
  res.json(order);
});

router.post('/', (req, res) => {
  const errors = validate(req.body);
  if (errors.length) return res.status(400).json({ errors });
  const order = { id: nextId++, customerId: req.body.customerId, lines: req.body.lines, status: 'open' };
  orders.set(order.id, order);
  res.status(201).location(`/api/orders/${order.id}`).json(order);
});

router.post('/:id/cancel', (req, res) => {
  const order = orders.get(Number(req.params.id));
  if (!order) return res.status(404).json({ error: 'order not found' });
  if (order.status !== 'open') return res.status(409).json({ error: `cannot cancel a ${order.status} order` });
  order.status = 'cancelled';
  res.json(order);
});

module.exports = router;
