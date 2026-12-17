function receiptText(invoice) {
  return `Invoice ${invoice.number}\nTotal: ${invoice.total.toFixed(2)}`;
}

module.exports = { receiptText };
