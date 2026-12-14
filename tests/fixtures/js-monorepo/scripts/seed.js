const { insertOrder } = require('../packages/db/src');
const { priceOrder } = require('../packages/shared/src');

const items = [{ unitPrice: 12.5, quantity: 2 }];
insertOrder({ items, ...priceOrder(items) });
console.log('seeded 1 order');
