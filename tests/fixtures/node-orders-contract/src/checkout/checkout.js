const tax = require('../services/tax');

function totalWithTax(amount, region) {
  return Math.round(amount * (1 + tax.rateFor(region)) * 100) / 100;
}

module.exports = { totalWithTax };
