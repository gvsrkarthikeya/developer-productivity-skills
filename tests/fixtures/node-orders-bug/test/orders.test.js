const test = require('node:test');
const assert = require('node:assert');
const orderService = require('../src/services/orderService');

test('lists open orders for a tenant', () => {
  const result = orderService.list({ tenant: 'acme', status: 'open', page: 0, pageSize: 20 });
  assert.strictEqual(result.items.length, 3);
});

test('status filter is case-insensitive', () => {
  const lower = orderService.list({ tenant: 'acme', status: 'open', page: 0, pageSize: 20 });
  const upper = orderService.list({ tenant: 'acme', status: 'OPEN', page: 0, pageSize: 20 });
  assert.strictEqual(lower.items.length, upper.items.length);
});
