const test = require('node:test');
const assert = require('node:assert');
const { dailyTotals } = require('../src/report');

test('totals orders placed during the day', () => {
  const totals = dailyTotals([
    { id: 1, placedAt: '2026-12-09T11:15:00+05:30', amount: 100 },
    { id: 2, placedAt: '2026-12-09T15:40:00+05:30', amount: 50 },
  ]);
  assert.deepStrictEqual(totals, { '2026-12-09': 150 });
});
