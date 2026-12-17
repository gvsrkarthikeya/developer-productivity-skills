const store = require('../orders/store');
const { toOrderSummary } = require('../orders/serialize');

function dailySummary() {
  const s = toOrderSummary(store.all());
  return `orders: ${s.count}, open: ${s.open}`;
}

module.exports = { dailySummary };
