const express = require('express');
const { crudRouter } = require('./crud');
const orders = require('./routes/orders');

const app = express();
app.use(express.json());

app.use('/api/orders', orders);
app.use('/api/customers', crudRouter('customer', ['name', 'email']));
app.use('/api/products', crudRouter('product', ['sku', 'name', 'price']));
app.use('/api/invoices', crudRouter('invoice', ['orderId', 'amount']));
app.use('/api/shipments', crudRouter('shipment', ['orderId', 'carrier']));
app.use('/api/coupons', crudRouter('coupon', ['code', 'percent']));
app.use('/api/reviews', crudRouter('review', ['productId', 'rating']));
app.use('/api/warehouses', crudRouter('warehouse', ['name', 'city']));

if (require.main === module) app.listen(process.env.PORT || 5000);
module.exports = app;
