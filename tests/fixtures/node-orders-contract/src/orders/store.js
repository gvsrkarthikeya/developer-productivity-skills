const ORDERS = [
  { id: 1, status: 'open', totalCents: 1250, createdAt: new Date('2026-12-01T10:00:00Z') },
  { id: 2, status: 'paid', totalCents: 4999, createdAt: new Date('2026-12-02T12:30:00Z') },
];

function all() {
  return ORDERS;
}

function byId(id) {
  return ORDERS.find((o) => o.id === id);
}

module.exports = { all, byId };
