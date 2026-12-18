const DATA = { 2025: [120, 90, 140], 2026: [150, 160, 170] };

function list(req, res) {
  res.json({ years: Object.keys(DATA).map(Number) });
}

function byYear(req, res) {
  const months = DATA[req.params.year];
  if (!months) return res.status(404).json({ error: 'no data for year' });
  res.json({ year: Number(req.params.year), months, total: months.reduce((a, b) => a + b, 0) });
}

function exportCsv(req, res) {
  const months = DATA[req.params.year] || [];
  res.type('text/csv').send(['month,amount', ...months.map((m, i) => `${i + 1},${m}`)].join('\n'));
}

function forecast(req, res) {
  const last = DATA[Number(req.params.year) - 1];
  if (!last) return res.status(422).json({ error: 'need the previous year' });
  const avg = last.reduce((a, b) => a + b, 0) / last.length;
  res.json({ year: Number(req.params.year), forecast: Math.round(avg * 12) });
}

module.exports = { list, byYear, exportCsv, forecast };
