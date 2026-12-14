const FREE_SHIPPING_THRESHOLD = 50;
const FLAT_FEE = 5.99;

function shippingFee(subtotal) {
  return subtotal > FREE_SHIPPING_THRESHOLD ? 0 : FLAT_FEE;
}

module.exports = { shippingFee, FREE_SHIPPING_THRESHOLD };
