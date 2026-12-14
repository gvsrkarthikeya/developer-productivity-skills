const test = require('node:test');
const assert = require('node:assert');
const { shippingFee } = require('../src/shipping');
const { priceOrder } = require('../src/pricing');

test('small orders pay the flat fee', () => {
  assert.strictEqual(shippingFee(40), 5.99);
});

test('large orders ship free', () => {
  assert.strictEqual(shippingFee(60), 0);
});

test('priceOrder adds shipping to the subtotal', () => {
  const result = priceOrder([{ unitPrice: 10, quantity: 2 }]);
  assert.deepStrictEqual(result, { subtotal: 20, shipping: 5.99, total: 25.99 });
});
