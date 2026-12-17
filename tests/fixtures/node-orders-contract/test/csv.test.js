const test = require('node:test');
const assert = require('node:assert');
const { toCsv } = require('../src/export/csv');

test('csv header follows the order fields', () => {
  const csv = toCsv([{ id: 1, status: 'open', totalCents: 1250, createdAt: new Date('2026-12-01T10:00:00Z') }]);
  assert.strictEqual(csv.split('\n')[0], 'id,status,total,createdAt');
});
