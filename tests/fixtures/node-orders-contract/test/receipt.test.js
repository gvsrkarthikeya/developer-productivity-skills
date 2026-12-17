const test = require('node:test');
const assert = require('node:assert');
const { buildInvoice } = require('../src/billing/invoice');
const { receiptText } = require('../src/emails/receipt');

test('receipt shows the invoice total', () => {
  const inv = buildInvoice('A-1', [{ amount: 10 }, { amount: 2.5 }]);
  assert.match(receiptText(inv), /Total: 12.50/);
});
