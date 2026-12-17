function buildInvoice(number, lines) {
  const total = lines.reduce((sum, l) => sum + l.amount, 0);
  return { number, lines, total };
}

module.exports = { buildInvoice };
