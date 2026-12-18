const COUPONS = {
  SAVE10: { type: 'percent', value: 10 },
  FIVEOFF: { type: 'fixed', value: 500, minSubtotal: 2000 },
};

function applyCoupon(subtotalCents, code) {
  if (!Number.isInteger(subtotalCents) || subtotalCents < 0) {
    throw new TypeError('subtotal must be a non-negative integer number of cents');
  }
  const coupon = COUPONS[String(code).trim().toUpperCase()];
  if (!coupon) {
    return { totalCents: subtotalCents, applied: false, reason: 'unknown code' };
  }
  if (coupon.minSubtotal && subtotalCents < coupon.minSubtotal) {
    return { totalCents: subtotalCents, applied: false, reason: 'minimum not met' };
  }
  const discount =
    coupon.type === 'percent' ? Math.round((subtotalCents * coupon.value) / 100) : coupon.value;
  return { totalCents: Math.max(0, subtotalCents - discount), applied: true, reason: null };
}

module.exports = { applyCoupon, COUPONS };
