function validateOrder(body) {
  const errors = [];
  if (!body || !Array.isArray(body.items) || body.items.length === 0) {
    errors.push('items must be a non-empty array');
    return { ok: false, errors };
  }
  for (const item of body.items) {
    if (typeof item.unitPrice !== 'number' || item.unitPrice <= 0) {
      errors.push('unitPrice must be a positive number');
    }
    if (!Number.isInteger(item.quantity) || item.quantity < 1) {
      errors.push('quantity must be a positive integer');
    }
  }
  return { ok: errors.length === 0, errors };
}

module.exports = { validateOrder };
