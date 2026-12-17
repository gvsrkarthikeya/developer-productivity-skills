const { toOrderDto } = require('../orders/serialize');

function toCsv(orders) {
  const rows = orders.map(toOrderDto);
  if (rows.length === 0) return '';
  const header = Object.keys(rows[0]);
  const lines = rows.map((r) => header.map((h) => r[h]).join(','));
  return [header.join(','), ...lines].join('\n');
}

module.exports = { toCsv };
