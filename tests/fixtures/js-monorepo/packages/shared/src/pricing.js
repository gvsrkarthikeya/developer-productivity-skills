const { shippingFee } = require('./shipping');

function round2(value) {
  return Math.round(value * 100) / 100;
}

function lineTotal(item) {
  return round2(item.unitPrice * item.quantity);
}

function subtotal(items) {
  return round2(items.reduce((sum, item) => sum + lineTotal(item), 0));
}

function priceOrder(items) {
  const sub = subtotal(items);
  const shipping = shippingFee(sub);
  return { subtotal: sub, shipping, total: round2(sub + shipping) };
}

module.exports = { priceOrder, lineTotal, subtotal };
