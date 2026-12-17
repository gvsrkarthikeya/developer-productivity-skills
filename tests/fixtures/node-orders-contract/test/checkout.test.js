const test = require('node:test');
const assert = require('node:assert');
const { totalWithTax } = require('../src/checkout/checkout');

test('checkout adds us tax', () => {
  assert.strictEqual(totalWithTax(100, 'us'), 108);
});
