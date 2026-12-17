const test = require('node:test');
const assert = require('node:assert');
const registry = require('../src/services/registry');
const { quoteLine } = require('../src/quotes/quote');

test('quote shows the tax rate as a percentage', () => {
  registry.register('tax', { rateFor: () => 0.08 });
  assert.strictEqual(quoteLine(100, 'us'), '100.00 + 8.0% tax');
});
