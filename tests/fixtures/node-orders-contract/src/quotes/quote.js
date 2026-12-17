const registry = require('../services/registry');

function quoteLine(amount, region) {
  const rate = registry.get('tax').rateFor(region);
  return `${amount.toFixed(2)} + ${(rate * 100).toFixed(1)}% tax`;
}

module.exports = { quoteLine };
