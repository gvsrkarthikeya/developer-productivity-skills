const RATES = { us: 0.08, eu: 0.2, uk: 0.2 };

function rateFor(region) {
  return RATES[region] ?? 0;
}

module.exports = { rateFor };
