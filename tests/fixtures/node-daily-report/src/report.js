function dayKey(timestamp) {
  return new Date(timestamp).toISOString().slice(0, 10);
}

function dailyTotals(orders) {
  const totals = {};
  for (const order of orders) {
    const key = dayKey(order.placedAt);
    totals[key] = Math.round(((totals[key] || 0) + order.amount) * 100) / 100;
  }
  return totals;
}

module.exports = { dayKey, dailyTotals };
