const test = require('node:test');
const assert = require('node:assert');
const { createOrder, transition, InvalidTransition } = require('../src/orderStatus');

test('a new order can be paid', () => {
  const order = transition(createOrder(1), 'pay');
  assert.strictEqual(order.status, 'paid');
});

test('a pending order cannot be shipped', () => {
  assert.throws(() => transition(createOrder(1), 'ship'), InvalidTransition);
});
