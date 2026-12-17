const test = require('node:test');
const assert = require('node:assert');
const { toOrderDto } = require('../src/orders/serialize');

test('toOrderDto converts cents to dollars', () => {
  const dto = toOrderDto({ id: 1, status: 'open', totalCents: 1250, createdAt: new Date('2026-12-01T10:00:00Z') });
  assert.strictEqual(dto.total, 12.5);
});
